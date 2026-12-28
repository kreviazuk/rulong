extends RefCounted

# Each pitch has its own holds in metres. Coordinates describe the contact
# surface, not the back of the bolt. Hands and feet can reuse the same holds.
const START := [[-.30,1.45], [.30,1.45], [-.24,.24], [.24,.24]]
const LINES := [
	[[.27,.63], [-.33,1.83], [-.28,.66], [.33,1.88],
	 [-.45,1.04], [-.63,2.25], [.09,1.02], [.02,2.28],
	 [.30,2.65], [-.30,2.65], [-.42,3.06], [.24,3.06],
	 [-.55,3.46], [.02,3.46]],
	[[.78,.51], [1.11,1.74], [.47,.84], [.59,2.09],
	 [1.06,.93], [1.24,2.15], [1.27,1.36], [1.32,2.56],
	 [.71,1.30], [.72,2.54], [1.12,2.99], [.56,1.72],
	 [.50,2.95], [.40,3.37], [1.09,3.40]],
	[[-.62,.56], [-.88,1.82], [-.03,.57], [-.17,1.78],
	 [-.94,.94], [-1.17,2.21], [-.33,.99], [-.51,2.22],
	 [-1.16,1.41], [-1.43,2.64], [-.70,1.35], [-.74,2.63],
	 [-.51,3.05], [-1.37,1.81], [-1.15,3.04], [-.26,3.45], [-.92,3.49]]
]
const BELAYS := [[13,12], [13,11], [13,15]]
const FINISHES := [[16,17], [17,18], [20,19]]
# Coaching examples only, never used to authorise a move. Each triplet is
# [left hand / right hand / left foot / right foot (0..3), hold, lean].
const BETA := [
	[[3,4,0],[0,5,0],[2,6,0],[1,7,0],
	 [2,8,0],[0,9,-1],[3,10,-1],[1,11,0],
	 [3,1,0],[1,12,1],[2,0,0],[0,13,0],
	 [2,5,0],[0,14,-1],[3,7,0],[1,15,0],
	 [2,9,0],[0,16,-1],[3,11,-1],[1,17,0]],
	[[3,4,0],[2,3,1],[1,5,1],[0,1,1],
	 [2,6,1],[0,7,1],[3,8,0],[1,9,1],
	 [3,10,0],[1,11,1],[2,12,0],[0,13,0],
	 [3,5,0],[1,14,0],[2,15,0],[0,16,-1],
	 [2,7,0],[0,17,-1],[3,9,0],[1,18,1]],
	[[2,4,0],[0,5,-1],[3,6,-1],[1,7,-1],
	 [2,8,0],[0,9,-1],[3,10,-1],[1,11,-1],
	 [2,12,0],[3,14,-1],[0,13,-1],[1,15,-1],
	 [3,5,0],[1,16,1],[2,17,0],[0,18,0],
	 [3,11,0],[2,9,1],[1,19,1],[0,20,0]]
]
const JOINTS := [
	Vector3(-.17,.44,-.04), Vector3(.17,.44,-.04),
	Vector3(-.11,0,0), Vector3(.11,0,0)
]
const REACH := [.81, .81, .86, .86]
const LEAN := .16
const NO_POSE := Vector3.INF

var s := {}
var _anchor := {}
var _history := []
var _hint_key := []
var _hint_move := []

func begin(route: int, practice: bool):
	route = clampi(route, 0, LINES.size() - 1)
	_hint_key.clear()
	var holds := []
	for xy in START + LINES[route]:
		var lip := clampf((xy[1] - 1.75) / .84, 0., 1.)
		var relief := 0. if holds.size() < 4 else .025 * sin(holds.size() * 2.4)
		holds.append(Vector3(xy[0], xy[1], .13 + lip * [.12, .19, .30][route] + relief))
	s = {
		"route": route, "practice": practice, "holds": holds, "grip": [0,1,2,3],
		"belay": BELAYS[route], "finish": FINISHES[route], "lean": 0,
		"stamina": 100., "moves": 0, "checkpoint": 0, "falls": 0, "won": false
	}
	s.hip = _pose(s.grip, 0)
	_checkpoint()

func solution(route: int) -> Array:
	return BETA[route].duplicate(true) if route >= 0 and route < BETA.size() else []

func hint() -> Array:
	if s.is_empty() or s.won:
		return []
	var key := [s.grip.duplicate(), s.stamina]
	if _hint_key != key:
		_hint_key = key
		_hint_move = _coach()
	return _hint_move.duplicate()

func _coach() -> Array:
	var grips := [0,1,2,3]
	var positions := [grips.duplicate()]
	for action in BETA[s.route]:
		if grips == s.grip:
			return action.duplicate()
		grips[action[0]] = action[1]
		positions.append(grips.duplicate())
	# For a different sequence, look first for a one-move link back to
	# the highest possible stance. A probe cannot affect the real undo log.
	var probe = get_script().new()
	probe.s = s.duplicate()
	probe.s.grip = s.grip.duplicate()
	positions.reverse()
	for changes in range(1, 5):
		for goal in positions:
			var count := 0
			for i in 4:
				if goal[i] != s.grip[i]:
					count += 1
			if changes != count:
				continue
			var action: Array = probe._link(goal)
			if not action.is_empty():
				return action
	return []

