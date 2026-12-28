extends RefCounted

const HALF = 1.82
const R = 1.27
const Z = .24
const TOP = .666
const LENGTH = 4.*HALF + TAU*R
const SEGMENTS = 72
var moving := ShaderMaterial.new()
var slat_uv := PackedVector2Array()

# One capsule in metres for the cases, curved aluminium rim, treads and
# their moving UVs. The local +X axis follows the tangent, +Z is outboard.
static func track(metres:float) -> Transform3D:
 var t = fposmod(metres,LENGTH)
 var p = Vector3(0.,TOP,Z)
 var yaw = 0.
 if t < 2.*HALF:
  p += Vector3(t-HALF,0.,R)
 elif t < 2.*HALF + PI*R:
  yaw = (t-2.*HALF)/R
  p += Vector3(HALF+R*sin(yaw),0.,R*cos(yaw))
 elif t < 4.*HALF + PI*R:
  yaw = PI
  p += Vector3(3.*HALF + PI*R - t,0.,-R)
 else:
  yaw = PI + (t-4.*HALF-PI*R)/R
  p += Vector3(-HALF+R*sin(yaw),0.,R*cos(yaw))
 return Transform3D(Basis(Vector3.UP,yaw),p)

# Radii are offsets from the centre of the tread. The profile runs from
# the inner wall to the outer floor, including the recessed kick plate.
func _strip(m,inner,low,outer,high,paint):
 var tint = Color(paint)
 tint = tint.lerp(tint.srgb_to_linear(),.54).darkened(.055)
 for i in SEGMENTS+1:
  var s = LENGTH*i/SEGMENTS
  var t = track(s)
  var n = (Vector3.UP*(outer-inner)-t.basis.z*(high-low)).normalized()
  var k = m.vertices.size()
  m.vertices.append(t.origin+Vector3.UP*(low-TOP)+t.basis.z*inner)
  m.vertices.append(t.origin+Vector3.UP*(high-TOP)+t.basis.z*outer)
  for side in 2:
   m.normals.append(n)
   m.colors.append(tint)
   slat_uv.append(Vector2(s,side))
  if i>0:
   m.indices.append_array(PackedInt32Array([k-2,k,k-1,k-1,k,k+1]))

func build(m):
 _strip(m,-.659,0.,-.659,.646,m.INK)
 _strip(m,-.659,.646,-.629,.688,m.METAL)
 _strip(m,-.629,.688,-.565,.688,m.TRIM)
 _strip(m,-.565,.688,-.551,.635,m.INK)
 _strip(m,.551,.635,.566,.688,m.INK)
 _strip(m,.566,.688,.624,.688,m.METAL)
 _strip(m,.624,.688,.661,.646,m.TRIM)
 _strip(m,.661,.646,.661,.587,m.INK)
 _strip(m,.661,.587,.659,.546,m.SUN)
 _strip(m,.659,.546,.659,.35,m.METAL)
 _strip(m,.659,.35,.635,.29,m.TRIM)
 _strip(m,.635,.29,.635,.177,"597486")
 _strip(m,.635,.177,.592,.152,m.AQUA)
 _strip(m,.592,.152,.592,0.,m.INK)
 m.b(0.,.18,Z,2.*HALF,.36,1.25,m.INK)
 m.pad(0.,.372,Z,3.52,.07,1.17,.032,"638790")
 for side in [-1.,1.]:
  m.tube(side*HALF,.18,Z,.626,.36,m.INK)
  m.tube(side*HALF,.36,Z,.574,.069,"638790")
  m.tube(side*HALF,.41,Z,.323,.04,m.TRIM)
  m.tube(side*HALF,.427,Z,.272,.05,m.INK)
  for j in 5:
   m.b(side*HALF,.456,Z+(j-2)*.067,.311,.009,.033,"628895")
 for i in 24:
  var frame = track(i*LENGTH/24.)
  var p = frame.origin+frame.basis.z*.66
  m.b(p.x,.45,p.z,.018,.177,.012,"65818b",0,rad_to_deg(frame.basis.get_euler().y))
 m.bake(m,"CarouselFrame")
 slat_uv.clear()
 _strip(m,-.565,TOP,.565,TOP,m.RUBBER)
 var arrays = []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = m.vertices
 arrays[Mesh.ARRAY_NORMAL] = m.normals
 arrays[Mesh.ARRAY_TEX_UV] = slat_uv
 arrays[Mesh.ARRAY_INDEX] = m.indices
 var tread = MeshInstance3D.new()
 var mesh = ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 moving.shader = preload("slats.gdshader")
 moving.set_shader_parameter("pitch",LENGTH/SEGMENTS)
 tread.mesh = mesh
 tread.material_override = moving
 tread.name = "Tread"
 m.add_child(tread)
 m.vertices.clear()
 m.normals.clear()
 m.colors.clear()
 m.indices.clear()
 slat_uv.clear()
 m.contact(m,0.,.012,Z,10.,5.44)
 for side in [-1.,1.]:
  m.contact(m,side*HALF,.016,Z,5.8,5.22)

func scroll(distance:float):
 moving.set_shader_parameter("offset",distance)
