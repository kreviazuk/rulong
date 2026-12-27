extends RefCounted

const Forms = preload("forms.gd")
const Boats = preload("boats.gd")
const Haven = preload("haven.gd")
const HAZE = [Color("e7f8f6"),Color("bad0d5"),Color("444c79")]
const CHART = [320.,400.,480.]
const SPACING = [2.,1.6,1.25]

var camera: Camera3D
var _scene: Node3D
var _sun: DirectionalLight3D
var _sky: MeshInstance3D
var _water: MeshInstance3D
var _craft: MeshInstance3D
var _helm: MeshInstance3D
var _look: MeshInstance3D
var _lamp: MeshInstance3D
var _beam: MeshInstance3D
var _skiffs: Array = []
var _markers: Array = []
var _fans: Array = []
var _shapes
var _yard = Boats.new()
var _line: MultiMeshInstance3D
var _spray: MultiMeshInstance3D
var _quality := 0
var _weather := -1
var _time := 0.
var _wake := 1.

func mount(view:SubViewport,quality:int):
 release()
 _quality = clampi(quality,0,2)
 _scene = Node3D.new()
 _scene.name = "RescueBay"
 view.add_child(_scene)
 camera = Camera3D.new()
 camera.near = .09
 camera.far = 520.
 _scene.add_child(camera)
 camera.current = true
 _shapes = Forms.new()
 _horizon()
 var coast = Haven.new()
 _fans = coast.build(_shapes,_scene)
 for s in [-1,1]:
  coast.marker(_shapes,s)
  var marker = _shapes.finish(_scene,"PortMark")
  marker.position = Vector3(s*9.67,0.,-2.54)
  _markers.append(marker)
  var copy = marker.duplicate()
  copy.position.z = 3.32
  _scene.add_child(copy)
  _markers.append(copy)
 _launch()
 _effects()

func _surface(parent,mesh,shader):
 var node := MeshInstance3D.new()
 node.mesh = mesh
 var mat := ShaderMaterial.new()
 mat.shader = shader
 node.material_override = mat
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func _horizon():
 var env := Environment.new()
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 camera.environment = env
 _sun = DirectionalLight3D.new()
 _sun.rotation_degrees = Vector3(-47.,-35.,0.)
 _sun.shadow_enabled = _quality>0
 _sun.shadow_opacity = .5
 _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 _sun.directional_shadow_max_distance = 25.
 _sun.shadow_normal_bias = 1.25
 _scene.add_child(_sun)
 var dome := SphereMesh.new()
 dome.radius = 450.
 dome.height = 900.
 _sky = _surface(_scene,dome,preload("res://assets/coast/bay34/rescue/art/sky.gdshader"))
 var ocean := PlaneMesh.new()
 ocean.size = Vector2.ONE*CHART[_quality]
 ocean.subdivide_width = int(CHART[_quality]/SPACING[_quality])-1
 ocean.subdivide_depth = ocean.subdivide_width
 _water = _surface(_scene,ocean,preload("res://assets/coast/bay34/rescue/art/water.gdshader"))
 _water.extra_cull_margin = 1.

func _launch():
 var b = _shapes
 _yard.launch(b)
 _craft = b.finish(_scene,"RescueBoat")
 _yard.body(b,false)
 var pilot = b.finish(_craft,"Pilot")
 pilot.position = Vector3(-.18,.85,.38)
 _yard.head(b,false)
 _look = b.finish(pilot,"Headset")
 _look.position = Vector3(0,.421,-.045)
 _yard.wheel(b)
 _helm = b.finish(_craft,"Wheel")
 _helm.position = Vector3(-.18,1.127,-.16)
 _yard.searchlight(b)
 _lamp = b.finish(_craft,"Searchlight")
 _lamp.position = Vector3(.514,1.615,-.734)
 var cone := CylinderMesh.new()
 cone.height = 12.
 cone.top_radius = .11
 cone.bottom_radius = 3.02
 cone.radial_segments = 20
 cone.rings = 0
 _beam = _surface(_lamp,cone,preload("res://assets/coast/bay34/rescue/art/beam.gdshader"))
 _beam.rotation.x = PI*.5
 _beam.position = Vector3(0,.156,-6.21)

