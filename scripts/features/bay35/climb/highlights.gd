extends RefCounted

# Keep just the lead-in and landing poses of a few memorable moves. Replay
# never rewinds the real rules object and never calls the score path.
const LIMIT := 6
var _clips := []
var _at := 0
var _time := 0.0

func reset():
	_clips.clear()
	_at = 0
	_time = 0.0

func save(before:Dictionary, after:Dictionary, falling:bool, side:bool):
	var priority := 1
	if before.moves == 0 or before.lean != 0:
		priority = 2
	if falling or after.checkpoint > before.checkpoint:
		priority = 3
	if after.won:
		priority = 4
	_clips.append({"before":before, "after":after.duplicate(true), "fall":falling,
		"side":side, "priority":priority})
	if _clips.size() > LIMIT:
		var remove := 0
		for i in range(1, LIMIT):
			if _clips[i].priority < _clips[remove].priority:
				remove = i
		_clips.remove_at(remove)

func start(m:Dictionary):
	_at = 0
	_time = 0.0
	m.phase = "replay"
	m.clips = _clips.size()
	step(m, 0.0)

# A short still at either end lets the player see all four contacts.
func step(m:Dictionary, dt:float) -> bool:
	_time += dt
	if _time >= 1.45:
		_at += 1
		_time = 0.0
	if _at >= _clips.size():
		return true
	var shot:Dictionary = _clips[_at]
	m.clip = _at + 1
	m.previous = shot.before
	m.s = shot.after
	m.side = shot.side
	m.falling = shot.fall
	m.motion = clampf((_time - 0.24) / 0.88, 0.0, 1.0)
	return false
