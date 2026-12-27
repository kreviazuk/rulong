extends RefCounted

# d is horizontal distance down the fall line (-Z). The terrain, gate poles
# and skier use these same metre coordinates, even in the run-out.
const RUN_OUT := 24.0
const STEP := 1.0 / 120.0
const GRIP := {"packed": 1.0, "powder": 1.18, "ice": 0.58}
const DRAG := {"packed": 0.17, "powder": 0.54, "ice": 0.06}
const LINES := {
	"lesson": [Vector2(-1.7, 15), Vector2(1.7, 31)],
	"pine": [
		Vector2(-2.8, 23), Vector2(2.6, 46), Vector2(3.7, 68),
		Vector2(-2.8, 93), Vector2(-3.6, 114), Vector2(2.9, 138), Vector2(0, 161)
	],
	"race": [
		Vector2(3.4, 22), Vector2(-3.4, 43), Vector2(2.8, 65),
		Vector2(4.2, 84), Vector2(-3.5, 110), Vector2(3.3, 132),
		Vector2(-3.9, 156), Vector2(-1.6, 177), Vector2(3.5, 198), Vector2(-3, 223)
	]
}

var s: Dictionary = {}
var _checkpoint := Vector2.ZERO

static func length_of(route: String) -> float:
	return 250.0 if route == "race" else (45.0 if route == "lesson" else 180.0)

static func width_at(route: String, _d: float) -> float:
	return 7.0 if route == "race" else 8.0

static func gates_for(route: String) -> Array:
	var gates := []
	var half := 1.95 if route == "race" else (3.2 if route == "lesson" else 2.45)
	for p: Vector2 in LINES[route]:
		gates.append({"x": p.x, "d": p.y, "half": half, "state": "ahead"})
	return gates

static func height_at(route: String, d: float) -> float:
	# Long rolls alternating with smaller snow ridges. The apron softens
	# the gradient continuously over the first few metres beyond the line.
	var end := length_of(route)
	var grade := 0.335 if route == "race" else (0.165 if route == "lesson" else 0.22)
	var u := minf(d, end)
	var y := -grade * u + 0.44 * sin(u * 0.133) - 0.036 * sin(u * 0.83)
	if d > end:
		var drop := grade - 0.05852 * cos(end * 0.133) + 0.02988 * cos(end * 0.83)
		y -= drop * 5.0 * (1.0 - exp((end - d) / 5.0))
	return y

static func surface_at(route: String, d: float) -> String:
	if route == "race":
		if (d >= 45 and d < 64) or (d >= 131 and d < 151):
			return "ice"
		if d >= 85 and d < 101:
			return "powder"
	elif route == "pine":
		if (d >= 44 and d < 68) or (d >= 107 and d < 128):
			return "powder"
		if d >= 79 and d < 90:
			return "ice"
	return "packed"

func begin(route: String) -> void:
	if not LINES.has(route):
		s = {}
		return
	_checkpoint = Vector2.ZERO
	s = {
		"route": route, "length": length_of(route), "gates": gates_for(route),
		"elapsed": 0.0, "passed": 0, "missed": 0, "falls": 0, "next": 0
	}
	_place(_checkpoint)

func _place(pos: Vector2) -> void:
	s.merge({
		"x": pos.x, "d": pos.y, "speed": 0.0, "vx": 0.0, "lean": 0.0,
		"skid": 0.0, "brake": false, "status": "running", "reason": ""
	}, true)
	_sample()

func _sample() -> void:
	s.surface = surface_at(s.route, s.d)
	s.grade = height_at(s.route, s.d - 0.5) - height_at(s.route, s.d + 0.5)

func recover(checkpoint: bool) -> void:
	if s.is_empty() or s.status not in ["fallen", "missed"]:
		return
	# Checkpoints are the last resolved gate, including those skipped in
	# place. A retry never refunds the clock, erases faults or re-awards a gate.
	if s.status == "missed":
		if checkpoint:
			s.gates[s.next].state = "ahead"
		else:
			_advance_gate()
	if checkpoint:
		_place(_checkpoint)
	else:
		var edge := width_at(s.route, s.d) - 1.5
		_place(Vector2(clampf(s.x, -edge, edge), minf(s.d, s.length)))

func _advance_gate() -> void:
	var gate: Dictionary = s.gates[s.next]
	_checkpoint = Vector2(gate.x, gate.d)
	s.next += 1

func step(dt: float, steer: float, brake: bool) -> void:
	if s.is_empty() or s.status != "running" or not is_finite(dt) or dt <= 0.0:
		return
	steer = clampf(steer, -1.0, 1.0) if is_finite(steer) else 0.0
	s.brake = brake
	# Ignore clock jumps after backgrounding. Resolve crossings in substeps
	# so the same edges and poles are judged on a slow tablet.
	dt = minf(dt, 0.25)
	while dt > 0.000001 and s.status == "running":
		var t := minf(dt, STEP)
		dt -= t
		s.elapsed += t
		_slide(t, steer, brake)
		_sample()
		_judge()
		if s.status != "running":
			s.speed = 0.0
			s.vx = 0.0

func _slide(t: float, steer: float, brake: bool) -> void:
	var grip: float = GRIP[s.surface]
	var v: float = s.speed
	s.lean = move_toward(s.lean, steer, 6.8 * t)
	s.skid = move_toward(s.skid, 1.0 if brake else 0.0, 6.0 * t)
	# Project gravity onto the slope and back onto the horizontal track.
	# Loading an edge redirects motion, a broadside skid scrubs more speed.
	var gravity: float = 9.81 * s.grade / (1.0 + s.grade * s.grade)
	var resistance: float = DRAG[s.surface] + 0.021 * v * v
	var turn_loss: float = s.lean * s.lean * v * 0.093 * grip
	var accel: float = gravity - resistance - turn_loss - 10.5 * s.skid * grip
	s.speed = maxf(0.0, v + accel * t)
	var target: float = s.speed * 0.66 * s.lean * (1.0 - 0.62 * s.skid)
	# The edges bite later and the traverse carries farther on ice.
	var vx: float = s.vx
	s.vx = lerpf(vx, target, 1.0 - exp(-8.0 * grip * t))
	s.vx = clampf(s.vx, -s.speed * 0.7, s.speed * 0.7)
	s.x += (vx + s.vx) * 0.5 * t
	s.d += (v + s.speed) * 0.5 * t

func _judge() -> void:
	if absf(s.x) >= width_at(s.route, s.d):
		_fall("forest")
		return
	if s.next < s.gates.size():
		var gate: Dictionary = s.gates[s.next]
		if s.d < gate.d:
			return
		if absf(s.x - gate.x) > gate.half:
			gate.state = "missed"
			s.missed += 1
			s.status = "missed"
			s.reason = "gate"
			return
		gate.state = "passed"
		s.passed += 1
		_advance_gate()
	if s.d >= s.length + RUN_OUT:
		s.d = s.length + RUN_OUT
		_fall("overrun")
	elif s.d >= s.length and s.brake and s.speed <= 0.05:
		s.status = "finished"

func _fall(reason: String) -> void:
	s.falls += 1
	s.status = "fallen"
	s.reason = reason
