extends RefCounted

const Coast=preload("coast.gd")
const Skipper=preload("res://scripts/features/bay32/air/art/aircraft.gd")
const Signals=preload("res://scripts/features/bay32/air/feedback/signals.gd")
const InstrumentPanel=preload("panel.gd")
const Field=preload("field.gd")

var viewport:SubViewport
var camera:Camera3D
var _world
var _rig:Node3D
var _plane:Node3D
var _model
var _signals
var _panel
var _field
var _seconds=0.
var _yaw=0.
var _last_heading=0.
var _steer=0.
var _fresh=true
var _phase=""

func mount(g,quality:int,size:Vector2):
 release()
 viewport=SubViewport.new()
 viewport.name="PilotView"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 viewport.mesh_lod_threshold=[4.,2.,1.5][quality]
 viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 g.add_child(viewport)
 _world=Coast.new()
 viewport.add_child(_world)
 camera=Camera3D.new()
 camera.name="FlightLens"
 camera.set_perspective(46.,.084,940.)
 _world.add_child(camera)
 camera.current=true
 _world.build(g.venues.coast.stage,quality,camera)
 _model=Skipper.new()
 _signals=Signals.new()
 _build_rig()
 _field=Field.new()
 _field.build(_world)
 _panel=InstrumentPanel.new()
 _panel.build(camera)
 resize(size)

func resize(size:Vector2):
 if not is_instance_valid(viewport) or size.x<1 or size.y<1:return
 var width=[1032.,1560.,1920.][_world.quality]
 var aspect=size.x/size.y
 # Bound the pixel budget on tablets. Cameras and taps share the actual
 # aspect ratio, independent of the chosen render quality.
 width=roundi(width*sqrt(minf(1.,aspect*.5)))
 viewport.size=Vector2i(width,roundi(width/aspect))

func update(s:Dictionary,dt:float):
 if not is_instance_valid(viewport):return
 var reset=s.phase=="taxi" and (_phase!="taxi" or _plane.position.distance_squared_to(s.position)>4.)
 _seconds+=dt
 var grounded=s.phase!="air"
 var turn=angle_difference(_last_heading,s.heading)
 if _fresh or reset:
  _yaw=s.heading
  _steer=0.
  _fresh=false
  if reset and _phase!="":_build_rig()
 elif dt>0.:
  _steer=lerpf(_steer,clampf(-turn/dt*.49,-.51,.51) if grounded else 0.,1.-exp(-dt*11.))
  _yaw=lerp_angle(_yaw,s.heading,1.-exp(-dt*7.4))
 _last_heading=s.heading
 _phase=s.phase
 _plane.position=s.position
 # +bank lowers starboard. The street model's yaw is positive to port.
 var pose={"pitch":s.pitch,"bank":-s.bank,"yaw":-s.heading,"steer":_steer,
  "flap":s.flap,"speed":s.speed,"power":s.power,"grounded":grounded,
  "waiting":false,"blocked":s.blocked,"phase":s.phase}
 if not grounded and s.position.z> -5. and absf(s.position.x+120.)<30.:pose.phase="approach"
 _model.animate(pose,dt)
 _signals.update(_world,pose,dt)
 _world.sea.set_shader_parameter("seconds",_seconds)
 _field.update(s,_seconds)
 _plane.visible=not s.cockpit
 _panel.update(s)
 _follow(s)
 _world.traffic(dt)

func _build_rig():
 # The rig owns all disposable geometry for the aircraft, wake and apron
 # lights. Resetting it also drops the previous prop and wheel momentum.
 if is_instance_valid(_rig):
  _signals.release()
  _model.release()
  _rig.free()
 _rig=Node3D.new()
 _world.add_child(_rig)
 _plane=Node3D.new()
 _plane.name="Trainer"
 _rig.add_child(_plane)
 _model.build(_plane,_world.quality)
 _signals.build(_rig,_plane,_model.sockets(),_world.quality)

func _follow(s):
 var aspect=float(viewport.size.x)/viewport.size.y
 if s.cockpit:
  camera.position=_plane.transform*Vector3(0,1.52,-.47)
  camera.basis=_plane.basis*Basis(Vector3.RIGHT,-.115)
  camera.fov=59.
  return
 var rise=smoothstep(.15,26.,s.position.y)
 var frame=Basis(Vector3.UP,-_yaw)
 var distance=1.+.22*(1.-smoothstep(1.33,2.12,aspect))
 var pitch=clampf(s.pitch*.08,-.044,.021)
 # Swing alongside the fuselage as the beacon comes into view. The blend
 # depends on distance and bearing, never snapping when a goal is reached.
 var gap=Vector2(-55.-s.position.x,-9.-s.position.z)
 var facing=Vector2(-frame.z.x,-frame.z.z).dot(gap.normalized())
 var overflight=rise*(1.-smoothstep(55.,110.,gap.length()))*smoothstep(.3,.93,facing)
 overflight*=smoothstep(5.,41.,gap.length())
 var rack=-3.25*(1.-smoothstep(0.,3.,s.speed)) if s.phase in ["taxi","parked"] else 0.
 var side=rack-4.85*overflight
 var wide=1.+.14*overflight
 var aim=s.position+Vector3.UP*.92-frame.z*(2.1+rise*1.1)
 camera.position=s.position+frame*Vector3(side,4.85+3.82*rise,9.65+1.58*rise)*distance*wide
 camera.look_at(aim)
 camera.rotate_object_local(Vector3.RIGHT,pitch)
 camera.rotate_object_local(Vector3.BACK,-.20*s.bank)
 camera.fov=46.+3.*rise

func release():
 if _signals:_signals.release()
 if _model:_model.release()
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 _signals=null
 _model=null
 _panel=null
 _field=null
 _world=null
 _rig=null
 _plane=null
 camera=null
 viewport=null
 _seconds=0.
 _fresh=true
 _phase=""
