extends RefCounted

const Car=preload("res://scripts/features/coast_motor_car.gd")
const Roads=preload("res://scripts/features/coast_motor_roads.gd")
const SKY=Color("153448df")
const EDGE=Color("ffffff68")
const VIEWS=["Chase","Hood","High"]
var car
var driving=false
var parked_box=Rect2()
var speed=0.
var steer=0.
var grip=0
var engine=0
var reverse=0.
var brake=false
var throttle=false
var camera=0
var hint=""
var delay=0.
var metres=0.

func start(g,c):
 if driving or not c.active or c.mode!="walk" or not g.sim.is_solo() or not is_instance_valid(c.stage):return false
 if c.stroll.active() or not c.stroll.Book.route(g.s).is_empty():
  g.notice("Finish your walk first.")
  return false
 var settings=g.s.extensions.get("lights",{}).get("drive",{})
 var place=[]
 if near(c):place=[Vector2(car.position.x,car.position.z),car.rotation.y]
 _clear_park(c)
 if place.is_empty():place=Roads.space(c,false)
 if place.is_empty():
  g.notice("No clear lane here. Try another block.")
  return false
 if not is_instance_valid(car):
  car=Car.new()
  car.build(c.stage,int(settings.get("paint",0)),Roads.SIZE,false,c.stage.traffic.contact)
 else:car.finish(int(settings.get("paint",0)))
 grip=int(settings.get("grip",0))
 engine=int(settings.get("eng",0))
 c.guide.clear()
 g.auto_scene=-1
 g.auto_id=-1
 c.running=false
 if g.s.bike and g.s.ride_on:
  g.s.ride_on=false
  g.sim.dirty=true
 c.show(g,"motor")
 c._travel(g)
 c.point=place[0]
 c.heading=place[1]
 c.stage.motor=self
 c.stage.orbit=c.heading
 c.stage.family.set_visible(false)
 speed=0.
 reverse=0.
 throttle=false
 steer=0.
 brake=false
 driving=true
 camera=0
 metres=0.
 _say("Hold GO and steer  ·  Park to walk",4.)
 _pose(c)
 c.stage.update(0.,c.point,c.heading,false,true)
 return true

func _clear_park(c):
 if parked_box.has_area():
  c.stage.clip_boxes.erase(parked_box)
  c.guide.grid=null
  parked_box=Rect2()

func near(c):
 if driving or not is_instance_valid(car):return false
 return c.point.distance_squared_to(Vector2(car.position.x,car.position.z))<14.44

func clear(c):
 _clear_park(c)
 driving=false
 car=null
 c.stage.motor=null

func park(g,c):
 if not driving:return
 g.clear_inputs()
 var site=Roads.space(c,true)
 var foot=site[2] if not site.is_empty() else Roads.sidewalk(c)
 if site.is_empty():
  car.queue_free()
  car=null
 else:
  var half=Roads.bounds(site[1])+Vector2(.19,.19)
  parked_box=Rect2(site[0]-half,half*2.)
  c.stage.clip_boxes.append(parked_box)
  c.guide.grid=null
  car.position=Vector3(site[0].x,c.stage.ground_height(site[0]),site[0].y)
  car.rotation.y=site[1]
  car.motion(0.,false,false)
 driving=false
 speed=0.
 c.stage.motor=null
 c.point=foot
 c.heading=0. if site.is_empty() else site[1]
 c.show(g,"walk")
 c.reset_lens()
 c.stage.zoom=6.75
 c.stage.elevation=.32
 c.stage.update(0.,c.point,c.heading,false,true)
 c._travel(g)
 g.notice("Parked  ·  %.0f m"%metres if not site.is_empty() else "Your car is back at the garage.")

func _say(value,seconds=.75):
 hint=value
 delay=seconds

func _pose(c):
 var at=c.point
 car.position=Vector3(at.x,c.stage.ground_height(at)+.012,at.y)
 car.rotation.y=c.heading
 car.motion(steer*clampf(speed/8.,-1.,1.),brake and speed>-.25,c.stage.hours>0 or c.stage.rain)
 c.stage.orbit=c.heading

