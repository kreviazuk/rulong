extends RefCounted

# Workshop prices belong to the customer's brief. They never touch the
# player's wallet, inventory, gifts or date reservations.
const Num = preload("res://scripts/features/learning_book.gd")
const KEY = "bay34_florist"
const MAX_STEMS = 9
const MAX_ALBUM = 8
const VASE_PRICES = [0, 2]
const FLOWERS = [
	{"color":"red", "price":5},
	{"color":"pink", "price":6},
	{"color":"white", "price":3},
	{"color":"yellow", "price":5},
	{"color":"violet", "price":3},
	{"color":"blue", "price":4},
	{"color":"white", "price":5},
	{"color":"pink", "price":4}
]
const ORDERS = [
	{"budget":22, "color":"pink", "avoid":"yellow", "ban":4, "count":4, "shape":"dome"},
	{"budget":18, "color":"yellow", "avoid":"violet", "ban":0, "count":3, "shape":"fan"},
	{"budget":26, "color":"white", "avoid":"red", "ban":3, "count":5, "shape":"spire"},
	{"budget":20, "color":"red", "avoid":"blue", "ban":6, "count":4, "shape":"dome"},
	{"budget":24, "color":"blue", "avoid":"pink", "ban":0, "count":5, "shape":"fan"},
	{"budget":16, "color":"violet", "avoid":"yellow", "ban":1, "count":3, "shape":"spire"}
]
const MIN_GAP = 0.18
const EPS = 0.000001

static func empty_data() -> Dictionary:
	return {"draft":{}, "album":[]}

static func blank(order) -> Dictionary:
	if not Num.integer(order, -1, ORDERS.size()-1):
		return {}
	return {"order":int(order), "vase":0, "stems":[], "wrap":0, "asked":0}

static func _coordinate(value) -> bool:
	return (value is int or value is float) and is_finite(value) and absf(value) <= 1.0

static func _offset(stem) -> Vector2:
	return Vector2(stem.x, stem.z)

static func _stem_ok(stem) -> bool:
	if not stem is Dictionary or stem.size() != 4:
		return false
	if not Num.integer(stem.get("id"), 0, FLOWERS.size()-1) or not Num.integer(stem.get("length"), 20, 100):
		return false
	return _coordinate(stem.get("x")) and _coordinate(stem.get("z")) and _offset(stem).length() <= 1.0 + EPS

static func _clearance(stems, limit, stem) -> bool:
	for i in limit:
		if _offset(stems[i]).distance_to(_offset(stem)) + EPS < MIN_GAP:
			return false
	return true

static func _work_ok(w) -> bool:
	if not w is Dictionary or w.size() != 5 or not Num.integer(w.get("order"), -1, ORDERS.size()-1):
		return false
	if not Num.integer(w.get("vase"), 0, VASE_PRICES.size()-1) or not Num.integer(w.get("wrap"), 0, 3):
		return false
	if not Num.integer(w.get("asked"), 0, 0 if w.order == -1 else 3):
		return false
	if not w.get("stems") is Array or w.stems.size() > MAX_STEMS:
		return false
	for i in w.stems.size():
		if not _stem_ok(w.stems[i]) or not _clearance(w.stems, i, w.stems[i]):
			return false
	return true

static func fits(w, stem) -> bool:
	return _work_ok(w) and w.wrap == 0 and w.stems.size() < MAX_STEMS and _stem_ok(stem) and _clearance(w.stems, w.stems.size(), stem)

static func insert(w, stem) -> bool:
	if not fits(w, stem):
		return false
	w.stems.append(stem.duplicate())
	return true

static func remove(w, index) -> Dictionary:
	if not _work_ok(w) or w.wrap != 0 or not Num.integer(index, 0, w.stems.size()-1):
		return {}
	return w.stems.pop_at(int(index))

static func trim(stem, length) -> bool:
	if not _stem_ok(stem) or not Num.integer(length, 20, stem.length):
		return false
	stem.length = int(length)
	return true

static func cost(w) -> int:
	if not _work_ok(w):
		return -1
	var total = int(VASE_PRICES[int(w.vase)])
	for stem in w.stems:
		total += FLOWERS[int(stem.id)].price
	return total

# Evaluate in vase coordinates, independent of camera azimuth, stem order and
# flower IDs. A fan spreads across the mouth, a dome descends at its rim,
# and a spire has a single central summit above the next highest flower.
static func _shape(stems, shape) -> bool:
	var summit = -1
	var rim = 101
	var second = -1
	for i in stems.size():
		var pos = _offset(stems[i])
		var height = int(stems[i].length)
		if shape == "fan":
			for j in i:
				if pos.distance_to(_offset(stems[j])) + EPS >= 1.1:
					return true
		if pos.length() <= 0.45 + EPS and height > summit:
			second = maxi(second, summit)
			summit = height
		else:
			second = maxi(second, height)
		if pos.length() + EPS >= 0.55:
			rim = mini(rim, height)
	if shape == "spire":
		return second >= 0 and summit >= second + 12
	return shape == "dome" and summit >= rim + 8

static func judge(w) -> Dictionary:
	if not _work_ok(w):
		return {"ok":false, "issues":["invalid"], "score":0}
	if w.stems.is_empty():
		return {"ok":false, "issues":["empty"], "score":0}
	if w.order == -1:
		return {"ok":true, "issues":[], "score":100}
	var brief = ORDERS[int(w.order)]
	var colors = {}
	var banned = false
	var low = 100
	var high = 20
	for stem in w.stems:
		colors[FLOWERS[int(stem.id)].color] = true
		banned = banned or stem.id == brief.ban
		low = mini(low, int(stem.length))
		high = maxi(high, int(stem.length))
	var issues = []
	if cost(w) > brief.budget:
		issues.append("budget")
	if colors.has(brief.avoid):
		issues.append("avoid")
	if banned:
		issues.append("ban")
	if not colors.has(brief.color):
		issues.append("color")
	if low < 45:
		issues.append("short")
	if high > 95:
		issues.append("long")
	if w.stems.size() < brief.count:
		issues.append("count")
	if high - low < 8:
		issues.append("layers")
	if not _shape(w.stems, brief.shape):
		issues.append(brief.shape)
	return {"ok":issues.is_empty(), "issues":issues, "score":100 - issues.size() * 11}

# Unfinished arrangements may still need corrections. Published ones must
# always be reproducible from bounded, JSON-safe stem data and pass the brief.
static func _finished(w) -> bool:
	return w is Dictionary and Num.integer(w.get("wrap"), 3, 3) and judge(w).ok

static func valid(d, _s) -> bool:
	if not d is Dictionary:
		return false
	if d.is_empty():
		return true
	if d.size() != 2 or not d.get("draft") is Dictionary or not d.get("album") is Array:
		return false
	if d.album.size() > MAX_ALBUM:
		return false
	# Folding is only possible after the arrangement passes the brief.
	if not d.draft.is_empty():
		if not _work_ok(d.draft) or (d.draft.wrap > 0 and not judge(d.draft).ok):
			return false
	for work in d.album:
		if not _finished(work):
			return false
	return true

# Only mutate the isolated candidate passed by the activity. The caller
# publishes it after a successful save, and guards its delivery transition.
static func record(d, w) -> bool:
	if not valid(d, null) or not _finished(w):
		return false
	var album = d.get("album", []).duplicate()
	album.push_front(w.duplicate(true))
	album.resize(mini(album.size(), MAX_ALBUM))
	d.album = album
	d.draft = {}
	return true