func _make_skiff(spec):
 var b = _shapes
 _yard.skiff(b,spec.color,spec.lamp)
 var boat = b.finish(_scene,"Skiff")
 _yard.body(b,true)
 var guest = b.finish(boat,"Caller")
 guest.position = Vector3(0,.641,.381)
 _yard.head(b,true)
 var face = b.finish(guest,"Cap")
 face.position = Vector3(0,.416,-.017)
 _yard.wave_arm(b)
 var arm = b.finish(guest,"Wave")
 arm.position = Vector3(.197,.335,0.)
 # A dark collar keeps the count readable against a pale sky.
 var lamps = []
 for i in spec.lamp:
  var x = .67*(i-(spec.lamp-1)*.5)
  b.oval(0,0,0,.216,.216,.216,"ffee8311")
  var bulb = b.finish(boat,"Signal",false)
  bulb.position = Vector3(x,2.594,1.208)
  lamps.append(bulb)
 _skiffs.append({"boat":boat,"arm":arm,"face":face,"lamps":lamps})

func _conditions(s):
 _weather = s.mission
 for entry in _skiffs:
  entry.boat.free()
 _skiffs.clear()
 for spec in s.boats:
  _make_skiff(spec)
 for mat in [_shapes.paint,_sky.material_override,_water.material_override]:
  mat.set_shader_parameter("haze",Vector3(HAZE[_weather].r,HAZE[_weather].g,HAZE[_weather].b))
  mat.set_shader_parameter("mist",1. if _weather==1 else 0.)
  mat.set_shader_parameter("night",1. if _weather==2 else 0.)
 camera.environment.ambient_light_color = [Color("fff5e7"),Color("e6f2ff"),Color("abb4fa")][_weather]
 camera.environment.ambient_light_energy = [.595,.69,.48][_weather]
 _sun.light_energy = [.62,.394,.423][_weather]
 _sun.light_color = [Color("fff0d8"),Color("f6ffff"),Color("c0d9ff")][_weather]
 _beam.visible = _weather!=0

func _instances(mesh,capacity,color):
 var item := MultiMeshInstance3D.new()
 var mm := MultiMesh.new()
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.mesh = mesh
 mm.instance_count = capacity
 mm.visible_instance_count = 0
 item.multimesh = mm
 var mat := StandardMaterial3D.new()
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color = Color(color)
 item.material_override = mat
 item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _scene.add_child(item)
 return item

func _effects():
 var tube := CylinderMesh.new()
 tube.top_radius = .052
 tube.bottom_radius = .052
 tube.height = 1.
 tube.radial_segments = 7
 tube.rings = 0
 _line = _instances(tube,24,"ffdc62")
 var bead := SphereMesh.new()
 bead.radius = 1.
 bead.height = 2.
 bead.radial_segments = 6
 bead.rings = 2
 _spray = _instances(bead,[24,64,96][_quality],"c7f9ff")

func _wave(x,z):
 var t = _time
 return (.089*sin(x*.39+z*.63+t*1.27)+.058*sin(x*.73-z*.34-t*1.93)+.034*sin(x*.23+z*1.24+t*2.12))*[1.,1.31,1.51][_weather]

func _float(node,p,yaw,lean,lift):
 var y = _wave(p.x,p.y)
 var axis = Vector2.UP.rotated(yaw)
 var a = p+axis
 var b = p-axis
 var c = p+axis.orthogonal()
 var pitch = (_wave(a.x,a.y)-_wave(b.x,b.y))*.42
 var roll = (_wave(c.x,c.y)-y)*.64
 node.position = Vector3(p.x,y+lift*.084,p.y)
 node.rotation = Vector3(pitch+lift*.082,-yaw,roll-lean*.127)

func _motion(s,steer,rear):
 var power = _wake*clampf(absf(s.speed)/9.,0.,1.)
 _float(_craft,s.pos,s.yaw,steer*power,power)
 _look.rotation = Vector3(.035*sin(_time*2.),-.47*steer+(.84 if rear else .083*sin(_time*1.1)),.061*steer)
 _helm.rotation = Vector3(-.413,0,-1.79*steer)
 _lamp.rotation = Vector3(-.187,.345*sin(_time*1.19)-.283*steer,0.)
 for node in _markers:
  var p = node.position
  node.position.y = _wave(p.x,p.z)
  node.rotation.z = sin(_time*2.+p.z)*.061
 for rotor in _fans:
  rotor.rotation.x = _time*.281+rotor.position.z
 for i in _skiffs.size():
  var spec = s.boats[i]
  var unit = _skiffs[i]
  var towing = i==s.target and s.towing
  _float(unit.boat,spec.pos,spec.yaw,0.,power*.76 if towing else 0.)
  unit.arm.rotation.z = -1.814 if towing and not s.done else sin(_time*5.+i)*.54-.07
  unit.face.rotation = Vector3(.08*sin(3.*_time),.181*sin(_time*2.+i),.03)
  var distance = s.pos.distance_to(spec.pos)
  var scale_up = maxf(1.,distance*.031)
  # Repeat the radio's flash group, separated by a longer quiet beat.
  var beat = fmod(_time,3.)
  var on = beat < spec.lamp*.54 and fmod(beat,.54)<.318
  var facing = Vector2.UP.rotated(spec.yaw).angle_to(s.pos-spec.pos)
  for j in unit.lamps.size():
   var bulb = unit.lamps[j]
   var x = .67*(j-(spec.lamp-1)*.5)*scale_up
   var offset = Vector2(x,0.).rotated(facing)
   bulb.position = Vector3(offset.x,2.594+.226*(scale_up-1.),1.208+offset.y)
   bulb.scale = Vector3.ONE*scale_up*(1.13 if on else .686)

