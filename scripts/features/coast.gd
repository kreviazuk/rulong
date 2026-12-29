extends RefCounted

const PAGE="screen/coast"
const CMD=PAGE+"/"
const Stage=preload("res://scripts/features/coast_stage.gd")
const Hud=preload("res://scripts/features/coast_ui.gd")
const PREFS="user://coast-preview.cfg"
# A stop has an arrival point, walking direction, camera bearing and an existing
# family dialogue. Additional stops use the same controls and learning ledger.
const STOPS=[
 ["Café",Vector2(9.04,0.),0.,-.245,7],
 ["Crosswalk",Vector2(8.35,-28.55),1.57,1.43,13],
 ["Watch sailboats",Vector2(-8.59,-22.4),1.19,1.29,25],
 ["Coast Avenue",Vector2(8.84,-46.),0.,.42,29],
]
# Existing town decks and rows, in stop order. Reuse each expression's
# normal review progress whether it was learned on the coast or in town.
const SOLO_LESSONS=[
 [0,[5,26,1]],   # Coffee counter
 [14,[3,25,20]], # Getting around
 [3,[4,0,12]],   # Visiting the bay
 [1,[1,6,5]],    # Apartment viewing
]
var stage
var outings=preload("res://scripts/features/bay34/outings.gd").new()
var holiday=preload("res://scripts/features/bay34/holiday.gd").new()
var more=preload("res://scripts/features/bay33/more.gd").new()
var transport=preload("res://scripts/features/bay33/transport.gd").new()
var motor=preload("res://scripts/features/coast_motor.gd").new()
var sky_watch=preload("res://scripts/features/lights/sky_watch.gd").new()
var commons=preload("res://scripts/features/lights/commons_stage.gd").new()
var landmarks=preload("res://scripts/features/lights/landmarks.gd").new()
var stroll=preload("res://scripts/features/lights/school_trip.gd").new()
var home=preload("res://scripts/features/coast_home.gd").new()
var hud=Hud.new()
var closeup=preload("res://scripts/features/coast_closeup.gd").new()
var town=preload("res://scripts/features/coast_town.gd").new()
var mode="walk"
var point=STOPS[0][1]
var heading=0.
var quality=1
var preview=-1
var running=false
var bulletin=preload("res://scripts/features/lights/bulletin.gd").new()
var guide=preload("res://scripts/features/coast_guide.gd").new()
var darts=preload("res://scripts/features/dart_invite.gd").new()
var night_walk=preload("res://scripts/features/coast_night_walk.gd").new()
var night_table=preload("res://scripts/features/coast_night_table.gd").new()
var ride=preload("res://scripts/features/short_ride.gd").new()
var ben_stop=-1
var neighbors=preload("res://scripts/features/coast_neighbors.gd").new()
var active=false
var restore_3d=false
var loaded=false
var pending_position=null
var lens_state=[]
var next_point=null
var deck=15
var row=0
var choices=[]
var wrong=-1
var fresh=false
var held_time=0.
var frame_count=0
var fps=0
var show_fps=false
var outdoors=preload("res://scripts/features/bay32/outdoors.gd").new()
var companions=preload("res://scripts/features/bay32/companions.gd").new()
var patrol=preload("res://scripts/features/wilds/patrol.gd").new()
var reduced_motion=false
var integrated=true

func _init():
 # The original per-module harnesses supply their own scene and clock.
 # Standard game launches and the combined integration suites use this host.
 for arg in OS.get_cmdline_args():
  if arg.contains("tools/bay32/") and arg.get_slice("tools/bay32/",1).contains("/"):
   integrated=false
   break

func register(v):
 v.coast=self
 v.add_screen("coast",draw,back,command)
 v.add_action("home","furnish","Go home  ·  Decorate",enter_home,can_furnish)

func can_furnish(g):return g.sim.is_solo() and g.sim.housed()

func enter_home(g):
 if not g.sim.is_solo() or mode=="home":return
 if g.room>=0:g.leave_room()
 if not active:
  if not loaded:
   _preferences(g,false)
   loaded=true
  active=true
  restore_3d=g.get_viewport().disable_3d
  g.get_viewport().disable_3d=true
 guide.clear()
 g.auto_scene=-1
 next_point=null
 release()
 mode="home"
 home.open(g,quality,preview)

func _preferences(g,save):
 if g.testing:return
 var file=ConfigFile.new()
 if save:
  file.set_value("video","quality",quality)
  file.set_value("video","reduce_motion",reduced_motion)
  if file.save(PREFS)!=OK:g.notice("Graphics changed but the setting couldn't be saved.")
 elif file.load(PREFS)==OK:
  reduced_motion=file.get_value("video","reduce_motion",false) is bool and file.get_value("video","reduce_motion",false)
  var stored=file.get_value("video","quality",1)
  if stored is int and stored in [0,1,2]:quality=stored

func open(g):
 if g.room>=0 or active:return
 if not loaded:
  _preferences(g,false)
  loaded=true
 active=true
 restore_3d=g.get_viewport().disable_3d
 g.get_viewport().disable_3d=true
 g.display(PAGE)
 mode="walk"
 rebuild(g)

