extends RefCounted

# Batch the parts of one rigid object into a single surface. Coordinates on
# the bench are Y up, with the printed side facing +Z before inspection.
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var tints:=PackedColorArray()
var indices:=PackedInt32Array()
var box_shape
var bead_shape
var rod_shape
var material=ShaderMaterial.new()

func _init():
 material.shader=preload("res://assets/coast/bay34/mystery/art/gouache.gdshader")
 material.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 var brick=BoxMesh.new()
 brick.size=Vector3.ONE
 box_shape=brick.surface_get_arrays(0)
 var ball=SphereMesh.new()
 ball.rings=7
 ball.radial_segments=14
 bead_shape=ball.surface_get_arrays(0)
 var rod=CylinderMesh.new()
 rod.rings=0
 rod.radial_segments=10
 rod.height=1.
 rod_shape=rod.surface_get_arrays(0)

func finish():
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=points
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_COLOR]=tints
 a[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 mesh.surface_set_material(0,material)
 points.clear()
 normals.clear()
 tints.clear()
 indices.clear()
 return mesh

func _shape(src,p,size,rotation,color):
 var base=points.size()
 var tint=Color(color)
 points.append_array(Transform3D(rotation.scaled_local(size),p)*src[Mesh.ARRAY_VERTEX])
 var m=rotation.scaled_local(Vector3.ONE/size)
 for n in src[Mesh.ARRAY_NORMAL]:
  normals.append((m*n).normalized())
  tints.append(tint)
 for i in src[Mesh.ARRAY_INDEX]:indices.append(base+i)

func box(x,y,z,w,h,d,color,roll=0.,yaw=0.,pitch=0.):
 _shape(box_shape,Vector3(x,y,z),Vector3(w,h,d),Basis.from_euler(Vector3(pitch,yaw,roll)),color)

func bead(x,y,z,w,h,d,color,roll=0.,yaw=0.,pitch=0.):
 _shape(bead_shape,Vector3(x,y,z),Vector3(w,h,d),Basis.from_euler(Vector3(pitch,yaw,roll)),color)

func rod(a:Vector3,b:Vector3,d,color):
 var delta=b-a
 _shape(rod_shape,(a+b)*.5,Vector3(d,delta.length(),d),Basis(Quaternion(Vector3.UP,delta.normalized())),color)

# One bevel ring per shoulder, with separate normals on the two broad faces.
func tile(x,y,z,w,h,d,r,color,roll=0.,pitch=0.,steps=4):
 var bevel=minf(r*.51,d*.46)
 var pivot=Vector3(x,y,z)
 var rot=Basis.from_euler(Vector3(pitch,0,roll))
 var tint=Color(color)
 var count=4*(steps+1)
 var base=points.size()
 for ring in 4:
  var side=1. if ring<2 else -1.
  var cap=ring==0 or ring==3
  var depth=(d*.5-(0. if cap else bevel))*side
  for j in 4:
   var corner=Vector3((w*.5-r)*(1. if j in [0,3] else -1.),(h*.5-r)*(1. if j<2 else -1.),depth)
   for k in steps+1:
    var a=(j+float(k)/steps)*PI*.5
    var direction=Vector3(cos(a),sin(a),0.)
    points.append(pivot+rot*(corner+direction*(r-(bevel if cap else 0.))))
    normals.append(rot*(Vector3.BACK*side if cap else direction))
    tints.append(tint)
  var start=base+ring*count
  if cap:
   for j in range(1,count-1):
    indices.append_array(PackedInt32Array([start,start+j+1,start+j] if ring==0 else [start,start+j,start+j+1]))
  if ring>0:
   for j in count:
    var now=start+j
    var next=start+(j+1)%count
    indices.append_array(PackedInt32Array([now,now-count,next,next,now-count,next-count]))

func disc(x,y,z,diameter,depth,color,flat=false):
 tile(x,y,z,diameter,diameter,depth,diameter*.4999,color,0.,-PI*.5 if flat else 0.,12)

func arc(x,y,z,rx,ry,d,color,start=0.,end=TAU,steps=24):
 var p=Vector3(x+rx*cos(start),y+ry*sin(start),z)
 for i in range(1,steps+1):
  var a=lerpf(start,end,float(i)/steps)
  var q=Vector3(x+rx*cos(a),y+ry*sin(a),z)
  var overlap=(q-p).normalized()*d*.105
  rod(p-overlap,q+overlap,d,color)
  p=q
