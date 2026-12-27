extends RefCounted

const Book=preload("res://scripts/features/coast_home_book.gd")
const Room=preload("res://scripts/features/coast_home_stage.gd")
const PAGE="screen/coast"
const C=PAGE+"/"
# Interaction point, adult arrival, child arrival, action and hint.
const SPOTS=[
 [Vector3(-4.36,.85,.38),Vector2(-4.79,1.46),Vector2(-3.82,1.6),"Bring the milk to the table.","Milk goes on the dining table."],
 [Vector3(-3.22,1.05,-3.34),Vector2(-3.94,-2.22),Vector2(-3.08,-2.12),"Put the dishes in the sink.","The dishes go in the sink."],
 [Vector3(1.66,.40,.85),Vector2(.91,1.79),Vector2(1.93,1.91),"Put Teddy in the toy box.","Teddy goes in the toy box."],
 [Vector3(-.05,.49,-.81),Vector2(-.86,.26),Vector2(.24,.22),"Open the book on the coffee table.","Open the book on the coffee table."],
 [Vector3(4.62,.83,-2.16),Vector2(3.69,-.72),Vector2(4.74,-.67),"Put the pillow back on the bed.","Return the pillow to the bed."],
 [Vector3(5.41,1.06,.66),Vector2(4.12,1.78),Vector2(5.12,1.9),"Stack the clothes on the washer.","Fold the clothes and leave them on the washer."]
]
const TALE=[
 ["Alex","A little whale saw a boat in the bay.","The little whale spotted a boat in the bay."],
 ["Ruby","Did the whale want to say hello?","Did she want to say hello?"],
 ["Alex","Yes! Up she jumped, right over a wave.","Yes! She leaped over the waves."],
 ["Ruby","Splash! I can wave back from our window!","Splash! I can wave from my window!"]
]
var nav=preload("res://scripts/features/coast_home_nav.gd").new()
var hud=preload("res://scripts/features/coast_home_ui.gd").new()
var editor=preload("res://scripts/features/coast_home_editor.gd").new()
var living=preload("res://scripts/features/home_living.gd").new()
var words=preload("res://scripts/features/home_words.gd").new()
var walking_to=""
var pulse_until=0.
var pulse_id=""
var stage
var balcony
var mode="roam"
var selected=-1
var options=[]
var wrong=-1
var fresh=false
var page=0
var preview=-1
var paths=[PackedVector2Array(),PackedVector2Array()]
var follow_timer=0.
var carrying=false
var held_at=Vector2.ZERO
var slip=0.
var last_day=0

func open(g,quality,lighting):
 stage=Room.new()
 stage.compose(g,quality)
 if g.sim.is_solo():g.venues.wardrobe.apply_coast(g,stage)
 if stage.furniture!=null:editor.load_home(g,self)
 else:nav.configure(nav.BLOCKS)
 preview=lighting
 last_day=g.s.day
 stage.refresh(g.s,Book)
 sync(g)
 cancel(g)
 if stage.furniture!=null:balcony=g.workshop.at_home(g)

func release():
 if balcony:
  balcony.release()
  balcony=null
 if is_instance_valid(stage):stage.release()
 stage=null

func sync(g):
 var t=preview
 if t<0:t=2 if g.s.time<360 or g.s.time>=1170 else (1 if g.s.time>=1020 or g.s.time<405 else 0)
 stage.daylight(t,false)

func show(g,state):
 carrying=false
 mode=state
 g.display(PAGE)

func cancel(g):
 walking_to=""
 pulse_id=""
 if stage.editing:
  if editor.pick!="":
   editor.reset(self)
   g.display(PAGE)
   return
  stage.resume()
 selected=-1
 paths=[PackedVector2Array(),PackedVector2Array()]
 follow_timer=0.
 show(g,"roam")

func begin(g,i):
 if stage.furniture!=null:return
 if i<0 or i>=SPOTS.size():return
 selected=i
 stage.look_target=SPOTS[i][0]
 for who in 2:
  paths[who]=nav.route(stage.spots[who],SPOTS[i][who+1])
  if paths[who].is_empty():
   cancel(g)
   g.notice("Try a different spot.")
   return
 show(g,"roam")

func speak(g):
 match mode:
  "ask":g.speak(Book.row(g.s,selected)[0])
  "place":g.speak(SPOTS[selected][3])
  "done":g.speak(Book.row(g.s,selected)[2])
  "story":g.speak(TALE[page][1])

