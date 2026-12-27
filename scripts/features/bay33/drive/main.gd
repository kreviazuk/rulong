extends "res://scripts/features/coast_motor.gd"

# Install in the existing motor slot. The garage, pedestrian return, live
# street clock, car camera and event loop continue to have exactly one owner.
const Rules=preload("rules/drive.gd")
const Sidewalk=preload("sidewalk.gd")
const Station=preload("art/station.gd")
const Controls=preload("feedback/controls.gd")
const Assist=preload("feedback/assist.gd")
const Dashboard=preload("feedback/panel.gd")
const LENGTHS={"fuel":2.6,"wash":4.2}
var rules=Rules.new()
var controls=Controls.new()
var station=Station.new()
var assist=Assist.new()
var panel=Dashboard.new()
var paused=false
var service=""
var ratio=0.
var save_override=Callable()
var clearance=INF
var _previous
var _game:WeakRef
var _coast:WeakRef
var _hidden:WeakRef
var _fixtures=[]
var _sensor=0.
var _returning=false

func attach(g,f):
 if f.motor==self:return true
 if f.motor.driving:return false
 release()
 _game=weakref(g)
 _coast=weakref(f)
 _previous=f.motor
 # A car parked before attachment keeps its original collision and paint.
 car=_previous.car
 parked_box=_previous.parked_box
 _previous.car=null
 _previous.parked_box=Rect2()
 f.motor=self
 return true

func open(g,f,context):
 if f.motor!=self and not attach(g,f):return false
 if driving:
  if context is String and context.begins_with("drive:"):command(g,f,context)
  return true
 if g.page!=f.PAGE or f.mode!="walk":return false
 return start(g,f)

func start(g,f):
 if paused or driving or f.motor!=self or not is_instance_valid(f.stage):return false
 var reboard=_returning and near(f)
 if not super.start(g,f):return false
 _unmount(f)
 _returning=false
 if not reboard:rules.reset()
 elif rules.docked and rules.inside(f.point,f.heading):rules.gear=1
 else:rules.relocate()
 _reset_controls()
 _sensor=0.
 clearance=INF
 delay=0.
 # The original space finder knows the traffic queue but not the new posts.
 if rules.blocked(f,f.point,f.heading)!="":
  if not _recover(g,f):
   park(g,f)
   return false
 station.mount(f,self)
 _animate(f,0.)
 return true

func _reset_controls(keep_assist=false):
 if not keep_assist:assist.active=false
 controls.reset()
 speed=0.
 steer=0.
 throttle=false
 brake=false

func tick(g,f,dt):
 if not driving or paused or f.mode!="motor" or g.page!=f.PAGE:return
 if not is_instance_valid(car) or not is_instance_valid(f.stage) or f.stage.motor!=self:return
 if f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED:return
 if not is_finite(dt) or dt<=0.:return
 dt=minf(dt,.1)
 delay=maxf(0.,delay-dt)
 if service!="":
  _service_tick(g,f,dt)
 else:
  throttle=controls.gas()
  brake=controls.braking()
  steer=move_toward(steer,controls.axis(),dt*(5.8+grip*.9))
  if assist.active:assist.apply(f,self,dt)
  Sidewalk.anticipate(f,dt)
  var people=Roads.pedestrians(f)
  var left=dt
  while left>.00001:
   var step=minf(left,1./60.)
   rules.step(self,f,step,people)
   left-=step
  if assist.active and rules.docked:_reset_controls()
  _sensor-=dt
  if _sensor<=0.:
   _sensor=.08
   clearance=rules.distance_to_obstacle(f,f.point,f.heading)
 _pose(f)
 _animate(f,dt)

func _animate(f,dt):
 station.tick(f,self,{"gear":rules.gear,"fuel":rules.fuel,"dirt":rules.dirt,"service":service,
  "ratio":ratio,"docked":rules.docked},dt)

func _save(g):
 var sim=g.sim
 if sim.source=="blocked" or sim.choosing or not sim.valid(g.s):return false
 if not save_override.is_null():return save_override.is_valid() and save_override.call()==true
 if not sim.local:return g.testing
 sim.save()
 return sim.saved and sim.source=="primary"

func _service_tick(g,f,dt):
 if not rules.inside(f.point,f.heading) or not rules.docked:
  _cancel()
  return
 ratio=minf(1.,ratio+dt/LENGTHS[service])
 if ratio<1.:return
 var op=service
 service=""
 ratio=0.
 var error=rules.pay(g,op,_save.bind(g))
 if error!="":_say(error,2.4)
 elif rules.progress==7:_say("All done",3.)
 else:_say("Tank full" if op=="fuel" else "Fresh shine",2.)
 _reset_controls()

