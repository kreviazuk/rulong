extends RefCounted

# Hand-built in metres, origin at tyre contact height, local +X forward.
# UV.x selects a finish in fleet.gdshader; every model is a single surface.
enum { PAINT, SILL, IVORY, GLASS, RUBBER, CHROME, HEAD, TAIL, CABIN, AMBER, CONTACT,
    METAL, GLINT, PLATE, DASH, EDGE }
# Distance to the lamp centre from the origin (x, height, half track).
const LAMPS := [Vector3(1.94, 0.89, 0.78), Vector3(2.54, 1.01, 0.88),
    Vector3(3.09, 1.02, 0.90)]

var _surface := SurfaceTool.new()

func vehicle(kind: int) -> ArrayMesh:
    _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    match kind:
        0: _compact()
        1: _delivery()
        2: _coach()
    _lamps(LAMPS[kind])
    _contact(LAMPS[kind])
    _surface.index()
    return _surface.commit()

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, finish: int) -> void:
    _surface.set_uv(Vector2(finish, 0.0))
    _surface.set_normal((c - a).cross(b - a).normalized())
    for p in [a, b, c, a, c, d]:
        if finish == GLASS or finish == CABIN or finish == GLINT:
            _surface.set_uv(Vector2(finish, 1.0 if p.y > a.y else 0.0))
        _surface.add_vertex(p)

# Octagonal cross sections round the corners. Consecutive sections share
# their seam, including the sloped windscreens and overhanging roof edges.
func _ring(rear: float, front: float, h: float, w: float, cut: float = 0.18) -> PackedVector3Array:
    return PackedVector3Array([
        Vector3(rear + cut, h, -w), Vector3(front - cut, h, -w),
        Vector3(front, h, cut - w), Vector3(front, h, w - cut),
        Vector3(front - cut, h, w), Vector3(rear + cut, h, w),
        Vector3(rear, h, w - cut), Vector3(rear, h, cut - w),
    ])

func _shell(rings: Array, finishes: Array) -> void:
    for i in finishes.size():
        var a: PackedVector3Array = rings[i]
        var b: PackedVector3Array = rings[i + 1]
        for j in 8:
            var k := (j + 1) % 8
            _quad(a[j], a[k], b[k], b[j], finishes[i])
            if finishes[i] == GLASS and j % 2 == 0:
                # A sliver of sky on each pane follows the rake of the glass.
                var shift := (b[k] - a[j]).cross(a[k] - a[j]).normalized() * 0.012
                _quad(a[j].lerp(a[k], 0.62) + shift, a[j].lerp(a[k], 0.72) + shift,
                    b[j].lerp(b[k], 0.90) + shift, b[j].lerp(b[k], 0.80) + shift, GLINT)
    var top: PackedVector3Array = rings.back()
    _quad(top[0], top[1], top[4], top[5], finishes.back())
    _quad(top[1], top[2], top[3], top[4], finishes.back())
    _quad(top[5], top[6], top[7], top[0], finishes.back())

func _side(a: float, b: float, lo: float, hi: float, w: float, finish: int) -> void:
    for z in [-w, w]:
        var l := a if z < 0.0 else b
        var r := b if z < 0.0 else a
        _quad(Vector3(l, lo, z), Vector3(r, lo, z),
            Vector3(r, hi, z), Vector3(l, hi, z), finish)

# Grille, chrome strip, contrasting bumpers and little enamel plates.
func _end(x: float, lo: float, hi: float, half_width: float, finish: int) -> void:
    var w := half_width * signf(x)
    _quad(Vector3(x, lo, -w), Vector3(x, lo, w), Vector3(x, hi, w), Vector3(x, hi, -w), finish)

func _trim(x: float, bumper: float, width: float) -> void:
    _end(x, bumper + 0.12, bumper + 0.43, width, RUBBER)
    _end(x + 0.01, bumper + 0.31, bumper + 0.36, width * 0.90, CHROME)
    for side in [-1, 1]:
        _end(side * x, bumper, bumper + 0.12, width + 0.29, METAL)
        _end(side * (x + 0.02), bumper + 0.02, bumper + 0.17, 0.23, PLATE)

