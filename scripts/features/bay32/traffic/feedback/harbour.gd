extends RefCounted

const Flow = preload("../rules/flow.gd")
const Windows = preload("res://assets/coast/bay32/traffic/feedback/windows.gdshader")
const Bloom = preload("res://assets/coast/bay32/traffic/feedback/bloom.gdshader")

# Pier tips from horizon_east._pier: (_bank(z) - 10.44, z).
const PIERS := [Vector2(195.555, -161), Vector2(204.941, -113),
    Vector2(200.638, 1), Vector2(195.368, 42)]

var material: ShaderMaterial
var halo: MultiMeshInstance3D
var cables: MultiMeshInstance3D
var _east: MeshInstance3D
var _original: ShaderMaterial
var _bloom: ShaderMaterial
var _last_dusk := -1.0
var _last_front := -1
var _last_hour := -1
var _last_blackout := false

func build(parent: Node3D, stage, parent_bridge: Node3D = null) -> void:
    release()
    _east = stage.get_node("CoastHorizon/East")
    _original = _east.material_override
    # The clock hands, rotors and both headlands keep their own original
    # materials. Only the East draw (including its existing mirror) changes.
    material = _original.duplicate()
    material.shader = Windows
    _east.material_override = material
    _bloom = ShaderMaterial.new()
    _bloom.shader = Bloom
    # The street lens at priority 126 samples only opaque geometry.
    _bloom.render_priority = 127
    halo = _batch(parent, "PierBloom", _port())
    if parent_bridge:
        cables = _batch(parent_bridge, "CableBloom", _suspension())

func sync(stage, elapsed: float, dusk: float, powered: bool, quality: int) -> void:
    var level := dusk if powered else 0.0
    var lit := level > 0.0 and quality > 0
    halo.visible = lit
    if cables:
        cables.visible = lit
    if _last_hour != stage.hours or _last_front != stage.front or _last_blackout != (not powered):
        _last_hour = stage.hours
        _last_front = stage.front
        _last_blackout = not powered
        material.set_shader_parameter("hour", _last_hour)
        material.set_shader_parameter("weather", _last_front)
        material.set_shader_parameter("blackout", _last_blackout)
        material.set_shader_parameter("sun_dir", stage.sun.basis.z)
        _bloom.set_shader_parameter("weather", _last_front)
    if _last_dusk != level:
        # Shopfronts open first, followed by three banks of apartments.
        var rooms := Vector4()
        for i in 4:
            var start := 0.06 + 0.21 * i
            rooms[i] = smoothstep(start, start + 0.23, level)
        material.set_shader_parameter("rooms", rooms)
        _bloom.set_shader_parameter("dusk", level)
        _last_dusk = level
    elif level == 0.0:
        return

    # Timed by the host, never shader TIME. Each pair marks a different
    # landing, taking turns with a soft peak over a 6.4 s cycle.
    var signals := Vector4()
    for i in 4:
        var wave := 0.5 + 0.5 * cos(TAU * (elapsed / 6.4 - i * 0.25))
        signals[i] = level * (0.22 + 0.98 * wave * wave * wave)
    var spire := level * (0.70 + 0.48 * cos(TAU * elapsed / 4.6))
    material.set_shader_parameter("signals", signals)
    material.set_shader_parameter("spire", spire)
    if lit:
        _bloom.set_shader_parameter("signals", signals)
        _bloom.set_shader_parameter("spire", spire)

func release() -> void:
    if is_instance_valid(_east) and _east.material_override == material:
        _east.material_override = _original
    # The host frees the parents and their children as one unit.
    _east = null
    _original = null
    material = null
    _bloom = null
    halo = null
    cables = null
    _last_hour = -1
    _last_front = -1
    _last_dusk = -1.0

# Each entry gives position, diameter, brightness and signal index.
func _port() -> Array:
    var points := []
    for i in PIERS.size():
        for side in [-1, 1]:
            points.append([Vector3(PIERS[i].x, 3.5, PIERS[i].y + side * 1.6), 4.6, 0.53, i])
    points.append([Vector3(221, 46.7 * 0.72, -29), 5.9, 0.57, 4])
    points.append([Vector3(221, 37.0 * 0.72, -29), 11.4, 0.29, 5])
    for side in [-1, 1]:
        for step in [6, 9, 12]:
            points.append([Vector3(216.77, 4.25, -29 + side * step * 0.72), 5.2, 0.17, 5])
    return points

func _suspension() -> Array:
    # Sample the actual hanger joints from horizon_south._bridge. The rear
    # cable has lamps only on odd joints. Keep the original deck lamps clear.
    var points := []
    var origin := Vector3(Flow.DECK.x, 0, Flow.DECK.z)
    for v in [-4.35, 4.35]:
        for u in [-36, 36]:
            points.append([origin + Flow.AXIS * Vector3(u, 31.22, v), 6.8, 0.65, 6 if u < 0 else 7])
        for span in [[-69, -36, 9], [-36, 36, 22], [36, 69, 9]]:
            for i in range(1, span[2]):
                if v > 0 and i % 2 == 0:
                    continue
                var t := float(i) / float(span[2])
                var u := lerpf(span[0], span[1], t)
                var y := 13.1 + 16.9 * (2.0 * t - 1.0) * (2.0 * t - 1.0)
                if span[0] != -36:
                    var d := t if span[0] < 0 else 1.0 - t
                    y = 10.6 + 19.4 * d * (0.36 + 0.64 * d)
                points.append([origin + Flow.AXIS * Vector3(u, y, v), 3.9, 0.48, 8])
    return points

func _batch(parent: Node3D, label: String, points: Array) -> MultiMeshInstance3D:
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_custom_data = true
    multi.mesh = QuadMesh.new()
    multi.instance_count = points.size()
    for i in points.size():
        var p: Array = points[i]
        multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, p[0]))
        multi.set_instance_custom_data(i, Color(p[1], p[2], p[3], 0))
    var group := MultiMeshInstance3D.new()
    group.name = label
    group.layers = 4
    group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    group.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    group.extra_cull_margin = 7.0
    group.multimesh = multi
    group.material_override = _bloom
    parent.add_child(group)
    return group
