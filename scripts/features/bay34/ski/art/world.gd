extends RefCounted

const P = preload("enamel.gd")
const Valley = preload("valley.gd")
const Skier = preload("skier.gd")
const Run = preload("../rules/run.gd")
var p := P.new()
var courses := {}
var valley:Valley
var skier := Skier.new()
var powder := preload("powder.gd").new()
var root:Node3D
var camera:Camera3D
var quality:int

func build(parent:Node3D,cam:Camera3D,level:int):
 root = parent
 camera = cam
 quality = level
 camera.near = .072
 camera.far = 490.
 camera.keep_aspect = Camera3D.KEEP_HEIGHT
 var env := Environment.new()
 var sky := Sky.new()
 var palette := ProceduralSkyMaterial.new()
 palette.sky_top_color = Color("2177c1")
 palette.sky_horizon_color = Color("d8f3ff")
 palette.sky_curve = .168
 palette.ground_horizon_color = palette.sky_horizon_color
 palette.ground_bottom_color = Color("91c0dd")
 sky.sky_material = palette
 env.sky = sky
 env.background_mode = Environment.BG_SKY
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("c9dcff")
 env.ambient_light_energy = .647
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 env.fog_enabled = true
 env.fog_mode = Environment.FOG_MODE_DEPTH
 env.fog_depth_begin = 11.
 env.fog_depth_end = 302.
 env.fog_density = .76
 env.fog_light_color = Color("d3e6f8")
 var world := WorldEnvironment.new()
 world.environment = env
 root.add_child(world)
 var sun := DirectionalLight3D.new()
 sun.light_color = Color("fff0cb")
 sun.light_energy = .484
 sun.rotation_degrees = Vector3(-39.,-49.,0.)
 sun.shadow_enabled = quality>0
 sun.shadow_opacity = .79
 sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance = 21. if quality==1 else 28.
 sun.shadow_bias = .039
 root.add_child(sun)
 skier.build(root,p)
 powder.build(root,level)

func sync(m:Dictionary,dt:float):
 var s:Dictionary = m.s
 if not courses.has(s.route):
  var course := Valley.new()
  course.build(root,p,s.route,quality)
  courses[s.route] = course
 if valley!=courses[s.route]:
  if valley!=null:valley.stage.visible = false
  valley = courses[s.route]
  valley.stage.visible = true
 valley.sync(m)
 var t:float = m.clock
 var riding:bool = m.phase=="lift"
 var racing:bool = m.phase=="run"
 var hero := skier.body
 hero.position = valley.point(s.x,s.d)
 hero.rotation = Vector3.ZERO
 match m.phase:
  "queue":
   hero.position = valley.point(-10.76,valley.length,.171)+Vector3.FORWARD*2.91
   hero.rotation.y = .269
  "lift":
   hero.position = valley.pine.chairs[0].position
   hero.rotation.y = PI
  "summit":
   hero.position = valley.point(-.768,.11)
   hero.rotation = Vector3(-atan(s.grade),-2.6,0)
  "run":
   hero.rotation = Vector3(-atan(s.grade),0,0)
   hero.rotate_object_local(Vector3.UP,-atan2(s.vx,maxf(.2,s.speed)))
  "result":
   hero.rotation.y = -.39
 skier.pose(t,s.lean if racing else .0,s.skid if racing else .0,s.speed,s.grade,s.status=="fallen",riding,dt)
 if racing:powder.step(s,hero,dt)
 else:powder.clear()
 _frame(m,hero.position)

func _frame(m:Dictionary,at:Vector3):
 var t:float = m.clock
 var motion := 0. if m.calm else 1.
 var aspect := float(camera.get_viewport().size.x)/maxf(1.,camera.get_viewport().size.y)
 var narrow := clampf((1.91-aspect)*1.744,0.,1.)
 var focus := at+Vector3.UP
 var eye := Vector3.ZERO
 camera.fov = 42.+narrow*4.
 match m.phase:
  "queue":
   focus += Vector3(.32,.112,.257)
   eye = at+Vector3(-1.24+.38*sin(t*.57)*motion,1.84,-5.93)
  "lift":
   var a:float = .837+.48*m.look+.074*sin(t*.64)*motion
   # Look along the rope while passing the timber kiosk at boarding.
   a = lerpf(.263,a,smoothstep(0.,.06,m.lift))
   eye = at+Vector3(sin(a)*5.92,1.83+.161*cos(t)*motion,cos(a)*5.92)
   focus += Vector3(.24,.061,-.129)
  "summit":
   focus += Vector3(1.061,.276,-.393)
   eye = at+Vector3(2.1+.49*sin(t*.38)*motion,2.29,5.67)
  "run":
   var grade:float = m.s.grade
   var turn:float = skier.roll*motion
   var speed := clampf(m.s.speed*.095,0.,1.)*motion
   var distance := 5.38+speed*.441
   camera.fov = 48.+speed*3.86+narrow*3.
   focus += Vector3(turn*.479,.18-grade*1.41,-2.49)
   eye = at+Vector3(-turn*.29-.147*m.s.x,3.101+grade*distance,distance)
  "result":
   focus += Vector3(.0,.064,0)
   eye = at+Vector3(1.61+.273*cos(t)*motion,1.74,-4.67)
 camera.position = eye
 camera.look_at(focus)
