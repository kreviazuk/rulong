extends RefCounted

# One surface per moving assembly. The fourth component of a vertex colour
# selects a surface finish: paint, polished metal, glass light or ship light.
const ART = "res://assets/coast/bay35/beacon/art/"

var frame := Transform3D.IDENTITY
var mat := ShaderMaterial.new()
var _geometry := {}
var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _pigment := PackedColorArray()
var _triangles := PackedInt32Array()

func _init():
	mat.shader = preload("res://assets/coast/bay35/beacon/art/paint.gdshader")

func _shape(id, p: Vector3, size: Vector3, color, orient = Basis.IDENTITY):
	if not _geometry.has(id):
		var m
		if id == 0:
			m = BoxMesh.new()
			m.size = Vector3.ONE
		elif id == 1 or id == 2:
			m = SphereMesh.new()
			m.radius = 1.0
			m.height = 2.0
			m.radial_segments = 12 if id == 1 else 7
			m.rings = 6 if id == 1 else 3
		else:
			m = CylinderMesh.new()
			m.top_radius = 0.018 if id < 0 else 1.0
			m.bottom_radius = 1.0
			m.height = 1.0
			m.rings = 0
			m.radial_segments = absi(id)
		_geometry[id] = m.surface_get_arrays(0)
	var a = _geometry[id]
	var t := frame * Transform3D(orient.scaled_local(size), p)
	var n := t.basis.inverse().transposed()
	var start := _positions.size()
	var c := Color(color)
	_positions.append_array(t * a[Mesh.ARRAY_VERTEX])
	for v in a[Mesh.ARRAY_NORMAL]:
		_normals.append((n * v).normalized())
		_pigment.append(c)
	for j in a[Mesh.ARRAY_INDEX]:
		_triangles.append(start + j)

func box(p: Vector3, size: Vector3, color, rot := Vector3.ZERO):
	_shape(0, p, size, color, Basis.from_euler(rot))

func egg(p: Vector3, radii: Vector3, color, rot := Vector3.ZERO, coarse := false):
	_shape(2 if coarse else 1, p, radii, color, Basis.from_euler(rot))

func drum(p: Vector3, radius: float, height: float, color, sides := 16):
	_shape(sides, p, Vector3(radius, height, radius), color)

func link(a: Vector3, b: Vector3, r: float, color, sides := 7):
	var length := a.distance_to(b)
	if length > 0.00001:
		_shape(sides, a.lerp(b, 0.5), Vector3(r, length, r), color,
			Basis(Quaternion(Vector3.UP, a.direction_to(b))))

func loop(p: Vector3, axis: Vector3, radius: float, thickness: float, color, count := 28):
	var u := axis.normalized()
	var spoke := (Vector3.RIGHT if absf(u.x) < 0.9 else Vector3.UP).cross(u).normalized()
	var last := p + radius * spoke
	for i in count:
		var next := p + radius * spoke.rotated(u, TAU * (i + 1) / count)
		var extra := last.direction_to(next) * thickness * 0.12
		link(last - extra, next + extra, thickness, color)
		last = next

func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color):
	var base := _positions.size()
	var n := frame.basis * (b - a).cross(d - a).normalized()
	for point in [a, b, c, d]:
		_positions.append(frame * point)
		_normals.append(n)
		_pigment.append(Color(color))
	for k in [0, 2, 1, 0, 3, 2]:
		_triangles.append(base + k)

func finish(parent: Node3D, label: String) -> MeshInstance3D:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _positions
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _pigment
	data[Mesh.ARRAY_INDEX] = _triangles
	var result := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, mat)
	result.name = label
	result.mesh = mesh
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	_positions.clear()
	_normals.clear()
	_pigment.clear()
	_triangles.clear()
	frame = Transform3D.IDENTITY
	return result

# Each imported ArrayMesh remains immutable. The current watch owns the material.
func fixed(parent: Node3D, label: String, key: String, generator: Callable) -> MeshInstance3D:
	var path := ART + key + ".res"
	if not ResourceLoader.exists(path):
		generator.call(self)
		return finish(parent,label)
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = load(path)
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
