extends RefCounted

# Two independent signal materials are shared across the protected crossing.
# The decorative, always-green pole farther down the boulevard is untouched.
const VEHICLE=preload("res://assets/coast/traffic_signal.gdshader")
const PEDESTRIAN=preload("res://assets/coast/walk_signal.gdshader")
const EAST=Vector3(6.81,.15,-30.80)
const WEST=Vector3(-6.81,.15,-27.20)
const FACE=&"CrossingFace"
var vehicle:ShaderMaterial
var pedestrian:ShaderMaterial
var phase:=-1
var bright:=false

func _part(builder:SurfaceTool,dimensions:Vector3,center:Vector3):
 var box:=BoxMesh.new()
 box.size=dimensions
 builder.append_from(box,0,Transform3D(Basis.IDENTITY,center))

func _housing()->ArrayMesh:
 # The same double-sided display serves people on this sidewalk and those
 # coming from the opposite curb. Brackets and brow share its draw call.
 var builder:=SurfaceTool.new()
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 _part(builder,Vector3(.232,.832,.832),Vector3.ZERO)
 _part(builder,Vector3(.33,.046,.842),Vector3(0.,.429,.0))
 for side in [-1.,1.]:
  _part(builder,Vector3(.142,.068,.214),Vector3(0.,.284*side,-.484))
  _part(builder,Vector3(.268,.061,.034),Vector3(0.,.349*side,-.42))
 return builder.commit()

func _pole(stage,point:Vector3,angle:float)->MeshInstance3D:
 for pair in stage.trees:
  if pair[0].position.distance_squared_to(point)<.0001:return pair[0]
 # Register the matching pole through the normal obstruction and culling API.
 return stage.model("signal",point,angle,1.,5)

func setup(stage):
 vehicle=ShaderMaterial.new()
 vehicle.shader=VEHICLE
 pedestrian=ShaderMaterial.new()
 pedestrian.shader=PEDESTRIAN
 var box:=_housing()
 for pole in [_pole(stage,EAST,0.),_pole(stage,WEST,PI)]:
  pole.material_override=vehicle
  var face:=pole.get_node_or_null(NodePath(FACE)) as MeshInstance3D
  if face==null:
   face=MeshInstance3D.new()
   face.name=FACE
   face.position=Vector3(0.,2.33,.616)
   face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   face.visibility_range_end=46.
   pole.add_child(face)
  face.mesh=box
  face.material_override=pedestrian
 phase=-1
 update(0,0.)

func update(next:int,remaining:float):
 if vehicle==null:return
 # Phases 2 to 4 are all red for vehicles. The walk icon pulses gently,
 # without reverting to a stop symbol until the crossing actually closes.
 var lit:=next!=4 or (ceili(maxf(remaining,.0)*2.)%2==0)
 if phase!=next:
  phase=next
  vehicle.set_shader_parameter("active_lens",clampi(next,0,2))
  pedestrian.set_shader_parameter("walk",next==3 or next==4)
 if bright!=lit:
  bright=lit
  pedestrian.set_shader_parameter("strength",1. if lit else .21)