func rebuild(g):
 if is_instance_valid(stage):release()
 stage=Stage.new()
 stage.compose(g,quality)
 guide.bind_district(stage.district)
 if integrated:patrol.build(g,self)
 if lens_state.is_empty():reset_lens(0)
 else:
  stage.orbit=lens_state[0]
  stage.elevation=lens_state[1]
  stage.zoom=lens_state[2]
 sync_light(g)
 _travel(g)
 stage.update(0.,point,heading,false,true)
 town.attach(g,self)
 if not g.sim.with_ruby():
  ben_stop=ride.location(g,self)
  neighbors.attach(g,self)
  g.venues.legend.park(g,self)
  g.venues.dawn.attach(g,self)
 if integrated:
  outdoors.set_reduced_motion(reduced_motion)
  outdoors.attach(g,self)
  if g.sim.is_solo():
   companions.attach(g,self)
   transport.attach(g,self)
 if pending_position!=null:
  preload("res://scripts/features/coast_position.gd").restore(g,self,pending_position)
  pending_position=null
 held_time=0.
 frame_count=0
 fps=0

func fps_label():
 return (str(fps) if fps>0 else "…")+" FPS"

func release():
 outings.release()
 if not is_instance_valid(stage):return
 lens_state=[stage.orbit,stage.elevation,stage.zoom]
 _dismount()
 patrol.release()
 motor.clear(self)
 transport.release()
 if mode in ["pilot","balloon","balloon:park"]:mode="walk"
 stroll.pause()
 landmarks.clear()
 commons.clear(self)
 bulletin.clear(self)
 if integrated:
  companions.release()
  outdoors.release()
 neighbors.detach()
 town.detach()
 stage.release()
 stage=null

func close(g):
 if not active:return
 active=false
 guide.clear()
 if mode=="home":home.release()
 g.get_viewport().disable_3d=restore_3d
 release()
 next_point=null

# Street entry preserves the precise pose. Direct travel and transfers use
# the destination door, never the previous room or the legacy map coordinates.
func at_door(id):
 if id<0 or id>=guide.FIRST_QUAY:return
 pending_position=null
 var d=preload("res://scripts/features/coast_district.gd").new()
 point=d.door(id)
 heading=-PI*.5 if id==0 else (0. if d.ENTRIES[id][2]<0. else PI)
 lens_state=[-PI*.5,.12,7.55] if id==0 else [heading,.19,8.85]

func navigate(g,id):
 if not active:open(g)
 else:show(g,"walk")
 if g.nearest()==id:
  _enter(g,id)
  return
 guide.start(g,self,id,true)
 if guide.destination<0:g.auto_scene=-1

func reset_lens(index=-1):
 stage.orbit=heading if index<0 else STOPS[index][3]
 # From the curb, frame the whole terrace with the player facing the entrance.
 var terrace=index==0 and stage.family.family.size()==1
 if terrace:
  stage.orbit=-PI*.5
  heading=-PI*.5
 stage.elevation=.12 if terrace else (.085 if index!=2 else .032)
 stage.zoom=7.55 if terrace else 5.9

func jump(g,i):
 if i<0 or i>=STOPS.size():return
 point=STOPS[i][1]
 heading=STOPS[i][2]
 reset_lens(i)
 stage.update(0.,point,heading,false,true)
 show(g,"walk")

func at_cafe():
 return point.distance_squared_to(STOPS[0][1])<10.9 and point.x>=6.56

func sync_light(g):
 stage.traffic.rush=(g.s.time>=420 and g.s.time<540) or (g.s.time>=1020 and g.s.time<1140)
 var t=preview
 if t<0:
  var mins=g.s.time
  t=2 if mins<360 or mins>=1170 else (1 if mins>=1020 or mins<405 else 0)
 var sky=g.sky.weather(g.s) if preview<0 else ("Light rain" if preview==2 else "Clear")
 var outage=preview<0 and g.sim.is_solo() and bulletin.News.blackout(g.s)
 stage.weather_light(2 if outage else t,sky,g.sky.current_season(g.s),outage)
 if g.sim.is_solo():bulletin.sync(g,self)
 stage.horizon.set_time(g.s.time)
 stage.district.night_lights(stage,g.s.time)
 landmarks.sync(g,self)
 night_walk.active=night_walk.Book.current(g.s.time) if g.sim.is_solo() else -1
 if g.sim.is_solo():night_table.update(stage,g.s)

func _dismount():
 var wood=stage.district.forest
 if not wood.riding:return
 if not wood.contains(point):point=wood._last_safe
 wood.dismount()

func on_foot(g):
 if not is_instance_valid(stage):return
 _dismount()
 if patrol.aboard:patrol.leave(g,self)

func show(g,state):
 # Looking at the map should not drop the towline or abandon a lap.
 if state not in ["walk","menu","guide"]:on_foot(g)
 if mode=="detail":closeup.leave(stage)
 if mode=="guide":guide.atlas.gestures.reset()
 if state=="guide":guide.atlas.open(g,self,guide)
 next_point=null
 mode=state
 stage.family.set_visible(not patrol.aboard and mode!="photo" and (mode!="detail" or closeup.table<0))
 g.display(PAGE)

func leave_home(g):
 home.release()
 mode="walk"
 g.display(PAGE)
 rebuild(g)

func suspend(g,what=0):
 guide.atlas.gestures.reset()
 outings.suspend(what)
 if mode in ["motor","pilot"] and g.page==PAGE:transport.suspend(what)
 if integrated:
  if g.page==PAGE:outdoors.suspend()
  if active and g.sim.is_solo():companions.suspend(g,self)

func resume(what=0):
 if integrated:
  outdoors.resume()
  outings.resume(what)
  companions.resume()
  transport.resume(what)

