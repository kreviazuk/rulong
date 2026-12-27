extends RefCounted

# Session-only. Bearings increase clockwise from north (-Z), distances in metres.
# One boat shares the signal, one shares the paint; neither clue alone suffices.
const CALLS = [
	[Vector2(56, -72), "red", 2, Vector2(0.21, 0.07)],
	[Vector2(-68, -78), "blue", 3, Vector2(0.43, -0.11)],
	[Vector2(0, -114), "yellow", 1, Vector2(-0.58, 0.16)]
]
const STEP = 1.0 / 60.0
const REACH = 10.0
const HOOK_SPEED = 3.5
const HOOK_ANGLE = 55.0
const LINE = 7.2
const HULL_GAP = 4.45
const MIN_POS = Vector2(-140, -150)
const MAX_POS = Vector2(140, 20)

var s: Dictionary
var _carry := 0.0
var _velocity := Vector2.ZERO
var _line := LINE
var _overload := 0.0


func reset(index: int):
	var i := clampi(index, 0, CALLS.size() - 1)
	var call: Array = CALLS[i]
	var next: Array = CALLS[(i + 1) % CALLS.size()]
	var point: Vector2 = call[0]
	var right := point.normalized().rotated(PI / 2.0)
	var target := (i + 1) % 3
	var boats := [{}, {}, {}]
	boats[target] = _boat(point, call[1], call[2])
	boats[(target + 1) % 3] = _boat(point * 0.48 + right * 7.0, next[1], call[2])
	boats[(target + 2) % 3] = _boat(point - right * 25.0, call[1], next[2])
	s = {
		"mission": i, "pos": Vector2.ZERO, "port": Vector2.ZERO, "radius": 10.0,
		"yaw": 0.0, "speed": 0.0, "yaw_rate": 0.0, "time": 0.0,
		"steer": 0.0, "throttle": 0.0, "wind": call[3],
		"boats": boats, "target": target, "near": -1, "can_hook": false,
		"reason": "far", "towing": false, "tension": 0.0,
		"breaks": 0, "misses": 0, "done": false
	}
	_velocity = Vector2.ZERO
	_carry = 0.0
	_line = LINE
	_overload = 0.0


func _boat(p: Vector2, paint: String, lights: int) -> Dictionary:
	return {
		"pos": p, "anchor": p, "velocity": Vector2.ZERO, "speed": 0.0,
		"yaw": Vector2.UP.angle_to(-p), "color": paint, "lamp": lights
	}


func hook() -> bool:
	if s.is_empty() or s.done or s.towing:
		return false
	_inspect()
	if not s.can_hook:
		if s.near >= 0:
			s.misses += 1
		return false
	# Pay out enough line on the first catch, then take up the extra gradually.
	_line = maxf(LINE, s.pos.distance_to(s.boats[s.target].pos))
	_overload = 0.0
	s.towing = true
	_inspect()
	return true


func detach() -> bool:
	if s.is_empty() or s.done or not s.towing:
		return false
	var boat: Dictionary = s.boats[s.target]
	boat.anchor = boat.pos
	s.towing = false
	s.tension = 0.0
	_inspect()
	return true


func _inspect():
	s.near = -1
	s.can_hook = false
	if s.done:
		s.reason = "done"
	elif s.towing:
		s.reason = "strain" if s.tension >= 0.8 else ("slack" if s.tension < 0.08 else "tow")
	else:
		var closest := REACH
		for i in s.boats.size():
			var d: float = s.pos.distance_to(s.boats[i].pos)
			if d <= closest:
				closest = d
				s.near = i
		if s.near < 0:
			s.reason = "far"
		elif s.near != s.target:
			s.reason = "wrong"
		elif absf(s.speed) > HOOK_SPEED:
			s.reason = "fast"
		elif absf(Vector2.UP.rotated(s.yaw).angle_to(s.boats[s.target].pos - s.pos)) > deg_to_rad(HOOK_ANGLE):
			s.reason = "angle"
		else:
			s.reason = "ready"
			s.can_hook = true