func command(g,op):
 if mode=="words":
  words.command(g,self,op)
  return
 if mode in ["fridge","sleep","design"]:
  if mode=="design" and op=="decor_now" and editor.big:editor.open(g,self)
  else:living.command(g,self,op)
  return
 if mode=="furnish":
  editor.command(g,self,op)
  return
 if stage.furniture!=null and mode=="roam":
  if op=="furnish":editor.open(g,self)
  elif op=="words":words.open(g,self)
  elif op=="cabinet":g.venues.festival.from_home(g)
  elif op=="use":use_item(g)
  elif op=="daily" and not editor.trial:
   cancel(g)
   g.venues.daily.open(g)
  elif op=="visitors" and not editor.trial and stage.guest_id<1 and g.venues.social33!=null:
   cancel(g)
   g.venues.social33.open(g,g.venues.coast,"visitors")
  elif op=="guest" and stage.guest_id>0:
   cancel(g)
   g.venues.neighborhood.at_home(g)
  elif op=="design" or (op=="fridge" and by_fridge()) or (op=="sleep" and nearby()=="bed"):
   if not editor.trial and g.sim.housed():
    living.confirm=false
    living.note=""
    cancel(g)
    show(g,op)
  elif op=="view":show(g,"quiet")
  elif op=="time":
   preview=posmod(preview+2,4)-1
   sync(g)
  return
 if op=="listen" and mode in ["ask","place","done","story"]:
  speak(g)
  return
 if mode in ["list","roam"] and op.begins_with("act:"):
  var n=op.substr(4)
  if n.is_valid_int():begin(g,int(n))
  return
 match mode:
  "roam":
   if op=="list":show(g,"list")
   elif op=="stop":cancel(g)
   elif op=="view":show(g,"quiet")
   elif op=="time":
    preview=posmod(preview+2,4)-1
    sync(g)
  "ask":
   if op not in ["answer:0","answer:1","answer:2"]:return
   var slot=int(op.right(1))
   if options[slot]!=2:
    wrong=slot
    speak(g)
    return
   show(g,"place")
   slip=0.
   speak(g)
  "place":
   if op=="drop":finish(g)
  "done":
   if op=="read" and selected==3:
    page=0
    show(g,"story")
    speak(g)
   elif op=="list":
    selected=-1
    show(g,"list")
  "story":
   if op=="next":
    if page==TALE.size()-1:cancel(g)
    else:
     page+=1
     speak(g)

func by_fridge():return stage.spots[0].distance_to(editor.Layout.GALLEY)<1.31

func nearby():
 var pos=stage.spots[0]
 var best=.91
 var found=""
 for id in editor.items:
  if id not in editor.Layout.KITCHEN and id not in living.ACTIONS:continue
  var bounds=editor.Layout.world(editor.Layout.rect(id,editor.items[id]))
  var distance=pos.distance_to(pos.clamp(bounds.position,bounds.end))
  if id==walking_to and distance<.91:return id
  if distance<best:
   best=distance
   found=id
 if found=="" and pos.y< -1.96 and pos.x< -2.5:found="kitchen"
 return found

func use_item(g):
 if editor.trial or not paths[0].is_empty():return
 var id=nearby()
 var start_time=g.s.time
 living.use(g,id)
 if g.s.time>start_time:
  pulse_until=g.time+1.65
  pulse_id=id
  walking_to=id

func approach(g,id):
 var box=editor.Layout.world(editor.Layout.rect(id,editor.items[id]))
 var origin=stage.spots[0]
 var edges=box.grow(.39)
 var points=[Vector2(0,1),Vector2(1,0),Vector2(-1,0),Vector2(0,-1)]
 var best=INF
 walking_to=""
 paths[0].clear()
 for side in points:
  var point=edges.get_center()+side*edges.size*.5
  if not nav.allowed(point):continue
  var path=nav.route(origin,point)
  if path.is_empty() or not path[-1].is_equal_approx(point):continue
  var length=0.
  var last=origin
  for p in path:
   length+=last.distance_to(p)
   last=p
  if length<best:
   paths[0]=path
   walking_to=id
   best=length
 if walking_to=="":g.notice("Make room by moving some furniture.")

func finish(g):
 if mode!="place":return
 fresh=Book.finish(g,selected)
 stage.refresh(g.s,Book)
 if fresh:
  g.venues.emit_event(g,"home_activity",{"id":Book.ACTS[selected].id,"day":g.s.day,"total":Book.total(g.s)},1)
 show(g,"done")
 speak(g)

