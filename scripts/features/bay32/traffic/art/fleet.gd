extends RefCounted

const Models := preload("coachwork.gd")
const Flow := preload("../rules/flow.gd")
const Finish := preload("res://assets/coast/bay32/traffic/fleet.gdshader")
const Spill := preload("res://assets/coast/bay32/traffic/light_pools.gdshader")
const TYPES := ["Cars", "Trucks", "Buses"]

var _batches: Array[MultiMeshInstance3D] = []
var _slots := PackedInt32Array()
var _paint := PackedColorArray()
var _lamps := PackedColorArray()
var _body: ShaderMaterial
var _glow: ShaderMaterial
var _pools: MultiMeshInstance3D
var _markings: MeshInstance3D
var _last := Vector3(-1, -1, -1)

func build(parent: Node3D, cars: Array[Dictionary]) -> void:
    release()
    _body = ShaderMaterial.new()
    _body.shader = Finish
    _glow = ShaderMaterial.new()
    _glow.shader = Spill
    # Draw on top of the coastal lens pass (126) but retain world depth tests.
    _glow.render_priority = 127
    var counts := [0, 0, 0]
    for car in cars:
        var kind: int = car.kind
        _slots.append(counts[kind])
        counts[kind] += 1
        # Alpha caches the last uploaded coverage. Seed outside the range
        # so each static colour/offset is sent once, then only at the ends.
        _paint.append(Color(car.tint.srgb_to_linear(), -1.0))
        var offset: Vector3 = Models.LAMPS[kind]
        _lamps.append(Color(offset.x, offset.y, offset.z, -1.0))
    var models := Models.new()
    for kind in TYPES.size():
        _batch(parent, TYPES[kind], models.vehicle(kind), _body, counts[kind])
    _pools = _batch(parent, "LightPools", models.pools(), _glow, cars.size())
    _markings = MeshInstance3D.new()
    _markings.name = "DeckMarkings"
    _markings.mesh = models.markings()
    _markings.material_override = _body
    _markings.transform = Transform3D(Flow.AXIS, Flow.DECK)
    _markings.visibility_range_end = 180.0
    _mount(parent, _markings)
    sync(cars, 0.0, 0.0, 0)

func _batch(parent: Node3D, label: String, mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_custom_data = true
    batch.mesh = mesh
    batch.instance_count = count
    var node := MultiMeshInstance3D.new()
    node.name = label
    node.multimesh = batch
    node.material_override = material
    _mount(parent, node)
    _batches.append(node)
    return node

func _mount(parent: Node3D, node: GeometryInstance3D) -> void:
    node.layers = 4
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    parent.add_child(node)

func sync(cars: Array[Dictionary], dusk: float, weather: float, quality: int) -> void:
    var lighting := Vector3(dusk, weather, quality)
    if _last != lighting:
        _last = lighting
        for material in [_body, _glow]:
            material.set_shader_parameter("dusk", dusk)
            material.set_shader_parameter("weather", weather)
        _glow.set_shader_parameter("low", quality == 0)
        _pools.visible = dusk > 0.04 or weather > 0.0
        _markings.visible = quality > 0
    for i in cars.size():
        var car := cars[i]
        var batch := _batches[car.kind].multimesh
        batch.set_instance_transform(_slots[i], car.pose)
        if _paint[i].a != car.fade:
            _paint[i].a = car.fade
            batch.set_instance_custom_data(_slots[i], _paint[i])
        if _pools.visible:
            _pools.multimesh.set_instance_transform(i, car.pose)
            if _lamps[i].a != car.fade:
                _lamps[i].a = car.fade
                _pools.multimesh.set_instance_custom_data(i, _lamps[i])

func release() -> void:
    if is_instance_valid(_markings):
        _markings.free()
    _markings = null
    for node in _batches:
        if is_instance_valid(node):
            node.free()
    _batches.clear()
    _slots.clear()
    _paint.clear()
    _lamps.clear()
    _body = null
    _glow = null
    _pools = null
    _last = Vector3(-1, -1, -1)