func back(g):
 if outings.back(g):return
 if mode in ["bay33","bay34"]:
  show(g,"bay32")
  return
 if transport.back(g,self):return
 if integrated and active and g.sim.is_solo() and companions.back(g,self):return
 if mode=="bay32":
  show(g,"menu")
  return
 if mode=="guide" and guide.atlas.back(g):
  g.display(PAGE)
  return
 if mode=="motor":
  motor.park(g,self)
  return
 if mode=="stroll":
  stroll.close(g,self)
  return
 if mode=="night":
  night_walk.cancel(g,self)
  return
 if mode=="home":
  if home.mode=="roam":leave_home(g)
  elif home.mode=="words":home.words.back(g,home)
  else:home.cancel(g)
  return
 if mode in ["wait","cross"]:
  if guide.enter_on_arrival:g.auto_scene=-1
  guide.clear()
 if town.back(g,self):return
 if mode=="walk":menu(g)
 else:show(g,"walk")

func practice(g):
 var nearest=0
 for i in range(1,STOPS.size()):
  if point.distance_squared_to(STOPS[i][1])<point.distance_squared_to(STOPS[nearest][1]):nearest=i
 if g.sim.with_ruby():
  deck=15
  row=STOPS[nearest][4]
  if absf(point.y+29.)<3.8:row=13
  elif stage.rain:row=12
  elif point.x< -6.5:row=25
  elif nearest==0 and not at_cafe():row=17
 else:
  var lesson=SOLO_LESSONS[nearest]
  deck=lesson[0]
  row=lesson[1][(g.s.day-1)%lesson[1].size()]
 choices=[3,4,5]
 choices.shuffle()
 wrong=-1
 fresh=false
 show(g,"ask" if deck==15 else "respond")
 listen(g)

func listen(g):
 var line=g.sim.talks[deck][row]
 g.speak(line[3 if mode=="done" else 0])

func answer(g,index):
 if mode not in ["child","respond"] or index not in [0,1,2]:return
 var ok=choices[index]==3
 if ok:
  fresh=g.sim.mastered(deck,row,deck+1,wrong<0)
  show(g,"done")
  listen(g)
 else:
  wrong=index
  g.sim.mistake(deck,row)
 g.venues.emit_event(g,"reply",{"deck":deck,"row":row,"mode":"practice","correct":ok,"parent":false},6 if deck==15 else deck)

func practice_action(g):
 return "ruby" if g.sim.with_ruby() else "english"

# Keep touch, Enter and the gamepad on the same nearby action. A resident
# specifically visited from the album takes precedence over a nearby shop.
func nearby():
 if guide.destination>=0:return "stop"
 var i=town.greeting
 if town.near(self,i) and town.greet_time>0. and town.offers[i]>=0:return "meet:"+str(i)
 if town.curb(self):return "cross"
 var door=stage.district.entrance(point)
 if door>=0:return "door:"+str(door)
 if stage.district.Fair.at_gate(point):return "word_park"
 if night_walk.near(self):return "night_meet"
 if ben_stop==ride.Book.STATION and point.distance_squared_to(stage.district.door(ben_stop))<16.:return "short_ride"
 var neighbor=neighbors.nearby(self)
 if neighbor==ride.Book.BEN and ben_stop==ride.Book.FLOWERS:return "short_ride"
 if neighbor>=0 and not at_cafe():return "neighbor:"+str(neighbor)
 if at_cafe():return "cafe"
 var best=26.
 var action=""
 for person in town.paths.size():
  if town.offers[person]<0:continue
  var gap=point.distance_squared_to(town.paths[person].pos)
  if gap<best:
   best=gap
   action="meet:"+str(person)
 return action if action!="" else neighbors.crowd.nearby(self)

func primary(g):
 if mode=="motor":return "park"
 if stroll.active():
  if guide.destination>=0:return "stop"
  if stroll.near(self):return "walk_scene"
  return "cross" if town.curb(self) else "walk_resume"
 if g.sim.with_ruby():return "cafe" if at_cafe() else "ruby"
 # Only a playable attraction at the current door gets a street action.
 if mode=="walk" and guide.destination<0 and g.sim.is_solo():
  var quay=guide.quay(stage.district)
  if quay:
   var stop=quay.nearby(point)
   if stop is int and stop>=0 and stop<quay.GOALS.size():
    var id=guide.FIRST_QUAY+stop
    if g.venues.lights.quay_available(id):return "quay:"+str(id)
 # Active booths overlap the larger White Beach date area.
 if commons.nearby(g,self)>=0:return "fair"
 if bulletin.site(g,self)>=0:return "news"
 if guide.destination<0 and g.venues.first_date.near(g):return "beach_date"
 if g.venues.legend.near(g,self):return "walter"
 if g.venues.picnic.near(g,self):return "picnic"
 if g.venues.dawn.near(g,self):return "dawn"
 if g.venues.sun.near(g,self):return "sun"
 if g.venues.camp.near(g,self):return "camp"
 if g.sim.is_solo() and guide.destination<0 and g.venues.pastimes.near(self)!="":return "pastime"
 var action=nearby()
 if action=="" and motor.near(self):return "drive"
 return action