func _sea(s):
 var speed = _wake*clampf(absf(s.speed)/7.,0.,1.)
 var target = s.boats[s.target]
 var flow = _wake*clampf(target.get("speed",0.)/5.,0.,1.) if s.towing else 0.
 var mat = _water.material_override
 _water.position = Vector3(s.pos.x,0,s.pos.y).snapped(Vector3.ONE*SPACING[_quality])
 mat.set_shader_parameter("clock",_time)
 mat.set_shader_parameter("yacht",Vector4(s.pos.x,s.pos.y,-sin(s.yaw),cos(s.yaw)))
 mat.set_shader_parameter("skiff",Vector4(target.pos.x,target.pos.y,-sin(target.yaw),cos(target.yaw)))
 mat.set_shader_parameter("second",s.boats[(s.target+1)%3].pos)
 mat.set_shader_parameter("third",s.boats[(s.target+2)%3].pos)
 mat.set_shader_parameter("wakes",Vector2(speed,flow))
 mat.set_shader_parameter("search",Vector2.UP.rotated(s.yaw-_lamp.rotation.y))
 mat.set_shader_parameter("home",1. if s.towing else 0.)
 mat.set_shader_parameter("radius",float(s.radius))
 var count = 0
 var mm = _spray.multimesh
 for k in 2:
  var intensity = speed if k==0 else flow
  if intensity<.044:
   continue
  var hull = _craft if k==0 else _skiffs[s.target].boat
  for j in int(mm.instance_count*(.75 if k==0 else .25)):
   var phase = fmod(_time*(1.53+.015*j)+j*.613,1.)
   var p = Vector3((1.+phase*(.67+.38*sin(j*2.16)))*(1. if j%2 else -1.),
    .07+phase*(1.-phase)*intensity*(1.8+1.08*sin(j*.785)),j%3-1.+phase*3.)
   var r = intensity*(.023+.046*phase)
   var at = hull.transform*(p if k==0 else p*.762)
   mm.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3(r,r*1.37,r)),at))
   count+=1
 mm.visible_instance_count = count

func _rope(s):
 _line.visible = s.towing
 if not s.towing:
  return
 var boat = _skiffs[s.target].boat
 var start = _craft.transform*Vector3(0,.79,1.98)
 var end = boat.transform*Vector3(0,.73,-1.53)
 var local = _craft.transform.affine_inverse()*end
 var guides = [start]
 # A line hooked forward of the transom must pay around the gunwale
 # until the tug has swung around and the towed boat falls astern.
 if local.z<1.85:
  var side = 1. if local.x>=0. else -1.
  guides.append(_craft.transform*Vector3(1.10*side,.79,1.795))
  if absf(local.x)<1.1 or local.z<-.84:
   guides.append(_craft.transform*Vector3(1.128*side,.792,-1.47))
  if absf(local.x)<1.1 and local.z<-1.6:
   guides.append(_craft.transform*Vector3(.71*side,.954,-2.293))
 var from = guides.back()
 var count = _line.multimesh.instance_count
 var sections = count+1-guides.size()
 for i in range(1,sections+1):
  var f = float(i)/sections
  var p = from.lerp(end,f)
  var bow = 4.*f*(1.-f)*(1.-s.tension)
  p.y = maxf(_wave(p.x,p.z)+.042,p.y-bow*.934)
  p.x += bow*.132*sin(_time*2.+f*PI)
  guides.append(p)
 _line.material_override.albedo_color = Color("ff643b") if s.tension>=.8 else Color("ffdc62")
 for i in count:
  var v = guides[i+1]-guides[i]
  var basis = Basis(Quaternion(Vector3.UP,v.normalized())) if v.length_squared()>.000001 else Basis.IDENTITY
  _line.multimesh.set_instance_transform(i,Transform3D(basis.scaled_local(Vector3(1,v.length()+.018,1)),guides[i]+v*.5))
 _line.multimesh.visible_instance_count = count