func _step(c,dt,people):
 var wet=.82 if c.stage.rain else 1.
 var vmax=(11.5+1.65*engine)*wet
 var acc=4.45+engine*.78
 if brake:
  if speed>.01:
   speed=move_toward(speed,0.,dt*11.8*wet)
   reverse=0.
  else:
   reverse+=dt
   if reverse>.34:speed=move_toward(speed,-4.,dt*3.8)
 elif throttle:
  reverse=0.
  speed=move_toward(speed,vmax,dt*acc)
 else:
  reverse=0.
  speed=move_toward(speed,0.,dt*3.65)
 if absf(speed)<.001:return
 var scale=clampf(absf(speed)/5.4,0.,1.)
 var turn=-steer*signf(speed)*(1.72+.15*grip)*scale*wet*dt
 var yaw=wrapf(c.heading+turn,-PI,PI)
 var axis=Roads.forward(c.heading+turn*.5)
 var next=c.point+axis*speed*dt
 var label=Roads.blocked(c.stage,next,yaw)
 # At the real crossing, keep a committed car moving out of the way.
 # An approaching car must wait until the walk signal finishes.
 if label=="" and absf(next.x)<6.5 and c.stage.traffic.junction.light()==2:
  var old=absf(c.point.y-Roads.CROSSING)-Roads.bounds(c.heading).y
  var gap=absf(next.y-Roads.CROSSING)-Roads.bounds(yaw).y
  if old>=2.47 and gap<2.47:label="Red light"
 if label=="" and Roads.pedestrian(next,yaw,people):label="Pedestrians"
 if label!="":
  _say(label+"  ·  Hold brake to reverse")
  speed=0.
  return
 metres+=absf(speed)*dt
 c.point=next
 c.heading=yaw

func tick(g,c,dt):
 delay=maxf(0.,delay-dt)
 var target=g.held.get("right",0)-g.held.get("left",0)+g.finger_axis.x
 throttle=g.held.has("up") or g.held.has("go")
 brake=g.held.has("down") or g.held.has("brake")
 for pad in Input.get_connected_joypads():
  var axis=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
  if absf(axis)>.17:target+=axis
  throttle=throttle or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.25
  brake=brake or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.25
 steer=move_toward(steer,clampf(target,-1.,1.),dt*(5.8+grip*.9))
 var people=Roads.pedestrians(c)
 var left=minf(dt,.1)
 while left>.00001:
  var step=minf(left,1./60.)
  _step(c,step,people)
  left-=step
 _pose(c)

func command(g,c,op):
 if not driving:return
 if op=="park":park(g,c)
 elif op=="camera":
  camera=(camera+1)%VIEWS.size()
  c.stage.angle=c.heading
  _say(VIEWS[camera]+" camera")

func view(s,center,blend):
 var high=camera==2
 var hood=camera==1 and speed>=-.15
 var axis=Roads.forward(s.angle)
 var forward=Vector3(axis.x,0,axis.y)
 var at=Vector3(center.x,s.ground_height(center),center.y)
 s.cam.fov=58.+minf(7.,absf(speed)*.42)
 s.focus=at+forward*(8. if hood else 2.55)+Vector3.UP*(.55 if hood else .92)
 var eye=at-forward*(9.1 if high else 6.12)+Vector3.UP*(11.6 if high else 3.62)
 if hood:eye=car.position-car.basis.z.normalized()*.71+Vector3.UP*1.19
 s.cam.position=eye
 s.cam.look_at(s.focus)
 if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",maxf(4.,eye.distance_to(at)))
 if hood:s.angle=lerp_angle(s.angle,s.orbit,blend)

func buttons(g):
 var l=g.margin+4.
 var r=g.view.x-l
 var y=g.view.y-110.
 return {
  "left":Rect2(l,y,100,90),"right":Rect2(l+108,y,100,90),
  "brake":Rect2(r-226,y,108,90),"go":Rect2(r-110,y,110,90),
  "park":Rect2(r-144,17,144,49),"camera":Rect2(r-288,17,132,49)
 }