func step(dt: float, steer: float, throttle: float):
	if s.is_empty() or s.done or dt <= 0.0 or not is_finite(dt):
		return
	_carry += minf(dt, 1.0)
	while _carry + 1.0e-9 >= STEP and not s.done:
		_carry -= STEP
		_drive(clampf(steer, -1.0, 1.0), clampf(throttle, -1.0, 1.0))
		_drift()
		if s.towing and s.pos.distance_to(s.port) <= s.radius and s.boats[s.target].pos.distance_to(s.port) <= s.radius:
			s.done = true
	_inspect()


func _swell(p: Vector2) -> Vector2:
	var t: float = s.time
	return Vector2(sin(1.2 * t + 0.11 * p.y), 0.8 * cos(1.8 * t - 0.15 * p.x)) * (0.13 + 0.06 * s.mission)


func _drive(steer: float, throttle: float):
	s.time += STEP
	s.steer = move_toward(s.steer, steer, 8.0 * STEP)
	s.throttle = move_toward(s.throttle, throttle, 6.5 * STEP)
	# A small harbour thruster permits turning in place. Speed reduces authority.
	var turn := lerpf(1.88, 0.92, smoothstep(2.0, 15.0, absf(s.speed)))
	s.yaw_rate = lerpf(s.yaw_rate, s.steer * turn, 1.0 - exp(-9.0 * STEP))
	s.yaw = wrapf(s.yaw + s.yaw_rate * STEP, -PI, PI)
	var limit := 11.0 if s.towing else 15.0
	var goal: float = s.throttle * (limit if s.throttle > 0.0 else 4.0)
	var acceleration := 3.55 if s.towing else 6.4
	if goal * s.speed < 0.0:
		acceleration = 10.0
	elif absf(goal) < absf(s.speed):
		acceleration = 2.1 + 0.62 * absf(s.speed)
	s.speed = move_toward(s.speed, goal, acceleration * STEP)
	var bow := Vector2.UP.rotated(s.yaw)
	var drift: Vector2 = s.wind * (0.18 + 0.82 * smoothstep(0.0, 5.0, absf(s.speed)))
	_velocity = _velocity.lerp(bow * s.speed + drift + _swell(s.pos), 1.0 - exp(-7.0 * STEP))
	s.pos += _velocity * STEP
	if s.pos != s.pos.clamp(MIN_POS, MAX_POS):
		s.pos = s.pos.clamp(MIN_POS, MAX_POS)
		s.speed *= 0.85


func _drift():
	for i in s.boats.size():
		var boat: Dictionary = s.boats[i]
		var velocity: Vector2 = boat.velocity
		var delta: Vector2 = s.pos - boat.pos
		var gap := delta.length()
		var axis := delta.normalized() if gap > 0.001 else Vector2.UP
		# A fender absorbs closing speed; do not let the two hulls phase through.
		if gap < HULL_GAP:
			s.pos = (boat.pos + axis * HULL_GAP).clamp(MIN_POS, MAX_POS)
			_velocity -= axis * minf(0.0, _velocity.dot(axis))
		var water: Vector2 = s.wind + _swell(boat.pos)
		if i == s.target and s.towing:
			var pull := _load(gap, axis.dot(_velocity - velocity))
			velocity += (pull * axis - 1.6 * (velocity - water)) * STEP
			if s.tension > 0.08:
				boat.yaw = lerp_angle(boat.yaw, Vector2.UP.angle_to(axis), 1.0 - exp(-2.4 * STEP))
		else:
			# Free boats swing around a sea anchor. A released boat coasts to rest
			# locally, never travelling all the way back to the original call.
			velocity += ((boat.anchor - boat.pos) * 0.85 + 1.6 * (water - velocity)) * STEP
		boat.pos = (boat.pos + velocity * STEP).clamp(MIN_POS, MAX_POS)
		boat.velocity = velocity
		boat.speed = velocity.length()


func _load(gap: float, opening_speed: float) -> float:
	# A damped line can pull but never push. Ignore short wave shocks, break
	# only after sustained overload. A gentle cruise leaves a safety margin.
	_line = move_toward(_line, LINE, STEP)
	var force := maxf(0.0, 10.5 * (gap - _line) + 4.2 * opening_speed) if gap > _line else 0.0
	s.tension = lerpf(s.tension, minf(1.0, force / 16.0), 1.0 - exp(-4.0 * STEP))
	_overload = maxf(0.0, _overload + (STEP if s.tension > 0.91 else -2.0 * STEP))
	if _overload > 1.4:
		s.breaks += 1
		detach()
		return 0.0
	return force
