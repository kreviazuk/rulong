extends RefCounted

# Each species uses one shared material. No material or mesh is recreated on
# clock ticks, and imported GLBs keep their original materials for other scenes.
const LEAVES=preload("res://scripts/features/canopy_trees.gdshader")
const GROUND=preload("res://scripts/features/canopy_ground.gdshader")
const WATER=preload("res://scripts/features/canopy_water.gdshader")
const RIPPLE=preload("res://scripts/features/canopy_ripple.gdshader")
const PALETTES={
 "lime":["2a5135","50833d","a5bf5d"],
 "maple":["b52b22","f35b23","ffb02d"],
 "amber":["b45311","ee9523","ffcf45"],
 "pink":["8c4a58","da8792","ffcebb"],
 "peach":["a95353","ed9988","ffe0ba"],
 "cedar":["194036","36664e","7ea655"],
 "fern":["1c4d39","457844","8bb45a"],
 "mist":["24536b","34758b","86c5d2"],
}
const SPECIES={
 "tree0":["lime","fern","amber","mist"],
 "tree1":["peach","lime","maple","mist"],
 "tree2":["fern","cedar","amber","mist"],
 "tree3":["pink","fern","maple","mist"],
 "tree4":["cedar","cedar","cedar","cedar"],
 "hedge":["lime","fern","amber","cedar"],
}
var crowns={}
var materials={}
var footprint=PlaneMesh.new()
var ripple=ShaderMaterial.new()
var current=-1

func _init(grain=null):
 ripple.shader=RIPPLE
 footprint.material=ripple
 footprint.size=Vector2(5.7,3.4)
 for key in SPECIES:
  var plant=ShaderMaterial.new()
  plant.shader=LEAVES
  plant.set_shader_parameter("grain",grain)
  plant.set_shader_parameter("hedge",key=="hedge")
  plant.set_shader_parameter("pine",key=="tree4")
  materials[key]=plant
 for key in ["island","lagoon"]:
  var ground=ShaderMaterial.new()
  ground.shader=WATER if key=="lagoon" else GROUND
  if key=="island":ground.set_shader_parameter("grain",grain)
  materials[key]=ground
 apply(0,"",0.,0.)

func attach(key,obj):
 if key=="sailboat":
  var ring=MeshInstance3D.new()
  ring.mesh=footprint
  ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.add_child(ring)
  return
 if not materials.has(key):return
 for mesh in obj.find_children("*","MeshInstance3D",true,false):
  mesh.material_override=materials[key]
  if SPECIES.has(key) and key!="tree4":
   if not crowns.has(key):crowns[key]=_crown(mesh.mesh,key)
   mesh.mesh=crowns[key]

func apply(season:int,weather:String,night:float,wind:float):
 for key in SPECIES:
  var plant=materials[key]
  if current!=season:
   var colors=PALETTES[SPECIES[key][season]]
   var slots=["lower_leaf","middle_leaf","upper_leaf"]
   for i in 3:
    var c=Color(colors[i])
    plant.set_shader_parameter(slots[i],Vector3(c.r,c.g,c.b))
   plant.set_shader_parameter("winter",season==3)
  plant.set_shader_parameter("wind",wind)
 for key in ["island","lagoon"]:
  if current!=season:materials[key].set_shader_parameter("season",season)
  materials[key].set_shader_parameter("rain","Rain" in weather)
 for mat in [materials.lagoon,ripple]:
  mat.set_shader_parameter("wind",wind)
 ripple.set_shader_parameter("night",night)
 current=season

# Add little pairs of leaves along the existing crown. They share one indexed
# surface and the same wind deformation as the underlying branch, with no
# extra draw calls, no cutout textures and one cached mesh per species.
func _crown(base:ArrayMesh,key:String):
 var src=base.surface_get_arrays(0)
 var v:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
 var n:PackedVector3Array=src[Mesh.ARRAY_NORMAL]
 var c:PackedColorArray=src[Mesh.ARRAY_COLOR]
 var idx:PackedInt32Array=src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
 if idx.is_empty():
  for i in v.size():idx.append(i)
 var rng=RandomNumberGenerator.new()
 rng.seed=key.hash()
 for i in range(0,idx.size(),3):
  var a=idx[i]
  var b=idx[i+1]
  var d=idx[i+2]
  if c[a].g<.15 or (key=="hedge" and c[a].r>.8):continue
  var p=(v[a]+v[b]+v[d])/3.
  var normal=n[a]
  if (i%6==0 and key!="tree3") or normal.y<-.64 or (key!="hedge" and p.distance_squared_to(Vector3(0,2.4,0))<1.18):continue
  var side=normal.cross(Vector3.UP)
  if side.length_squared()<.001:side=Vector3.RIGHT
  side=side.normalized().rotated(normal,rng.randf_range(0.,TAU))
  var tangent=side.cross(normal)
  var len=rng.randf_range(.12,.215) if key!="hedge" else rng.randf_range(.07,.12)
  for sign_ in [-1,1]:
   var dir=(side*sign_+.45*tangent).normalized()
   var tip=p+(dir+normal*rng.randf_range(.37,1.24))*len
   var width=dir.cross(normal)*len*.53
   var center=(tip+p)*.5
   var color=Color(.0,rng.randf_range(.25,.58),.0,.0)
   var start=v.size()
   v.append_array(PackedVector3Array([p,center+width,tip,center-width]))
   var axis=(normal-.34*dir).normalized()
   for j in 4:
    n.append(axis)
    c.append(color)
   idx.append_array(PackedInt32Array([start,start+1,start+2,start,start+2,start+3]))
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_NORMAL]=n
 arr[Mesh.ARRAY_COLOR]=c
 arr[Mesh.ARRAY_INDEX]=idx
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 return mesh
