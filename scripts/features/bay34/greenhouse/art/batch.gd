extends RefCounted

# Static geometry is welded into a surface per moving assembly. Alpha
# carries a finish code so a clay pot, its saucer and dirt share one draw.
enum { MATTE, WOOD, FOLIAGE, GLAZE, LAMP, SOIL, BENCH, DISTANT, VENT, DROP }
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var rings := {}

func mesh() -> ArrayMesh:
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=positions
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var shape=ArrayMesh.new()
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 positions.clear()
 normals.clear()
 colors.clear()
 indices.clear()
 return shape

func add(parent,mat,label="Clay",shadows=true):
 var n=MeshInstance3D.new()
 n.name=label
 n.mesh=mesh()
 n.material_override=mat
 if not shadows:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(n)
 return n

func point(p,n,col):
 positions.append(p)
 normals.append(n)
 colors.append(col)

func face(i,j,k,l):
 indices.append(i)
 indices.append(j)
 indices.append(k)
 indices.append(i)
 indices.append(k)
 indices.append(l)

func tint(color,kind):
 var col=Color(color)
 col.a=kind*.1
 return col

func box(p:Vector3,d:Vector3,color,kind=MATTE,b:Basis=Basis.IDENTITY):
 var col=tint(color,kind)
 for j in 3:
  var u=b[(j+1)%3]*d[(j+1)%3]*.5
  var v=b[(j+2)%3]*d[(j+2)%3]*.5
  for side in [-1.,1.]:
   var n=b[j]*side
   var m=p+n*d[j]*.5
   var i=positions.size()
   point(m-u-v,n,col)
   point(m-u+v,n,col)
   point(m+u+v,n,col)
   point(m+u-v,n,col)
   if side>0:face(i,i+1,i+2,i+3)
   else:face(i,i+3,i+2,i+1)

func circle(n:int):
 if not rings.has(n):
  var pts=PackedVector3Array()
  for i in n:pts.append(Vector3(cos(TAU*i/n),0,sin(TAU*i/n)))
  rings[n]=pts
 return rings[n]

# Profile coordinates are radius and height from the base, swept about Y.
func spin(p:Vector3,path:Array,color,n=24,kind=MATTE,b=Basis.IDENTITY,size=Vector3.ONE):
 var col=tint(color,kind)
 var directions=circle(n)
 for j in path.size():
  var delta=path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]
  var root=positions.size()
  for k in n:
   var v=directions[k]
   var normal=b*((v*delta.y-Vector3.UP*delta.x)/size).normalized()
   point(p+b*((v*path[j].x+Vector3.UP*path[j].y)*size),normal,col)
   if j!=0:
    var i=root+k
    var l=root+(k+1)%n
    face(i-n,l-n,l,i)

func ball(p,dim,color,kind=MATTE,b=Basis.IDENTITY,n=8):
 var path=[]
 for i in range(n/2+1):
  var a=PI*(float(i)/(n/2)-.5)
  path.append(Vector2(.5*cos(a),.5*sin(a)))
 spin(p,path,color,n,kind,b,dim)

func rod(a:Vector3,b:Vector3,r:float,color,kind=MATTE,n=7,tip=-1.):
 var axis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 spin(a,[Vector2(r,0),Vector2(r if tip<0 else tip,a.distance_to(b))],color,n,kind,axis)

func disk(p,r,h,color,kind=MATTE,n=24):
 spin(p,[Vector2(0,0),Vector2(r,0),Vector2(r,h),Vector2(0,h)],color,n,kind)
