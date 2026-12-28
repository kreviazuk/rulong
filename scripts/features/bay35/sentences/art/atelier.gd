extends "res://scripts/features/decor_room.gd"

# All geometry is built locally. Batch the painted vertices of a rigid part
# together, keeping separate meshes only at joints and points of contact.
const MILK = "fff8e9"
const SEA = "178f93"
const DARK = "24304a"
const ROSE = "ea4c51"
const SUN = "ffb52d"
const MOSS = "378465"
const SAGE = "9dca64"
const FLOUR = "ffebca"
const HONEY = "d2894d"
const TEAK = "935130"
const SLATE = "35586a"
const BUTTERFLY = "6bbdd7"
const TABLE = .96
var shade_mat = StandardMaterial3D.new()

func setup():
 add_child(camera)
 _primitives()
 mat.roughness = .68
 mat.metallic_specular = .24
 for precision in [16,30]:
  var sphere = SphereMesh.new()
  sphere.radius = 1.
  sphere.height = 2.
  sphere.radial_segments = precision
  sphere.rings = precision/2
  shapes.append(sphere.surface_get_arrays(0))
 var donut = TorusMesh.new()
 donut.inner_radius = .86
 donut.outer_radius = 1.14
 donut.rings = 32
 donut.ring_segments = 8
 shapes.append(donut.surface_get_arrays(0))
 var gradient = Gradient.new()
 gradient.offsets = PackedFloat32Array([0.,.4,.74,1.])
 gradient.colors = PackedColorArray([Color("421e23a3"),Color("4018268a"),Color("491c2139"),Color("68342a00")])
 var texture = GradientTexture2D.new()
 texture.gradient = gradient
 texture.width = 64
 texture.height = 64
 texture.fill = GradientTexture2D.FILL_RADIAL
 texture.fill_from = Vector2(.5,.5)
 texture.fill_to = Vector2(1.,.5)
 shade_mat.albedo_texture = texture
 shade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 shade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func shadow(parent,w,d):
 var plane = PlaneMesh.new()
 plane.size = Vector2(w,d)
 plane.material = shade_mat
 var patch = MeshInstance3D.new()
 patch.mesh = plane
 patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(patch)
 return patch

func part(label_name,parent=self):
 var instance = MeshInstance3D.new()
 instance.name = label_name
 instance.mesh = _mesh()
 parent.add_child(instance)
 return instance

func ball(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 var kind = 5 if maxf(w,maxf(h,d)) > .32 else 4
 stamp(kind,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func ring(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 stamp(6,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func rod(start:Vector3,end:Vector3,radius,col):
 var v = end-start
 stamp(1,(start+end)*.5,Vector3(radius,v.length(),radius),col,
  Basis(Quaternion(Vector3.UP,v.normalized())).get_euler()*180./PI)

# Radii and heights describe a section of a hollow object. Continue the
# profile back down the inside to make it readable from the high camera.
func lathe(x,y,z,profile,col,n=28,depth=1.):
 var base = Vector3(x,y,z)
 for k in range(1,profile.size()):
  var p = profile[k-1]
  var q = profile[k]
  var slope = Vector2(q[1]-p[1],p[0]-q[0]).normalized()
  var tone = Color(q[2] if q.size()>2 else col)
  var paint = tone.lerp(tone.srgb_to_linear(),.54).darkened(.055)
  var first = vertices.size()
  for i in n:
   var dir = Vector2.from_angle(TAU*i/n)
   var normal = Vector3(dir.x*slope.x,slope.y,dir.y*slope.x/depth).normalized()
   for point in [p,q]:
    vertices.append(base+Vector3(dir.x*point[0],point[1],dir.y*point[0]*depth))
    normals.append(normal)
    colors.append(paint)
   var a = first+i*2
   var e = first+((i+1)%n)*2
   indices.append_array(PackedInt32Array([a,e,a+1,a+1,e,e+1]))

# Round exposed joinery by projecting each grid corner onto a fillet.
func soft(x,y,z,w,h,d,col,r=.025):
 r = minf(r,minf(w,minf(h,d))*.49)
 var extent = Vector3(w,h,d)*.5
 var core = extent-Vector3.ONE*r
 var tone = Color(col)
 var paint = tone.lerp(tone.srgb_to_linear(),.54).darkened(.055)
 for axis in 3:
  for side in [-1.,1.]:
   var u = (axis+1)%3
   var v = (axis+2)%3
   var start = vertices.size()
   for row in [-extent[v],-core[v],core[v],extent[v]]:
    for column in [-extent[u],-core[u],core[u],extent[u]]:
     var pos = Vector3.ZERO
     pos[axis] = side*extent[axis]
     pos[u] = column*side
     pos[v] = row
     var center = pos.clamp(-core,core)
     var normal = (pos-center).normalized()
     normals.append(normal)
     vertices.append(center+normal*r+Vector3(x,y,z))
     colors.append(paint)
   for i in 3:
    for j in 3:
     var a = start+4*i+j
     indices.append_array(PackedInt32Array([a,a+4,a+1,a+1,a+4,a+5]))
