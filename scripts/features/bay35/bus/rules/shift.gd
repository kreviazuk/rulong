extends RefCounted

# One outing, in metres along the copied road. Positive offset is curbside.
# The lane supplies the road tangent. The driver controls lateral movement
# and must steer in and brake independently at each served platform.
const CURB := 0.62
const DWELL := 0.45
const FOLD := 0.55
const WALK := 1.8
const GROUPS := [15, 2, 4, 10]
const DOOR_X := 1.05
const DOOR_Z := 1.65

var route
var phase := "drive"
var index := 0
var s := 0.0
var offset := 0.0
var angle := 0.0
var speed := 0.0
var steer := 0.0
var wheel := 0.0
var acceleration := 0.0
var pos := Vector2.ZERO
var yaw := 0.0
var door := 0.0
var service := 0.0
var closing := false
var boarding := 0
var alighting := 0
var onboard := 0
var distance := 0.0
var docked := false
var settled := 0.0
var needed := false
var missed := false
var request := false
var pending := false
var question := -1
var answer := -1
var choices := []
var message := ""
var score := {}
var history := []
var correct_count := 0
var wrong_count := 0
var recovered := 0
var skipped := 0
var delivered := 0
var braking_distance: float:
    get: return speed * speed / (2.0 * _brake_rate)

var _brake_rate := 4.8
var _variant := 0
var _tickets := []
var _called := false
var _clock := 0.0
var _roughness := 0.0
var _dock_cost := 0.0
var _message_time := 0.0

func reset(line, variant := 0):
    route = line
    _brake_rate = 4.0 if line.night else 4.8
    _variant = posmod(variant + int(line.night), 3)
    _tickets.clear()
    _called = false
    _roughness = 0.0
    _dock_cost = 0.0
    history.clear()
    correct_count = 0
    wrong_count = 0
    recovered = 0
    skipped = 0
    delivered = 0
    onboard = 0
    pending = false
    question = -1
    answer = -1
    choices.clear()
    message = ""
    _message_time = 0.0
    _score()
    _target(0)
    _place()

func queue(i: int) -> int:
    match route.stops[i].id:
        14: return 2
        15, 2: return 1
        _: return 0

func _target(i: int):
    index = i
    boarding = queue(i)
    alighting = _tickets.count(i)
    request = alighting > 0
    needed = boarding > 0 or request
    distance = route.stops[i].s - s
    phase = "drive"
    missed = false
    docked = false
    settled = 0.0
    closing = false
    door = 0.0
    service = 0.0
    _clock = 0.0

func _place():
    # Recover behind the bay, never warp directly to a successful stop.
    s = maxf(0.0, route.stops[index].s - 9.0)
    distance = route.stops[index].s - s
    offset = CURB if index == 0 else 0.0
    angle = 0.0
    speed = 0.0
    steer = 0.0
    wheel = 0.0
    acceleration = 0.0
    missed = false
    docked = false
    settled = 0.0
    _pose(route.pose(s))

func _pose(road: Dictionary):
    yaw = road.yaw + angle
    pos = road.pos + Vector2(cos(road.yaw), -sin(road.yaw)) * offset

# Project the *actual front door* into the platform frame, rather than
# accepting a bus merely because its centre passes a marker on the route.
func _gap(at: Vector2, heading: float) -> Vector2:
    var stop = route.stops[index]
    var delta: Vector2 = at + Vector2(DOOR_X, -DOOR_Z).rotated(-heading) - stop.platform
    return delta.rotated(stop.yaw)

func aligned(at: Vector2, heading: float) -> bool:
    if absf(angle_difference(heading, route.stops[index].yaw)) > deg_to_rad(8.0):
        return false
    var gap := _gap(at, heading)
    return absf(gap.y) <= 1.12 and gap.x >= -0.48 and gap.x <= 0.08

func _say(code: String):
    message = code
    _message_time = 1.7

