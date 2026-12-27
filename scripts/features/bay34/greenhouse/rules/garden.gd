extends RefCounted

# A balcony has its own harvest counter. No currency, food, furniture or
# progress in either of the other gardens is involved.
const Num = preload("res://scripts/features/learning_book.gd")
const KEY = "bay34_greenhouse"
const MAX_DAY = 2147483647
const MAX_HARVESTS = 999999
const SUN = [3, 3, 3, 2, 1, 2]
const MIN_LIGHT = [1, 3, 2] # mint, strawberry, daisy
const MAX_LIGHT = [2, 3, 3]
const RIPE = 4
const CAPACITY = 3

static func _pot(crop := -1, stage := 0, water := 0) -> Dictionary:
	return {"crop":crop, "stage":stage, "water":water}

static func fresh(day: int, trial: bool = false) -> Dictionary:
	var pots := []
	if trial:
		pots = [_pot(2, 4, 2), _pot(1, 4, 2), _pot(1, 3, 3),
			_pot(0, 3, 1), _pot(), _pot(0, 2, 2)]
	else:
		for i in SUN.size():
			pots.append(_pot())
	return {"day":day, "shade":false, "vent":false, "trial":trial, "harvests":0, "pots":pots}

# The watermark can lead the calendar after time travel. Keep the data
# readable, but never replay those days or allow actions in the past.
static func valid(d, _s) -> bool:
	if not d is Dictionary or d.size() != 6 or not Num.integer(d.get("day"), 1, MAX_DAY):
		return false
	for key in ["shade", "vent", "trial"]:
		if not d.get(key) is bool:
			return false
	if not Num.integer(d.get("harvests"), 0, 0 if d.trial else MAX_HARVESTS):
		return false
	if not d.get("pots") is Array or d.pots.size() != SUN.size():
		return false
	for p in d.pots:
		if not p is Dictionary or p.size() != 3 or not Num.integer(p.get("crop"), -1, 2):
			return false
		if not Num.integer(p.get("stage"), 0, RIPE) or not Num.integer(p.get("water"), 0, CAPACITY):
			return false
		if p.crop == -1 and (p.stage != 0 or p.water != 0):
			return false
	return true

static func _light(d, i: int) -> int:
	return SUN[i] - int(d.shade)

static func _issue(d, p, light: int) -> String:
	if p.crop < 0: return "empty"
	if p.stage == RIPE: return "ready"
	if p.water == 0: return "dry"
	if light < MIN_LIGHT[int(p.crop)]: return "dim"
	if light > MAX_LIGHT[int(p.crop)]: return "hot"
	if p.stage >= 2 and not d.vent: return "air"
	return ""

static func view(d) -> Dictionary:
	var snapshot: Dictionary = d.duplicate(true)
	for i in SUN.size():
		var p = snapshot.pots[i]
		p.crop = int(p.crop)
		p.stage = int(p.stage)
		p.water = int(p.water)
		p.light = _light(d, i)
		p.issue = _issue(d, p, p.light)
		p.wilt = p.issue == "dry"
	return snapshot

# No irrigation occurs offscreen. At most three wet mornings can elapse
# before every pot is either dormant or ripe, regardless of the day gap.
static func advance(d, day: int) -> void:
	if not valid(d, null) or day <= d.day or day > MAX_DAY:
		return
	var mornings := mini(day - int(d.day), CAPACITY)
	for i in SUN.size():
		var p = d.pots[i]
		var light := _light(d, i)
		for n in mornings:
			if p.crop < 0 or p.water == 0 or p.stage == RIPE:
				break
			if _issue(d, p, light).is_empty():
				p.stage += 1
			p.water -= 1
	d.day = day

# Apply to a copy so even a refused action on a later day is a no-op.
static func act(d, day: int, action: String, i: int, arg: int = -1) -> String:
	if not valid(d, null) or day > MAX_DAY or i < 0 or i >= SUN.size():
		return "invalid"
	if day < d.day:
		return "rollback"
	var next: Dictionary = d.duplicate(true)
	advance(next, day)
	var p = next.pots[i]
	match action:
		"plant":
			if arg < 0 or arg >= MIN_LIGHT.size(): return "invalid"
			if p.crop >= 0: return "occupied"
			next.pots[i] = _pot(arg, 0, 1)
		"water":
			if p.crop < 0: return "empty"
			if p.stage == RIPE: return "ready"
			if p.water == CAPACITY: return "full"
			p.water = CAPACITY
		"move":
			if arg < 0 or arg >= SUN.size(): return "invalid"
			if arg == i: return "same"
			if p.crop < 0 and next.pots[arg].crop < 0: return "empty"
			next.pots[i] = next.pots[arg]
			next.pots[arg] = p
		"shade": next.shade = not next.shade
		"vent": next.vent = not next.vent
		"harvest":
			if p.crop < 0: return "empty"
			if p.stage != RIPE: return "unripe"
			if not next.trial:
				if next.harvests >= MAX_HARVESTS: return "limit"
				next.harvests += 1
			next.pots[i] = _pot()
		_: return "invalid"
	d.merge(next, true)
	return ""
