extends RefCounted

const PAGE="screen/coast"
const CMD=PAGE+"/"
const Stage=preload("res://scripts/features/coast_stage.gd")
const Hud=preload("res://scripts/features/coast_ui.gd")
const PREFS="user://coast-preview.cfg"
# A stop has an arrival point, walking direction, camera bearing and an existing
# family dialogue. Additional stops use the same controls and learning ledger.
const STOPS=[
 ["咖啡馆",Vector2(9.04,1.33),0.,-.245,7],
 ["斑马线",Vector2(8.35,-28.55),1.57,1.43,13],
 ["看帆船",Vector2(-8.59,-22.4),1.19,1.29,25],
 ["海岸大道",Vector2(8.84,-46.),0.,.42,29],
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
var river_spot=""
var guide=preload("res://scripts/features/coast_guide.gd").new()
var neighbors=preload("res://scripts/features/coast_neighbors.gd").new()
var active=false
var restore_3d=false
var loaded=false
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

func register(v):
 v.coast=self
 v.add_screen("coast",draw,back,command)

func _preferences(g,save):
 if g.testing:return
 var file=ConfigFile.new()
 if save:
  file.set_value("video","quality",quality)
  if file.save(PREFS)!=OK:g.notice("画质已切换，本次设置未能保存")
 elif file.load(PREFS)==OK:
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
 if lens_state.is_empty():reset_lens(0)
 else:
  stage.orbit=lens_state[0]
  stage.elevation=lens_state[1]
  stage.zoom=lens_state[2]
 sync_light(g)
 _travel(g)
 stage.update(0.,point,heading,false,true)
 town.attach(g,self)
 if not g.sim.with_ruby():neighbors.attach(g,self)
 held_time=0.
 frame_count=0
 fps=0

func fps_label():
 return (str(fps) if fps>0 else "…")+" FPS"

func release():
 if not is_instance_valid(stage):return
 lens_state=[stage.orbit,stage.elevation,stage.zoom]
 neighbors.detach()
 town.detach()
 stage.release()
 stage=null

func close(g):
 if not active:return
 active=false
 river_spot=""
 guide.clear()
 if mode=="home":home.release()
 g.get_viewport().disable_3d=restore_3d
 release()
 next_point=null

# Street entry preserves the precise pose. Direct travel and transfers use
# the destination door, never the previous room or the legacy map coordinates.
func at_door(id):
 var d=preload("res://scripts/features/coast_district.gd").new()
 point=d.door(id)
 heading=1.02 if id==0 else (0. if d.ENTRIES[id][2]<0. else PI)
 lens_state=[-1.49,.121,8.74] if id==0 else [heading,.19,8.85]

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
 # From the curb, frame the whole terrace with the player beside the entrance.
 var terrace=index==0 and stage.family.family.size()==1
 if terrace:
  stage.orbit=-1.49
  heading=1.02
 stage.elevation=.121 if terrace else (.085 if index!=2 else .032)
 stage.zoom=8.74 if terrace else 5.9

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
 stage.daylight(t,preview==2 or (preview<0 and g.sky.weather(g.s)=="小雨"))

func show(g,state):
 if state=="guide" and mode!="guide":
  guide.streets=false
  guide.zone=0
 if mode=="detail":closeup.leave(stage)
 next_point=null
 mode=state
 stage.family.set_visible(mode!="photo" and (mode!="detail" or closeup.table<0))
 g.display(PAGE)

func leave_home(g):
 home.release()
 mode="walk"
 g.display(PAGE)
 rebuild(g)

func back(g):
 if mode=="home":
  if home.mode=="roam":leave_home(g)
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
 var neighbor=neighbors.nearby(self)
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
 return action

func primary(g):
 if g.sim.with_ruby():return "cafe" if at_cafe() else "ruby"
 return nearby()

func menu(g):
 if guide.enter_on_arrival:g.auto_scene=-1
 guide.clear()
 show(g,"options" if g.sim.with_ruby() else "menu")

func command(g,op):
 if not active:return
 if op=="back":
  back(g)
  return
 if mode=="home":
  home.command(g,op)
  return
 if mode=="lodging":
  if op in ["inn","apartment"]:
   g.navigate(3 if op=="inn" else 1)
  return
 if mode=="guide":
  if op in ["area0","area1","area2"]:
   guide.zone=op.right(1).to_int()
   show(g,"guide")
   return
  if op in ["streets","places"]:
   guide.streets=op=="streets"
   show(g,"guide")
  elif op.begins_with("route:") and op.substr(6).is_valid_int():guide.start(g,self,int(op.substr(6)))
  return
 if mode=="menu":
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

func _enter(g,id):
 close(g)
 g.enter(id)

func _travel(g):
 var style="walk"
 if not g.sim.with_ruby() and mode not in ["detail","wait","cross"]:
  if g.cycling():style="bike" if guide.dismount<=0. else "walk"
  elif running:style="run"
 stage.travel=style
 stage.family.set_travel(style)

func draw(g):
 if not active:return
 if mode=="home":home.draw(g)
 else:hud.draw(g,self)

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
 if mode=="home":
  home.tick(g,dt)
  return
 stage.resize(g.view)
 _travel(g)
 var old=point
 if mode=="walk":
  g.sim.passive(dt)
  var axis=_axis(g,dt)
  if guide.arrival>=0:
   if g.nearest()==guide.arrival:
    _enter(g,guide.arrival)
    return
   guide.clear()
   g.notice("未到达门口，请重新选择路线")
  if g.auto_id>=0 and not guide.enter_on_arrival:
   g.auto_id=-1
   g.auto_scene=-1
  var moved=stage.walk(point,heading,axis,dt)
  if guide.destination>=0 and stage.travel=="bike" and moved[0]==point and axis.length_squared()>.01:
   # Lead the bike through a narrow corner, then resume the selected pace.
   guide.dismount=1.
   _travel(g)
   moved=stage.walk(point,heading,axis,dt)
  point=moved[0]
  heading=moved[1]
  if old==point:next_point=null
  if mode=="walk":guide.progress(g,old.distance_squared_to(point)>.00001,dt)
 elif mode in ["wait","cross"]:town.cross_tick(g,self,dt)
 sync_light(g)
 var facing=1.10 if mode=="detail" and closeup.table<0 else heading
 stage.update(dt,point,facing,old!=point)
 town.update(g,self,dt)
 if not g.sim.with_ruby():neighbors.update(g,self,dt)
 if mode=="walk" and not g.sim.with_ruby():
  var spot=stage.district.river.nearby(point)
  if spot!=river_spot:
   river_spot=spot
   if spot!="":g.venues.emit_event(g,"river_arrived",{"spot":spot,"point":point},-1)
 if mode=="detail":closeup.update(self,dt)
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
  elif mode in ["photo","detail"]:back(g)
  else:
   if mode=="walk":guide.clear()
   var px=p*Vector2(stage.viewport.size)/g.view
   if mode=="walk" and closeup.pick(self,px):
    show(g,"detail")
    return
   var v=Plane(Vector3.UP,.15).intersects_ray(stage.cam.project_ray_origin(px),stage.cam.project_ray_normal(px))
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
 if mode=="home":return home.capture_input(g,e)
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
     if not g.sim.with_ruby():
      guide.clear()
      show(g,"guide")
    KEY_SPACE,KEY_ENTER:
     if mode=="photo":back(g)
     else:command(g,primary(g))
 elif e is InputEventJoypadButton and e.pressed:
  if e.button_index==JOY_BUTTON_B or mode=="photo":back(g)
  elif e.button_index==JOY_BUTTON_A:command(g,primary(g))
  elif e.button_index==JOY_BUTTON_X:command(g,practice_action(g))
  else:menu(g)
 return true