func _score():
    var smooth := maxi(0, 100 - roundi(_roughness))
    var dock := maxi(0, 100 - roundi(_dock_cost) - recovered * 8)
    var help := maxi(0, 100 - wrong_count * 12)
    score = {"smooth":smooth, "dock":dock, "service":help,
        "total":roundi(0.30 * smooth + 0.35 * dock + 0.35 * help)}

# Localized lines use three variants per destination, never a fixed option
# index. The active line supplies the sign numbers and answer positions.
func _ask(group: int):
    question = group * 3 + _variant
    choices.clear()
    for i in route.stops.size():
        if route.stops[i].id == GROUPS[group]:
            answer = i
        if route.stops[i].id in GROUPS:
            choices.append(i)
    # Three stop buttons. Leave at least two downstream choices on the last
    # clue ("after the bakery"), even though one sign has already gone by.
    if group >= 2:
        choices.pop_front()
    else:
        choices.pop_back()
    _say("answer")

func _reply(id: String) -> bool:
    if question < 0:
        return false
    var value := id.trim_prefix("bus:answer:")
    if not value.is_valid_int() or int(value) not in choices:
        return false
    if int(value) != answer:
        wrong_count += 1
        _score()
        _say("wrong")
        return false
    _tickets.append(answer)
    correct_count += 1
    question = -1
    answer = -1
    choices.clear()
    _say("correct")
    if phase == "drive":
        alighting = _tickets.count(index)
        request = alighting > 0
        needed = boarding > 0 or request
    elif service >= 1.0:
        phase = "ready"
    return true

# An aligned driver waiting out the dwell timer is already in the right
# place. Only offer a costly second approach once the bus is at rest.
func can_recover() -> bool:
    return phase == "drive" and needed and speed == 0.0 and distance <= 6.0 \
        and not pending and question < 0 and (missed or not aligned(pos, yaw))

func act(id: String) -> bool:
    if route == null or phase == "done" or closing:
        return false
    if id.begins_with("bus:answer:"):
        return _reply(id)
    if id != "bus:door" and id != "bus:recover":
        return false
    if question >= 0 or pending:
        _say("answer")
        return false
    if id == "bus:recover":
        if not can_recover():
            return false
        recovered += 1
        _score()
        _place()
        _say("recover")
        return true
    if phase == "open":
        _say("wait")
        return false
    if phase == "ready":
        closing = true
        _clock = 0.0
        return true
    if not needed:
        _say("empty")
        return false
    if missed:
        _say("missed")
        return false
    if speed > 0.0:
        _say("brake")
        return false
    if not aligned(pos, yaw):
        _say("align")
        return false
    if not docked:
        _say("wait")
        return false
    _dock_cost += 3.5 * absf(_gap(pos, yaw).y) + 7.0 * absf(_gap(pos, yaw).x + 0.13)
    _score()
    phase = "open"
    _clock = 0.0
    match route.stops[index].id:
        14: _ask(1 if route.night else 0)
        15: _ask(2)
        2: _ask(3)
    return true

func _service_step(dt: float):
    _clock += dt
    if closing:
        door = maxf(0.0, 1.0 - _clock / FOLD)
        if door > 0.0:
            return
        closing = false
        onboard += boarding - alighting
        delivered += alighting
        _tickets.erase(index)
        history.append({"id":route.stops[index].id, "boarding":boarding,
            "alighting":alighting, "gap":_gap(pos, yaw), "skipped":false})
        if index == route.stops.size() - 1:
            phase = "done"
            _score()
        else:
            _target(index + 1)
    elif phase == "open":
        door = minf(1.0, _clock / FOLD)
        service = clampf((_clock - FOLD) / ((boarding + alighting) * WALK), 0.0, 1.0)
        if service >= 1.0 and question < 0:
            phase = "ready"

