extends RefCounted

# Bake rigid parts into vertex-coloured meshes. The alpha channel encodes
# kelp flexibility, or zero for luminous fittings.
var shapes = {}
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var paint := PackedColorArray()
var indices := PackedInt32Array()
var material: ShaderMaterial
var sides: int

func _init(mat: ShaderMaterial, detail: int):
 material = mat
 sides = [10, 14, 18][detail]
 var ball = SphereMesh.new()
 ball.height = 2.0
 ball.radius = 1.0
 ball.radial_segments = sides
 ball.rings = sides / 2
 shapes.ball = ball.get_mesh_arrays()
 ball.radial_segments = 7
 ball.rings = 3
 shapes.stone = ball.get_mesh_arrays()
 var rod = CylinderMesh.new()
 rod.top_radius = 1
 rod.bottom_radius = 1
 rod.height = 1
 rod.radial_segments = sides
 rod.rings = 0
 shapes.rod = rod.get_mesh_arrays()
 rod.radial_segments = 7
 rod.top_radius = .56
 shapes.twig = rod.get_mesh_arrays()
 var cube = BoxMesh.new()
 cube.size = Vector3.ONE
 shapes.box = cube.get_mesh_arrays()
 var torus = TorusMesh.new()
 torus.inner_radius = .81
 torus.outer_radius = 1
 torus.rings = sides * 2
 torus.ring_segments = 6
 shapes.ring = torus.get_mesh_arrays()
 torus.inner_radius = .991
 torus.rings = 80
 torus.ring_segments = 4
 shapes.pulse = torus.get_mesh_arrays()

func stamp(kind: String, p: Vector3, size: Vector3, col, rot := Basis.IDENTITY):
 var src = shapes[kind]
 var start = verts.size()
 var c = Color(col)
 var t = Transform3D(rot.scaled_local(size),p)
 verts.append_array(t * src[Mesh.ARRAY_VERTEX])
 var inv = rot.scaled_local(Vector3.ONE / size)
 for n in src[Mesh.ARRAY_NORMAL]:
  normals.append((inv * n).normalized())
  paint.append(c)
 for j in src[Mesh.ARRAY_INDEX]:
  indices.append(j + start)

func ball(p: Vector3, radii: Vector3, c, rot := Basis.IDENTITY):
 stamp("ball",p,radii,c,rot)

func block(p: Vector3, size: Vector3, c, rot := Basis.IDENTITY):
 stamp("box",p,size,c,rot)

func link(a: Vector3, b: Vector3, r: float, c, kind := "rod"):
 var rot = Basis(Quaternion(Vector3.UP, a.direction_to(b)))
 stamp(kind, (a+b)*.5, Vector3(r,a.distance_to(b),r),c,rot)

func ring(p: Vector3, axis: Vector3, r: float, height: float, c):
 stamp("ring",p,Vector3(r,height/.19,r),c,Basis(Quaternion(Vector3.UP,axis)))

func leaf(p: Vector3, d: Vector3, side: Vector3, c: Color):
 var start = verts.size()
 var n = d.cross(side).normalized()
 for j in 5:
  var u = j * .25
  var pt = p + d*u + side*sin(u*TAU)*.44
  var tint = c.lightened(.22*u).darkened(.35*(1.-u))
  tint.a = 1. - .79*u
  for k in [-1.,1.]:
   verts.append(pt + side*k*(.75 + .3*sin(u*PI) - .73*pow(u,4)))
   normals.append(n)
   paint.append(tint)
  if j == 0: continue
  var a = start + 2*j
  indices.append_array(PackedInt32Array([a-2,a-1,a,a,a-1,a+1]))

func bake(parent: Node3D, label: String) -> MeshInstance3D:
 var data = []
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX] = verts
 data[Mesh.ARRAY_NORMAL] = normals
 data[Mesh.ARRAY_COLOR] = paint
 data[Mesh.ARRAY_INDEX] = indices
 var m = ArrayMesh.new()
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var part = MeshInstance3D.new()
 part.name = label
 part.mesh = m
 part.material_override = material
 part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 verts.clear()
 normals.clear()
 paint.clear()
 indices.clear()
 return part