func _cancel():
 service=""
 ratio=0.
 _reset_controls()
 _say("Service cancelled",2.)

func command(g,f,op):
 if not driving or paused or f.mode!="motor" or g.page!=f.PAGE:return
 op=op.trim_prefix("drive:")
 if op=="park":return park(g,f)
 if service!="":
  if op=="cancel":_cancel()
  return
 match op:
  "fuel","wash":
   var error=rules.can_service(g,op)
   if error!="":
    _say(error,2.)
    return
   if not rules.inside(f.point,f.heading) or absf(speed)>.001:return
   _reset_controls()
   service=op
   ratio=0.
   delay=0.
  "assist":assist.toggle(f,self)
  "shift":
   if rules.shift(self):
    _reset_controls(true)
    _sensor=0.
    delay=0.
  "recover":_recover(g,f)
  "camera":
   if rules.gear<0 and not rules.docked:camera=0 if camera==2 else 2
   else:super.command(g,f,op)
   delay=0.

# Search a short stretch of this street, then a legal lane on the avenue.
# A tow never refills the tank or awards a parking manoeuvre.
func _recover(g,f):
 var lane=Roads.lane(f.point)
 var area={"stage":f.stage,"neighbors":f.neighbors,"town":f.town}
 for plan in [lane,[Vector2(0.,0.),0.,0]]:
  var along=Roads.forward(plan[1])
  var across=Roads.right(plan[1])
  for i in 23:
   var travel=along*ceilf(i*.5)*(1. if i%2 else -1.)
   for sign_side in [1.,-1.]:
    var at=plan[0]+travel+across*sign_side*(1.86 if plan[2]==0 else .48)
    var yaw=plan[1] if sign_side>0. else wrapf(plan[1]+PI,-PI,PI)
    if plan[2]==0 and absf(at.y-Roads.CROSSING)<5.:continue
    area.point=at
    if rules.blocked(f,at,yaw)!="" or Roads.pedestrian(at,yaw,Roads.pedestrians(area)):continue
    _reset_controls()
    rules.relocate()
    g.clear_inputs()
    f.point=at
    f.heading=yaw
    f.stage.angle=yaw
    _pose(f)
    _sensor=0.
    _say("Back on the road",1.6)
    return true
 _say("No space",2.)
 return false

func buttons(g):
 return panel.areas(g,self)

func draw(g,f):
 if not driving or g.page!=f.PAGE or f.mode!="motor":return false
 panel.draw(g,f,self)
 return true

func capture_input(g,f,e):
 if not driving or g.page!=f.PAGE or f.mode!="motor":return false
 if not paused:controls.capture(g,f,self,e,buttons(g))
 return true

func capture(g,f,e):
 return capture_input(g,f,e)

func view(s,center,blend):
 if service=="" and rules.gear>0 and not rules.docked:
  super.view(s,center,blend)
  return
 var at=Vector3(center.x,s.ground_height(center),center.y)
 if service=="fuel" or (service=="" and rules.docked and camera==1):
  # The nozzle attaches on the right. Look along the hose from above
  # the rear quarter without putting the camera among the pedestrians.
  var bay=Vector3(Rules.BAY.x,at.y,Rules.BAY.y)
  var pivot=at.lerp(bay,.45)
  s.cam.fov=51.5
  s.cam.position=pivot+Vector3(2.68,2.55,4.96)
  s.focus=pivot+Vector3(.8,1.02,.25)
 elif service=="wash" or (rules.docked and camera!=2):
  s.cam.fov=48.
  s.cam.position=at+Vector3(-3.85,2.85,4.52)
  s.focus=at+Vector3(.22,.88,0.)
 else:
  # Reverse camera looks back along the actual body, not the lagging orbit.
  var axis=-car.basis.z.normalized()
  var high=camera==2
  s.cam.fov=53.
  s.cam.position=at+axis*(2.4 if high else 4.2)+Vector3.UP*(10.5 if high else 6.25)
  s.focus=at-axis*(.3 if rules.docked else 1.04)+Vector3.UP*.32
 s.cam.look_at(s.focus)
 if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",s.cam.position.distance_to(at))

func back(g,f):
 if not driving:return false
 park(g,f)
 return true

