extends Node3D

# A read-only diorama. Flatten visible geometry, never copy the street's cameras,
# walkers, navigation, clock or reflection viewport into the flight world.
const SKY=preload("res://assets/coast/bay34/balloon/art/dawn.gdshader")
const WATER=preload("res://assets/coast/bay34/balloon/art/water.gdshader")
const MEADOW=preload("res://assets/coast/bay34/balloon/art/meadow.gdshader")
const PARTS=["Mainland","Island0","Island1","Island2","Island3","LanternQuay",
 "CoastHorizon","PineRange","SunPyramid","SummitFlag","Lookout","LanternBridge",
 "RibbonPier","QuayGateway","SkyWheel","Beacon","Runway",
 "AirportTerminal","ControlTower","BayAir","BeachSets","FlowerGarden"]
var sky=ShaderMaterial.new()
var sea=ShaderMaterial.new()
var field=MeshInstance3D.new()
var sun=DirectionalLight3D.new()
var env:Environment
var level:int
var _copies={}
var _batches={}

func build(street,quality:int,cam:Camera3D):
 level=quality
 _light(street,cam)
 _ground(street)
 for key in PARTS:
  var root=street.get_node_or_null(key)
  if root:_copy(root,Transform3D.IDENTITY,key)
 var decks=[]
 for span in street.district.bay.SPANS:decks.append((span[0]+span[1])*.5)
 var plants={}
 for tree in ["tree_a","palm_a","palm_b","coastal_bush"]:
  if not street.library.has("far_"+tree):continue
  for key in [tree,"far_"+tree]:
   if street.library.has(key):plants[street.library[key]]=street.library["far_"+tree]
 for child in street.get_children():
  if child is MultiMeshInstance3D and Vector2(child.position.x,child.position.z) in decks:
   _copy(child,Transform3D.IDENTITY,"Span")
  elif child is MeshInstance3D:
   if child.mesh is PlaneMesh and child.mesh.size.y==426.:
    _copy(child,Transform3D.IDENTITY,"Avenue")
   elif plants.has(child.mesh):
    var p=Vector2(child.position.x,child.position.z)
    # The western and eastern trees frame the clearing, the two southern
    # trunks would overlap the marked lawn. Keep the approach unobstructed.
    if p.distance_to(Vector2(-63,-50.5))>6.:
     _batch(plants[child.mesh],child)
   elif child.mesh==street.library.get("sailboat"):_batch(child.mesh,child)
  elif String(child.name).begins_with("QuayBooth"):
   _copy(child,Transform3D.IDENTITY,"Booth")
 for entry in street.district.buildings:_batch(entry[1].mesh,entry[1])
 for mesh in _batches:
  var row=_batches[mesh]
  var group=MultiMeshInstance3D.new()
  var pack=MultiMesh.new()
  pack.transform_format=MultiMesh.TRANSFORM_3D
  pack.mesh=mesh
  pack.instance_count=row.poses.size()
  for i in pack.instance_count:pack.set_instance_transform(i,row.poses[i])
  group.multimesh=pack
  group.material_override=row.mat
  group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(group)
 _batches.clear()

func _batch(mesh,source):
 if not _batches.has(mesh):_batches[mesh]={"poses":[],"mat":paint(source.material_override)}
 _batches[mesh].poses.append(source.transform)

func paint(source):
 if not source is ShaderMaterial:return source
 if not _copies.has(source):
  var local=source.duplicate()
  if local.shader.resource_path=="res://assets/coast/ground.gdshader":
   local.set_shader_parameter("planar",null)
   local.set_shader_parameter("use_mirror",false)
   local.set_shader_parameter("humidity",.04)
   local.set_shader_parameter("footprint",Vector2(10000,10000))
  _copies[source]=local
 return _copies[source]