# Keep the old primary lookup independent. Background actors use it to
# yield the single action slot to doors, destinations and story scenes.
func action_info(g):
 var base=primary(g)
 var fallback={"id":base}
 if not integrated or mode!="walk" or not g.sim.is_solo() or stroll.active():return fallback
 if guide.destination<0 and not commons.on_site:
  var wood=stage.district.forest
  if wood.riding:return {"id":"woods:jump","label":"跃过倒木" if g.language.chinese else "Jump","icon":"play_meadow"}
  if wood.near(point) and stage.family.walk_leader==null:
   return {"id":"woods:ride","label":"骑马进林" if g.language.chinese else "Ride the trail","icon":"play_meadow"}
  var sea=patrol.offer(g,self)
  if not sea.is_empty() or stage.swim.wet(point):return sea
 if base.begins_with("door:"):
  var clue=g.quest.nearby(g,self)
  if not clue.is_empty():return clue
 if base in ["","cafe","door:12"] or base.get_slice(":",0) in ["passer","neighbor"]:
  if g.venues.breakwater!=null:
   var story_action=g.venues.breakwater.offer(g,self)
   if not story_action.is_empty():return story_action
 if base!="" and base.get_slice(":",0) not in ["passer","neighbor","meet"]:return fallback
 if transport.near(g,self):return {"id":"airport"}
 var door=stage.district.harbor.offer(g,self)
 if not door.is_empty():return door
 var candidate=companions.nearby(g,self)
 if not candidate.is_empty():return candidate
 if base=="":
  var option=outdoors.nearby(g,self)
  if option.is_empty():option=outings.nearby(g)
  if option.is_empty() and g.experiences.outdoor.on_island(g,self):
   return {"id":"beacon:island","label":guide.NAMES[18],"icon":"compass"}
  return option
 return fallback

func action(g):
 return action_info(g).get("id","")

func drive_car(g):
 if not active or mode!="walk" or g.page!=PAGE or g.room>=0:return false
 if g.venues.passport!=null and not g.venues.passport.require_gate(g,"drive",drive_car.bind(g)):return false
 return motor.start(g,self)

func _bay_menu(g,op):
 if op in ["address","pets"]:
  companions.open(g,self,op)
 elif op in ["go_yacht","go_liner"]:
  guide.start(g,self,27 if op=="go_yacht" else 32)
 elif op=="go_villa":
  show(g,"walk")
  g.venues.daily.open(g)
  g.venues.lights.open(g)
  g.venues.lights.command(g,"build")
 elif op=="reduce_motion":
  reduced_motion=not reduced_motion
  outdoors.set_reduced_motion(reduced_motion)
  _preferences(g,true)

func menu(g):
 if stroll.active():stroll.pause()
 if guide.enter_on_arrival:g.auto_scene=-1
 guide.clear()
 show(g,"options" if g.sim.with_ruby() else "menu")

