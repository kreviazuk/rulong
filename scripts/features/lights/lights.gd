extends RefCounted

const Terminal=preload("res://scripts/features/bay33/terminal/main.gd")
const Book=preload("res://scripts/features/lights/book.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Harbor=preload("res://scripts/features/lights/harbor.gd")
const Courtyard=preload("res://scripts/features/bay32/villa/main.gd")
const YardLabels=preload("res://scripts/features/bay32/villa/zh.json")
const WalkPage=preload("res://scripts/features/lights/walk_page.gd")
const House=preload("res://scripts/features/bay33/kitchen/bridge.gd")
const Life33=preload("res://scripts/features/lights/life33.gd")
const Calls=preload("res://scripts/features/lights/open_house.gd")
const Visits=preload("res://scripts/features/lights/visits.gd")
const Stories=preload("res://scripts/features/lights/stories.gd")
const PERSONAL=["roots","routines","tensions"]
const SUB={"commons":Book.Commons,"roots":Book.Roots,"tensions":Book.Tensions,"routines":Book.Routines,"calls":Calls,"walk":WalkPage,"hearth":House,"visits":Visits,"stories":Stories,"bonds":Book.Bonds,"vitality":Book.Vitality}
const MORE=["stories","bonds","vitality"]
const Explore=preload("res://scripts/features/lights/explore.gd")
const City=preload("res://scripts/features/lights/city.gd")
var browsing=false
var city=false
var from_event=false
var shop_entry=false
var in_arcade=false
var quay_id=-1
var quay_directory="res://scripts/features/quay/"
var cabinet_press=Rect2()
const TITLES={"gazette":"Bay Gazette","phone":"Pocket Phone","chapters":"Life Chapters","parcels":"Bay Realty","metro":"Metro Market","drive":"Coast Motors","trips":"Sky Tickets","letters":"Seven Letters","league":"Bay League","ranch":"Pony Club","marina":"Offshore Club","craft":"Pier Workshop","ties":"Bay Ties","childhood":"Growing Together","lanes":"Pier Arcade","cinema":"Star Cinema","cases":"Case Files","islet":"Pearl Island","pets":"Pet Families","forecast":"Bay Weather","shopfront":"Shop Counter","moving":"Moving Day","bequest":"Family Fund","commons":"Bay Commons","roots":"Family Roots","tensions":"Family Matters","routines":"Daily Routines","calls":"House Visit","sidewalk":"Street Life","walk":"Walks & Postcards","hearth":"Family Time","visits":"Visits & Memories","stories":"Life Stories","bonds":"Relationships","vitality":"Health & Work"}
var trail=[]
const PAGE="screen/lights"
const C=PAGE+"/"
const NAMES=["Neighbors","My Day","Clubs & Parties","Build a Home","Life Together","Family Tree","Jobs & Shops","Town & Festivals"]
const HINTS=["Matchmake and catch up","Traits, wishes, tasks and time","Throw parties, try ten games","Pick a lot, design a home","Go out, share chores and bills","Teach classes and raise children","Try new jobs and open shops","Build and meet newcomers"]
const SKIES=["c1e5e2","ffd9aa","81d3cd","b6e2e8","ffc5ae","cce6bc","f7d3a3","5a5485"]
const PAINT=["e37854","458c86","cf6650","2e8190","d7696c","50946e","397385","dd8153"]
const SIGNS=[preload("res://assets/chat.png"),preload("res://assets/planner.svg"),preload("res://assets/play_stars.svg"),preload("res://assets/keyring.svg"),preload("res://assets/cupcake.svg"),preload("res://assets/stories.svg"),preload("res://assets/briefcase.svg"),preload("res://assets/moon.png")]
var outings=preload("res://scripts/features/bay34/outings.gd").new()
var desk=Desk.new()
var opened=false
var finger=-1

func register(v):
 v.lights=self
 v.add_screen("lights",draw,back,command)

var _terminal_pauses={}

func resume(what=0):
 if outings.active():return outings.resume(what)
 if what==0:_terminal_pauses.clear()
 if what==Node.NOTIFICATION_APPLICATION_RESUMED:_terminal_pauses.erase(Node.NOTIFICATION_APPLICATION_PAUSED)
 if what==Node.NOTIFICATION_WM_WINDOW_FOCUS_IN:_terminal_pauses.erase(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 if not _terminal_pauses.is_empty():return
 if opened and desk.game is Terminal:desk.game.resume()

func open(g):
 var daily=g.venues.daily
 if g.page!=daily.PAGE or daily.mode!="home" or not g.sim.is_solo():return
 opened=true
 var c=g.venues.coast
 if c.mode=="home":c.home.stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 else:c.stage.set_rendering(false)
 g.display(PAGE)

# A physical storefront has no hidden directory underneath. Nested visits
# (metro -> cinema, studio -> courtyard) keep their normal Back behavior.
func from_shop(g,key):
 var c=g.venues.coast
 if opened or not c.active or g.page!=c.PAGE or c.mode!="walk" or not g.sim.is_solo():return
 if c.action(g)!="harbor:"+key:return
 if key not in Book.CITY and key not in Book.EXPLORE and key not in ["hearth","build","forecast"]:return
 opened=true
 shop_entry=true
 c.stage.set_rendering(false)
 push_page(g,key)

func from_arcade(g):
 if opened or not g.venues.arcade.free_roam(g):return
 opened=true
 in_arcade=true
 g.path.clear()
 push_page(g,"lanes")

func quay_available(id):
 return Book.Hall.available(id,quay_directory)

func from_quay(g,id):
 var c=g.venues.coast
 if opened or not c.active or g.room>=0 or g.page!=c.PAGE or c.mode!="walk" or not g.sim.is_solo():return
 if not id is int or c.primary(g)!="quay:"+str(id):return
 # Keep the exact street pose and lens. The game owns the only rendering
 # viewport until it gives control back to this same door.
 c.guide.clear()
 c.next_point=null
 g.dragged=false
 g.pressed_on=""
 c.stage.set_rendering(false)
 opened=true
 quay_id=id
 desk=Desk.new()
 if id in [28,29,30]:
  desk.open(g.sim,"lanes",Book.EXPLORE.lanes)
  desk.game.mount(desk,g)
  desk.game.game_id=id-28
  match id:
   28:desk.game.mode="guests"
   29:desk.game.launch(desk)
   30:desk.game.mode="ready"
 else:
  desk.open(g.sim,"quay",Book.Hall)
  if not desk.game.mount(desk,g,id,quay_directory):
   street(g)
   g.notice("This attraction is closed.")
   return
 g.display(PAGE)

func _check_quay_exit(g):
 if quay_id<0:return
 # A cabinet's existing "Arcade" action leads out to its own door here.
 if desk.key==Harbor.SAIL:
  if desk.game.phase=="closed":street(g)
 elif desk.key==Harbor.CRUISE and desk.game.leaving:
  var trip=desk.game.voyage
  var receipt=desk.game.chart.label("Cruise stamps   ·   %d",g.language.chinese)
  street(g)
  if trip.earned:g.notice(receipt%trip.snapshot().stamps)
 elif (desk.key=="lanes" and desk.game.mode=="lobby") or (desk.key=="quay" and desk.game.leaving):
  street(g)

func _can_enter_yard():
 if finger>=0:return false
 if desk.key=="build":return not desk.game.painting and not desk.game.workshop and desk.game.prompt==""
 return desk.key=="hearth" and desk.game.mode in ["home","welcome"]

func _enter_yard(g):
 if not opened or not _can_enter_yard():return
 suspend()
 var old=desk
 trail.append(old)
 desk=Desk.new()
 desk.sim=g.sim
 desk.s=g.s
 desk.key="villa"
 # A selected, unpurchased lot belongs to the builder, never to the save.
 if old.key=="build" and old.data.is_empty():desk.data.preview=old.game.plan.duplicate(true)
 desk.game=Courtyard.new()
 desk.game.start(desk)
 desk.game.mount(desk,g)
 g.display(PAGE)

# Check the activity at the berth. Walking here and visiting the hall are free.
func require_boarding(g,key:String,retry:Callable)->bool:
 if not opened or g.page!=PAGE or quay_id<0 or finger>=0:return false
 if key=="rescue":
  if not outings.berth.available(g):return false
 elif Harbor.offer(self)!=key:return false
 return g.venues.passport==null or g.venues.passport.require_gate(g,key,retry)

func push_page(g,key,who=-1):
 suspend()
 var old=desk
 if key=="hearth" and old.key=="build" and old.data.is_empty():old.game.store(old)
 if not shop_entry or old.key!="":trail.append(old)
 desk=Desk.new()
 desk.action=jump.bind(g)
 desk.open(g.sim,key,Book.CITY.get(key,Book.EXPLORE.get(key,Book.SHORE.get(key,SUB.get(key,Book.MODULES.get(key))))))
 if desk.game.has_method("mount"):desk.game.mount(desk,g)
 if key=="stories":desk.game.focus(who)
 if key=="bonds" and Book.Residents.Date._adult(who):
  desk.game.who=who
  desk.game.tab=0
 if key=="visits":
  desk.game.focus(desk,who)
  if who==0:
   desk.game._tab(desk,1)
   desk.game.panel="roster"
 if key=="walk":
  desk.game.focus(desk,old)
  if who>0 and Book.Walk.route(g.s).is_empty():desk.game.who=who
 g.display(PAGE)

# Both check-in routes use the same ticket, seat and destination progress.
func open_terminal(g,street_entry=true):
 var c=g.venues.coast
 if not g.sim.is_solo() or g.sim.source=="blocked" or not g.sim.valid(g.s) or finger>=0:return
 if street_entry:
  if opened or g.page!=c.PAGE or c.mode!="walk" or not is_instance_valid(c.stage):return
  if c.point.distance_to(c.guide.goal(c.stage.district,19))>2.5:return
  c.guide.clear()
  c.next_point=null
  c.stage.set_rendering(false)
  opened=true
  from_event=true
 else:
  if not opened or g.page!=PAGE or desk.key!="trips" or desk.game is Terminal or desk.data.p>=3:return
  close_page()
 desk=Desk.new()
 desk.open(g.sim,"trips",Terminal)
 desk.game.mount(desk,g)
 g.display(PAGE)

func _in_terminal():
 return desk.game is Terminal and desk.data.get("p",0)<3

func street_event(g,site):
 var c=g.venues.coast
 if opened or g.page!=c.PAGE or c.mode!="walk" or site<0 or c.bulletin.site(g,c)!=site:return
 opened=true
 from_event=true
 c.next_point=null
 c.stage.set_rendering(false)
 push_page(g,"gazette")
 if desk.key=="gazette" and desk.game!=null:desk.game.arrive(desk,site)

func street(g):
 var c=g.venues.coast
 release(g)
 if c.mode=="home":c.leave_home(g)
 else:c.show(g,"walk")
 return c

func jump(kind,id,g):
 if g.page!=PAGE:return
 if kind=="journal" and desk.key=="phone" and g.venues.social33!=null:
  var c=street(g)
  g.venues.social33.open_journal(g,c,"album",id)
  return
 if kind=="school" and desk.key=="childhood":
  if not Book.Walk.route(g.s).is_empty():return desk.toast("Finish your walk first")
  var c=street(g)
  c.stroll.to_school(g,c,id)
  return
 if kind=="coast_drive" and desk.key=="drive":
  if not Book.Walk.route(g.s).is_empty():return desk.toast("Finish your walk first")
  var c=street(g)
  c.drive_car(g)
  return
 if desk.key=="league" and kind=="league_game":
  if id=="lanes":return push_page(g,"lanes")
  if id=="kart":
   suspend()
   g.venues.festival.from_club(g,id)
   return
  if not Book.Walk.route(g.s).is_empty():return desk.toast("Finish your walk first")
  if id=="pool":
   var c=street(g)
   c.guide.start(g,c,c.guide.ARCADE,false,"league_pool")
  elif id=="darts":
   var c=street(g)
   c.darts.open(g,c)
  return
 if kind=="guide" and desk.key in ["gazette","phone","metro"]:
  if not Book.Walk.route(g.s).is_empty():return desk.toast("Finish your walk first")
  if id not in range(25):return
  var news=desk.key=="gazette"
  var c=street(g)
  c.guide.start(g,c,id,false,("news:"+str(id)) if news else "")
  return
 if kind=="metro_exit" and desk.key=="metro" and desk.game.mode=="platform" and id==desk.game.STOPS[desk.game.stop]:
  var c=street(g)
  c.guide.clear()
  c.point=c.guide.goal(c.stage.district,id)
  c.heading=0.
  c.reset_lens()
  c.guide.frame_stop(c,id)
  c.sync_light(g)
  c.stage.update(0.,c.point,c.heading,false,true)
  g.notice("Bay Line   /   "+c.guide.NAMES[id])
  return
 if kind=="city_page" and ((desk.key=="metro" and id in ["cinema","lanes","craft"]) or (desk.key=="phone" and id=="gazette")):
  if desk.key=="metro":desk.game.suspend()
  push_page(g,id)
  return
 if kind=="album" and desk.key=="bequest":
  release(g)
  var daily=g.venues.daily
  daily.album=g.Life.Daily.read(g.s).get("archive",[]).size()-1
  daily.show(g,"legacy")
  return
 if kind=="pets" and desk.key=="hearth":return push_page(g,"pets")
 if kind=="shopfront" and desk.key=="business":
  push_page(g,"shopfront")
  desk.game.select(desk,id)
  return
 if kind in ["leave_pair","talk_alone"] and desk.key=="sidewalk":
  var c=g.venues.coast
  release(g)
  c.show(g,"walk")
  if kind=="talk_alone":c.neighbors.solo_chat(g,c,id)
  return
 if kind=="sky_watch" and desk.key=="forecast":
  var c=g.venues.coast
  release(g)
  if c.mode=="home":c.leave_home(g)
  c.preview=-1
  c.sync_light(g)
  c.sky_watch.start(g,c)
  return
 if kind=="commons_walk" and desk.key=="commons":
  var c=g.venues.coast
  release(g)
  if c.mode=="home":c.leave_home(g)
  else:c.show(g,"walk")
  c.commons.guide_to(g,c,3)
  return
 if kind=="find_pair" and desk.key=="stories":
  var c=g.venues.coast
  var friend=Book.Street.live(g.s,id)
  if friend<0:return desk.toast("They have moved on")
  if not Book.Walk.route(g.s).is_empty():return desk.toast("Finish your walk together first")
  var site=int(Book.Town.person(Book.Town.read(g.s),id).at)
  release(g)
  if c.mode=="home":c.leave_home(g)
  else:c.show(g,"walk")
  c.neighbors.update(g,c,0.)
  c.guide.start(g,c,site,false,"pair:%d:%d:%d"%[id,friend,site])
  return
 if kind=="routine_follow" and desk.key=="routines":
  var back_home=not trail.is_empty() and trail.back().key=="hearth"
  if back_home:back(g)
  else:push_page(g,"hearth")
  var scene=desk.game
  if not scene.world.plan.owned or not scene.world.members.has(id):return desk.toast("This person is away")
  scene.choose(desk,id)
  scene.stage.set_zoom(true)
  return
 if kind in MORE and desk.key!=kind:return push_page(g,kind,id)
 if kind=="end_visit" and desk.key=="calls" and Book.Calls.leave_now(g.sim):return back(g)
 if kind=="calls" and desk.key in ["hearth","visits"] and id>0 and Book.Calls.active(g.s)==id:return push_page(g,"calls",id)
 if kind=="visits":return push_page(g,"visits",id)
 if kind=="visit_walk":return push_page(g,"walk",id)
 if kind=="design":return push_page(g,"build")
 if kind=="visit_game" and desk.key in ["visits","hearth"]:
  suspend()
  g.venues.festival.with_guest(g,id)
  return
 if kind=="depart" and g.page==PAGE and desk.key in ["walk","ties"] and not Book.Walk.route(g.s).is_empty():
  var c=g.venues.coast
  release(g)
  if c.mode=="home":c.leave_home(g)
  else:c.show(g,"walk")
  c.stroll.start(g,c)
  return
 if g.page!=PAGE or desk.key!="clubs" or kind!="game":return
 suspend()
 g.venues.festival.from_club(g,id)

func _cancel_touch():
 cabinet_press=Rect2()
 if finger>=0:desk.event("cancel",Vector2.ZERO)
 finger=-1

func suspend(what=0):
 if outings.active():return outings.suspend(what)
 if what!=0 and desk.game is Terminal:_terminal_pauses[what]=true
 if desk.key in Life33.FULL:desk.game.suspend()
 _cancel_touch()
 if desk.key in ["quay",Harbor.SAIL,Harbor.CRUISE]:desk.game.suspend()
 if desk.key=="villa":desk.game.pause(true)
 if desk.key=="planner":desk.game.running=false
 if desk.key in ["lanes","league","drive","ranch","marina","craft","trips","islet"] and desk.game.has_method("suspend"):desk.game.suspend()
 if desk.key=="hearth":desk.game.suspend(desk)

func close_page():
 outings.release()
 _terminal_pauses.clear()
 suspend()
 if desk.game and desk.game.has_method("release"):desk.game.release()
 desk.action=Callable()
 desk.game=null
 desk.key=""
 desk.data={}
 desk.sim=null
 desk.s=null

func release(g):
 for old in trail:
  if old.game and old.game.has_method("release"):old.game.release()
  old.action=Callable()
 trail.clear()
 close_page()
 opened=false
 quay_id=-1
 browsing=false
 city=false
 from_event=false
 shop_entry=false
 if in_arcade:
  in_arcade=false
  return
 var c=g.venues.coast
 if c.mode=="home" and is_instance_valid(c.home.stage):c.home.stage.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 elif is_instance_valid(c.stage):c.stage.set_rendering(true)
 if not Book.Vitality.body(g.s).is_empty() and g.venues.wardrobe:
  g.venues.wardrobe.apply_coast(g,c.home.stage if c.mode=="home" else c.stage)

func back(g):
 if g.page==PAGE and outings.active():return outings.back(g)
 if g.page==PAGE and Life33.back(self,g):return
 if g.page!=PAGE:return
 if quay_id>=0:
  _cancel_touch()
  if not desk.game.back(desk):street(g)
  else:_check_quay_exit(g)
  return
 if (desk.key in Book.EXPLORE or desk.key in Book.CITY) and desk.game.back(desk):return
 if from_event:
  street(g)
  return
 if desk.key=="" and city:
  city=false
  g.display(PAGE)
  return
 if in_arcade:
  release(g)
  g.display(g.venues.arcade.PAGE)
  return
 if desk.key=="" and browsing:
  browsing=false
  g.display(PAGE)
  return
 if desk.key=="sidewalk":return jump("leave_pair",0,g)
 if desk.key in ["hearth","stories","vitality"] and desk.game.back(desk):return
 if shop_entry and trail.is_empty():
  street(g)
  return
 if desk.key=="walk" and desk.game.full:
  desk.game.full=false
  return
 if desk.key!="":
  var was_visit=desk.key=="calls"
  var was_yard=desk.key=="villa"
  close_page()
  if not trail.is_empty():
   desk=trail.pop_back()
   if was_yard:desk.data=g.s.extensions.lights[desk.key]
   if was_visit and desk.key=="visits":
    desk.game.response=""
    desk.game.event=Visits.scene(g.s)
   if desk.key=="hearth":desk.game.resume(desk)
   if desk.key=="metro":desk.game.resume()
   if desk.key=="build" and (not was_yard or not desk.data.is_empty()):
    desk.game.start(desk)
    desk.game.edits.clear()
  g.display(PAGE)
 else:
  release(g)
  g.venues.daily.resume(g)

func command(g,op):
 if g.page==PAGE and outings.command(g,op):return
 if g.page==PAGE and op=="mystery:street":return g.quest.cases(g)
 if g.page==PAGE and g.sim.is_solo() and op in Life33.FULL:return Life33.open(self,g,op)
 if g.page!=PAGE or not g.sim.is_solo():return
 if op=="back":back(g)
 elif op in ["liner","yacht"]:Harbor.board(self,g,op)
 elif op=="villa":_enter_yard(g)
 elif op=="terminal":open_terminal(g,false)
 elif op=="activity_language" and _in_terminal() and finger<0:g.toggle_language()
 elif op=="activity_language" and desk.key in ["villa",Harbor.CRUISE]:g.toggle_language()
 elif op=="explore" and desk.key=="":
  city=false
  browsing=not browsing
  g.display(PAGE)
 elif op=="city" and desk.key=="" and browsing:
  city=not city
  g.display(PAGE)
 elif op in Book.CITY and desk.key=="" and city:push_page(g,op)
 elif op in Book.EXPLORE and desk.key=="" and browsing and not city:push_page(g,op)
 elif (op=="commons" or op in Book.SHORE) and desk.key=="":push_page(g,op)
 elif op in PERSONAL and desk.key in ["","hearth","roots","routines","tensions"]:
  if op==desk.key:return
  if desk.key in PERSONAL:
   close_page()
   desk=trail.pop_back()
  push_page(g,op)
 elif op in MORE and desk.key=="":push_page(g,op)
 elif op=="stories" and desk.key in ["hearth","residents"]:
  push_page(g,"stories",Book.Residents.IDS[desk.game.index] if desk.key=="residents" and not desk.game.logs else -1)
 elif op=="walk" and walk_label(g)!="":push_page(g,"walk")
 elif op=="hearth" and can_live():push_page(g,"hearth")
 elif op=="visits" and desk.key=="":push_page(g,"visits")
 elif desk.key=="" and Book.MODULES.has(op):
  desk.action=jump.bind(g)
  desk.open(g.sim,op,Book.MODULES[op])
  if desk.game.has_method("mount"):desk.game.mount(desk,g)
  g.display(PAGE)

func can_live():
 if desk.key=="":return true
 return desk.key=="build" and trail.is_empty() and not desk.game.painting and desk.game.prompt==""

func return_game(completed):
 if desk.key=="hearth":desk.game.resume(desk)
 if desk.key=="visits":desk.game.response="You made a new memory together" if completed else "Come back together soon"

func tick(g,dt):
 if opened and g.page==PAGE and outings.active():return outings.tick(g,dt)
 if opened and g.page==PAGE and Life33.tick(self,g,dt):return
 if not opened:return
 if g.page==PAGE:
  if desk.game is Terminal and desk.game.leaving:return back(g)
  # Desk time also drives the 3D bowling partners and game animations.
  if desk.key=="villa":
   if desk.game.leaving:return back(g)
   if desk.game.paused:
    if not g.get_window().has_focus():return
    desk.game.pause(false)
  if desk.key==Harbor.SAIL:
   if desk.game.phase=="closed":return street(g)
   if desk.game.phase=="paused":return
  elif quay_id>=0 and desk.game.mode=="paused":return
  if desk.key=="hearth" and desk.game.suspended and g.get_window().has_focus():desk.game.refocus()
  desk.step(dt)
 elif g.page!=g.venues.festival.PAGE or g.venues.festival.source!="club":release(g)

func origin(g):
 if desk.key=="villa" or _in_terminal():return Vector2(round((g.view.x-1000)*.5),0)
 return ((g.view-Vector2(1000,500))*.5).round()

func _cabinet_button(p):
 var lanes=desk.game
 if lanes.mode=="guests":
  # Match the player cards and invitation in lanes.guests().
  for i in 20:
   var card=Rect2(29+190*(i%5),63+78*(i/5),179,70)
   if card.has_point(p):return card
  return Rect2(695,382,277,58)
 return lanes.LEAVE if lanes.LEAVE.has_point(p) else lanes.REPLAY

func touch(g,pointer,kind,pos):
 if desk.key=="interior":return Life33.touch(self,g,pointer,kind,pos)
 var p=pos-origin(g)
 if desk.key==Harbor.SAIL:
  desk.game.touch(desk,kind,p,pointer)
  _check_quay_exit(g)
  return true
 p.y-=50
 if finger<0:
  var field=desk.game.field if desk.key=="villa" or _in_terminal() else Desk.FIELD
  if g.tap_id>=0 or kind!="down" or not field.has_point(p):return false
  finger=pointer
 elif pointer!=finger:return true
 if kind in ["up","cancel"]:finger=-1
 if quay_id>=0 and desk.key=="lanes" and desk.game.mode!="play":
  # Commit a cabinet menu tap on release. In-game shots and mole hits
  # still go straight to the original real-time controls.
  if kind=="down":cabinet_press=_cabinet_button(p)
  if kind=="cancel" or not cabinet_press.has_point(p):cabinet_press=Rect2()
  elif kind=="up":
   cabinet_press=Rect2()
   desk.event("down",p)
 else:desk.event(kind,p)
 _check_quay_exit(g)
 return true

func capture_input(g,e):
 if g.page==PAGE and outings.capture_input(g,e):return true
 if g.page==PAGE and Life33.capture(self,g,e):return true
 if g.page!=PAGE or desk.key=="":return false
 if desk.game is Terminal:
  if desk.game.paused:return true
  if e is InputEventKey:
   if e.keycode in [KEY_ESCAPE,KEY_B]:
    if e.pressed and not e.echo:back(g)
    return true
   if _in_terminal():
    desk.game.keyboard(desk,e)
    return true
 if desk.key=="villa" and desk.game.paused:return true
 if e is InputEventKey:
  if desk.key in [Harbor.SAIL,Harbor.CRUISE] and Harbor.key_input(g,desk,e):return true
  if desk.key=="villa" and Harbor.DIRECTIONS.has(e.keycode):return true
 if e is InputEventScreenTouch:
  if e.canceled and e.index==g.tap_id:
   g.tap_id=-1
   return true
  return touch(g,e.index,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position)
 if e is InputEventScreenDrag:return touch(g,e.index,"move",e.position)
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  return touch(g,99,"down" if e.pressed else "up",e.position)
 if e is InputEventMouseMotion and e.device!=-1:return touch(g,99,"move",e.position)
 return false

func walk_label(g):
 match desk.key:
  "":pass
  "residents":
   if desk.game.logs:return ""
  "town":
   if desk.game.mode!="map":return ""
  "family":
   if desk.game.ask!="" or desk.game.outing>=0:return ""
  "hearth":
   if not desk.game.world.plan.owned or desk.game.mode!="home" or Book.Walk.N.family(g.s).get("who",-1)<1:return ""
  "kids":
   if desk.game.ask!="" or desk.game.lesson>=0:return ""
  _:return ""
 if not Book.Walk.route(g.s).is_empty():return "Keep walking"
 match desk.key:
  "residents","family":return "Ask for a walk"
  "kids","hearth":return "Family outing" if Book.Walk.N.partner(g.s)>0 else "Walk together"
  "town":return "Go there"
 var mail=Book.Walk.read(g.s)
 return "Walks & Postcards" if g.s.day in [int(mail.get("passed",0)),int(mail.get("today",0))] else "Walk invites"

func _yard_title(g):
 return YardLabels.data["Courtyard"] if g.language.chinese else "Courtyard"

func _yard_bar(g):
 desk.box(-g.origin.x,0,g.view.x,50,"153849")
 desk.btn(12,2,112,44,"Back","fff3d5","234553",17)
 g.hit(g.rect(12,2,112,44),C+"back")
 desk.text(TITLES.trips if _in_terminal() else _yard_title(g),222,24,21,"ffdf99",180)
 var status=g.sim.day_label()+"    "+g.sim.time_label()+"      $%d"%g.s.cash
 desk.text(desk.message if desk.time<desk.until else status,587,24,18,"fff5d8",508)
 desk.btn(860,2,128,44,g.language.next_label(),"c9eee0","173f48",16)
 g.hit(g.rect(860,2,128,44),C+"activity_language")

func draw(g):
 if outings.active():return outings.draw(g)
 if Life33.draw(self,g):return
 var o=origin(g)
 g.origin=o
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("153849"))
 desk.ui=g.ui
 if desk.key in ["villa",Harbor.SAIL] or _in_terminal():
  # The yacht owns the full HUD. The courtyard extends through both
  # gutters beneath its own toolbar, even on tall tablet displays.
  g.ui.draw_set_transform(o if desk.key==Harbor.SAIL else o+Vector2(0,50))
  desk.game.draw(desk)
  if desk.key!=Harbor.SAIL:
   g.ui.draw_set_transform(o)
   _yard_bar(g)
  g.ui.draw_set_transform(Vector2.ZERO)
  desk.ui=null
  return
 g.ui.draw_set_transform(o+Vector2(0,50))
 var title="Town Life"
 var back_label="My Life" if desk.key=="" and not browsing else "Back"
 if desk.key=="":
  if city:City.draw(g,desk,TITLES,C,Book.CITY.keys())
  elif browsing:Explore.draw(g,desk,TITLES,C)
  else:directory(g,desk)
 else:
  desk.game.draw(desk)
  if quay_id>=0:
   title=desk.game.title() if desk.key in ["quay",Harbor.CRUISE] else desk.game.GAMES[desk.game.game_id]
   if desk.game.mode=="play":back_label="Pause"
   elif desk.game.mode=="paused":back_label="Resume"
   if desk.key=="lanes" and desk.game.mode in ["ready","result"]:
    var r=desk.game.LEAVE
    desk.btn(r.position.x,r.position.y,r.size.x,r.size.y,"Leave","e7e2e4","2b3753",20)
  else:title=TITLES.get(desk.key,NAMES[Book.MODULES.keys().find(desk.key)])
 g.ui.draw_set_transform(o)
 # Trees and hills in the seasonal scenes extend beyond the playfield.
 if o.x>0:
  desk.box(-o.x,-o.y,o.x,g.view.y,"153849")
  desk.box(1000,-o.y,o.x+1,g.view.y,"153849")
 if o.y>0:
  desk.box(0,-o.y,1000,o.y,"153849")
  desk.box(0,500,1000,o.y+1,"153849")
 desk.box(0,0,1000,50,"153849")
 desk.btn(12,2,112,44,back_label,"fff3d5","234553",17)
 g.hit(g.rect(12,2,112,44),C+"back")
 if desk.key=="":
  desk.btn(134,2,197,44,"<  Town Life" if browsing else "More in town  >","ffcf73","183e49",19)
  g.hit(g.rect(134,2,197,44),C+"explore")
 elif _can_enter_yard():
  Life33.home_buttons(self,g)
 else:desk.text(title,234,24,22,"fff2c8",198)
 var label=g.sim.day_label()+"    "+g.sim.time_label()+"      $%d"%g.s.cash
 if desk.key=="hearth" and desk.game.world.plan.owned and not desk.data.speed:label="Paused    "+label
 if desk.key!="" and desk.time<desk.until:
  label=(g.sim.time_label()+"    " if desk.key=="hearth" else "")+desk.message
 var shortcut=walk_label(g)
 if desk.key in PERSONAL:
  desk.text(label,444,24,17,"ffdb8d",194)
  for i in 3:
   var x=551+i*147
   var key=PERSONAL[i]
   desk.btn(x,2,139,44,["Roots","Routines","Family talks"][i],"ffcc6a" if desk.key==key else "c9eee0","173f48",17)
   g.hit(g.rect(x,2,139,44),C+key)
   if i==2 and Book.Tensions.notice(g.s)!="":desk.dot(x+128,9,5,"dc5a40")
  g.ui.draw_set_transform(Vector2.ZERO)
  desk.ui=null
  return
 if browsing and desk.key=="":
  desk.btn(341,2,202,44,"<  More in town" if city else "Around Town  >","a4e1cf","173f48",19)
  g.hit(g.rect(341,2,202,44),C+"city")
  desk.text(label,672,24,17,"ffdb8d",240)
 elif can_live():
  desk.btn(341,2,202,44,"Home Life","a4e1cf","173f48",19)
  g.hit(g.rect(341,2,202,44),C+"hearth")
  if desk.key=="":
   var msg=Visits.notice(g.s)
   desk.btn(550,2,236,44,("Visits & Memories" if msg=="" else msg+"  ·  Visits & Memories"),"fff1d2","264852",17)
   g.hit(g.rect(550,2,236,44),C+"visits")
  else:desk.text(label,776,24,18,"ffdb8d",426)
 var incoming=desk.key in ["hearth","phone","family"] and g.venues.social33!=null and g.venues.social33.visitors.notice_visible(g,g.venues.coast)
 var home_tools=desk.key=="hearth" and desk.game.mode in ["home","welcome"]
 if home_tools:
  var alert=Book.Tensions.notice(g.s)
  desk.btn(520,2,132,44,"Household" if alert=="" else alert,"c9eee0" if alert=="" else "ffc5b6","173f48",17)
  g.hit(g.rect(520,2,132,44),C+("roots" if alert=="" else "tensions"))
  if incoming:
   if shortcut=="":desk.text(label,895,24,17,"ffdb8d",182)
  else:desk.text(label if shortcut=="" or desk.time<desk.until else g.sim.time_label(),822 if shortcut=="" else 728,24,17,"ffdb8d",321 if shortcut=="" else 132)
 if shortcut!="":
  desk.btn(803,2,185,44,shortcut,"ffcc6a","244752",18)
  g.hit(g.rect(803,2,185,44),C+"walk")
  if shortcut=="Walk invites":desk.dot(963,15,5,"ce5532")
  if home_tools:pass
  elif incoming:desk.text(label,655,24,17,"ffdb8d",270)
  elif desk.key in ["hearth","residents"]:desk.text(label,657,24,18,"ffdb8d",272)
  elif not can_live():desk.text(label,562,24,18,"ffdb8d",450)
 elif not can_live() and not home_tools:
  var boat=Harbor.offer(self)
  if desk.key=="ranch" and desk.game.mode=="paddock":Life33.ranch_button(self,g,label)
  elif desk.key=="trips" and not (desk.game is Terminal) and desk.data.p<3:
   desk.btn(346,2,186,44,"Airport terminal","ffcf73","173f48",17)
   g.hit(g.rect(346,2,186,44),C+"terminal")
   desk.text(label,760,24,18,"ffdb8d",435)
  elif boat!="" or desk.key==Harbor.CRUISE:
   var caption=Harbor.label(desk,boat) if boat!="" else g.language.next_label()
   desk.btn(346,2,162,44,caption,"ffcf73" if boat!="" else "c9eee0","173f48",17)
   g.hit(g.rect(346,2,162,44),C+(boat if boat!="" else "activity_language"))
   if boat=="yacht" and outings.berth.available(g):outings.berth.offer(g,label)
   else:desk.text(label,753,24,18,"ffdb8d",463)
  elif desk.key=="cases" and desk.game.index<0:desk.text(label,760,24,18,"ffdb8d",435)
  elif incoming or desk.key in ["hearth","residents"]:desk.text(label,753,24,18,"ffdb8d",463)
  else:desk.text(label,666,24,18,"ffdb8d",634)
 if desk.key in ["hearth","residents"]:
  var news=Book.Street.notice(g.s)
  var color="ffcd6e" if not news.is_empty() else "c9eee0"
  desk.btn(344,2,168,44,"Life Stories" if news=="" else news,color,"183e49",17)
  g.hit(g.rect(344,2,168,44),C+"stories")
 g.ui.draw_set_transform(Vector2.ZERO)
 desk.ui=null
 if desk.key=="trips":outings.offer(g)
 if desk.key=="cases" and desk.game.index<0:g.quest.case_button(g)

func directory(g,h):
 h.box(0,0,1000,450,"153849")
 for i in 8:
  var x=16+(i%4)*245
  var y=4+(i/4)*165
  h.box(x,y+4,232,157,"0b2d3f",18)
  h.box(x,y,232,157,"fff8e9",18)
  h.box(x+6,y+6,220,91,SKIES[i],15)
  h.ui.draw_set_transform(g.origin+Vector2(x+116,y+148),0.,Vector2(.8,.8))
  scene(h,0,-62,i,g.time)
  h.ui.draw_set_transform(g.origin+Vector2(0,50))
  h.text(NAMES[i],x+116,y+114,21,"174e54",217)
  h.text(HINTS[i],x+116,y+139,15,"576b69",212)
  g.hit(g.rect(x,50+y,232,157),C+Book.MODULES.keys()[i])
 var notice=Book.Street.notice(g.s)
 var messages=g.s.extensions.get("lights",{}).get("bonds",{})
 var health=Book.Vitality.notice(g.s)
 var remind=Book.Bonds.offer(g.sim)>0 or messages.get("pact",{}).get("due",0)==g.s.day
 var alerts=[notice!="",remind,health!="",Book.Tensions.notice(g.s)!="",Book.Commons.pending(Book.Commons.read(g.s))]
 var keys=MORE+["roots","commons"]
 for i in keys.size():
  var x=16+i*196
  var label=["Life Stories","Heart to Heart","Health & Work","Household","Bay Commons"][i]
  h.btn(x,337,185,48,label,["ffca68","ffc5b6","b5e3d4","ffe2a8","afddef"][i],"173f49",19)
  if alerts[i]:h.dot(x+171,348,6,"d45138")
  g.hit(g.rect(x,387,185,48),C+keys[i])
 for i in Book.SHORE.size():
  var key=Book.SHORE.keys()[i]
  var x=16+i*196
  h.btn(x,394,185,48,TITLES[key],["f7d2c0","afddef","ffda8a","b5e3d4","dfdafc"][i],"173f49",19)
  if key=="moving" and Book.Moving.notice(g.s)!="":h.dot(x+171,405,6,"d45138")
  g.hit(g.rect(x,444,185,48),C+key)

func scene(h,x,y,i,t):
 var paint=PAINT[i]
 var cx=x-10 if i%2 else x+20
 h.dot(x+76,y-33,15,"fff0ba")
 for j in 10:
  var px=x-88+19*j
  var py=y-32-13*sin(j*.94+i)
  h.dot(px,py,1.9,"fff9ce")
 h.box(x-137,y+26,274,36,"679d7c" if i!=7 else "405477",15)
 for k in 2:
  var tx=x+86-k*170
  h.box(tx-3,y+15,6,33,"955a3d")
  for l in 3:h.dot(tx-9+l*9,y+14-13*(l%2),12,["4f9375","8abb73","d58758"][(i+k)%3])
 h.oval(cx,y+49,58,8,"18292538")
 h.box(cx-48,y-13,96,63,"fff0cb",5)
 if i in [2,6]:
  for j in 7:
   var left=cx-56+j*16
   var c=paint if j%2==0 else "fff7da"
   h.box(left,y-27,16,26,c,3)
   h.dot(left+8,y-1,8,c)
 else:
  h.box(cx+21,y-39,13,24,paint,2)
  h.poly([Vector2(cx-60,y-8),Vector2(cx,y-52),Vector2(cx+60,y-8)],paint)
  h.line(cx-60,y-8,cx+60,y-8,paint,6)
  h.dot(cx,y-25,8,"ffdc88")
 h.box(cx-11,y+13,22,37,paint,8)
 h.dot(cx+4,y+34,2,"fff0bc")
 for side in [-1,1]:
  var wx=cx+side*31
  h.box(wx-11,y+12,22,22,paint,5)
  for j in 4:h.box(wx-8+j%2*9,y+15+j/2*9,7,7,"ffe089",1)
 var bx=x+59 if i%2 else x-59
 var by=y+13+2*sin(t*2+i)
 h.dot(bx,by,37,"fff5d7")
 if i in [0,4]:
  h.face(i+1,bx-15,by,60)
  h.face(i+2,bx+18,by,56)
 else:h.ui.draw_texture_rect(SIGNS[i],Rect2(bx-28,by-28,56,56),false)
