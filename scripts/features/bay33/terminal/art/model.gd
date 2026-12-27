extends Node3D

# A single MultiMesh per shape and moving assembly. COLOR.a indexes
# the finish, so trim, upholstery and light strips can share a draw.
const Surface=preload("res://assets/coast/bay33/terminal/art/finish.gdshader")
const Pane=preload("res://assets/coast/bay33/terminal/art/pane.gdshader")
const Grain=preload("res://assets/coast/grain.res")
const FontFace=preload("res://assets/maple.ttf")
enum {PAINT,STEEL,WOOD,LIT,TILE,CLOTH,LEAF}
const INK="162e42"
const NIGHT="143847"
const OCEAN="19566a"
const TEAL="188683"
const MINT="78dfcb"
const VANILLA="fff4de"
const SILVER="c0ced1"
const SLATE="536471"
const MAPLE="c68249"
const OAK="edb978"
const GOLD="ffc551"
const CORAL="ec6449"
const GREEN=["247463","4eab72","97c856","d9dd76"]
var shapes={}
var queue={}
var finish
var glass
var detail=0

func prepare(level):
 detail=level
 finish=ShaderMaterial.new()
 finish.shader=Surface
 finish.set_shader_parameter("grain",Grain)
 finish.set_shader_parameter("shadow_pass",level>0)
 glass=ShaderMaterial.new()
 glass.shader=Pane
 shapes.box=BoxMesh.new()
 shapes.cushion=_rounded()
 shapes.glass=QuadMesh.new()
 shapes.shade=shapes.glass
 var globe=SphereMesh.new()
 globe.radial_segments=10+4*level
 globe.rings=4+level*2
 shapes.ball=globe
 var leaf=SphereMesh.new()
 leaf.radial_segments=5
 leaf.rings=2
 shapes.leaf=leaf
 var tube=CylinderMesh.new()
 tube.radial_segments=10+level*3
 tube.rings=0
 tube.height=1.
 shapes.tube=tube

func share(from):
 detail=from.detail
 finish=from.finish
 glass=from.glass
 shapes=from.shapes

# Each face is a grid running from the flat patch through a pair of
# quarter-rounds. The six patches share normals along their borders.
func _rounded():
 var vs=PackedVector3Array()
 var ns=PackedVector3Array()
 var ix=PackedInt32Array()
 var axis=[-.5,-.46,-.40,.40,.46,.5]
 for n in [Vector3.FORWARD,Vector3.BACK,Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT]:
  var u=n.cross(Vector3.UP if n.y==0. else Vector3.RIGHT)
  var v=n.cross(u)
  for i in axis.size():
   for j in axis.size():
    var point=n*.5+axis[j]*u+axis[i]*v
    var core=point.clampf(-.40,.40)
    var normal=(point-core).normalized()
    var k=vs.size()
    vs.append(core+normal*.1)
    ns.append(normal)
    if i>0 and j>0:ix.append_array(PackedInt32Array([k,k-6,k-7,k,k-7,k-1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vs
 arrays[Mesh.ARRAY_NORMAL]=ns
 arrays[Mesh.ARRAY_INDEX]=ix
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

func part(key,x,y,z,w,h,d,color,kind=PAINT,roll=0.,yaw=0.,pitch=0.):
 var tint=Color(color)
 tint.a=kind*.1
 var basis=Basis.from_euler(Vector3(pitch,yaw,roll))
 var transform3=Transform3D(basis.scaled_local(Vector3(w,h,d)),Vector3(x,y,z))
 queue.get_or_add(key,[]).append([transform3,tint])

func block(x,y,z,w,h,d,color,kind=PAINT,roll=0.,yaw=0.,pitch=0.):
 part("box",x,y,z,w,h,d,color,kind,roll,yaw,pitch)

func pad(x,y,z,w,h,d,color,kind=PAINT,roll=0.,yaw=0.,pitch=0.):
 part("cushion",x,y,z,w,h,d,color,kind,roll,yaw,pitch)

func oval(x,y,z,w,h,d,color,kind=PAINT,roll=0.,yaw=0.,pitch=0.):
 part("ball",x,y,z,w,h,d,color,kind,roll,yaw,pitch)

func tube(x,y,z,w,h,color,kind=STEEL,roll=0.,pitch=0.):
 part("tube",x,y,z,w,h,w,color,kind,roll,0.,pitch)

func pane(x,y,z,w,h,yaw=0.,pitch=0.):
 part("glass",x,y,z,w,h,1.,"79bfd8",PAINT,0.,yaw,pitch)

func shade(x,z,w,d,y=.023):
 part("shade",x,y,z,w,d,1.,"382a35",9,0.,0.,-PI*.5)

func flush(parent,shadow=true):
 for shape in queue:
  var batch=MultiMesh.new()
  batch.mesh=shapes[shape]
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_colors=true
  batch.instance_count=queue[shape].size()
  for i in batch.instance_count:
   var obj=queue[shape][i]
   batch.set_instance_transform(i,obj[0])
   batch.set_instance_color(i,obj[1])
  var node=MultiMeshInstance3D.new()
  node.name=shape
  node.multimesh=batch
  var alpha=shape in ["glass","shade"]
  node.material_override=glass if alpha else finish
  if alpha or not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(node)
 queue.clear()

func group(label,parent=null):
 var node=Node3D.new()
 node.name=label
 if parent==null:parent=self
 parent.add_child(node)
 return node

func sign_text(parent,x,y,z,caption,size,color=VANILLA,yaw=0.):
 var label=Label3D.new()
 label.font=FontFace
 label.font_size=64
 label.pixel_size=size/64.
 label.outline_size=0
 label.text=caption
 label.modulate=Color(color)
 label.shaded=false
 label.double_sided=false
 label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 label.position=Vector3(x,y,z)
 label.rotation.y=yaw
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(label)
 return label

func suitcase(x,y,z,color,extend=false):
 pad(x,y+.291,z,.407,.451,.247,color)
 pad(x,y+.298,z,.417,.434,.055,INK)
 for side in [-1,1]:
  for dx in [-1,1]:
   tube(x+.136*dx,y+.058,z+side*.077,.077,.044,INK,PAINT,PI*.5)
   block(x+.107*dx,y+.285,z+side*.123,.015,.316,.013,VANILLA)
  tube(x+.071*side,y+(.594 if extend else .53),z,.019,.194 if extend else .068,SILVER)
 pad(x,y+(.688 if extend else .567),z,.183,.043,.049,INK)
 pad(x+.038,y+.426,z+.132,.154,.081,.019,GOLD,PAINT,.18)
 block(x+.038,y+.426,z+.145,.089,.025,.008,VANILLA,PAINT,.18)
 shade(x,z,.85,.51,y+.013)