func command(g,op):
 if not active:return
 if op=="back":
  back(g)
  return
 if mode=="menu" and op not in ["guide","menu","language"]:on_foot(g)
 if integrated and g.sim.is_solo() and mode=="walk":
  if patrol.command(g,self,op):return
  if op.begins_with("woods:"):
   var wood=stage.district.forest
   if op=="woods:down" and wood.riding:
    if wood.jump_height>0.:return
    _dismount()
   elif op=="woods:ride" and action(g)==op and wood.mount(point):
    guide.clear()
    stage.orbit=0.
    heading=0.
    stage.elevation=.34
    stage.zoom=8.35
    _travel(g)
    g.notice("向北进林，靠近倒木前加速跳跃。" if g.language.chinese else "Head north. Build speed before jumping a log.")
   elif op=="woods:jump" and wood.riding:
    if not wood.jump() and wood.speed<wood.TAKEOFF_SPEED:g.notice("先加速再跳跃" if g.language.chinese else "Pick up speed before jumping")
    return
   next_point=null
   g.clear_inputs()
   return
 if integrated and g.experiences.outdoor.command(g,self,op):return
 if outings.command(g,op) or g.quest.command(g,self,op):return
 if holiday.command(g,self,op):return
 if more.command(g,self,op):return
 if transport.command(g,self,op):return
 if integrated and g.sim.is_solo():
  if op.begins_with("harbor:"):
   if mode=="walk":stage.district.harbor.enter(g,self,op.trim_prefix("harbor:"))
   return
  if mode in ["menu","walk"] and op=="breakwater" and g.venues.breakwater!=null:
   if mode=="menu" or action(g)=="breakwater":g.venues.breakwater.open(g)
   return
  if mode=="menu" and op=="passport" and g.venues.passport!=null:
   show(g,"walk")
   g.venues.passport.open_hub(g)
   return
  if mode=="bay32" and op=="passport" and g.venues.passport!=null:
   g.venues.passport.open_hub(g)
   return
  if mode=="menu" and op=="bay32":
   show(g,"bay32")
   return
  if mode=="bay32":
   _bay_menu(g,op)
   return
  if op.begins_with("address:") or op.begins_with("pets:"):
   if mode in ["address","pets"] or (mode=="walk" and action(g)==op):companions.activate(g,self,op)
   return
  if op.begins_with("street:"):
   if mode=="walk" and action(g)==op:outdoors.activate(g,self,op)
   return
 if op=="language" and mode in ["menu","options"]:
  g.toggle_language()
  return
 if mode=="motor":return motor.command(g,self,op)
 if mode=="walk" and op=="drive" and primary(g)=="drive":
  return drive_car(g)
 if mode=="sky_watch":return sky_watch.command(g,self,op)
 if mode=="commons" or (mode=="walk" and op.begins_with("fair")):
  commons.command(g,self,op)
  return
 if mode=="stroll":
  stroll.command(g,self,op)
  return
 if mode=="home":
  home.command(g,op)
  return
 if mode=="night":
  night_walk.plan(g,self,op)
  return
 if mode=="lodging":
  if op=="home":
   enter_home(g)
   return
  if op in ["inn","apartment"]:
   g.navigate(3 if op=="inn" else 1)
  return
 if mode=="guide":
  if guide.atlas.controls(g,self,op):return
  if not guide.atlas.offered(op):return
  if op in ["woods","swim","rov_post"]:
   if integrated and g.sim.is_solo() and not stroll.active() and not commons.on_site:
    guide.start(g,self,14 if op=="woods" else guide.BEACH,false,"coast:"+op)
  elif op.begins_with("walk_to:"):
   var harbor=stage.district.harbor
   var key=op.trim_prefix("walk_to:")
   if harbor.available(g,self) and harbor.doors.has(key):guide.start(g,self,3,false,harbor.PREFIX+key)
  elif op.begins_with("route:") and op.substr(6).is_valid_int():
   guide.start(g,self,int(op.substr(6)))
  return
 if mode=="menu":
  if op=="walk_continue" and g.sim.is_solo():
   var route=stroll.Book.route(g.s)
   if route.is_empty():return
   var reason=stroll.Book.blocked(g.s,route.who,route.kid)
   if reason!="":
    g.notice(reason)
    return
   show(g,"walk")
   stroll.start(g,self)
   return
  if op in ["daily","hearth_fast"] and g.sim.is_solo():
   show(g,"walk")
   g.venues.daily.open(g)
   if op=="hearth_fast" and g.s.extensions.get("lights",{}).get("build",{}).get("owned",false):
    g.venues.lights.open(g)
    g.venues.lights.command(g,"hearth")
   return
  if op=="darts":
   darts.open(g,self)
   return
  if op=="first_date" and g.sim.is_solo():
   _open_social(g,g.venues.first_date)
   return
  if op=="friend_stories" and g.sim.is_solo():
   _open_social(g,g.venues.friend_stories)
   return
  if op=="festival":
   g.venues.festival.open(g)
   return
  if op=="camp":
   g.venues.camp.open(g)
   return
  if op=="friends" and g.sim.is_solo():
   _open_social(g,g.venues.friend_plans)
   return
  if op=="casual" and g.sim.is_solo():
   show(g,"walk")
   g.venues.learning.socialize(g)
   return
  if op=="night":
   night_walk.open(g,self)
   return
  if op=="short_ride":
   ride.go(g,self)
   return
  if op=="order_review":
   var shop=g.venues.learning.Progress.due(g.s)
   if shop>=0:g.navigate(shop)
   return
  if op=="guide":
   show(g,"guide")
   return
  if op in ["walk","run","bike"]:
   if op=="bike" and not g.s.bike:
    guide.start(g,self,7)
    return
   running=op=="run"
   if g.s.bike:
    g.s.ride_on=op=="bike"
    g.sim.dirty=true
   show(g,"walk")
   _travel(g)
   return
  if op=="settings":
   show(g,"options")
   return
  if op not in ["menu","first_day","people","lodging","shops","english","eye","reset","order"]:return
  # Nested scenes remember the walking view as their return destination.
  show(g,"walk")
  if op=="menu":return
  if op=="first_day":
   g.venues.first_day.open(g)
   return
 if town.command(g,self,op):return
 if mode=="options":
  if op=="fps":show_fps=not show_fps
  var parts=op.split(":")
  if parts.size()!=2 or not parts[1].is_valid_int():return
  var value=int(parts[1])
  match parts[0]:
   "stop":jump(g,value)
   "light":
    if value in [-1,0,1,2]:
     preview=value
     sync_light(g)
     show(g,"walk")
   "level":
    if value in [0,1,2] and quality!=value:
     quality=value
     rebuild(g)
     _preferences(g,true)
  return
 if mode in ["ask","child","respond","done"]:
  if op=="listen":listen(g)
  if op=="child" and mode=="ask":show(g,"child")
  if op in ["answer:0","answer:1","answer:2"]:answer(g,int(op.right(1)))
  return
 if mode!="walk":return
 if op in ["lead:0","lead:1","lead:2"]:
  stroll.take_turn(g,self,int(op.right(1)))
  return
 if op in ["walk_resume","walk_scene"]:
  if primary(g)==op:
   if op=="walk_scene":stroll.arrive(g,self)
   else:stroll.resume(g,self)
  return
 if op=="news":
  if primary(g)==op:g.venues.lights.street_event(g,bulletin.site(g,self))
  return
 if op=="walter":
  if primary(g)==op:g.venues.legend.meet(g)
  return
 if op=="dawn":
  if primary(g)==op:g.venues.dawn.meet(g)
  return
 if op=="sun":
  if primary(g)==op:g.venues.sun.enter(g,self)
  return
 if op=="camp":
  if primary(g)==op:g.venues.camp.enter(g)
  return
 if op=="picnic":
  if primary(g)==op:g.venues.picnic.open(g,true)
  return
 if op=="pastime":
  if primary(g)==op:g.venues.pastimes.at_spot(g)
  return
 if op.begins_with("passer:"):
  if g.sim.is_solo() and primary(g)==op:neighbors.crowd.chat(g,self,op)
  return
 if op=="beach_date":
  if primary(g)==op:g.venues.first_date.meet(g)
  return
 if op.begins_with("quay:"):
  if primary(g)==op:g.venues.lights.from_quay(g,int(op.substr(5)))
  return
 if op=="word_park":
  if g.sim.is_solo() and nearby()==op:
   next_point=null
   g.venues.word_park.open(g)
  return
 if op=="night_meet":
  if nearby()==op:night_walk.meet(g,self,night_walk.active)
  return
 if op=="short_ride":
  if nearby()==op:ride.go(g,self)
  return
 if op.begins_with("door:") or op.begins_with("neighbor:"):
  if g.sim.with_ruby() or op!=nearby():return
  var id=int(op.get_slice(":",1))
  if op.begins_with("door:"):_enter(g,id)
  else:neighbors.chat(g,self,id)
  return
 if op==practice_action(g):
  practice(g)
  return
 match op:
  "stop":
   guide.clear()
   g.auto_id=-1
   g.auto_scene=-1
  "home":
   if not g.sim.with_ruby():return
   next_point=null
   release()
   mode="home"
   home.open(g,quality,preview)
  "lodging":
   if not g.sim.with_ruby():show(g,"lodging")
  "shops":g.venues.learning.trade.open(g,g.venues.learning,true)
  "menu":menu(g)
  "eye":show(g,"photo")
  "reset":reset_lens()
  "cafe","order":
   if not at_cafe():return
   _enter(g,0)
   if op=="order":g.venues.learning.chat_here(g,0)