func _touch(g,c,id,pos,down,drag=false):
 var areas=buttons(g)
 if not down:
  if id==g.joystick_id:
   g.joystick_id=-1
   g.finger_axis=Vector2.ZERO
  elif id==g.tap_id:
   g.tap_id=-1
   g.held.erase("brake")
   g.held.erase("go")
   if g.pressed_on in ["park","camera"] and areas[g.pressed_on].has_point(pos):command(g,c,g.pressed_on)
   g.pressed_on=""
  return
 if not drag:
  if areas.left.has_point(pos) or areas.right.has_point(pos):
   if g.joystick_id>=0:return
   g.joystick_id=id
  elif g.tap_id<0:
   g.tap_id=id
   g.pressed_on=""
   for op in ["camera","park","brake","go"]:
    if areas[op].has_point(pos):g.pressed_on=op
 if g.joystick_id==id:
  var x=(pos.x-areas.left.position.x-104.)/48.
  g.finger_axis.x=clampf(x,-1.,1.) if absf(x)>.14 else 0.
 if g.tap_id==id and g.pressed_on in ["go","brake"]:
  for pedal in ["go","brake"]:
   if areas[pedal].has_point(pos):g.held[pedal]=1
   else:g.held.erase(pedal)

func capture(g,c,e):
 if e is InputEventScreenTouch:
  if e.canceled:g.clear_inputs()
  else:_touch(g,c,e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag:_touch(g,c,e.index,e.position,true,true)
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:_touch(g,c,99,e.position,e.pressed)
 elif e is InputEventMouseMotion and e.device!=-1:_touch(g,c,99,e.position,true,true)
 elif e is InputEventKey and not e.echo:
  var keys={KEY_W:"up",KEY_S:"down",KEY_A:"left",KEY_D:"right",KEY_UP:"up",KEY_DOWN:"down",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_SPACE:"down"}
  if keys.has(e.keycode):
   if e.pressed:g.held[keys[e.keycode]]=1
   else:g.held.erase(keys[e.keycode])
  elif e.pressed and e.keycode in [KEY_ESCAPE,KEY_P,KEY_B]:park(g,c)
  elif e.pressed and e.keycode==KEY_C:command(g,c,"camera")
 elif e is InputEventJoypadButton:
  if e.pressed and e.button_index==JOY_BUTTON_B:park(g,c)
  elif e.pressed and e.button_index==JOY_BUTTON_Y:command(g,c,"camera")
  elif e.button_index in [JOY_BUTTON_A,JOY_BUTTON_X]:
   var key="up" if e.button_index==JOY_BUTTON_A else "down"
   if e.pressed:g.held[key]=1
   else:g.held.erase(key)
 return true

func draw(g,c):
 var areas=buttons(g)
 var labels={"park":"Park & walk","camera":VIEWS[camera]+" view","left":"<","right":">","go":"GO","brake":"BRAKE"}
 for key in areas:
  var box=areas[key]
  var center=box.get_center()
  var button=key in ["camera","park"]
  var arrow=key in ["left","right"]
  var on=(key=="brake" and brake) or (key=="go" and throttle) or (key=="left" and steer<-.2) or (key=="right" and steer>.2)
  var colour=g.GOLD if on or key=="park" else (Color("158475db") if key=="go" else SKY)
  g.card(box,colour,21,2,EDGE)
  g.txt(labels[key],center.x,center.y-(10 if key=="brake" else 0),38 if arrow else (17 if button else 22),g.INK if on or key=="park" else g.WHITE,1,box.size.x-10)
  if key=="brake":g.txt("Hold for R",center.x,center.y+16,15,g.INK if on else g.MINT,1,92)
  g.hit(box,c.CMD+key)
 var x=g.margin+4.
 var name=c.stage.district.name_at(c.point)
 g.card(Rect2(x,17,263,49),SKY,20,2,EDGE)
 g.txt(name,x+88,40,18,g.WHITE,1,157)
 g.txt(g.sim.time_label(),x+218,40,17,g.GOLD,1,74)
 var mid=g.view.x*.5
 var y=g.view.y-52.
 g.card(Rect2(mid-103,y-24,206,49),SKY,21,2,EDGE)
 g.txt(("R" if speed<-.03 else "D")+"    %02d mph    ·    %d m"%[roundi(absf(speed)*2.237),roundi(metres)],mid,y,18,g.WHITE,1,189)
 if delay>0:
  var width=minf(g.view.x-2.*(g.margin+307.),399.)
  g.card(Rect2(mid-width*.5,21,width,41),SKY,20,0)
  g.txt(hint,mid,41,16,g.MINT,1,width-16)
