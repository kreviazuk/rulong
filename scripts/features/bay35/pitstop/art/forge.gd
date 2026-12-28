extends RefCounted

# Join painted solids into a single surface per moving part. UV.x selects
# a finish, UV.y is a baked local contact/edge tint.
const MATTE = 0
const ALLOY = 1
const COAT = 2
const GLASS = 3
const LAMP = 4
const STEEL = "afc1c7"
const ICE = "edf6ed"
const INK = "1c2936"
const NAVY = "334859"
const RUBBER = "242735"
const SILVER = "d5e6e4"
const GOLD = "fca838"
const TEAL = "197979"
const MILK = "fff2cf"
const RED = "e5583e"
const BOTH = [-1.,1.]
const Y = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var finishes := PackedVector2Array()
var indices := PackedInt32Array()
var frame := Transform3D.IDENTITY
var forms := {}
var compact := false

func node(parent: Node3D, label: String, p := Vector3.ZERO) -> Node3D:
 var child := Node3D.new()
 child.name = label
 parent.add_child(child)
 child.position = p
 return child

func pack(parent: Node3D, label: String, mesh: Mesh, p := Vector3.ZERO, shadow := true) -> MeshInstance3D:
 var child := MeshInstance3D.new()
 child.mesh = mesh
 child.name = label
 parent.add_child(child)
 child.position = p
 if not shadow:
  child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return child

func finish(mat: Material) -> ArrayMesh:
 var data := []
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX] = points
 data[Mesh.ARRAY_NORMAL] = normals
 data[Mesh.ARRAY_COLOR] = colors
 data[Mesh.ARRAY_TEX_UV] = finishes
 data[Mesh.ARRAY_INDEX] = indices
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
 mesh.surface_set_material(0,mat)
 points.clear()
 normals.clear()
 colors.clear()
 finishes.clear()
 indices.clear()
 return mesh

func _basis(rot):
 return rot if rot is Basis else Basis.from_euler(rot)

func _stamp(key:String, p:Vector3, size:Vector3, tone, rot, finish_id):
 var src = forms[key]
 var first = points.size()
 var b:Basis = frame.basis * _basis(rot)
 var tr := Transform3D(b.scaled_local(size), frame * p)
 points.append_array(tr*src[Mesh.ARRAY_VERTEX])
 var norm = b.scaled_local(Vector3.ONE / size)
 var uv := Vector2(finish_id,1.)
 var color := Color(tone)
 for n in src[Mesh.ARRAY_NORMAL]:
  normals.append((norm*n).normalized())
  colors.append(color)
  finishes.append(uv)
 for idx in src[Mesh.ARRAY_INDEX]:
  indices.append(idx+first)

func box(p:Vector3,size:Vector3,tone,rot=Vector3.ZERO,f=MATTE):
 if not forms.has("box"):
  var src := BoxMesh.new()
  src.size = Vector3.ONE
  forms.box = src.surface_get_arrays(0)
 _stamp("box",p,size,tone,rot,f)

func ball(p:Vector3,radii:Vector3,tone,rot=Vector3.ZERO,f=MATTE,n=12):
 if compact: n = maxi(8,n*2/3)
 var key := "o%d" % n
 if not forms.has(key):
  var src := SphereMesh.new()
  src.radius = 1.
  src.height = 2.
  src.radial_segments = n
  src.rings = maxi(3,n/2-1)
  forms[key] = src.surface_get_arrays(0)
 _stamp(key,p,radii,tone,rot,f)

func cylinder(p:Vector3,r:float,h:float,tone,rot=Vector3.ZERO,f=MATTE,n=12):
 if compact and n>8: n = maxi(8,n*2/3)
 var key := "c%d" % n
 if not forms.has(key):
  var src := CylinderMesh.new()
  src.radial_segments = n
  src.rings = 0
  src.height = 1.
  src.top_radius = 1.
  src.bottom_radius = 1.
  forms[key] = src.surface_get_arrays(0)
 _stamp(key,p,Vector3(r,h,r),tone,rot,f)

func rod(a:Vector3,b:Vector3,r:float,tone,f=MATTE,n=10):
 var d := b-a
 cylinder((a+b)*.5,r,d.length(),tone,Basis(Quaternion(Y,d.normalized())),f,n)

func point(p:Vector3, normal:Vector3, tone:Color, f:int, shade:=1.):
 points.append(frame*p)
 normals.append(frame.basis*normal)
 finishes.append(Vector2(f,shade))
 colors.append(tone)

func quad_indices(a:int,b:int,c:int,d:int):
 indices.append_array(PackedInt32Array([a,b,c,c,d,a]))

# The vertex normals come from a rounded Minkowski sum of the box and
# a sphere. Straight spans have just two vertices even on long strips.
func soft(p:Vector3,size:Vector3,r:float,tone,rot=Vector3.ZERO,f=MATTE,steps=2):
 if compact: steps = maxi(1,steps-1)
 var half := size*.5
 r = minf(r,minf(half.x,minf(half.y,half.z))*.999)
 var inset := half-Vector3.ONE*r
 var b:Basis = _basis(rot)
 var color := Color(tone)
 var count:int = 2*(steps+1)
 for axis in 3:
  for signum in BOTH:
   var k := Vector3.ZERO
   k[axis] = signum
   var u := Vector3.ZERO
   u[(axis+1)%3] = 1.
   var v := k.cross(u)
   for j in count:
    var t = (float(j)/steps-1. if j<=steps else float(j-steps-1)/steps)
    for i in count:
     var s = (float(i)/steps-1. if i<=steps else float(i-steps-1)/steps)
     var normal := (k+u*s+v*t).normalized()
     var corner := k+u*(-1. if i<=steps else 1.)+v*(-1. if j<=steps else 1.)
     point(p+b*(corner*inset+normal*r),b*normal,color,f,.95+.05*normal.y)
     if i and j:
      var a := points.size()-1
      quad_indices(a,a-count,a-count-1,a-1)

# Turn a profile of (axial distance, radius) around the local +X axis.
func lathe(profile:Array,tone,f=MATTE,n=48,begin=0.,arc=TAU):
 if compact and n>16: n = maxi(24,n*2/3)
 var color := Color(tone)
 for j in profile.size():
  var row = profile[j]
  var a = profile[maxi(0,j-1)]
  var b = profile[mini(profile.size()-1,j+1)]
  var tangent := Vector2(b[0]-a[0],b[1]-a[1]).normalized()
  for i in n+1:
   var u = begin+arc*i/n
   var radial := Vector3(0,cos(u),sin(u))
   var normal := radial*tangent.x-X*tangent.y
   point(X*row[0]+radial*row[1],normal,color,f,row[2] if row.size()>2 else 1.)
   if j and i:
    var m := points.size()-1
    quad_indices(m,m-n-1,m-n-2,m-1)

func ring(x:float,r:float,t:float,tone,f=MATTE,n=48):
 var path := []
 var steps = 4 if compact else 6
 for j in steps+1:
  path.append([x-t*cos(j*TAU/steps),r+t*sin(j*TAU/steps)])
 lathe(path,tone,f,n)
