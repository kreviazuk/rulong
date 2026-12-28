extends RefCounted

# Batch all fixed details on a single moving rigid part into one surface.
# Sizes for round shapes are radii; sizes for timber and boxes are full spans.
var _material := StandardMaterial3D.new()
var _shapes: Array = []
var _tints := {}
var _position := PackedVector3Array()
var _normal := PackedVector3Array()
var _color := PackedColorArray()
var _index := PackedInt32Array()

func _init():
	_material.vertex_color_use_as_albedo = true
	_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_shapes.append(BoxMesh.new().surface_get_arrays(0))
	for segments in [8, 14, 26]:
		var ball := SphereMesh.new()
		ball.radial_segments = segments
		ball.rings = segments / 2
		ball.height = 2
		ball.radius = 1
		_shapes.append(ball.surface_get_arrays(0))
	var tube := CylinderMesh.new()
	tube.height = 1
	tube.top_radius = 1
	tube.bottom_radius = 1
	tube.radial_segments = 10
	tube.rings = 0
	_shapes.append(tube.surface_get_arrays(0))

func _paint(ink: String) -> Color:
	if not _tints.has(ink):
		var value := Color(ink)
		_tints[ink] = value.lerp(value.srgb_to_linear(), .5)
	return _tints[ink]

func _add(kind: int, location: Vector3, rotation: Basis, size: Vector3, ink: String):
	var stamp: Array = _shapes[kind]
	var first := _position.size()
	var tint := _paint(ink)
	var transform := Transform3D(rotation.scaled_local(size), location)
	_position.append_array(transform * stamp[Mesh.ARRAY_VERTEX])
	var inverse_scale := rotation.scaled_local(Vector3.ONE / size)
	var normals: PackedVector3Array = Transform3D(inverse_scale,Vector3.ZERO) * stamp[Mesh.ARRAY_NORMAL]
	for i in normals.size():
		normals[i] = normals[i].normalized()
	_normal.append_array(normals)
	var colors := PackedColorArray()
	colors.resize(normals.size())
	colors.fill(tint)
	_color.append_array(colors)
	var indices: PackedInt32Array = stamp[Mesh.ARRAY_INDEX].duplicate()
	for i in indices.size():
		indices[i] += first
	_index.append_array(indices)

func ball(at: Vector3, radii: Vector3, ink: String, roll := 0., yaw := 0., pitch := 0., detail := 0):
	_add(1 + detail, at, Basis.from_euler(Vector3(pitch, yaw, roll)), radii, ink)

func box(at: Vector3, span: Vector3, ink: String, roll := 0., yaw := 0., pitch := 0.):
	_add(0, at, Basis.from_euler(Vector3(pitch, yaw, roll)), span, ink)

func rod(a: Vector3, b: Vector3, radius: float, ink: String):
	var d := b - a
	if d.length_squared() < 1e-9:
		return
	_add(4, (a + b) * .5, Basis(Quaternion(Vector3.UP, d.normalized())), Vector3(radius, d.length(), radius), ink)

func face(a: Vector3, b: Vector3, c: Vector3, ink: String, out := Vector3.UP):
	var first := _position.size()
	var n := (c - a).cross(b - a).normalized()
	if n.dot(out) >= 0:
		_index.append_array([first, first + 1, first + 2])
	else:
		_index.append_array([first, first + 2, first + 1])
		n = -n
	_position.append_array([a, b, c])
	var tint := _paint(ink)
	for i in 3:
		_normal.append(n)
		_color.append(tint)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: String, out := Vector3.UP):
	face(a, b, c, ink, out)
	face(c, d, a, ink, out)

func finish(parent: Node3D, tag: String, shadow := true) -> MeshInstance3D:
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = _position
	buffers[Mesh.ARRAY_NORMAL] = _normal
	buffers[Mesh.ARRAY_COLOR] = _color
	buffers[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, buffers)
	mesh.surface_set_material(0, _material)
	_position.clear()
	_normal.clear()
	_color.clear()
	_index.clear()
	var node := MeshInstance3D.new()
	node.name = tag
	node.mesh = mesh
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
