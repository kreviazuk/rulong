extends Node3D

# Keep the street's silhouettes and metres, without another street, walkers,
# flight simulation or reflection viewport. Only render resources are shared.
const SEA=preload("res://assets/coast/bay33/pilot/art/sea.gdshader")
const Flow=preload("res://scripts/features/bay32/traffic/rules/flow.gd")
const Fleet=preload("res://scripts/features/bay32/traffic/art/fleet.gd")
const FEATURES=["Mainland","Island0","Island1","Island2","Island3","LanternQuay",
 "CoastHorizon","PineRange","SunPyramid","SummitFlag","Lookout","LanternBridge",
 "RibbonPier","SkyWheel","IslandPavilion","Beacon","Runway","AirportTerminal",
 "ControlTower","BayAir","BeachSets","FlowerGarden"]
const PLANTS=["tree_a","palm_a","palm_b"]
var cam:Camera3D
var quality:int
var hours:int
var blackout=false
var front=0
var sea:ShaderMaterial
var _bridge=Node3D.new()
var _flow=Flow.new()
var _fleet=Fleet.new()
var _elapsed=0.
var _ground={}
var _batches={}

func build(street,level:int,lens:Camera3D):
 quality=level
 cam=lens
 hours=clampi(street.hours,0,2)
 _light(street)
 _water(street)
 _seawall()
 _bridge.name="Overpass"
 add_child(_bridge)
 _flow.reset()
 # Both directions retain the street's lane geometry and object IDs. Keep
 # a lighter selection of coaches, vans and cars on this separate clock.
 _flow.cars=_flow.cars.filter(func(car):return car.id in [0,2,4,6,8,10,12,13])
 _fleet.build(_bridge,_flow.cars)
 _bridge.visible=false
 for key in FEATURES:
  var origin=street.get_node_or_null(key)
  if origin:_landmark(origin,Transform3D.IDENTITY,key)
 # Read all five deck poses. Godot assigns generated names after the first.
 var spans=[]
 for link in street.district.bay.SPANS:spans.append((link[0]+link[1])*.5)
 var foliage={}
 for key in PLANTS:
  for option in [key,"far_"+key]:
   if street.library.has(option):foliage[street.library[option]]=street.library["far_"+key]
 var boats=street.library.get("sailboat")
 for child in street.get_children():
  if child is MeshInstance3D:
   if foliage.has(child.mesh):
    _instance(foliage[child.mesh],child.transform,child.material_override)
   elif child.mesh==boats:
    _instance(boats,child.transform,child.material_override)
   elif child.mesh is PlaneMesh and child.mesh.size.y==426.:
    _landmark(child,Transform3D.IDENTITY,"Avenue")
  elif child is MultiMeshInstance3D:
   var at=Vector2(child.position.x,child.position.z)
   if at in spans:_landmark(child,Transform3D.IDENTITY,"Span")
  elif String(child.name).begins_with("QuayBooth"):
   _landmark(child,Transform3D.IDENTITY,"Booth")
 for row in street.district.buildings:
  var house=row[1]
  _instance(house.mesh,house.transform,house.material_override)
 _finish()
 _ground.clear()

func traffic(dt:float):
 _elapsed+=dt
 var radius=154. if quality==0 else 206.
 var gap=Flow.DECK-cam.position
 # Catch up analytically when the deck is close and ahead of the lens.
 _bridge.visible=gap.length_squared()<radius*radius and gap.dot(cam.basis.z)<71.
 if not _bridge.visible:return
 _flow.advance(_elapsed)
 _elapsed=0.
 _fleet.sync(_flow.cars,[0.,.55,1.][hours],0.,quality)

func _light(street):
 var env:Environment=street.env.duplicate()
 env.fog_density=[.00135,.00225,.0025][hours]
 env.fog_light_color=Color(["9fc7e2","f3988d","54528f"][hours])
 env.adjustment_contrast=1.105
 env.adjustment_saturation=1.18
 env.ambient_light_energy=[.27,.36,.36][hours]
 env.tonemap_exposure=[.69,.84,1.06][hours]
 cam.environment=env
 var sun=DirectionalLight3D.new()
 add_child(sun)
 sun.basis=street.sun.basis
 sun.light_color=street.sun.light_color
 sun.light_energy=[1.08,1.16,.48][hours]
 sun.shadow_enabled=quality>0
 sun.shadow_opacity=.69
 sun.shadow_bias=.04
 sun.shadow_normal_bias=1.25
 sun.shadow_blur=1.7
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_split_1=.20
 sun.directional_shadow_max_distance=78. if quality==1 else 115.
 var fill=DirectionalLight3D.new()
 fill.light_color=Color("b6e1ff")
 fill.light_energy=.09
 fill.light_specular=.05
 fill.rotation_degrees=Vector3(-34,125,0)
 add_child(fill)

