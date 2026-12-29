extends RefCounted

# Distances and speeds are in metres and seconds. A run and its split times
# belong to this activity only. Nothing is written back to the ranch.
const STEP = 1.0 / 60.0
const CHOICE_LEAD = 12.0
const LOG_SPEED = 5.0
const APPROACH = 1.2
const JUMP_TIME = 1.0
const JUMP_COST = 0.12
const RETRY_COST = 3.0
const FLAG_COST = 2.0
const FLAG_LEAD = 16.0

var state: Dictionary = {}
var _track
var _practice := false
var _horse := true
var _training := 0.0
var _bond := 0.0
var _air := 0.0
var _tired := false
var _last_action := false
var _skid := 0.0
var _checkpoint_branch := 0
var _choosing := false

func begin(track, vehicle: String, mode: String, ranch: Dictionary = {}) -> void:
	_track = track
	_checkpoint_branch = 0
	_practice = mode == "practice"
	_horse = vehicle == "horse"
	_training = clampf(float(ranch.get("level", 0)) / 10.0, 0.0, 1.0)
	_bond = clampf(float(ranch.get("bond", 0)) / 100.0, 0.0, 1.0)
	state = {
		"vehicle": vehicle, "mode": mode, "elapsed": 0.0,
		"flags": vehicle == "horse" and mode == "time", "passed": 0, "hits": 0,
		"checkpoint": 0, "splits": [0.0], "finished": false, "retries": 0
	}
	_place()

func _place() -> void:
	state.merge({
		"s": float(_track.CHECKPOINTS[state.checkpoint]), "x": 0.0,
		"speed": 0.0, "stamina": 1.0, "gait": "idle", "jump": 0.0,
		"land": 0.0, "lean": 0.0, "steer": 0.0, "fault": "",
		"can_jump": false, "slip": 0.0, "flag_time": 0.0, "on_line": false
	}, true)
	state.branch = _checkpoint_branch
	_choosing = false
	_air = 0.0
	_skid = 0.0
	_tired = false
	_last_action = false

func retry() -> void:
	if state.is_empty() or state.finished:
		return
	# Do not refund elapsed time, roll back splits or double-charge a tap.
	if state.fault == "" and state.speed == 0.0 and state.s == _track.CHECKPOINTS[state.checkpoint]:
		return
	state.retries += 1
	if state.mode == "time":
		state.elapsed += RETRY_COST
	_place()

func step(dt: float, controls: Dictionary) -> void:
	if state.is_empty() or state.finished or not is_finite(dt) or dt <= 0.0:
		return
	var steer := clampf(float(controls.get("steer", 0.0)), -1.0, 1.0)
	var action := bool(controls.get("action", false))
	var takeoff := action and not _last_action
	_last_action = action
	var gas := bool(controls.get("gas", false))
	var brake := bool(controls.get("brake", false))
	var reverse := bool(controls.get("reverse", false))
	# Even a long frame cannot skip the bridge edge or land beyond a log.
	while dt > 0.000001 and not state.finished:
		if state.fault != "" and state.fault != "fork":
			return
		var t := minf(dt, STEP)
		dt -= t
		state.elapsed += t
		state.flag_time = maxf(0.0, state.flag_time - t)
		var choosing: bool = state.s >= _track.SPLIT - CHOICE_LEAD and state.s <= _track.SPLIT
		if choosing and absf(steer) > 0.2 and not reverse:
			_choosing = true
			state.branch = int(signf(steer))
			state.fault = ""
		elif absf(steer) < 0.1 or state.s > _track.SPLIT + 6.0 or reverse:
			_choosing = false
		if state.fault == "fork":
			if not reverse:
				continue
			state.fault = ""
		var sample: Dictionary = _track.sample(state.s, state.branch)
		state.land = maxf(0.0, state.land - 4.0 * t)
		if _horse:
			_pony(t, gas, brake, reverse, takeoff, sample.grade)
		else:
			_cycle(t, gas, brake, reverse, action, sample.grade)
		takeoff = false
		var previous_x: float = state.x
		_guide(t, 0.0 if _choosing else steer, sample.curve)
		_advance(t, previous_x)

