extends RefCounted

# All distances in metres and bearings clockwise from north (-Z).
# Only this visit's watchbook exists. No world clock or transport is involved.
const HOLD_SECONDS := 1.25
const LOST_SECONDS := 3.0
const RETURN_SECONDS := 7.0
const REEF_HALF_ANGLE := 5.4
const PATTERNS := [
	["short", "long"],
	["long", "short", "long"],
	["short", "short", "long"],
	["long", "short", "short"]
]

var s: Dictionary = {}
var _off_time := 0.0
var _notice_time := 0.0
var _voyage := 0.0
var _route := PackedVector2Array()
var _start_errors := 0
var _start_lost := 0
var _started := 0.0


func reset(shift: int):
	shift = clampi(shift, 0, 2)
	var boats: Array
	match shift:
		0:
			boats = [_boat("sail", "amber", 1, -17, 52, 1), _boat("ferry", "blue", 1, 19, 67, -1)]
		1:
			boats = [_boat("sail", "amber", 2, -17, 69, 1), _boat("tug", "blue", 2, 16, 58, -1)]
		_:
			boats = [_boat("ferry", "red", 2, 20, 49, -1), _boat("tug", "blue", 2, 11, 73, 1)]
	s = {
		"shift": shift, "phase": "find", "time": 0.0, "boats": boats,
		"target": 1 if shift == 1 else 0, "selected": -1,
		"bearing": [350.0, 0.0, 5.0][shift], "focus": 38.0,
		"fog": 0.0, "blocked": false, "aligned": false, "hold": 0.0,
		"pressed": false, "duration": 0.0, "pattern": PATTERNS[shift].duplicate(),
		"sent": 0, "errors": 0, "lost": 0, "notice": "", "proof": [],
		"tolerance": [4.0, 3.0, 2.5][shift], "depth": [6.0, 5.0, 4.0][shift]
	}
	_off_time = 0.0
	_notice_time = 0.0
	_voyage = 0.0
	_start_errors = 0
	_start_lost = 0
	_started = 0.0
	_route.clear()
	_weather()
	_measure()


func _boat(kind: String, lights: String, count: int, start: float, radius: float, direction: int) -> Dictionary:
	return {
		"kind": kind, "lights": lights, "count": count, "docked": false,
		"bearing": fposmod(start, 360.0), "distance": radius, "speed": radius * deg_to_rad(0.36),
		"heading": fposmod(start + 90.0 * direction, 360.0),
		"start": start, "direction": direction
	}


static func delta(a: float, b: float) -> float:
	return wrapf(a - b, -180.0, 180.0)


func _weather():
	match s.shift:
		0: s.fog = 0.06
		1: s.fog = 0.22 + 0.7 * smoothstep(-0.6, 0.75, sin(0.52 * s.time + 0.2))
		2: s.fog = 0.32 + 0.14 * sin(0.37 * s.time)


func _measure():
	var b: Dictionary = s.boats[s.target]
	s.blocked = absf(delta(s.bearing, 0.0)) <= REEF_HALF_ANGLE
	s.aligned = (s.selected == s.target and not s.blocked
		and absf(delta(b.bearing, s.bearing)) <= s.tolerance
		and absf(b.distance - s.focus) <= s.depth)
	if not s.aligned:
		s.hold = 0.0
	if s.phase == "aim":
		if s.blocked:
			s.notice = "reef"
		elif s.notice == "reef":
			s.notice = ""


func _tell(code: String):
	s.notice = code
	_notice_time = 2.8


func select(index: int) -> bool:
	if s.is_empty() or s.phase not in ["find", "aim", "signal"]:
		return false
	if index < 0 or index >= s.boats.size() or s.boats[index].docked:
		return false
	if s.selected == index:
		return true
	cancel()
	_off_time = 0.0
	s.sent = 0
	s.hold = 0.0
	if index != s.target:
		s.errors += 1
		s.selected = -1
		s.phase = "find"
		_tell("wrong")
		_measure()
		return false
	s.selected = index
	s.phase = "aim"
	s.notice = ""
	_measure()
	return true


func adjust(degrees: float, meters: float):
	if s.is_empty() or s.phase not in ["find", "aim", "signal"]:
		return
	if not is_finite(degrees) or not is_finite(meters):
		return
	s.bearing = fposmod(s.bearing + degrees, 360.0)
	s.focus = clampf(s.focus + meters, 28.0, 90.0)
	_measure()


func press() -> bool:
	if s.is_empty() or s.phase != "signal" or s.pressed or not s.aligned:
		return false
	s.pressed = true
	s.duration = 0.0
	return true


func cancel():
	if not s.is_empty():
		s.pressed = false
		s.duration = 0.0