func _compact() -> void:
    _shell([
        _ring(-1.92, 1.91, 0.31, 0.78),
        _ring(-2.04, 2.04, 0.54, 0.90),
        _ring(-2.01, 2.01, 0.99, 0.90),
        _ring(-1.68, 1.18, 1.10, 0.84),
        _ring(-1.24, 0.64, 1.65, 0.71),
        _ring(-1.10, 0.55, 1.74, 0.65),
    ], [SILL, PAINT, PAINT, GLASS, IVORY])
    _trim(2.055, 0.47, 0.33)
    _side(-0.36, -0.31, 0.54, 0.99, 0.914, SILL)
    _side(-0.24, 0.02, 0.84, 0.91, 0.915, CHROME)
    # Slim pillars follow the taper of the two side windows.
    for s in [-1, 1]:
        _quad(Vector3(-0.40, 1.10, s * 0.856), Vector3(-0.25, 1.10, s * 0.856),
            Vector3(-0.25, 1.65, s * 0.724), Vector3(-0.40, 1.65, s * 0.724), RUBBER)
    _axles(-1.29, 1.28, 0.35, 0.94)

func _delivery() -> void:
    _shell([
        _ring(-2.59, 2.64, 0.41, 0.88),
        _ring(-2.61, 2.64, 0.68, 0.99),
        _ring(-2.60, 2.62, 1.17, 0.99),
    ], [SILL, PAINT])
    _shell([
        _ring(0.85, 2.54, 1.17, 0.98),
        _ring(0.85, 2.49, 1.38, 0.96),
        _ring(0.86, 2.17, 2.15, 0.90),
        _ring(0.92, 2.10, 2.29, 0.87),
    ], [PAINT, GLASS, PAINT])
    _trim(2.655, 0.63, 0.40)
    _side(1.04, 1.10, 0.69, 1.17, 1.002, SILL)
    _side(1.18, 1.46, 1.03, 1.10, 1.003, METAL)
    _side(1.03, 1.15, 1.38, 2.15, 0.973, METAL)
    # Insulated box and a two-tone ribbon painted along the cargo flanks.
    _shell([
        _ring(-2.61, 0.76, 1.17, 1.02, 0.09),
        _ring(-2.61, 0.76, 2.50, 1.02, 0.09),
        _ring(-2.53, 0.68, 2.60, 0.94, 0.09),
    ], [IVORY, IVORY])
    _end(-2.628, 1.17, 2.49, 0.035, METAL)
    _end(-2.64, 1.40, 1.50, 0.19, CHROME)
    _side(-2.52, 0.67, 1.33, 1.56, 1.035, PAINT)
    _side(-2.52, 0.67, 1.56, 1.65, 1.035, SILL)
    for z in [-1.035, 1.035]:
        _quad(Vector3(-1.85, 1.65, z), Vector3(-1.38, 1.65, z),
            Vector3(-0.82, 2.24, z), Vector3(-1.29, 2.24, z), PAINT)
    _axles(-1.69, 1.77, 0.43, 1.04)

func _coach() -> void:
    _shell([
        _ring(-3.10, 3.12, 0.42, 0.92),
        _ring(-3.19, 3.19, 0.67, 1.01),
        _ring(-3.17, 3.17, 1.24, 1.01),
        _ring(-3.16, 3.16, 1.48, 1.01),
        _ring(-3.14, 3.05, 2.52, 1.01),
        _ring(-3.01, 2.91, 2.71, 0.88),
    ], [SILL, PAINT, IVORY, GLASS, IVORY])
    _trim(3.205, 0.61, 0.44)
    _end(-3.202, 0.90, 1.11, 0.39, METAL)
    _side(2.06, 2.12, 0.7, 1.48, 1.032, METAL)
    _side(2.69, 2.75, 0.7, 1.48, 1.032, METAL)
    _side(2.23, 2.47, 1.10, 1.17, 1.032, CHROME)
    for i in 5:
        var x := -2.85 + 0.96 * i
        _side(x, x + 0.82, 1.57, 2.40, 1.028, CABIN)
    _side(2.05, 2.16, 1.48, 2.52, 1.028, IVORY)
    _quad(Vector3(3.09, 2.34, -0.54), Vector3(3.09, 2.34, 0.54),
        Vector3(3.08, 2.47, 0.54), Vector3(3.08, 2.47, -0.54), AMBER)
    _shell([_ring(-1.50, 0.32, 2.71, 0.60), _ring(-1.42, 0.24, 2.88, 0.51)], [IVORY])
    _axles(-2.07, 1.89, 0.45, 1.04)

