extends RefCounted

const Roads = preload("res://scripts/features/coast_motor_roads.gd")

# World X/Z in metres. The north end is open, the south end has two bollards.
const BAY = Vector2(4.65, -57.5)
const HALF = Vector2(1.32, 2.8)
const PUMP = Vector2(6.42, -57.5)
const PUMP_HALF = Vector2(.35, .68)
const POSTS = [Vector2(3.37, -54.5), Vector2(5.93, -54.5)]
const POST_RADIUS = .13
const MAX_YAW = 8. * PI / 180.
const FEES = {"fuel": 12, "wash": 8}
const PARKED = 1
const REFUELLED = 2
const WASHED = 4
const RANGE_M = 4.

# Only the existing wallet persists. Each new outing starts with a courtesy
# tank and a dusty coupe. These flags never change the garage or its upgrades.
var fuel = 64.
var dirt = .7
var gear = 1
var progress = 0
var docked = false
var _backing_in := false
var _paying := false
var _last_scan := Vector2.INF
var _stage_id := 0
var _layout := Vector2i.ZERO
var _circles := []
var _boxes := []

func reset():
    fuel = 64.
    dirt = .7
    progress = 0
    relocate()

func relocate():
    gear = 1
    docked = false
    _backing_in = false
    _last_scan = Vector2.INF
    _circles.clear()
    _boxes.clear()

func shift(m) -> bool:
    if not is_zero_approx(m.speed):
        m._say("Stop first")
        return false
    gear = -gear
    return true

# Project all four corners onto the bay's two axes. A centred car at a steep
# angle still fails, even when there is enough room inside the painted lines.
func inside(at: Vector2, yaw: float) -> bool:
    if absf(wrapf(yaw, -PI, PI)) > MAX_YAW:
        return false
    var used: Vector2 = (at - BAY).abs() + Roads.bounds(yaw)
    return used.x <= HALF.x and used.y <= HALF.y

func aligned(at: Vector2, yaw: float) -> bool:
    var distance := BAY.y - at.y
    if distance <= HALF.y - Roads.LENGTH or distance > 8. or absf(wrapf(yaw, -PI, PI)) > MAX_YAW:
        return false
    return inside(Vector2(at.x + tan(yaw) * distance, BAY.y), yaw)

func _parking(m, f):
    if not inside(f.point, f.heading):
        docked = false
        # A slightly oblique entry needs a few more centimetres to bring
        # the last corner over the line. Keep the approach armed until then.
        if f.point.y > BAY.y + HALF.y - Roads.LENGTH or absf(f.point.x - BAY.x) > HALF.x:
            _backing_in = false
        return
    docked = _backing_in and is_zero_approx(m.speed)
    if docked:
        progress |= PARKED

# Keep the original asphalt, district, traffic and collider tests. Only filter
# static objects outside the largest possible sweep (4m sensor + 2.1m body
# radius + 2m travel between scans). Cars and people remain live each frame.
func _near(stage, at: Vector2):
    var layout := Vector2i(stage.obstacles.size(), stage.clip_boxes.size())
    if stage.get_instance_id() != _stage_id or layout != _layout or at.distance_squared_to(_last_scan) >= 4.:
        _stage_id = stage.get_instance_id()
        _last_scan = at
        _layout = layout
        _circles.clear()
        _boxes.clear()
        for circle in stage.obstacles:
            if circle[0].distance_squared_to(at) < 162. + 2. * circle[1]:
                _circles.append(circle)
        for box in stage.clip_boxes:
            if box.grow(9.).has_point(at):
                _boxes.append(box)
    return {"obstacles": _circles, "clip_boxes": _boxes, "district": stage.district, "traffic": stage.traffic}

func _collision(nearby, at: Vector2, yaw: float) -> String:
    if at.distance_squared_to(BAY) < 36.:
        var axis: Vector2 = Roads.forward(yaw)
        var side: Vector2 = Roads.right(yaw)
        # Closest point on the rotated body to each round post.
        for post in POSTS:
            var dx := maxf(0., absf(side.dot(post - at)) - Roads.WIDTH)
            var dz := maxf(0., absf(axis.dot(post - at)) - Roads.LENGTH)
            if dx * dx + dz * dz <= POST_RADIUS * POST_RADIUS:
                return "Bollard"
        # Separating axes for the pump plinth and the coupe, including corners.
        var gap := PUMP - at
        var span: Vector2 = Roads.bounds(yaw) + PUMP_HALF
        if absf(gap.x) <= span.x and absf(gap.y) <= span.y:
            if absf(axis.dot(gap)) <= Roads.LENGTH + axis.abs().dot(PUMP_HALF) and absf(side.dot(gap)) <= Roads.WIDTH + side.abs().dot(PUMP_HALF):
                return "Pump"
    return Roads.blocked(nearby, at, yaw)

func blocked(f, at: Vector2, yaw: float) -> String:
    return _collision(_near(f.stage, at), at, yaw)