func release_signal() -> bool:
	if s.is_empty() or not s.pressed:
		return false
	var held: float = s.duration
	cancel()
	if s.phase != "signal" or not s.aligned:
		return false
	# A local call-and-response game. Only the length of each key-down counts.
	var beat := "short" if held <= 1.0 else "long"
	if held < 0.25 or held > 2.5 or beat != s.pattern[s.sent]:
		s.errors += 1
		s.sent = 0
		_tell("retry")
		return false
	s.notice = ""
	s.sent += 1
	if s.sent == s.pattern.size():
		_begin_return()
	return true


func step(dt: float):
	if s.is_empty() or not is_finite(dt) or dt <= 0.0:
		return
	# Bound integration steps so a slow frame cannot skip the reef or a timeout.
	while dt > 0.0000001:
		var h := minf(dt, 1.0 / 30.0)
		dt -= h
		s.time += h
		_weather()
		_notice_time -= h
		if _notice_time <= 0.0 and s.notice not in ["reef", "off"]:
			s.notice = ""
		for i in s.boats.size():
			var b: Dictionary = s.boats[i]
			if b.docked:
				continue
			if i == s.target and s.phase == "return":
				_sail_home(b, h)
			else:
				# Two different ranges keep the silhouettes safely separated as they
				# cross. Slow to holding stations, always outside the reef shadow.
				var travel := tanh(0.045 * s.time)
				b.bearing = fposmod(b.start + b.direction * 8.0 * travel, 360.0)
				b.heading = fposmod(b.bearing + 90.0 * b.direction, 360.0)
				b.speed = b.distance * deg_to_rad(0.36) * (1.0 - travel * travel)
		_measure()
		_track(h)


func _track(h: float):
	if s.phase == "aim" and s.aligned:
		s.hold = minf(1.0, s.hold + h / HOLD_SECONDS)
		if s.hold >= 0.999999:
			s.phase = "signal"
			s.notice = ""
	if s.phase != "signal":
		return
	if s.aligned:
		_off_time = 0.0
		s.hold = 1.0
		if s.notice == "off":
			s.notice = ""
		# Once locked, the geared wheel follows the small drift while the
		# player keys the code. Steering out of the cone disengages the gear.
		var b: Dictionary = s.boats[s.target]
		s.bearing = fposmod(s.bearing + delta(b.bearing, s.bearing) * h * 3.0, 360.0)
		s.focus = lerpf(s.focus, b.distance, h * 3.0)
		if s.pressed:
			s.duration += h
	else:
		cancel()
		_off_time += h
		s.notice = "off"
		if _off_time >= LOST_SECONDS - 0.000001:
			s.lost += 1
			s.phase = "find"
			s.selected = -1
			s.sent = 0
			_tell("lost")


func _begin_return():
	s.phase = "return"
	_voyage = 0.0
	var b: Dictionary = s.boats[s.target]
	s.bearing = b.bearing
	s.focus = b.distance
	var start: Vector2 = Vector2.UP.rotated(deg_to_rad(b.bearing)) * b.distance
	var berth := Vector2(11.0 if s.proof.is_empty() else 18.0, -22.0)
	# Cross the meridian north of the reef, then approach the pier from due north.
	_route = PackedVector2Array([start, start + Vector2.UP.rotated(deg_to_rad(b.heading)) * 9.0,
		berth + Vector2(0.0, -21.0), berth])


func _sail_home(b: Dictionary, dt: float):
	_voyage = minf(_voyage + dt, RETURN_SECONDS)
	var u := smoothstep(0.0, RETURN_SECONDS, _voyage)
	var p := _route[0].bezier_interpolate(_route[1], _route[2], _route[3], u)
	var tangent := _route[0].bezier_derivative(_route[1], _route[2], _route[3], u)
	b.distance = p.length()
	b.bearing = fposmod(rad_to_deg(Vector2.UP.angle_to(p)), 360.0)
	b.heading = fposmod(rad_to_deg(Vector2.UP.angle_to(tangent)), 360.0)
	b.speed = tangent.length() * 6.0 * _voyage * (RETURN_SECONDS - _voyage) / pow(RETURN_SECONDS, 3)
	s.bearing = b.bearing
	s.focus = b.distance
	if _voyage >= RETURN_SECONDS - 0.000001:
		b.docked = true
		b.speed = 0.0
		s.phase = "docked"


func confirm() -> bool:
	if s.is_empty() or s.phase != "docked":
		return false
	var b: Dictionary = s.boats[s.target]
	s.proof.append({
		"index": s.target, "kind": b.kind, "lights": b.lights, "count": b.count,
		"pattern": s.pattern.duplicate(), "errors": s.errors - _start_errors,
		"lost": s.lost - _start_lost, "time": s.time - _started
	})
	if s.shift == 2 and s.proof.size() == 1:
		_started = s.time
		_start_errors = s.errors
		_start_lost = s.lost
		s.phase = "find"
		s.selected = -1
		s.target = 1
		s.pattern = PATTERNS[3].duplicate()
		s.sent = 0
		s.focus = 28.0
		_measure()
		_tell("next")
	else:
		s.phase = "done"
	return true