func _pony(t: float, gas: bool, brake: bool, reverse: bool, takeoff: bool, grade: float) -> void:
	var v: float = state.speed
	if _air <= 0.0:
		var target := 0.0
		var rate := 3.1
		if brake:
			rate = 7.4
		elif reverse:
			target = -2.0
			rate = 5.5
		elif gas:
			# Training raises the gallop speed. A trusted pony recovers faster.
			var gallop := 9.0 + _training * 0.8 - maxf(grade, 0.0) * 4.0
			target = 6.0 if _practice else (4.8 if _tired else gallop)
			rate = 4.5
		v = move_toward(v, target, rate * t)
		if takeoff and v >= 3.5 and state.stamina >= JUMP_COST and state.land < 0.4:
			_air = JUMP_TIME
			state.stamina -= JUMP_COST
	if _air > 0.0:
		_air = maxf(0.0, _air - t)
		var k := _air / JUMP_TIME
		state.jump = 1.12 * 4.0 * k * (1.0 - k)
		if _air == 0.0:
			state.land = 1.0
	elif v > 6.2:
		state.stamina = maxf(0.0, state.stamina - t * (0.066 + maxf(grade, 0.0) * 0.04))
	else:
		state.stamina = minf(1.0, state.stamina + t * (0.095 + _bond * 0.055))
	if state.stamina < JUMP_COST:
		_tired = true
	elif state.stamina > 0.53:
		_tired = false
	state.speed = v
	if absf(v) < 0.05:
		state.gait = "idle"
	elif absf(v) < 3.2:
		state.gait = "walk"
	else:
		state.gait = "gallop" if v > 6.2 else "trot"

func _cycle(t: float, gas: bool, brake: bool, reverse: bool, hard: bool, grade: float) -> void:
	var v: float = state.speed
	if brake or hard:
		v = move_toward(v, 0.0, t * (11.0 if hard else 6.5))
	elif reverse:
		v = move_toward(v, -2.6, t * 5.0)
	elif v < 0.0:
		v = move_toward(v, 0.0, t * 4.0)
	elif gas or v > 0.0:
		# Pedal thrust, gravity along the road, rolling resistance and air drag.
		var thrust := 4.5 if gas else 0.0
		var gravity := -9.81 * grade / sqrt(1.0 + grade * grade)
		v = clampf(v + t * (thrust + gravity - 0.48 - 0.019 * v * v), 0.0, 14.5)
		if not gas and v < 0.05:
			v = 0.0
	if _practice:
		var limit := 4.4 if state.s >= _track.LOG - 11.0 and state.s <= _track.LOG + 1.0 else 7.8
		if v > limit:
			v = move_toward(v, limit, t * 8.0)
	state.speed = v
	if absf(v) < 0.05:
		state.gait = "idle"
	elif brake or hard:
		state.gait = "brake"
	else:
		state.gait = "pedal" if gas and not reverse else "coast"

func _guide(t: float, steer: float, curvature: float) -> void:
	var speed := absf(state.speed)
	state.steer = move_toward(state.steer, steer, t * 7.0)
	var lateral := speed * speed * curvature
	var drift := 0.0
	if not _horse:
		# Lean and counter-steer buy some grip. Above the available lateral
		# acceleration the bicycle drifts towards the outside of the turn.
		var grip: float = 8.2 + 1.8 * signf(curvature) * state.steer
		# Banked fork curves get extra support; the downhill hairpin does not.
		var demand := absf(lateral)
		if state.s >= _track.SPLIT and state.s <= _track.JOIN + 10.0:
			demand = minf(demand, speed * speed * 0.04)
		state.slip = clampf(demand / grip - 1.0, 0.0, 1.0)
		drift = -signf(lateral) * 5.3 * state.slip
		_skid = maxf(0.0, _skid + t * (state.slip if state.slip > 0.0 else -1.8))
	var lean := clampf(lateral * 0.082 + state.steer * 0.63, -1.0, 1.0)
	state.lean = move_toward(state.lean, lean * minf(speed * 0.4, 1.0), t * 4.0)
	var side: float = minf(speed * 0.52, 4.3) * state.steer * signf(state.speed)
	if _air > 0.0:
		side *= 0.2
	if absf(state.steer) < 0.05 and state.slip == 0.0:
		# Gradual return to the riding line after letting go, faster in lessons.
		state.x = move_toward(state.x, 0.0, t * minf(speed * 0.24, 1.6 if _practice else 0.8))
	# A held direction can settle into a flag lane on a touch screen.
	# Outside that approach the rider still has to respect the trail edges.
	if state.flags and state.speed > 0.0:
		var target := flag_direction()
		if state.flag_time > 0.6:
			target = _track.flag_side(state.passed - 1, state.branch)
		if side * target > 0.0:
			side *= clampf((_track.FLAG_X - target * state.x) / .26, 0.0, 1.0)
	state.x += t * (side + drift)

