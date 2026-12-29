extends RefCounted

# The turntable's unit disc is the only coordinate system stored here. The
# camera, device scale and frame rate never enter the recipe or the verdict.
const KEY = "patisserie"
const ROUND_SIZE = 3
const MAX_FILLS = 3
const ICE_POINTS = 480
const PIPE_POINTS = 960
const ICE_STROKES = 32
const PIPE_STROKES = 64
const GRID = 32
const COVER = 0.78
const FILLINGS = ["honey", "berry", "cocoa", "lemon"]
const TOPPINGS = ["berry", "lemon", "mint"]
const WIDTH = {"ice":0.24, "cream":0.064, "pink":0.064, "cocoa":0.064,
	"berry":0.11, "lemon":0.11, "mint":0.11}
const ORDERS = [
	{"layers":2, "fills":["honey"], "top":"berry", "ban":"cocoa", "pattern":"ring", "change":"lemon"},
	{"layers":2, "fills":["cocoa"], "top":"lemon", "ban":"mint", "pattern":"dots", "change":""},
	{"layers":3, "fills":["berry","honey"], "top":"mint", "ban":"lemon", "pattern":"ring", "change":"berry"},
	{"layers":2, "fills":["lemon"], "top":"berry", "ban":"mint", "pattern":"heart", "change":"lemon"},
	{"layers":3, "fills":["honey","cocoa"], "top":"lemon", "ban":"berry", "pattern":"dots", "change":"mint"},
	{"layers":3, "fills":["lemon","berry"], "top":"berry", "ban":"cocoa", "pattern":"heart", "change":""},
	{"layers":4, "fills":["cocoa","honey","cocoa"], "top":"mint", "ban":"berry", "pattern":"ring", "change":"lemon"},
	{"layers":3, "fills":["honey","lemon"], "top":"lemon", "ban":"cocoa", "pattern":"heart", "change":"berry"},
	{"layers":4, "fills":["honey","berry","lemon"], "top":"berry", "ban":"mint", "pattern":"dots", "change":""},
	{"layers":3, "fills":["cocoa","berry"], "top":"mint", "ban":"lemon", "pattern":"heart", "change":"berry"},
	{"layers":4, "fills":["lemon","honey","lemon"], "top":"mint", "ban":"cocoa", "pattern":"ring", "change":""},
	{"layers":4, "fills":["berry","cocoa","honey"], "top":"lemon", "ban":"mint", "pattern":"heart", "change":"berry"}
]

var order = {}
var fills = []
var strokes = []
var free_mode = false
var active = false
var _last = Vector2.ZERO
var _tail = 0.0
var _dots = []
var _hits = 0
var _grid = PackedByteArray()
var _area = 0
var _covered = 0
var _ice_count = 0
var _pipe_count = 0
var _ice_points = 0
var _pipe_points = 0

# The key is absent until the first order is served. JSON numbers may
# round-trip as floats, but a score is always an integer out of 300.
static func valid(record) -> bool:
	if not record is Dictionary:
		return false
	if record.is_empty():
		return true
	if record.size() != 2 or not record.get("intro") is bool or not record.intro:
		return false
	var best = record.get("best")
	return (best is int or best is float) and best >= 0 and best <= 100 * ROUND_SIZE and best == int(best)

func reset(index:int, free:bool):
	order = ORDERS[posmod(index, ORDERS.size())].duplicate(true)
	free_mode = free
	fills.clear()
	strokes.clear()
	active = false
	_dots = _make_targets(order.pattern)
	_grid.resize(GRID * GRID)
	_area = 0
	for y in GRID:
		for x in GRID:
			if _cell(x, y).length_squared() <= 1.0:
				_area += 1
	_rebuild()
	return true

func add_fill(id:String) -> bool:
	if id not in FILLINGS or fills.size() >= MAX_FILLS:
		return false
	end()
	fills.append(id)
	return true