func distance_to_obstacle(f, at: Vector2, yaw: float) -> float:
    var nearby = _near(f.stage, at)
    var people = Roads.pedestrians(f)
    var delta: Vector2 = Roads.forward(yaw) * float(gear) * .2
    for i in range(1, 21):
        var probe := at + delta * i
        if Roads.pedestrian(probe, yaw, people) or _collision(nearby, probe, yaw) != "":
            return (i - 1) * .2
    return RANGE_M

func step(m, f, dt: float, people):
    var wet := .82 if f.stage.rain else 1.
    var brake_rate := 11.8 * wet
    if m.brake:
        m.speed = move_toward(m.speed, 0., brake_rate * dt)
    elif m.throttle and fuel > 0.:
        var top: float = (11.5 + 1.65 * m.engine) * wet if gear == 1 else -2.5
        var acc: float = 4.45 + .78 * m.engine if gear == 1 else 2.8
        m.speed = move_toward(m.speed, top, acc * dt)
    else:
        m.speed = move_toward(m.speed, 0., dt * 3.65)
        if m.throttle and fuel <= 0.:
            m._say("Empty tank")
    if is_zero_approx(m.speed):
        _parking(m, f)
        return

    # Keep steering proportional to tyre travel near walking speed. In R the
    # same wheel angle turns the nose the other way, with no pivot at rest.
    var rate: float = (1.72 + .15 * m.grip) * wet * clampf(m.speed / 4.8, -1., 1.)
    var turn: float = -m.steer * rate * dt
    var yaw := wrapf(f.heading + turn, -PI, PI)
    var heading: Vector2 = Roads.forward(f.heading + .5 * turn)
    var next: Vector2 = f.point + heading * m.speed * dt
    var reason := blocked(f, next, yaw)
    # Match the original stop line exactly. Ease off on approach but let a car
    # already committed to the crossing clear it if the signal changes.
    if reason == "" and absf(next.x) < 6.5 and f.stage.traffic.junction.light() == 2:
        var before: float = absf(f.point.y - Roads.CROSSING) - Roads.bounds(f.heading).y - 2.47
        var after: float = absf(next.y - Roads.CROSSING) - Roads.bounds(yaw).y - 2.47
        if before >= 0. and after < before:
            if after <= .015:
                reason = "Red light"
            elif m.speed * m.speed >= 2. * brake_rate * after:
                m.speed = move_toward(m.speed, 0., dt * brake_rate)
                m._say("Red light")
    if reason == "" and Roads.pedestrian(next, yaw, people):
        reason = "Pedestrians"
    if reason != "":
        m.speed = 0.
        m._say(reason)
        return

    var travel: float = next.distance_to(f.point)
    if gear == 1:
        _backing_in = false
    elif f.point.y < BAY.y - (HALF.y - Roads.LENGTH) and absf(f.point.x - BAY.x) <= HALF.x:
        _backing_in = true
    m.metres += travel
    fuel = maxf(0., fuel - travel * .18)
    dirt = minf(1., dirt + travel * (.003 if f.stage.rain else .0015))
    f.point = next
    f.heading = yaw
    _parking(m, f)

static func _number(v, maximum: float) -> bool:
    return (v is int or v is float) and is_finite(v) and v >= 0 and v <= maximum

static func valid(d, _s) -> bool:
    if not d is Dictionary or d.size() != 3:
        return false
    if not _number(d.get("fuel"), 100.) or not _number(d.get("dirt"), 1.):
        return false
    var flags = d.get("progress")
    return _number(flags, 7.) and int(flags) == flags and (flags == 0 or (int(flags) & PARKED) != 0)

func can_service(g, op) -> String:
    if _paying or not FEES.has(op) or not valid({"fuel": fuel, "dirt": dirt, "progress": progress}, g.s):
        return "Invalid service"
    if not docked or not (int(progress) & PARKED):
        return "Reverse into bay"
    if op == "fuel" and fuel >= 100.:
        return "Tank full"
    if op == "wash" and dirt <= 0.:
        return "Already clean"
    if not is_same(g.sim.s, g.s) or not _number(g.s.get("cash"), 9007199254740991.) or g.s.cash != floor(g.s.cash):
        return "Save failed"
    if g.s.cash < FEES[op]:
        return "Not enough cash"
    return ""

func pay(g, op, save: Callable) -> String:
    var problem := can_service(g, op)
    if problem != "":
        return problem
    if not save.is_valid():
        return "Save failed"
    var before = g.s.cash
    var dirty = g.sim.dirty
    if not g.sim.pay(FEES[op]):
        return "Not enough cash"
    _paying = true
    var ok = save.call()
    _paying = false
    if not ok is bool or not ok:
        g.s.cash = before
        g.sim.dirty = dirty
        return "Save failed"
    if op == "fuel":
        fuel = 100.
        progress |= REFUELLED
    else:
        dirt = 0.
        progress |= WASHED
    return ""
