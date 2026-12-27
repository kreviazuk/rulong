extends "res://scripts/features/lights/live_stage.gd"

const Brush = preload("builder.gd")
const Surface = preload("materials.gd")
const Vessel = preload("vessel.gd")
const Shore = preload("shore.gd")
const FIELD = Rect2(0,0,1000,500)
const PIXELS = [Vector2i(800,400), Vector2i(1200,600), Vector2i(1600,800)]
const DIVISIONS = [88,144,208]

var enamel
var water
var sky
var quality = -1
var last_mode = -1
var camera_course = 0.
var history = []
var trail_power = 0.
var previous_time = -1.
var last_position = Vector2.ZERO
var tow_side = 0.

func start(g):
 mount(g)
 begin("yacht",FIELD)
 camera.current = true
 camera.near = .036
 camera.far = 414.

func clear():
 super.clear()
 history.clear()
 quality = -1
 last_mode = -1
 tow_side = 0.
 trail_power = 0.
 previous_time = -1.
 enamel = null
 water = null
 sky = null

func _surface(key,geometry,material):
 var mesh = MeshInstance3D.new()
 mesh.mesh = geometry
 mesh.material_override = material
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(mesh)
 nodes[key] = mesh

func _build(boat):
 enamel = Surface.make(Surface.ENAMEL)
 sky = Surface.make(Surface.SKY)
 water = Surface.make(Surface.WATER)
 var dome = SphereMesh.new()
 dome.radius = 280.
 dome.height = 560.
 dome.radial_segments = 36
 dome.rings = 14
 _surface("sky",dome,sky)
 _surface("water",PlaneMesh.new(),water)
 var pier = boat.PIERS[0]
 var middle = pier.get_center()
 water.set_shader_parameter("berth",Vector4(middle.x,middle.y,pier.size.x*.5,pier.size.y*.5))
 water.set_shader_parameter("wreck",boat.WRECK)
 for i in 4:
  water.set_shader_parameter(["reef_a","reef_b","reef_c","reef_d"][i],boat.ROCKS[i])
 var p = Brush.new()
 p._primitives()
 p.mat = enamel
 Vessel.new().build(self,p)
 Shore.new().build(self,p,boat)
 finish(p)

func _quality(level):
 quality = level
 view.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
 var plane = nodes.water.mesh
 plane.size = Vector2(199.,182.)
 plane.subdivide_width = DIVISIONS[quality]
 plane.subdivide_depth = DIVISIONS[quality]
 nodes.perimeter.visibility_range_end = 96. if quality == 0 else 0.

func _fit():
 # Keep the HUD's 1000 x 500 reference area centred. Spend the same
 # pixel budget on the wider or taller image regardless of aspect ratio.
 var size = host.get_viewport().get_visible_rect().size
 if size.x <= 0. or size.y <= 0.:return
 rect = Rect2((FIELD.size-size)*.5,size)
 var scale_factor = sqrt(float(PIXELS[quality].x*PIXELS[quality].y)/size.x/size.y)
 var resolution = Vector2i((size*scale_factor).round())
 if view.size != resolution:view.size = resolution

func _wave(boat):
 var astern = Vector2(-sin(boat.heading),cos(boat.heading))
 var t = boat.clock
 if history.is_empty() or t < previous_time or last_position.distance_to(boat.pos) > 4.:
  history.assign([boat.pos,boat.pos,boat.pos])
  trail_power = 0.
 if t != previous_time:
  var delta = clampf(t-previous_time,0.,.1)
  trail_power = move_toward(trail_power,clampf(absf(boat.speed)/9.,0.,1.),delta*1.65)
  var follow = astern if boat.speed >= -.2 else -astern
  var contact = boat.pos
  for i in 3:
   var diff = history[i]-contact
   var length_m = clampf(absf(boat.speed)*.81,2.64,10.95)
   var dir = diff.normalized() if diff.length_squared() > .05 else follow
   if dir.dot(follow) < 0.:
    dir = follow
   dir = dir.lerp(follow,delta*(1. if i else 3.)).normalized()
   history[i] = contact + dir*length_m
   contact = history[i]
   follow = dir
 previous_time = t
 last_position = boat.pos
 water.set_shader_parameter("clock",t)
 water.set_shader_parameter("keel",Vector4(boat.pos.x,boat.pos.y,boat.height,trail_power))
 water.set_shader_parameter("astern",astern)
 water.set_shader_parameter("wake_a",history[0])
 water.set_shader_parameter("wake_b",history[1])
 water.set_shader_parameter("wake_c",history[2])
 for i in boat.BUOYS.size():
  var q = boat.BUOYS[i]
  nodes[i].position = Vector3(q.x,boat.wave(q,t),q.y)
  nodes[i].rotation.z = .093*sin(t*1.79+i)