func begin(tool:String, p:Vector2) -> bool:
	if active or not WIDTH.has(tool) or not _inside(p):
		return false
	if tool == "ice":
		if _ice_count >= ICE_STROKES or _ice_points >= ICE_POINTS:
			return false
		_ice_count += 1
	else:
		if _pipe_count >= PIPE_STROKES or _pipe_points >= PIPE_POINTS:
			return false
		_pipe_count += 1
	active = true
	_last = p
	_tail = 0.0
	strokes.append({"tool":tool, "points":[], "width":WIDTH[tool]})
	_append(p)
	return true

func _inside(p:Vector2) -> bool:
	return p.is_finite() and p.length_squared() <= 1.000001

func _append(p:Vector2) -> bool:
	var stroke = strokes.back()
	if stroke.tool == "ice":
		if _ice_points >= ICE_POINTS:
			return false
		_ice_points += 1
		_paint(p)
	else:
		if _pipe_points >= PIPE_POINTS:
			return false
		_pipe_points += 1
		if stroke.tool not in TOPPINGS:
			_mark(p)
	stroke.points.append(p)
	return true

# Carry unused arc length across input events. Subdividing a drag into more
# frames does not produce extra flowers or consume more of the point budget.
func move(p:Vector2) -> bool:
	if not active:
		return false
	if not _inside(p):
		end()
		return false
	var tool = strokes.back().tool
	if tool in TOPPINGS:
		return false
	var stride = 0.11 if tool == "ice" else 0.06
	var length = _last.distance_to(p)
	if length < 0.000001:
		return false
	var distance = stride - _tail
	var added = false
	while distance <= length + 0.000001:
		if not _append(_last.lerp(p, minf(distance / length, 1.0))):
			active = false
			return added
		distance += stride
		added = true
	_tail = maxf(0.0, length + stride - distance)
	_last = p
	return added

func end() -> bool:
	if not active:
		return false
	if _tail > 0.025:
		_append(_last)
	active = false
	return true

func cancel() -> bool:
	if not active:
		return false
	active = false
	strokes.pop_back()
	_rebuild()
	return true

func undo(phase:String) -> bool:
	if phase not in ["stack", "ice", "pipe"]:
		return false
	end()
	if phase == "stack":
		if fills.is_empty():
			return false
		fills.pop_back()
		return true
	for i in range(strokes.size()-1, -1, -1):
		if (phase == "ice") == (strokes[i].tool == "ice"):
			strokes.remove_at(i)
			_rebuild()
			return true
	return false

func clear_layer(phase:String) -> bool:
	if phase not in ["stack", "ice", "pipe"]:
		return false
	end()
	if phase == "stack":
		var had_fills = not fills.is_empty()
		fills.clear()
		return had_fills
	var old_size = strokes.size()
	for i in range(old_size-1, -1, -1):
		if (phase == "ice") == (strokes[i].tool == "ice"):
			strokes.remove_at(i)
	if old_size == strokes.size():
		return false
	_rebuild()
	return true

func _rebuild():
	_grid.fill(0)
	_hits = 0
	_covered = 0
	_ice_count = 0
	_pipe_count = 0
	_ice_points = 0
	_pipe_points = 0
	for stroke in strokes:
		if stroke.tool == "ice":
			_ice_count += 1
			_ice_points += stroke.points.size()
			for p in stroke.points:
				_paint(p)
		else:
			_pipe_count += 1
			_pipe_points += stroke.points.size()
			if stroke.tool not in TOPPINGS:
				for p in stroke.points:
					_mark(p)

func _cell(x:int, y:int) -> Vector2:
	return Vector2(x+0.5, y+0.5) * (2.0 / GRID) - Vector2.ONE

# Count the union of the spatula impressions, never the time spent rubbing.
func _paint(p:Vector2):
	if _covered == _area:
		return
	var r = WIDTH.ice
	var start = Vector2i((p + Vector2.ONE * (1.0-r)) * (GRID * 0.5))
	var stop = Vector2i((p + Vector2.ONE * (1.0+r)) * (GRID * 0.5))
	for y in range(maxi(0, start.y), mini(GRID, stop.y+1)):
		for x in range(maxi(0, start.x), mini(GRID, stop.x+1)):
			var i = y*GRID+x
			if _grid[i]:
				continue
			var cell = _cell(x, y)
			if cell.length_squared() <= 1.0 and cell.distance_squared_to(p) <= r*r:
				_grid[i] = 1
				_covered += 1