func _open_social(g,target):
 show(g,"walk")
 target.open(g)

func _enter(g,id):
 if id<0 or id>=guide.FIRST_QUAY:return
 if id==guide.ARCADE:
  g.venues.arcade.enter(g)
  return
 if id==guide.DONKI:
  close(g)
  g.venues.donki.enter(g)
  return
 close(g)
 g.enter(id)

func _travel(g):
 var style="walk"
 if not g.sim.with_ruby() and mode not in ["detail","wait","cross"] and not (guide.story=="ben" and guide.destination==ride.Book.FLOWERS):
  if g.cycling() and not stroll.active() and not commons.on_site:style="bike" if guide.dismount<=0. else "walk"
  elif running:style="run"
 var water=stage.swim
 var wet=water.wet(point)
 var woodland=stage.district.forest
 water.allowed=wet or (mode=="walk" and guide.destination<0 and not stroll.active() and not commons.on_site)
 if wet or woodland.riding or (point.x>35. and point.y<-83.) or guide.story.begins_with("coast:") or (water.enabled and point.distance_squared_to(water.SHORE)<80.):
  style="walk"
 stage.travel=style
 stage.family.set_travel(style)

func draw(g):
 if not active:return
 if outings.draw(g):return
 if mode=="pilot":return transport.draw(g)
 if integrated and g.sim.is_solo() and companions.draw(g,self):return
 if mode=="stroll":stroll.draw(g,self)
 elif mode=="home":home.draw(g)
 else:hud.draw(g,self)
 if integrated and mode=="walk" and g.sim.is_solo():companions.overlay(g,self)

func _axis(g,dt):
 var dir=Vector2(g.held.get("right",0)-g.held.get("left",0),g.held.get("down",0)-g.held.get("up",0))+g.finger_axis
 stage.orbit+=(g.held.get("q",0)-g.held.get("e",0))*dt*1.9
 var pads=Input.get_connected_joypads()
 if not pads.is_empty():
  var id=pads[0]
  var stick=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
  if stick.length()>.2:dir+=stick
  var turn=Input.get_joy_axis(id,JOY_AXIS_RIGHT_X)
  var tilt=Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y)
  if absf(turn)>.2:stage.orbit-=turn*dt*2.
  if absf(tilt)>.2:stage.elevation=clampf(stage.elevation+tilt*dt,-.16,.94)
 if dir.length()>.08:
  next_point=null
  guide.clear()
 elif guide.destination>=0:return guide.advance(g,self,dt)
 elif next_point!=null:
  var diff=next_point-point
  if diff.length()<.19:next_point=null
  else:dir=diff.normalized().rotated(stage.angle)
 return dir