func _animate(boat,info):
 var t = boat.clock
 var hull = nodes.boat
 hull.position = Vector3(boat.pos.x,boat.height,boat.pos.y)
 hull.rotation = Vector3(boat.pitch,-boat.heading,boat.roll)
 hull.visible = info.view != 3
 nodes.pilot.visible = info.view != 1
 nodes.wheel.rotation.z = -boat.rudder*2.52
 nodes.speed.rotation = Vector3(-.279,0,2.22-4.43*absf(boat.speed)/boat.MAX_SPEED)
 nodes.turn.rotation = Vector3(-.279,0,-boat.rudder*2.15)
 nodes.ensign.visible = info.owned
 nodes.guest.visible = info.rescued and info.phase not in ["moored","archive"]
 nodes.guest.rotation.z = .045*sin(t*2.)-boat.roll*.29
 var spray = clampf(maxf(boat.speed*.082,boat.impact*.148),0.,1.)
 for key in ["spray","foam"]:
  var node = nodes[key]
  node.visible = spray > .16 and quality > 0
  var s = 1. if key == "spray" else -1.
  node.scale = Vector3(s,maxf(.01,spray*(.91+.237*sin(t*13.+s))),.83+.147*cos(t*11.+s))
  node.position.z = .157*sin(t*17.+s)
 _rescue(boat,info)
 nodes.trawler.position.y = .19*sin(t*1.23)
 nodes.trawler.rotation.x = .003*cos(t*1.172)
 nodes.glints.visible = info.view == 3 and (info.mask & (1 << info.scan)) == 0
 if nodes.glints.visible:
  nodes.glints.position = nodes.wreck.position+Shore.RELICS[info.scan]+Vector3(0,.0,.137)
  nodes.glints.rotation.z = t*.687
  nodes.glints.scale = Vector3.ONE*(1.11+.156*sin(t*4.3))

func _rescue(boat,info):
 var swimmer = nodes.swimmer
 var hull = nodes.boat
 var ring = nodes.float
 var line = nodes.line
 swimmer.visible = not info.rescued
 line.visible = false
 ring.visible = not info.rescued and info.view != 3
 if info.rescued:return
 var t = boat.clock
 var at = Vector3(boat.RESCUE.x,0.,boat.RESCUE.y)
 var local = hull.to_local(at)
 # Lock the chosen gunwale as the ring leaves the boat. A wave can
 # otherwise flip the handhold across the deck during a bow-on tow.
 if info.progress <= 0. or tow_side == 0.:
  tow_side = 1. if local.x > 0. else -1.
 var side = tow_side
 var handhold = hull.to_global(Vector3(side*1.16,.862,clampf(local.z,-1.4,1.94)))
 var ladder = hull.to_global(Vector3(side*1.78,0.,clampf(local.z,-1.4,1.94)))
 var cast = smoothstep(.0,.33,info.progress)
 var tow = smoothstep(.34,.83,info.progress)
 var board = smoothstep(.83,1.,info.progress)
 # Tow at water level to the nearer gunwale, then climb aboard.
 var pt = at.lerp(ladder,tow)
 pt.y = boat.wave(Vector2(pt.x,pt.z),t)-.119
 swimmer.position = pt.lerp(nodes.guest.global_position,board)+Vector3.UP*sin(board*PI)*.724
 swimmer.rotation.y = atan2(boat.pos.x-pt.x,boat.pos.y-pt.z)+PI
 swimmer.rotation.z = .067*sin(2.42*t)
 nodes.arm.rotation.z = lerpf(-.784+.472*sin(t*6.75),-.201,cast)
 nodes.arm.rotation.x = -cast*1.17
 var start = hull.to_global(Vector3(-.403,1.055,2.142))
 ring.position = start.lerp(pt+Vector3.UP*.297,cast)+Vector3.UP*sin(PI*cast)*1.56
 ring.scale = Vector3.ONE*lerpf(.697,1.,cast)
 ring.rotation = hull.rotation.lerp(Vector3(.079*sin(t),0.,.038*cos(t)),cast)
 ring.visible = ring.visible and board < .47
 if ring.visible and cast > 0.:
  var tether = ring.position-handhold
  var distance = tether.length()
  line.visible = distance > .53
  if line.visible:
   line.position = handhold+tether*.5-tether.normalized()*.222
   line.quaternion = Quaternion(Vector3.UP,tether.normalized())
   line.scale = Vector3(1.,distance-.444,1.)

