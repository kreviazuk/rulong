extends RefCounted

# One vertex-colour mesh for a whole rigid assembly. Reuse the templates when
# building several models. Sizes are metres, rotations are radians.
const UP=Vector3.UP
var vertex=PackedVector3Array()
var normal=PackedVector3Array()
var color=PackedColorArray()
var index=PackedInt32Array()
var frame=Transform3D.IDENTITY
var molds=[]
var pigment:ShaderMaterial

func _init():
 var cube=BoxMesh.new()
 cube.size=Vector3.ONE
 var tube=CylinderMesh.new()
 tube.height=1.
 tube.rings=0
 tube.radial_segments=8
 tube.top_radius=1.
 tube.bottom_radius=1.
 var oval=SphereMesh.new()
 oval.radius=1.
 oval.height=2.
 oval.radial_segments=10
 oval.rings=5
 for shape in [cube,tube,oval]:molds.append(shape.surface_get_arrays(0))
 pigment=ShaderMaterial.new()
 pigment.shader=preload("res://assets/coast/bay33/watersports/art/paint.gdshader")

func push(mesh,at,size,tint,rotation):
 var j=vertex.size()
 var transform=frame*Transform3D(rotation.scaled_local(size),at)
 var axes=transform.basis.inverse().transposed()
 vertex.append_array(transform*mesh[Mesh.ARRAY_VERTEX])
 var paint=Color(tint)
 for n in mesh[Mesh.ARRAY_NORMAL]:
  normal.append((axes*n).normalized())
  color.append(paint)
 for i in mesh[Mesh.ARRAY_INDEX]:
  index.append(j+i)

func box(at,size,tint,rot=Vector3.ZERO):
 push(molds[0],at,size,tint,Basis.from_euler(rot))

func egg(at,radii,tint,rot=Vector3.ZERO):
 push(molds[2],at,radii,tint,Basis.from_euler(rot))

func rod(a,b,r,tint):
 var d=b-a
 if d.length_squared()<.0000001:return
 push(molds[1],(a+b)*.5,Vector3(r,d.length(),r),tint,Basis(Quaternion(UP,d.normalized())))

func panel(a,b,c,d,tint):
 var j=vertex.size()
 var n=(frame.basis*((b-a).cross(d-a))).normalized()
 for p in [a,b,c,d]:
  vertex.append(frame*p)
  normal.append(n)
  color.append(Color(tint))
 for i in [0,2,1,0,3,2]:index.append(j+i)

func hoop(at,radius,r,tint,band="",upright=true,count=32):
 var axis=UP if upright else Vector3.BACK
 var a=at+Vector3.RIGHT*radius
 for i in count:
  var t=TAU*(i+1)/count
  var b=at+(Vector3.RIGHT*cos(t)+axis*sin(t))*radius
  var fringe=(b-a).normalized()*.14*r
  rod(a-fringe,b+fringe,r,band if band!="" and i%(count/4)<count/8 else tint)
  a=b

func finish(parent,label,cast=true):
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertex
 arrays[Mesh.ARRAY_NORMAL]=normal
 arrays[Mesh.ARRAY_COLOR]=color
 arrays[Mesh.ARRAY_INDEX]=index
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,pigment)
 var item=MeshInstance3D.new()
 item.name=label
 item.mesh=mesh
 if not cast:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(item)
 vertex.clear()
 normal.clear()
 color.clear()
 index.clear()
 frame=Transform3D.IDENTITY
 return item