func tick(g,dt):
 if not active or g.page!=PAGE:return
 if outings.tick(g,dt):return
 if mode=="pilot":return transport.tick(g,self,dt)
 if mode=="motor" and transport.drive.paused:return
 if mode=="stroll":return
 if mode=="home":
  home.tick(g,dt)
  return
 stage.resize(g.view)
 if mode=="sky_watch":sky_watch.step(dt)
 _travel(g)
 var old=point
 if mode=="motor":
  g.sim.passive(dt)
  motor.tick(g,self,dt)
 elif mode=="walk":
  g.sim.passive(dt)
  var axis=_axis(g,dt)
  if guide.story_arrival!="":
   var story=guide.story_arrival
   guide.clear()
   if story.begins_with("coast:"):
    stage.orbit=0.
    stage.elevation=.31
    stage.zoom=7.4
    heading=0.
    if story=="coast:join":stroll.start(g,self)
    elif story.begins_with("coast:school:"):stroll.to_school(g,self,story.trim_prefix("coast:school:"))
    elif story=="coast:woods":g.notice("松溪马厩 · 可上马或徒步进林" if g.language.chinese else "Pine Creek Stable · Ride or explore on foot")
    elif story=="coast:rov_post":
     if patrol.RADIO in g.s.today:g.notice("电台已找回 · 可继续水下搜寻" if g.language.chinese else "Radio recovered · Explore the reef")
     else:g.notice("水下搜寻 · 用机械臂找回电台" if g.language.chinese else "Use the ROV to recover the radio.")
    else:g.notice("沿两面旗帜之间走进海里" if g.language.chinese else "Walk into the sea between the flags.")
   elif story.begins_with("pair:"):
    var id=int(story.get_slice(":",1))
    var other=int(story.get_slice(":",2))
    var site=int(story.get_slice(":",3))
    var live=g.sim.Lights.Street
    if live.live(g.s,id)!=other or live.T.person(live.T.read(g.s),id).at!=site:
     g.notice("They've moved on. Check Street Life for the next group.")
    else:
     neighbors.rendezvous=[id,other,point]
     stage.zoom=4.6
     stage.elevation=.24
     stage.orbit=0. if stage.district.ENTRIES[site][2]<0. else PI
     heading=stage.orbit
     if neighbors.paired(id)!=other:g.notice("Your friends are on their way.")
   elif story.begins_with("airport:"):transport.arrive(g,self,story.get_slice(":",1))
   elif story.begins_with("outing:"):outings.arrive(g,story.get_slice(":",1))
   elif story.begins_with("workshop:"):g.workshop.arrive(g,self,story.get_slice(":",1))
   elif story=="quest:wordhunt":g.quest.arrive(g,self)
   elif story=="bay33_water":more.rent(g,self)
   elif story=="league_pool":
    if stage.district.entrance(point)==guide.ARCADE:
     g.venues.arcade.enter(g)
     g.notice("Walk right to the pool table for your league match.")
   elif story.begins_with("news:"):
    var id=int(story.get_slice(":",1))
    if bulletin.site(g,self)==id:g.venues.lights.street_event(g,id)
    else:g.notice("The event has ended. Check Bay Gazette.")
   elif story.begins_with(commons.ROUTE):commons.arrive(g,self,int(story.get_slice(":",1)))
   elif story==stroll.CODE:stroll.arrive(g,self)
   elif story=="ben":ride.meet(g,self)
   elif story=="first_date":g.venues.first_date.meet(g)
   elif story.begins_with("night:"):night_walk.meet(g,self,int(story.get_slice(":",1)))
   return
  if guide.arrival>=0:
   if g.nearest()==guide.arrival:
    _enter(g,guide.arrival)
    return
   guide.clear()
   g.notice("Didn't reach the door. Choose your route again.")
  if g.auto_id>=0 and not guide.enter_on_arrival:
   g.auto_id=-1
   g.auto_scene=-1
  var moved
  if patrol.aboard:moved=patrol.drive(g,self,axis,dt)
  elif stage.district.forest.riding:moved=stage.district.forest.walk(stage,point,heading,axis,dt)
  else:moved=stage.walk(point,heading,axis,dt)
  if guide.destination>=0 and stage.travel=="bike" and moved[0]==point and axis.length_squared()>.01:
   # Lead the bike through a narrow corner, then resume the selected pace.
   guide.dismount=1.
   _travel(g)
   moved=stage.walk(point,heading,axis,dt)
  point=moved[0]
  heading=moved[1]
  if stage.district.forest.riding:stage.district.forest.lap.update(g,stage.district.forest,point,dt)
  if (stage.travel in ["run","bike"] or (stage.swim.deep(point) and not patrol.aboard)) and old!=point:g.Life.Daily.exercise(g.sim,old.distance_to(point))
  if old==point:next_point=null
  if mode=="walk":guide.progress(g,old.distance_squared_to(point)>.00001,dt)
 elif mode in ["wait","cross"]:town.cross_tick(g,self,dt)
 sync_light(g)
 var facing=1.10 if mode=="detail" and closeup.table<0 else heading
 stage.update(dt,point,facing,old!=point)
 patrol.update(g,self)
 # Use the neutral roaming pass for pedestrians so driving never opens a greeting.
 var in_car=mode=="motor"
 if in_car:mode="photo"
 town.update(g,self,dt)
 if not g.sim.with_ruby():
  ben_stop=ride.location(g,self)
  if g.sim.is_solo():commons.sync(g,self)
  neighbors.update(g,self,dt)
  commons.animate(g,self,dt)
  if stroll.active():stroll.tick(g,self,dt)
  elif g.sim.is_solo() and not in_car:neighbors.greet(g,self)
 if in_car:mode="motor"
 if mode=="detail":closeup.update(self,dt)
 if integrated:
  if g.sim.is_solo():companions.tick(g,self,dt)
  outdoors.tick(g,self,dt)
 frame_count+=1
 held_time+=g.get_process_delta_time()
 if held_time>=.8:
  fps=roundi(frame_count/held_time)
  held_time=0.
  frame_count=0

func press(g,id,p,down):
 if down:
  if mode=="walk" and g.joystick_id<0 and p.distance_to(g.joy_origin())<60:
   g.joystick_id=id
   g.finger_axis=((p-g.joy_origin())/43.).limit_length()
   return
  if g.tap_id>=0:
   if g.pinch_id<0 and g.pressed_on=="":
    g.pinch_id=id
    g.pinch_last=p
    g.dragged=true
   return
  g.tap_id=id
  g.focus=-1
  g.pressed_at=p
  g.last_at=p
  g.dragged=false
  g.pressed_on=g.get_hit(p)
  return
 if id==g.joystick_id:
  g.joystick_id=-1
  g.finger_axis=Vector2.ZERO
 elif id==g.pinch_id:g.pinch_id=-1
 elif id==g.tap_id:
  g.tap_id=g.pinch_id
  g.pinch_id=-1
  if g.tap_id>=0:g.last_at=g.pinch_last
  if g.dragged or p.distance_to(g.pressed_at)>20.:return
  if g.pressed_on!="":
   if g.pressed_on==g.get_hit(p):g.activate(g.pressed_on)
  elif mode in ["commons","sky_watch"]:return
  elif mode in ["photo","detail"]:back(g)
  else:
   if mode=="walk":guide.clear()
   var px=p*Vector2(stage.viewport.size)/g.view
   if mode=="walk" and not stroll.active() and g.venues.legend.pick(g,self,px):return
   if mode=="walk" and not stroll.active() and g.venues.dawn.pick(g,self,px):return
   if mode=="walk" and not stroll.active() and closeup.pick(self,px):
    show(g,"detail")
    return
   var v=stage.pick_ground(px,point)
   if v!=null:next_point=point+(Vector2(v.x,v.z)-point).limit_length(15.)