func _chase(boat):
 # Raise the boom near obstructions, rather than allowing it to pass
 # through the lighthouse or the broken mast when reversing.
 var offset = Vector3(0,0,10.14).rotated(Vector3.UP,-camera_course)
 var lift = 0.
 var target = nodes.boat.position+Vector3.UP*.792-offset*.452
 for island in boat.ROCKS:
  var center = Vector2(island.x,island.y)
  var distance = center.distance_to(boat.pos+Vector2(offset.x,offset.z))
  lift = maxf(lift,1.-smoothstep(island.z,island.z+4.,distance))
 var distance = boat.WRECK.distance_to(boat.pos+Vector2(offset.x,offset.z))
 lift = maxf(lift,1.-smoothstep(1.,5.,distance))
 var eye = nodes.boat.position+offset*(1.-lift*.8)+Vector3.UP*(5.61+lift*6.)
 return [eye,target]

func _frame(boat,info,dt):
 var mode = info.view
 var t = boat.clock
 var hull = nodes.boat
 var target = hull.position
 var eye = Vector3.ZERO
 var up = Vector3.UP
 if last_mode != mode or absf(angle_difference(camera_course,boat.heading)) > 1.42:
  camera_course = boat.heading
 camera_course = lerp_angle(camera_course,boat.heading,1.-exp(-dt*6.2))
 last_mode = mode
 camera.fov = 49.
 match mode:
  0:
   var chase = _chase(boat)
   eye = chase[0]
   target = chase[1]
   camera.fov = 51.+minf(6.,absf(boat.speed)*.43)
  1:
   eye = hull.to_global(Vector3(.43,2.064,.939))
   target = hull.to_global(Vector3(.43,1.152,-1.801))
   up = hull.basis.y
   camera.fov = 67.
  2:
   eye = hull.position+Vector3(0,22.,9.).rotated(Vector3.UP,-camera_course)
   target -= Vector3(0,0,3.).rotated(Vector3.UP,-camera_course)
   camera.fov = 55.
  3:
   var focus = Shore.RELICS[info.scan]
   target = nodes.wreck.position+focus
   var delta = [Vector3(.57,.237,1.86),Vector3(.018,1.64,.909),Vector3(.646,.538,1.686)][info.scan]
   var pitch = clampf(info.get("lift",0.),-.17,.35)
   var orbit = clampf(info.get("orbit",0.),-.78,.78)
   eye = target+delta.rotated(Vector3.RIGHT,-pitch).rotated(Vector3.UP,orbit)
   eye.x += .037*sin(t*.59)
   target.y -= .092
   camera.fov = 36.
  4:
   var offset = Vector3(7.09,3.66,-3.38).rotated(Vector3.UP,.122*sin(t*.596))
   target.y += .879
   eye = target+offset
   var left = Vector3(-offset.z,0,offset.x).normalized()
   target += left*2.047
   camera.fov = 41.
  5:
   var swimmer = nodes.swimmer.position
   var line = hull.position-Vector3(boat.RESCUE.x,0.,boat.RESCUE.y)
   line.y = 0.
   if line.length_squared() < 1.:line = Vector3.BACK
   var side = line.normalized().rotated(Vector3.UP,1.29)
   target = swimmer.lerp(hull.position,.23)+Vector3.UP*.693
   eye = target+side*5.47+Vector3.UP*2.89
   camera.fov = 42.
 if rect.size.y > FIELD.size.y:
  camera.fov = rad_to_deg(2.*atan(tan(deg_to_rad(camera.fov)*.5)*rect.size.y/FIELD.size.y))
 camera.position = eye
 camera.look_at(target,up)
 nodes.sky.position = eye

func sync(boat,info,dt):
 if not is_instance_valid(view):return
 if not enamel:_build(boat)
 if quality != info.quality:_quality(info.quality)
 _fit()
 for mat in [enamel,sky,water]:
  mat.set_shader_parameter("night",info.night)
 _wave(boat)
 _animate(boat,info)
 _frame(boat,info,dt)
 view.render_target_update_mode = SubViewport.UPDATE_ONCE