func start(g):return Vector2(g.view.x*.5,g.view.y-77.)
func target(g):
 var v=stage.screen(g,SPOTS[selected][0])
 return v.clamp(Vector2(g.margin+43,103.),Vector2(g.view.x-g.margin-43,g.view.y-171.))

func draw(g):hud.draw(g,self)
func axis(g):
 var v=Vector2(g.held.get("right",0)-g.held.get("left",0),g.held.get("down",0)-g.held.get("up",0))+g.finger_axis
 var ids=Input.get_connected_joypads()
 if not ids.is_empty():
  var stick=Vector2(Input.get_joy_axis(ids[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(ids[0],JOY_AXIS_LEFT_Y))
  if stick.length()>.2:v+=stick
 return v.limit_length().rotated(-stage.angle)

func forward(who,distance):
 var p=stage.spots[who]
 while not paths[who].is_empty() and distance>.00001:
  var next=paths[who][0]
  var gap=p.distance_to(next)
  p=p.move_toward(next,distance)
  if gap<=distance:paths[who].remove_at(0)
  distance-=gap
 stage.spots[who]=p

func follow(dt):
 follow_timer-=dt
 var p=stage.spots[0]
 var q=stage.spots[1]
 if p.distance_to(q)<1.02 and nav.clear_line(p,q):
  paths[1].clear()
  return
 if follow_timer<=0.:
  paths[1]=nav.route(q,p)
  follow_timer=.22
 forward(1,dt*minf(2.6,1.45+.34*p.distance_to(q)))

func tick(g,dt):
 stage.resize(g.view)
 if mode=="words":
  stage.layout_camera(g,words.area(g))
  return
 if mode=="furnish":
  stage.layout_camera(g,editor.area(g))
  return
 slip=maxf(0.,slip-dt)
 if last_day!=g.s.day:
  last_day=g.s.day
  if g.sim.is_solo():g.venues.wardrobe.apply_coast(g,stage)
  stage.refresh(g.s,Book)
  cancel(g)
 if stage.furniture!=null:stage.update_guests(g,nav,editor.trial,dt)
 var old=stage.spots.duplicate()
 if mode=="roam":
  if stage.furniture==null or not editor.trial:g.sim.passive(dt)
  var direction=axis(g)
  if direction.length()>.08:
   walking_to=""
   pulse_id=""
   if selected>=0:cancel(g)
   paths[0].clear()
   stage.spots[0]=nav.slide(old[0],direction*dt*2.23)
  else:forward(0,dt*2.46)
  if selected<0:
   if stage.furniture==null:follow(dt)
  else:
   forward(1,dt*2.51)
   if paths[0].is_empty() and paths[1].is_empty():
    wrong=-1
    options=[2,4,5]
    options.shuffle()
    show(g,"ask")
    speak(g)
 sync(g)
 var steps=[0.,0.]
 var chat=mode in ["ask","place","done","story"]
 for who in 2:
  var diff=stage.spots[who]-old[who]
  steps[who]=diff.length()
  var aim=stage.yaws[who]
  if steps[who]>.0001:aim=atan2(-diff.x,-diff.y)
  elif who==0 and walking_to!="":
   var point=editor.Layout.center(walking_to,editor.items[walking_to]) if walking_to in editor.items else editor.Layout.GALLEY+Vector2(-1.,-.7)
   aim=atan2(stage.spots[0].x-point.x,stage.spots[0].y-point.y)
  elif chat:aim=-2.17 if who==0 else 2.17
  elif who==1 and selected<0:
   var gaze=stage.spots[0]-stage.spots[1]
   if gaze.length()>.33:aim=atan2(-gaze.x,-gaze.y)
  stage.yaws[who]=lerp_angle(stage.yaws[who],aim,1.-exp(-dt*9.))
 stage.close_view=mode in ["ask","story","done"]
 stage.update_room(dt,steps,chat)

func press(g,id,p,down):
 if mode=="words":
  words.press(g,self,id,p,down)
  return
 if mode=="furnish":
  editor.press(g,self,id,p,down)
  return
 if mode=="place":
  if down and not carrying and p.distance_to(start(g))<=54:
   g.tap_id=id
   carrying=true
   held_at=p
   return
  if carrying:
   if not down and id==g.tap_id:
    carrying=false
    g.tap_id=-1
    if p.distance_to(target(g))<=61:finish(g)
    else:slip=1.3
   return
 if mode not in ["roam","quiet"]:
  g.handle_press(id,p,down)
  return
 if down:
  if mode=="roam" and g.joystick_id<0 and p.distance_to(g.joy_origin())<60:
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
  g.dragged=false
  g.last_at=p
  g.pressed_at=p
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
  if mode=="quiet":cancel(g)
  elif g.pressed_on!="":
   if g.pressed_on==g.get_hit(p):g.activate(g.pressed_on)
  else:
   walking_to=""
   pulse_id=""
   if stage.furniture!=null and not editor.trial:
    var pixel=p*Vector2(stage.viewport.size)/g.view
    var hit=stage.furniture.pick_item(stage.cam,pixel)
    if hit in living.ACTIONS or hit in editor.Layout.KITCHEN:
     approach(g,hit)
     return
    # The built-in fridge shares its guaranteed landing with the countertop.
    var fridge=AABB(Vector3(-5.93,.08,-3.8),Vector3(.88,2.29,.86))
    if fridge.intersects_ray(stage.cam.project_ray_origin(pixel),stage.cam.project_ray_normal(pixel))!=null:
     walking_to="kitchen"
     paths[0]=nav.route(stage.spots[0],editor.Layout.GALLEY)
     return
   var q=stage.ground(g,p)
   if q!=null:
    selected=-1
    follow_timer=0.
    paths[0]=nav.route(stage.spots[0],q)

func drag(g,id,p):
 if mode=="furnish":
  editor.drag(g,self,id,p)
  return
 if carrying and g.tap_id==id:
  held_at=p
  return
 if mode not in ["roam","quiet"]:
  g.handle_drag(id,p)
  return
 if id==g.joystick_id:
  g.finger_axis=((p-g.joy_origin())/43.).limit_length()
  return
 if id!=g.tap_id and id!=g.pinch_id:return
 if g.pinch_id>=0:
  var span=g.last_at.distance_to(g.pinch_last)
  if id==g.pinch_id:g.pinch_last=p
  else:g.last_at=p
  stage.zoom=clampf(stage.zoom+(span-g.last_at.distance_to(g.pinch_last))*.014,3.55,8.7)
 elif g.pressed_on=="" and (g.dragged or p.distance_to(g.pressed_at)>7.):
  g.dragged=true
  stage.orbit=clampf(stage.orbit-(p.x-g.last_at.x)*.005,-.64,.64)
  stage.elevation=clampf(stage.elevation+(p.y-g.last_at.y)*.0038,.145,.94)
  g.last_at=p

func capture_input(g,e):
 if g.tap_id<0:carrying=false
 if e is InputEventScreenTouch:press(g,e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag:drag(g,e.index,e.position)
 elif e is InputEventMouseMotion and e.device!=-1:drag(g,99,e.position)
 elif e is InputEventMouseButton and e.device!=-1:
  if e.button_index==MOUSE_BUTTON_LEFT:press(g,99,e.position,e.pressed)
  elif mode in ["roam","quiet"] and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   stage.zoom=clampf(stage.zoom+(.46 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.46),3.55,8.7)
 elif e is InputEventKey and not e.echo:
  var keys={KEY_W:"up",KEY_S:"down",KEY_A:"left",KEY_D:"right",KEY_RIGHT:"right",KEY_LEFT:"left",KEY_UP:"up",KEY_DOWN:"down"}
  if e.keycode in [KEY_B,KEY_ESCAPE] and e.pressed:g.back()
  elif mode=="furnish" and e.pressed:return editor.key(g,self,e.keycode)
  elif mode!="roam":
   if mode=="quiet" and e.pressed:cancel(g)
   elif mode=="place" and e.pressed and e.keycode in [KEY_SPACE,KEY_ENTER]:finish(g)
   else:return false
  elif keys.has(e.keycode):
   if e.pressed:g.held[keys[e.keycode]]=1
   else:g.held.erase(keys[e.keycode])
  elif e.pressed:
   match e.keycode:
    KEY_ENTER,KEY_M,KEY_SPACE:command(g,"furnish" if stage.furniture!=null else "list")
    KEY_H:command(g,"view")
    KEY_R:
     stage.zoom=6.24
     stage.orbit=0.
     stage.elevation=.38
 elif e is InputEventJoypadButton and e.pressed:
  if e.button_index==JOY_BUTTON_B:g.back()
  elif mode=="roam":command(g,"furnish" if stage.furniture!=null else "list")
  elif mode=="place" and e.button_index==JOY_BUTTON_A:finish(g)
  else:return false
 return true