# Wrap each lens around the corner so both colours read in profile from the quay.
func _lamps(offset: Vector3) -> void:
    var dy := Vector3.UP * 0.28
    for end in [-1, 1]:
        var finish := HEAD if end == 1 else TAIL
        for side in [-1, 1]:
            var p := Vector3(end * (offset.x + 0.13), offset.y - 0.14, side * (offset.z - 0.43))
            var q := Vector3(p.x, p.y, side * (offset.z - 0.03))
            var r := Vector3(end * (offset.x - 0.05), p.y, side * (offset.z + 0.15))
            var s := Vector3(end * (offset.x - 0.25), p.y, r.z)
            _quad(p, q, q + dy, p + dy, finish)
            _quad(q, r, r + dy, q + dy, finish)
            _quad(r, s, s + dy, r + dy, finish)

func _axles(back: float, front: float, radius: float, track: float) -> void:
    for x in [back, front]:
        for side in [-1, 1]:
            var hub := Vector3(x, radius, side * track)
            var inset := Vector3(0, 0, -side * 0.24)
            var rim := PackedVector3Array()
            for i in 8:
                var angle := i * PI / 4.0
                rim.append(Vector3(cos(angle), sin(angle), 0) * radius)
            for i in 8:
                var a := rim[i]
                var b := rim[(i + 1) % 8]
                _quad(hub + a, hub + b, hub + b + inset, hub + a + inset, RUBBER)
                _quad(hub + a, hub + a * 0.61, hub + b * 0.61, hub + b, RUBBER)
            for r in [0.61, 0.32]:
                var p := hub if r > 0.5 else hub - inset * 0.065
                for i in [0, 2, 4]:
                    _quad(p + rim[0] * r, p + rim[i + 1] * r,
                        p + rim[i + 2] * r, p + rim[i + 3] * r, CHROME if r > 0.5 else METAL)

# A shallow patch of ambient shade grounds the tyres without rendering
# moving shadow maps for all fifteen vehicles. UV.y fades out at the rim.
func _contact(offset: Vector3) -> void:
    var edge := _ring(-offset.x, offset.x, 0.021, offset.z + 0.15, 0.32)
    _surface.set_normal(Vector3.UP)
    for i in 8:
        _surface.set_uv(Vector2(CONTACT, 0.0))
        _surface.add_vertex(Vector3(0, 0.021, 0))
        _surface.set_uv(Vector2(CONTACT, 1.0))
        _surface.add_vertex(edge[i])
        _surface.add_vertex(edge[(i + 1) % 8])

# A single local mesh. Short edge sections let the vertex shader soften the
# striping into the road colour at shallow angles, especially near the ends.
func markings() -> ArrayMesh:
    _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(-11, 12):
        var x := i * 5.7
        _stripe(x, 1.38, 0.0, 0.093, DASH)
        for z in [-2.95, 2.95]:
            _stripe(x, 2.85, z, 0.069, EDGE)
    _surface.index()
    return _surface.commit()

func _stripe(x: float, length: float, z: float, width: float, finish: int) -> void:
    _quad(Vector3(x - length, 0.014, z - width), Vector3(x + length, 0.014, z - width),
        Vector3(x + length, 0.014, z + width), Vector3(x - length, 0.014, z + width), finish)

# One extra instanced draw for light spilling on the asphalt and four soft
# glints. UV2 selects the nose/tail (x) and lamp side or road surface (y).
func pools() -> ArrayMesh:
    _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for end in [-1, 1]:
        for side in [-1, 0, 1]:
            _surface.set_uv2(Vector2(end, side))
            for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE,
                    Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
                _surface.set_uv(corner)
                _surface.add_vertex(Vector3(corner.x - 0.5, corner.y - 0.5, 0))
    var mesh := _surface.commit()
    mesh.custom_aabb = AABB(Vector3(-8, -1, -3), Vector3(16, 4, 6))
    return mesh