func drag(g,id,p):
 if id==g.joystick_id:
  g.finger_axis=((p-g.joy_origin())/43.).limit_length()
  return
 if id!=g.pinch_id and id!=g.tap_id:return
 if g.pinch_id>=0:
  var start=g.last_at.distance_to(g.pinch_last)
  if id==g.pinch_id:g.pinch_last=p
  else:g.last_at=p
  stage.zoom=clampf(stage.zoom+(start-g.last_at.distance_to(g.pinch_last))*.019,3.,9.)
 elif g.pressed_on=="" and (g.dragged or g.pressed_at.distance_to(p)>7.):
  g.dragged=true
  stage.orbit-=(p.x-g.last_at.x)*.0072
  stage.elevation=clampf(stage.elevation+(p.y-g.last_at.y)*.0039,-.16,.94)
  g.last_at=p

func capture_input(g,e):
 if not active or g.page!=PAGE:return false
 if outings.capture_input(g,e):return true
 if mode=="guide":
  if guide.atlas.gestures.capture(g,e,guide.atlas):return true
  if e is InputEventKey and e.pressed:
   match e.keycode:
    KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:command(g,"atlas_in")
    KEY_MINUS,KEY_KP_SUBTRACT:command(g,"atlas_out")
    KEY_HOME:command(g,"atlas_locate")
    KEY_0,KEY_KP_0:command(g,"atlas_fit")
    KEY_X:command(g,"atlas_close")
    _:return false
   return true
  return false
 if mode=="pilot":return transport.capture_input(g,self,e)
 if integrated and g.sim.is_solo() and companions.capture_input(g,self,e):return true
 if mode in ["walk","menu","guide"] and e is InputEventScreenTouch and e.canceled:
  if e.index==g.joystick_id:
   g.joystick_id=-1
   g.finger_axis=Vector2.ZERO
  if e.index==g.tap_id or e.index==g.pinch_id:
   g.tap_id=-1
   g.pinch_id=-1
  return true
 if mode=="home":return home.capture_input(g,e)
 if mode=="motor":return motor.capture(g,self,e)
 if mode=="menu":
  # The generic press handler has already tracked the touch. Dismiss on
  # release so the closing gesture cannot also send Alex walking.
  var touch_up=e is InputEventScreenTouch and not e.pressed and e.index==g.tap_id
  var mouse_up=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and e.device!=-1 and g.tap_id==99
  if (touch_up or mouse_up) and g.pressed_on=="" and g.pressed_at.distance_to(e.position)<20.:
   back(g)
   return true
  if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_M,KEY_P,KEY_Y]) or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_START,JOY_BUTTON_Y]):
   back(g)
   return true
 if mode=="detail":
  if e is InputEventScreenTouch:press(g,e.index,e.position,e.pressed)
  elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1:press(g,99,e.position,e.pressed)
  elif (e is InputEventKey or e is InputEventJoypadButton) and e.pressed:back(g)
  return true
 if mode not in ["walk","photo"]:return false
 if e is InputEventScreenTouch:press(g,e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag:drag(g,e.index,e.position)
 elif e is InputEventMouseMotion and e.device!=-1:drag(g,99,e.position)
 elif e is InputEventMouseButton and e.device!=-1:
  if e.button_index==MOUSE_BUTTON_LEFT:press(g,99,e.position,e.pressed)
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   stage.zoom=clampf(stage.zoom+(.48 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.48),3.,9.)
 elif e is InputEventKey and not e.echo:
  var keys={KEY_W:"up",KEY_S:"down",KEY_A:"left",KEY_D:"right",KEY_RIGHT:"right",KEY_LEFT:"left",KEY_UP:"up",KEY_DOWN:"down",KEY_Q:"q",KEY_E:"e"}
  if keys.has(e.keycode):
   if e.pressed:g.held[keys[e.keycode]]=1
   else:g.held.erase(keys[e.keycode])
  elif e.pressed:
   match e.keycode:
    KEY_ESCAPE,KEY_B:back(g)
    KEY_H:show(g,"walk" if mode=="photo" else "photo")
    KEY_M,KEY_P,KEY_Y:menu(g)
    KEY_R:reset_lens()
    KEY_X:
     if stroll.active():stroll.pause()
     if not g.sim.with_ruby():
      if guide.enter_on_arrival:g.auto_scene=-1
      guide.clear()
      show(g,"guide")
    KEY_SPACE,KEY_ENTER:
     if mode=="photo":back(g)
     else:command(g,action(g))
 elif e is InputEventJoypadButton and e.pressed:
  if e.button_index==JOY_BUTTON_B or mode=="photo":back(g)
  elif e.button_index==JOY_BUTTON_A:command(g,action(g))
  elif e.button_index==JOY_BUTTON_X:command(g,practice_action(g))
  else:menu(g)
 return true