# The walking scene extends the avenue past the far clip of its camera.
# End the flying version just beyond the last junction on each side.
func _seawall():
 var wall=MeshInstance3D.new()
 wall.name="Promenade"
 wall.mesh=BoxMesh.new()
 wall.mesh.size=Vector3(23.8,1.34,162.)
 wall.position=Vector3(2.1,-.685,-37.)
 var stone=StandardMaterial3D.new()
 stone.albedo_color=Color("8a847a")
 wall.material_override=stone
 wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(wall)
 # Rounded boardwalk stops with safety rails and striped end blocks.
 var rail=preload("res://scripts/features/coast_batch.gd").new()
 for end in [-1.,1.]:
  var lip=Vector3(2.1,.14,-37.+80.*end)
  rail._piece(lip,Vector3(23.8,.28,2.4),"b3a284")
  for i in 18:
   var post=lip+Vector3(1.33*(i-8.5),.54,0.)
   rail._piece(post,Vector3(.13,1.02,.13),"214760")
   rail._piece(post+Vector3.UP*.51,Vector3(.18,.08,.18),"ffca66")
  for i in 2:
   rail._piece(lip+Vector3.UP*(.59+.36*i),Vector3(23.,.088,.083),"26647b")
  for i in 16:
   rail._piece(lip+Vector3(-8.1+.8*i,.39,-.72*end),Vector3(.80,.51,.32),"f59550" if i%2 else "fff4d6")
  for i in 12:
   rail._piece(lip+Vector3(-7.6+i,.023,-3.6*end),Vector3(.55,.04,1.6),"f7ebc6")
 var ends=MultiMeshInstance3D.new()
 ends.multimesh=rail._mesh(rail.cube)
 var tones=StandardMaterial3D.new()
 tones.vertex_color_use_as_albedo=true
 ends.material_override=tones
 ends.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ends)

func _water(street):
 var span=PlaneMesh.new()
 span.size=Vector2(2300,2300)
 var ocean=MeshInstance3D.new()
 ocean.name="TidalShelf"
 ocean.position.y=-.84
 ocean.mesh=span
 sea=ShaderMaterial.new()
 sea.shader=SEA
 sea.set_shader_parameter("grain",street.textures.grain)
 sea.set_shader_parameter("hour",hours)
 sea.set_shader_parameter("sun_dir",street.sun.basis.z)
 ocean.material_override=sea
 ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ocean)

# Flatten named groups in world space. Never inherit the street lens' current
# visibility (an occluded house or beacon still has to be seen from above).
func _landmark(part,parent:Transform3D,key:String):
 if not part is Node3D:return
 var pose=parent*part.transform
 var copy
 if part is MeshInstance3D and not part.mesh is TextMesh:
  copy=MeshInstance3D.new()
  copy.mesh=part.mesh
  if key=="Avenue":
   copy.mesh=part.mesh.duplicate()
   copy.mesh.size=Vector2(part.mesh.size.x,162.)
   pose.origin.z=-37.
 elif part is MultiMeshInstance3D:
  if key=="PineRange" and String(part.name).begins_with("Flowers"):return
  copy=MultiMeshInstance3D.new()
  copy.multimesh=part.multimesh
 if copy:
  copy.name=part.name
  copy.transform=pose
  var material=part.material_override
  if material is ShaderMaterial and material.shader.resource_path=="res://assets/coast/ground.gdshader":
   if not _ground.has(material):
    var dry=material.duplicate()
    dry.set_shader_parameter("planar",null)
    dry.set_shader_parameter("use_mirror",false)
    dry.set_shader_parameter("footprint",Vector2(10000,10000))
    _ground[material]=dry
   material=_ground[material]
  copy.material_override=material
  copy.cast_shadow=part.cast_shadow
  if key in ["FlowerGarden","BeachSets","Booth"]:copy.visibility_range_end=[74.,113.,159.][quality]
  if key in ["Runway","Span","CoastHorizon","SkyWheel","PineRange","Booth"]:
   copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(copy)
 for child in part.get_children():_landmark(child,pose,key)

func _instance(mesh,pose,material):
 if not _batches.has(mesh):_batches[mesh]=[material,[]]
 _batches[mesh][1].append(pose)

func _finish():
 for mesh in _batches:
  var group=_batches[mesh]
  var bank=MultiMesh.new()
  bank.transform_format=MultiMesh.TRANSFORM_3D
  bank.mesh=mesh
  bank.instance_count=group[1].size()
  for i in bank.instance_count:bank.set_instance_transform(i,group[1][i])
  var layer=MultiMeshInstance3D.new()
  layer.multimesh=bank
  layer.material_override=group[0]
  layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(layer)
 _batches.clear()
