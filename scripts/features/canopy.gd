extends RefCounted

# Each species uses one shared material. No material or mesh is recreated on
# clock ticks, and imported GLBs keep their original materials for other scenes.
const LEAVES=preload("res://scripts/features/canopy_trees.gdshader")
const GROUND=preload("res://scripts/features/canopy_ground.gdshader")
const WATER=preload("res://scripts/features/canopy_water.gdshader")
const RIPPLE=preload("res://scripts/features/canopy_ripple.gdshader")
const PALETTES={
 "lime":["267539","41a742","99d750"],
 "maple":["b52b22","f35b23","ffb02d"],
 "amber":["b45311","ee9523","ffcf45"],
 "pink":["da6886","f794a5","ffc5cc"],
 "peach":["ec8178","ffaf97","ffdcbe"],
 "cedar":["155a43","237652","51a653"],
 "fern":["1e7347","2c994a","65c354"],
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
var materials={}
var footprint=PlaneMesh.new()
var ripple=ShaderMaterial.new()
var current=-1

func _init():
 ripple.shader=RIPPLE
 footprint.material=ripple
 footprint.size=Vector2(5.7,3.4)
 for key in SPECIES:
  var plant=ShaderMaterial.new()
  plant.shader=LEAVES
  plant.set_shader_parameter("hedge",key=="hedge")
  plant.set_shader_parameter("pine",key=="tree4")
  materials[key]=plant
 for key in ["island","lagoon"]:
  var ground=ShaderMaterial.new()
  ground.shader=WATER if key=="lagoon" else GROUND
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
  materials[key].set_shader_parameter("rain","雨" in weather)
 for mat in [materials.lagoon,ripple]:
  mat.set_shader_parameter("wind",wind)
 ripple.set_shader_parameter("night",night)
 current=season