func step(dt: float, axis: float, gas: bool, brake: bool):
    if route == null or phase == "done" or not is_finite(dt) or dt <= 0.0:
        return
    if _message_time > 0.0:
        _message_time -= dt
        if _message_time <= 0.0:
            message = ""
    if phase != "drive":
        _service_step(dt)
        return
    if question >= 0:
        return
    # Trapezoid integration and bounded substeps keep the final stopping
    # distance independent of whether a frame is 1/30 or 1/120 second.
    var left := minf(dt, 0.25)
    axis = clampf(axis, -1.0, 1.0) if is_finite(axis) else 0.0
    while left > 0.000001 and question < 0:
        var h := minf(1.0 / 120.0, left)
        _drive(h, axis, gas, brake)
        left -= h

func _drive(h: float, axis: float, gas: bool, brake: bool):
    var road = route.pose(s)
    var bend := angle_difference(road.yaw, route.pose(s + 4.0).yaw)
    # Ease off in tight corners and on wet roads. All scores depend on
    # passenger comfort, alignment and service, never elapsed time.
    var wet: bool = route.night
    var top := lerpf(7.6 if wet else 9.0, 4.1 if wet else 4.8, smoothstep(0.14, 0.64, absf(bend)))
    # A station approach governor gives touch players time to line up and
    # brake. It never stops the bus: holding the pedal will miss the stop.
    if needed:
        top = minf(top, sqrt(3.4 * 3.4 + 4.2 * maxf(0.0, distance - 3.0)))
    var before := speed
    if missed:
        speed = move_toward(speed, 0.0, h * 7.0)
    elif pending:
        speed = move_toward(speed, 0.0, h * 2.6)
    elif brake:
        speed = move_toward(speed, 0.0, h * _brake_rate)
        _roughness += h * 7.0 * smoothstep(4.5, 8.5, before)
    elif gas:
        speed = move_toward(speed, top, h * (2.5 if wet else 2.9))
    else:
        speed = move_toward(speed, 0.0, h * 1.65)
    acceleration = (speed - before) / h
    var travel := h * 0.5 * (speed + before)
    steer = move_toward(steer, 0.0 if pending or missed else axis, h * 5.5)
    if travel > 0.0:
        _steering(h, travel, bend)
        s += travel * cos(angle)
        distance = route.stops[index].s - s
        if distance < -1.28:
            if not needed:
                skipped += 1
                history.append({"id":route.stops[index].id, "boarding":0,
                    "alighting":0, "gap":Vector2.ZERO, "skipped":true})
                _target(index + 1)
                _say("skip")
            elif not missed:
                missed = true
                _say("missed")
        if missed and distance <= -3.5:
            s = route.stops[index].s + 3.5
            distance = -3.5
            speed = 0.0
        _pose(route.pose(s))
        # A second passenger rings after the empty square. Bring the bus
        # to rest before showing choices so players can read hands-free.
        if not _called and s >= route.stops[1].s + 4.0:
            pending = true
            _called = true
    if pending and speed == 0.0:
        pending = false
        _ask(0 if wet else 1)
    if needed and speed == 0.0 and not missed and aligned(pos, yaw):
        settled = minf(1.0, settled + h / DWELL)
    else:
        settled = 0.0
    docked = settled >= 1.0

func _steering(h: float, travel: float, bend: float):
    # Rejoin the lane as we leave a bay. During the final approach we
    # instead retain the driver's lateral choice when they release the wheel.
    var target := -steer * lerpf(0.27, 0.16, speed / 9.0)
    if absf(steer) < 0.05 and (not needed or distance > 14.5):
        target = clampf(offset * 0.5, -0.20, 0.20)
    # Progressive curb and centreline stops keep the nose inside the road.
    target = clampf(target, (offset - CURB) * 0.58, (offset + 1.65) * 0.58)
    angle = move_toward(angle, target, h * 1.5)
    offset = clampf(offset - travel * sin(angle), -1.65, CURB)
    wheel = clampf(-bend * 1.5 + steer * 0.72, -1.0, 1.0)
    if speed > 4.5 and (absf(angle) > 0.15 or absf(bend) > 0.47 or offset < -1.05):
        _roughness += h * (speed - 4.5) * 2.5
        if _message_time <= 0.0:
            _say("slow")