# Try the differing limbs in any order. Each recursion places one limb
# on its goal so there are at most four levels and no loops.
func _link(goal: Array) -> Array:
	var before := _snapshot()
	for i in 4:
		if s.grip[i] == goal[i]:
			continue
		for lean in [0, -1, 1]:
			shift(lean)
			if check(i, goal[i]) != "":
				continue
			s.stamina -= _effort(i, goal[i])
			s.grip[i] = goal[i]
			if goal == s.grip or not _link(goal).is_empty():
				return [i, goal[i], lean]
			_restore(before)
	_restore(before)
	return []

# A crouch or extension changes the horizontal interval each limb can
# support. Intersect all four intervals; leaning stops at the first taut
# limb. The same fit drives both the character's hips and move validation.
func _pose(grip: Array, lean: int) -> Vector3:
	var centre := Vector3.ZERO
	for id in grip:
		centre += s.holds[id]
	centre = centre * .25 + Vector3(lean * LEAN, -.065, .27)
	for dy in [0., -.035, .035, -.07, .07, -.105, .105, -.14, .14, -.175, .175]:
		var left := -INF
		var right := INF
		var y: float = centre.y + dy
		for i in 4:
			var p: Vector3 = s.holds[grip[i]] - JOINTS[i]
			var radius_sq: float = REACH[i] * REACH[i] - (p.y-y)*(p.y-y) - (p.z-centre.z)*(p.z-centre.z)
			if radius_sq < 0.:
				left = INF
				break
			var width := sqrt(radius_sq)
			left = maxf(left, p.x - width)
			right = minf(right, p.x + width)
		if left <= right:
			return Vector3(clampf(centre.x, left, right), y, centre.z)
	return NO_POSE

func shift(lean: int) -> String:
	if s.is_empty() or s.won or lean < -1 or lean > 1:
		return "invalid"
	s.lean = lean
	s.hip = _pose(s.grip, lean)
	return ""

# An extended arm on a roof and a long swing cost more than a short step.
func _effort(limb: int, id: int) -> float:
	if s.practice:
		return 0.
	var target: Vector3 = s.holds[id]
	var distance := target.distance_to(s.holds[s.grip[limb]])
	var load := target.distance_to(s.hip + JOINTS[limb]) / float(REACH[limb])
	var roof := maxf(0., target.z - .15)
	return 2.5 + distance * 3. + load * load * 5. + roof * 6.

func check(limb: int, id: int) -> String:
	if s.is_empty() or s.won or limb < 0 or limb > 3 or id < 0 or id >= s.holds.size():
		return "invalid"
	if s.grip[limb] == id:
		return "same"
	if id in s.grip:
		return "occupied"
	var target: Vector3 = s.holds[id]
	var other: Vector3 = s.holds[s.grip[limb ^ 1]]
	if (target.x - other.x) * (-1. if limb % 2 == 0 else 1.) < -.06:
		return "cross"
	# Limit the swing as well as the final extension: a high foot must
	# step up via an intermediate ledge rather than sweep through the torso.
	if target.distance_to(s.holds[s.grip[limb]]) > (1.02 if limb < 2 else .90):
		return "reach"
	var hips: Vector3 = s.hip
	if target.distance_to(hips + JOINTS[limb]) > REACH[limb]:
		return "reach"
	# With the selected limb off the wall, the three remaining contacts must
	# carry the hips. Hanging under a lip reduces the allowed lateral moment.
	var support := 0.
	for i in 4:
		if i != limb:
			support += s.holds[s.grip[i]].x
	if absf(hips.x - support / 3.) > .32 - maxf(0., hips.z - .4) * .12:
		return "balance"
	var grip: Array = s.grip.duplicate()
	grip[limb] = id
	var low_hand := minf(s.holds[grip[0]].y, s.holds[grip[1]].y)
	var high_foot := maxf(s.holds[grip[2]].y, s.holds[grip[3]].y)
	if low_hand < high_foot + .20 or _pose(grip, s.lean) == NO_POSE:
		return "reach"
	if not s.practice and s.stamina < _effort(limb, id):
		return "stamina"
	return ""

func move(limb: int, id: int) -> String:
	var reason := check(limb, id)
	if reason == "stamina":
		fall()
	if not reason.is_empty():
		return reason
	_history.append(_snapshot())
	if _history.size() > 64:
		_history.pop_front()
	s.stamina -= _effort(limb, id)
	s.grip[limb] = id
	s.hip = _pose(s.grip, s.lean)
	s.moves += 1
	var belay_height := minf(s.holds[s.belay[0]].y, s.holds[s.belay[1]].y)
	if s.checkpoint == 0 and minf(s.holds[s.grip[0]].y, s.holds[s.grip[1]].y) >= belay_height:
		_checkpoint()
	s.won = s.grip[0] == s.finish[0] and s.grip[1] == s.finish[1]
	return ""

func _snapshot() -> Dictionary:
	return {"grip": s.grip.duplicate(), "moves": s.moves, "lean": s.lean, "stamina": s.stamina}

func _checkpoint():
	s.checkpoint = s.moves
	s.stamina = 100.
	_anchor = _snapshot()
	_history.clear()

func _restore(pose: Dictionary):
	s.grip = pose.grip.duplicate()
	s.moves = pose.moves
	s.stamina = pose.stamina
	shift(pose.lean)

func undo() -> bool:
	if _history.is_empty() or s.won:
		return false
	_restore(_history.pop_back())
	return true

func fall():
	if s.is_empty() or s.won:
		return
	s.falls += 1
	_history.clear()
	_restore(_anchor)