# Fit both hulls to the open left part of the review screen, even on
# a broadside arrival with the tug angled sharply across the towline.
func _review(boat,ratio):
 var axis = _craft.position-boat.position
 axis.y = 0.
 axis = axis.normalized()
 var back = (axis*.55+Vector3.UP.cross(axis)*.78+Vector3.UP*.53).normalized()
 var axes = Basis.looking_at(-back)
 var center = _craft.position.lerp(boat.position,.45)
 center.y = 1.
 var height = 2.*tan(deg_to_rad(camera.fov*.5))
 var width = height*ratio
 var low = INF
 var high = -INF
 var depth = 0.
 for hull in [_craft,boat]:
  var half = Vector3(1.06,1.33,2.61) if hull==_craft else Vector3(1.09,1.44,1.98)
  var p = hull.position
  var level = Transform3D(Basis(Vector3.UP,hull.rotation.y),Vector3(p.x,0,p.z))
  var lens = Transform3D(axes,center).affine_inverse()*level
  for i in 8:
   var local = Vector3(half.x if i&1 else -half.x,half.y*2. if i&2 else 0.,half.z if i&4 else -half.z)
   var at = lens*local
   # Projected x = .5 + (at.x - lateral) / (width * (depth - at.z)).
   low = minf(low,at.x-.47*width*at.z)
   high = maxf(high,at.x+.061*width*at.z)
   depth = maxf(depth,at.z+absf(at.y)/(height*(.34 if at.y>0 else .407)))
 depth = maxf(depth,(high-low)/(.531*width))
 var lateral = (low+high+.409*width*depth)*.5
 camera.transform = Transform3D(axes,center+back*depth+axes.x*lateral)

func _frame(s,mode,rear):
 var p = Vector3(s.pos.x,0,s.pos.y)
 var yaw = Basis(Vector3.UP,-s.yaw)
 var dest
 var offset
 var size = camera.get_viewport().size
 var ratio = float(size.x)/maxi(1,size.y)
 camera.fov = 52.
 if mode!="sail":
  camera.fov = 41.
  if mode=="review":
   _review(_skiffs[s.target].boat,ratio)
   _sky.position = camera.position
   return
  dest = p+Vector3.UP*1.024
  offset = yaw*Vector3(-4.93,2.38,-4.18+.268*sin(_time*.313))
  offset *= maxf(1.,2.04/ratio)*1.056
  dest += Vector3.UP.cross(offset).normalized()*offset.length()*tan(deg_to_rad(camera.fov*.5))*ratio*.384
 elif rear and s.towing:
  var target = _skiffs[s.target].boat.position
  dest = p.lerp(target,.472)+Vector3.UP*.49
  var span = (p-target).normalized()
  var right = Vector3.UP.cross(span)
  offset = span*6.61 + right*5.39+Vector3.UP*4.539
  offset *= maxf(1.24,1.92/ratio)
 elif rear:
  dest = p+Vector3.UP*.997+yaw*Vector3(0,0,2.)
  offset = yaw*Vector3(2.11,3.15,-8.67)
 else:
  var power = clampf(absf(s.speed)/10.,0.,1.)
  dest = p+Vector3.UP*.944+yaw*Vector3(0,0,-2.024)
  offset = yaw*Vector3(1.13,3.77+.31*power,10.91+power*.684)
 camera.position = dest+offset
 camera.look_at(dest)
 _sky.position = camera.position

func sync(s:Dictionary,mode:String,rear:bool,steer:float,dt:float):
 if not is_instance_valid(_scene):
  return
 if s.mission!=_weather:
  _conditions(s)
 _time += dt
 _wake = move_toward(_wake,0.,dt*1.42) if s.done else 1.
 _motion(s,steer,rear or mode!="sail")
 _sea(s)
 _rope(s)
 _frame(s,mode,rear)

func release():
 if is_instance_valid(_scene):
  _scene.free()
 _scene = null
 camera = null
 _skiffs.clear()
 _markers.clear()
 _fans.clear()
 _shapes = null
 _weather = -1
 _time = 0.
