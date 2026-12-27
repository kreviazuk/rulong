extends "res://scripts/features/bay32/pets/art/pelt.gd"

# Batch the painted porcelain, turned wood and brass fittings per movable
# piece. These are rigid props. Only the family pet needs a skinned mesh.
const UP=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const ZERO=Vector3.ZERO

func _init(q:int=1):
 detail=q
 sides=9+q*2

func vertex(_j:int,p:Vector3,n:Vector3,color:Color):
 points.append(p)
 normals.append(n)
 tints.append(color)

func oval(p:Vector3,r:Vector3,c:String,tilt:=0.,pitch:=0.,extra:=0):
 bean(0,p,r,c,tilt,pitch,extra)

func pipe(path:PackedVector3Array,r:float,c:String,axis:=Z):
 stroke(0,path,r,c,axis)

func disc(p:Vector3,r:float,h:float,c:String,rot:=Basis.IDENTITY,n:=20,depth:=1.):
 var b:=minf(r*.19,h*.28)
 var data=[]
 for step in [-1.,1.]:
  for index in 4:
   var i:=3-index if step>0 else index
   var x:=.0001
   var y:=h*.5
   if i>0:
    var phi:float=(i-1)*PI*.25
    x=r-b+sin(phi)*b
    y+=b*(cos(phi)-1.)
   data.append(Vector4(step*y,x,x*depth,0))
 loft(0,p,data,c,n,rot)

func box(p:Vector3,size:Vector3,c:String,bevel:=.01,rot:=Basis.IDENTITY):
 var d:=size*.5
 var b:=minf(bevel,minf(d.x,minf(d.y,d.z))*.99)
 var inner:=d-Vector3.ONE*b
 var tint:=paint(c)
 var first:=points.size()
 # Bevel the corners and both lips independently.
 for row in 6:
  var phi:=PI*.25*(row-2 if row<3 else row-3)
  for corner in 4:
   var sx:=1. if corner<2 else -1.
   var sz:=1. if corner in [0,3] else -1.
   for step in 3:
    var a:float=(corner+step*.5)*PI*.5
    var norm:=Vector3(sin(a)*cos(phi),sin(phi),cos(a)*cos(phi))
    var v:=Vector3(sx*inner.x,inner.y*(-1. if row<3 else 1.),sz*inner.z)+norm*b
    vertex(0,p+rot*v,rot*norm,tint)
  if row>0:join(12)
 for i in range(1,11):
  triangles.append_array([first,first+i,first+i+1,first+60,first+61+i,first+60+i])

func finish(parent:Node3D,title:String,rough:=.65)->MeshInstance3D:
 var data:=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=tints
 data[Mesh.ARRAY_INDEX]=triangles
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=rough
 mat.metallic_specular=.3
 mesh.surface_set_material(0,mat)
 var piece:=MeshInstance3D.new()
 piece.name=title
 piece.mesh=mesh
 parent.add_child(piece)
 return piece