func park(g,f):
 if not driving:return
 if service!="":
  _cancel()
  _animate(f,0.)
  return
 _reset_controls()
 var keep=rules.docked and rules.inside(f.point,f.heading)
 var at=f.point
 var yaw=f.heading
 var people=Roads.pedestrians(f) if keep else []
 # Reserve the service equipment while the legacy curb finder probes
 # parking spaces. Its own footprint probes now also reject the bollards.
 var reserved=Rect2(Rules.BAY-Rules.HALF,Rules.HALF*2.).grow(.32)
 if not keep:
  _unmount(f)
  f.stage.clip_boxes.append(reserved)
 super.park(g,f)
 if not keep:f.stage.clip_boxes.erase(reserved)
 if keep and is_instance_valid(car):
  # The legacy park() snaps to a curb. Keep this particular parking job
  # exactly where the player stopped, including the walking collision box.
  _clear_park(f)
  car.position=Vector3(at.x,f.stage.ground_height(at)+.012,at.y)
  car.rotation.y=yaw
  var half=Roads.bounds(yaw)+Vector2(.19,.19)
  parked_box=Rect2(at-half,half*2.)
  f.stage.clip_boxes.append(parked_box)
  f.guide.grid=null
  station.park()
  _block_fixtures(f)
  _exit_bay(f,at,people)
 elif keep:_unmount(f)
 _returning=is_instance_valid(car) and rules.fuel>0.
 _sidewalk(f)
 f.stage.update(0.,f.point,f.heading,false,true)

# The stock curb search tests a whole car at the door and can pick the
# opposite side of the avenue. Here the car is already parked. Find space
# for one person on this pavement, within boarding range of the coupe.
func _exit_bay(f,at,people):
 for i in 13:
  var dz=ceilf(i*.5)*.38*(1. if i%2 else -1.)
  for x in [8.1,7.6,8.45,7.31]:
   var foot=Vector2(x,at.y+dz)
   if foot.distance_squared_to(at)>=14.44 or not f.stage.can_stand(foot,0.):continue
   if people.any(func(p):return p.distance_squared_to(foot)<.64):continue
   f.point=foot
   f.heading=0.
   f.stage.orbit=0.
   return

func _sidewalk(f):
 if not Roads.road(f.point) and f.stage.can_stand(f.point,f.heading):return
 var lane=Roads.lane(f.point)
 for i in 24:
  for side in [1.,-1.]:
   var offset=Roads.right(lane[1])*side*(8.15 if lane[2]==0 else 4.22)
   var at=lane[0]+offset+Roads.forward(lane[1])*ceilf(i*.5)*(1. if i%2 else -1.)
   if not Roads.road(at) and f.stage.can_stand(at,f.heading):
    f.point=at
    return
 f.point=Roads.sidewalk(f)

func _block_fixtures(f):
 _fixtures=[Rect2(5.86,-58.4,1.12,1.8),Rect2(3.08,-54.79,.58,.58),Rect2(5.64,-54.79,.58,.58)]
 f.stage.clip_boxes.append_array(_fixtures)
 f.guide.grid=null

func _unmount(f):
 station.release()
 if not _fixtures.is_empty() and is_instance_valid(f.stage):
  for box in _fixtures:f.stage.clip_boxes.erase(box)
  f.guide.grid=null
 _fixtures.clear()

func suspend():
 if paused:return
 paused=true
 if service!="":_cancel()
 _reset_controls()
 var f=_coast.get_ref() if _coast else null
 if f and driving and is_instance_valid(f.stage):
  _animate(f,0.)
  if f.stage.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
   _hidden=weakref(f.stage)
   f.stage.set_rendering(false)

func resume():
 paused=false
 var hidden=_hidden.get_ref() if _hidden else null
 var f=_coast.get_ref() if _coast else null
 if hidden and f and f.stage==hidden and f.active:hidden.set_rendering(true)
 _hidden=null

# Coast.release() calls clear before rebuilding at another quality.
func clear(f):
 if driving:
  _reset_controls()
  f.point=Roads.sidewalk(f)
  _sidewalk(f)
  f.mode="walk"
  f.running=false
  f.lens_state=[f.heading,.32,6.75]
 service=""
 ratio=0.
 _returning=false
 _hidden=null
 _unmount(f)
 super.clear(f)

func release():
 var f=_coast.get_ref() if _coast else null
 var g=_game.get_ref() if _game else null
 if f and f.motor==self:
  resume()
  if is_instance_valid(f.stage):
   if service!="":_cancel()
   if driving and g:park(g,f)
   if is_instance_valid(car):car.queue_free()
   clear(f)
  else:station.release()
  f.motor=_previous
 _previous=null
 _game=null
 _coast=null
 paused=false
 save_override=Callable()