func _copy(node,parent:Transform3D,key:String):
 if not node is Node3D:return
 var pose=parent*node.transform
 var item
 if node is MeshInstance3D and not node.mesh is TextMesh:
  item=MeshInstance3D.new()
  item.mesh=node.mesh
  if key=="Avenue":
   item.mesh=node.mesh.duplicate()
   item.mesh.size=Vector2(node.mesh.size.x,162.)
   pose.origin.z=-37.
 elif node is MultiMeshInstance3D:
  if key=="PineRange" and String(node.name).begins_with("Flowers"):return
  item=MultiMeshInstance3D.new()
  item.multimesh=node.multimesh
 if item:
  item.transform=pose
  item.material_override=paint(node.material_override)
  if key not in ["Beacon","ControlTower","SunPyramid"]:
   item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if key in ["BeachSets","Booth","FlowerGarden"]:item.visibility_range_end=[66.,93.,145.][level]
  add_child(item)
 for child in node.get_children():_copy(child,pose,key)

func _ground(street):
 var ocean=MeshInstance3D.new()
 ocean.mesh=PlaneMesh.new()
 ocean.mesh.size=Vector2(2050,2050)
 ocean.position.y=-.84
 sea.shader=WATER
 sea.set_shader_parameter("grain",street.textures.grain)
 ocean.material_override=sea
 ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ocean)
 var wall=MeshInstance3D.new()
 wall.mesh=BoxMesh.new()
 wall.mesh.size=Vector3(23.8,1.34,162.)
 wall.position=Vector3(2.1,-.685,-37.)
 wall.material_override=StandardMaterial3D.new()
 wall.material_override.albedo_color=Color("927862")
 add_child(wall)
 field.mesh=CylinderMesh.new()
 field.mesh.height=1.
 field.mesh.radial_segments=72
 field.name="FlowerLawn"
 field.material_override=ShaderMaterial.new()
 field.material_override.shader=MEADOW
 field.material_override.set_shader_parameter("grain",street.textures.grain)
 add_child(field)

func _light(street,cam):
 env=street.env.duplicate()
 env.sky=Sky.new()
 env.sky.radiance_size=Sky.RADIANCE_SIZE_64
 sky.shader=SKY
 sky.set_shader_parameter("clouds",load("res://assets/coast/sky1.res"))
 sky.set_shader_parameter("compat",RenderingServer.get_current_rendering_method()=="gl_compatibility")
 env.sky.sky_material=sky
 env.adjustment_contrast=1.09
 env.adjustment_saturation=1.16
 env.fog_density=.00188
 env.fog_sky_affect=0.
 cam.environment=env
 add_child(sun)
 sun.shadow_enabled=level>0
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_split_1=.31
 sun.directional_shadow_max_distance=63.
 sun.shadow_opacity=.59
 sun.shadow_bias=.05
 sun.shadow_blur=2.
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-37,146,0)
 fill.light_energy=.23
 fill.light_color=Color("ddeaff")
 fill.light_specular=.08
 add_child(fill)

func set_dusk(dusk:bool):
 var direction=Vector3(-.82,.14,.64) if dusk else Vector3(.69,.18,.93)
 direction=direction.normalized()
 for material in [sky,sea]:
  material.set_shader_parameter("dusk",float(dusk))
  material.set_shader_parameter("sun_dir",direction)
 sun.look_at(-Vector3(direction.x,.73,direction.z),Vector3.UP)
 sun.light_color=Color("ff9d6c" if dusk else "ffddb1")
 sun.light_energy=1.27 if dusk else 1.36
 env.fog_light_color=Color("f9978c" if dusk else "ffd1aa")
 env.fog_light_energy=.71 if dusk else .87
 env.ambient_light_color=Color("ddb2cd" if dusk else "dee6ff")
 env.ambient_light_energy=.35 if dusk else .29
 env.tonemap_exposure=.91 if dusk else .78
 for mat in _copies.values():
  mat.set_shader_parameter("hour",int(dusk))
  if mat.shader.resource_path=="res://assets/coast/vista.gdshader":
   mat.set_shader_parameter("sun_dir",sun.basis.z)
   mat.set_shader_parameter("weather",0)
   mat.set_shader_parameter("blackout",false)

func sync(pad:Vector2,radius:float,time:float):
 field.position=Vector3(pad.x,-.34,pad.y)
 field.scale=Vector3(radius*2.,1.,radius*2.)
 sea.set_shader_parameter("seconds",time)