func coverage() -> float:
	return float(_covered) / maxi(_area, 1)

func _make_targets(pattern:String) -> Array:
	var points = []
	var n = 8 if pattern == "dots" else 36
	if pattern == "heart":
		# Uniform distances along the outline keep the two cusps from
		# contributing more to the grade than the sides of the heart.
		var curve = Curve2D.new()
		curve.bake_interval = 0.015
		for i in 97:
			var a = TAU * i / 96.0
			var s = sin(a)
			var h = 13*cos(a) - 5*cos(2*a) - 2*cos(3*a) - cos(4*a)
			curve.add_point(Vector2(16*s*s*s, -h-2.5) * 0.049)
		for i in n:
			points.append(curve.sample_baked(curve.get_baked_length() * i / n))
	else:
		for i in n:
			points.append(Vector2.from_angle(TAU * i / n) * 0.8)
	return points

func targets() -> Array:
	return _dots.duplicate()

func _mark(p:Vector2):
	for i in _dots.size():
		if p.distance_squared_to(_dots[i]) <= 0.17*0.17:
			_hits |= 1 << i

# A dotted border requires separate dabs, not a continuous line through all
# eight centres. Keep dots that received a dab even if a later stroke crosses.
func _mask() -> int:
	if order.pattern != "dots":
		return _hits
	var mask = 0
	for stroke in strokes:
		if stroke.tool in TOPPINGS or stroke.tool == "ice" or stroke.points.size() > 3:
			continue
		for i in _dots.size():
			if stroke.points[0].distance_squared_to(_dots[i]) <= 0.17*0.17:
				mask |= 1 << i
	return mask

func pattern_progress() -> float:
	var mask = _mask()
	var count = 0
	for i in _dots.size():
		if mask & (1 << i):
			count += 1
	return float(count) / _dots.size()

func _gap() -> int:
	var mask = _mask()
	var run = 0
	var longest = 0
	var n = _dots.size()
	for i in 2*n:
		if mask & (1 << (i%n)):
			run = 0
		else:
			run += 1
			longest = maxi(longest, run)
	return mini(n, longest)

func judge(changed:bool) -> Dictionary:
	var missing = []
	var progress = pattern_progress()
	var gap = _gap()
	var score = 100
	var on_top = false
	var forbidden = false
	var wanted = order.change if changed and order.change != "" else order.top
	for stroke in strokes:
		if stroke.tool == order.ban:
			forbidden = true
		if stroke.tool == wanted and stroke.points[0].length() <= 0.55:
			on_top = true
	if not free_mode:
		if fills != order.fills:
			missing.append("fills")
			score -= 30
		if coverage() < COVER:
			missing.append("ice")
			score -= 20 - int(15 * coverage() / COVER)
		if progress < 0.80 or gap * 6 > _dots.size():
			missing.append("pattern")
			score -= 25 - int(15 * progress)
		if not on_top:
			missing.append("top")
			score -= 15
		if forbidden:
			missing.append("ban")
			score -= 10
	return {"score":score, "missing":missing, "ok":missing.is_empty(),
		"coverage":coverage(), "pattern":progress, "gap":gap}

func covers(p:Vector2) -> bool:
	if not _inside(p):
		return false
	for stroke in strokes:
		if stroke.tool == "ice":
			for q in stroke.points:
				if p.distance_squared_to(q) <= WIDTH.ice * WIDTH.ice:
					return true
	return false

func remaining_targets() -> Array:
	var points = []
	var mask = _mask()
	for i in _dots.size():
		if (mask & (1 << i)) == 0:
			points.append(_dots[i])
	return points