func flag_direction() -> int:
	if not state.flags or state.passed >= _track.FLAGS.size():
		return 0
	if _track.FLAGS[state.passed] - state.s > FLAG_LEAD:
		return 0
	return _track.flag_side(state.passed, state.branch)

func _flag(old: float, next: float, previous_x: float) -> void:
	if state.passed >= _track.FLAGS.size():
		return
	var station: float = _track.FLAGS[state.passed]
	if old >= station or next < station:
		return
	# Interpolate at the stripe, not the end of the frame. A retry retains
	# both hits and time charges so a flag cannot be collected twice.
	var offset := lerpf(previous_x, state.x, (station - old) / (next - old))
	var centre: float = _track.FLAG_X * _track.flag_side(state.passed, state.branch)
	state.on_line = absf(offset - centre) <= _track.FLAG_RADIUS
	state.passed += 1
	state.flag_time = 1.05
	if state.on_line:
		state.hits += 1
	else:
		state.elapsed += FLAG_COST

func _advance(t: float, previous_x: float) -> void:
	var old: float = state.s
	var next := clampf(old + t * state.speed, 0.0, _track.LENGTH)
	if old >= _track.LOG and next < old and next < _track.LOG + 1.5:
		next = minf(old, _track.LOG + 1.5)
	if next == old and state.speed < 0.0:
		state.speed = 0.0
		state.gait = "idle"
	if next < _track.SPLIT - CHOICE_LEAD:
		state.branch = 0
	if next >= _track.SPLIT and state.branch == 0:
		state.s = _track.SPLIT
		_stop("fork")
		return
	var width: float = _track.sample(next, state.branch).width
	if absf(state.x) > width or _skid > 0.36:
		state.x = clampf(state.x, -width, width)
		if next >= _track.BRIDGE_START and next <= _track.BRIDGE_END:
			_stop("bridge")
		else:
			_stop("turn" if state.slip > 0.0 or _skid > 0.36 else "edge")
		return
	# Test at the leading hoof / wheel so a failed run stops in front of
	# the obstacle. Forward velocity stays constant while airborne.
	var contact: float = _track.LOG - APPROACH
	var touching := old < contact and next >= contact
	if _horse:
		var eta: float = (_track.LOG - next) / maxf(0.1, state.speed)
		state.can_jump = (_air <= 0.0 and state.stamina >= JUMP_COST and state.speed >= 3.5
			and state.land < 0.4 and next < contact and eta >= 0.22 and eta <= 0.77)
		if touching:
			var k := clampf((_air - eta) / JUMP_TIME, 0.0, 1.0)
			if 1.12 * 4.0 * k * (1.0 - k) < (0.4 if _practice else 0.58):
				_stop("log")
				return
	else:
		if touching and state.speed > LOG_SPEED:
			_stop("log")
			return
		var d := absf(next - _track.LOG)
		state.jump = 0.25 * (1.0 + cos(PI * minf(d / 1.25, 1.0)))
		if old < _track.LOG + 1.25 and next >= _track.LOG + 1.25:
			state.land = 0.6
	if state.flags:
		_flag(old, next, previous_x)
	state.s = next
	# Only the next unseen checkpoint counts. Reverse and re-crossing never
	# award another split or a faster time.
	var i: int = state.checkpoint + 1
	if i < _track.CHECKPOINTS.size() and next >= _track.CHECKPOINTS[i]:
		_checkpoint_branch = state.branch
		state.checkpoint = i
		state.splits.append(state.elapsed)
	if next >= _track.LENGTH and state.checkpoint == _track.CHECKPOINTS.size() - 1:
		state.finished = true
		_stop("")

func _stop(reason: String) -> void:
	state.fault = reason
	state.speed = 0.0
	state.steer = 0.0
	state.lean = 0.0
	state.jump = 0.0
	state.gait = "idle"
	state.can_jump = false
	_air = 0.0
