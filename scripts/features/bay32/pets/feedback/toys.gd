extends RefCounted

# One vertex-painted surface per rigid toy. The same shapes and cord segments
# are reused for every throw, even while the owner turns or the paws lift.
const CORAL="f04439"
const CREAM="fff4d0"
const JADE="129790"
const GOLD="ffc440"
var root:Node3D
var ball:MeshInstance3D
var stem:MeshInstance3D
var feather:MeshInstance3D
var cord:MultiMeshInstance3D
var heart:MeshInstance3D
var radius:=.091
var _points:=PackedVector3Array()
var _normals:=PackedVector3Array()
var _colors:=PackedColorArray()
var _indices:=PackedInt32Array()
var _round:Array
var _rod:Array
var _paint:=StandardMaterial3D.new()

func _piece(source:Array,at:Vector3,size:Vector3,tint:String,tilt:=0.,patches:=false):
 var start:=_points.size()
 var rot:=Basis(Vector3.BACK,tilt)
 var color:=Color(tint).srgb_to_linear()
 var vertices:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
 for i in vertices.size():
  var v:=vertices[i]
  _points.append(at+rot*(v*size))
  _normals.append(rot*(normals[i]/size).normalized())
  if patches:
   # Two wavy cream seams wrap all the way around the rubber ball.
   var seam:=absf(absf(v.y+.17*sin(2.*atan2(v.x,v.z)))-.39)
   color=Color(tint).srgb_to_linear().lerp(Color(CREAM).srgb_to_linear(),1.-smoothstep(.04,.18,seam))
  _colors.append(color)
 for idx in source[Mesh.ARRAY_INDEX]:_indices.append(start+idx)

func _part(title:String)->MeshInstance3D:
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=_points
 arrays[Mesh.ARRAY_NORMAL]=_normals
 arrays[Mesh.ARRAY_COLOR]=_colors
 arrays[Mesh.ARRAY_INDEX]=_indices
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var item:=MeshInstance3D.new()
 item.mesh=mesh
 item.name=title
 item.layers=4
 item.material_override=_paint
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(item)
 _points.clear()
 _normals.clear()
 _colors.clear()
 _indices.clear()
 return item

func mount(parent:Node3D,profile:Dictionary,quality:int):
 root=Node3D.new()
 root.name="ParkToys"
 parent.add_child(root)
 radius=.065 if profile.young else .091
 _paint.vertex_color_use_as_albedo=true
 _paint.roughness=.62
 var unit:=SphereMesh.new()
 unit.radius=1.
 unit.height=2.
 unit.radial_segments=8+quality*2
 unit.rings=4+quality
 _round=unit.get_mesh_arrays()
 for s in [-1.,1.]:
  _piece(_round,Vector3(.026*s,0,0),Vector3(.042,.079,.036),"ff5069",-.6*s)
  _piece(_round,Vector3(.094*s,.067,0),Vector3(.026,.008,.008),GOLD,.35*s)
  _piece(_round,Vector3(.094*s,.067,0),Vector3(.008,.032,.008),GOLD,.35*s)
 _piece(_round,Vector3(-.043,.036,.025),Vector3(.014,.010,.006),"fff3ee",.6)
 heart=_part("Praise")
 if profile.species=="dog":
  unit.radial_segments=16+quality*4
  unit.rings=13+quality*3
  _piece(unit.get_mesh_arrays(),Vector3.ZERO,Vector3.ONE*radius,CORAL,0.,true)
  ball=_part("FetchBall")
  if quality>0:ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 else:
  _build_wand(quality)
 _round=[]
 _rod=[]
 hide_all()

func _build_wand(quality:int):
 var tube:=CylinderMesh.new()
 tube.height=1.
 tube.top_radius=1.
 tube.bottom_radius=1.
 tube.radial_segments=6+quality*2
 _rod=tube.get_mesh_arrays()
 _piece(_rod,Vector3.UP*.5,Vector3(.012,1.,.012),"cc864e")
 _piece(_rod,Vector3.UP*.015,Vector3(.027,.29,.027),JADE)
 for y in [-.12,.14,.994]:
  _piece(_rod,Vector3.UP*y,Vector3(.028,.029,.028),GOLD)
 stem=_part("Bamboo")
 for i in 3:
  var angle:float=[-.63,.53,-.08][i]
  var turn:=Basis(Vector3.BACK,angle)
  _piece(_round,turn*Vector3.DOWN*.064,Vector3(.033,.088,.018),[JADE,GOLD,CORAL][i],angle)
  _piece(_rod,turn*Vector3(0,-.048,.017),Vector3(.004,.118,.004),CREAM,angle)
 _piece(_round,Vector3.UP*.016,Vector3.ONE*.035,GOLD)
 _piece(_round,Vector3.UP*.049,Vector3.ONE*.016,JADE)
 feather=_part("Feather")
 cord=MultiMeshInstance3D.new()
 cord.layers=4
 cord.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var thread:=StandardMaterial3D.new()
 thread.albedo_color=Color("9f4a37")
 cord.material_override=thread
 cord.multimesh=MultiMesh.new()
 cord.multimesh.transform_format=MultiMesh.TRANSFORM_3D
 cord.multimesh.mesh=tube
 cord.multimesh.instance_count=5+2*quality
 root.add_child(cord)

func hide_all():
 if not is_instance_valid(root):return
 for node in root.get_children():node.visible=false

func praise(cam:Camera3D,crown:Vector3,t:float):
 heart.visible=t>0. and t<1.
 if not heart.visible:return
 var rise:=1.-(1.-t)*(1.-t)
 var size:=smoothstep(0.,.18,t)*(1.-smoothstep(.69,1.,t))*(1.+.13*sin(TAU*t))
 var turn:=cam.global_basis*Basis(Vector3.BACK,.21*sin(TAU*t))
 heart.transform=Transform3D(turn.scaled(Vector3.ONE*size),crown+turn*Vector3(.12,.11+.28*rise,0))

func tease(hand:Vector3,tip:Vector3,lure:Vector3,spin:float):
 var direction:=tip-hand
 var pole:=Basis(Quaternion(Vector3.UP,direction.normalized()))
 stem.transform=Transform3D(pole.scaled_local(Vector3(1.,direction.length(),1.)),hand)
 feather.position=lure
 feather.rotation=Vector3(.26*sin(spin),spin*.68,.52*cos(spin))
 var prev:=tip
 var knot:=lure+feather.basis*Vector3.UP*.049
 var n:=cord.multimesh.instance_count
 for i in n:
  var u:=(i+1.)/n
  var next:=tip.lerp(knot,u)+Vector3(.026*sin(spin),-.12,.031*cos(spin))*sin(u*PI)
  var d:=next-prev
  var align:=Basis(Quaternion(Vector3.UP,d.normalized()))
  cord.multimesh.set_instance_transform(i,Transform3D(align.scaled_local(Vector3(.006,d.length()+.003,.006)),(next+prev)*.5))
  prev=next
