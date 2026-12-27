extends RefCounted

# The host owns the shop, the save transaction and the input route. No Desk.open
# for this activity until the shared Lights validator knows about Book.KEY.
const Book = preload("rules/book.gd")
const Studio = preload("art/studio.gd")
const BenchUI = preload("feedback/panel.gd")
const Controls = preload("feedback/controls.gd")
const LENGTHS = [88, 70, 72, 77, 66, 76, 64, 71, 69]
const SLOTS = [
	Vector2.ZERO, Vector2(-0.74, 0.04), Vector2(0.73, -0.08),
	Vector2(-0.14, -0.78), Vector2(0.11, 0.79), Vector2(0.55, -0.62),
	Vector2(-0.59, 0.56), Vector2(-0.67, -0.50), Vector2(0.65, 0.49)
]

var book = Book.new()
var stage = Studio.new()
var ui = BenchUI.new()
var controls = Controls.new()
var field = Rect2(0, 0, 1000, 500)
var hot = {}
var plan = Rect2()
var phase = "home"
var angle = 0.0
var selected = -1
var loose = {}
var preview = 0
var page = 0
var message = ""
var notice = 0.0
var paused = false
var leaving = true
var w = {}
var data = Book.empty_data()
var _target = -1
var _save = Callable()
var _exit = Callable()
var _language = Callable()
var _saving = false
var _mounted = false
var _snapshot = {}
var _pocket = Book.empty_data()

static func valid(d, s):
	return Book.valid(d, s)

func start(h):
	release()
	leaving = false
	paused = false
	_save = h.data.get("florist_save", Callable())
	_exit = h.data.get("florist_exit", Callable())
	var store = h.data.get("florist_store", _pocket)
	if not Book.valid(store, h.s):
		# Never repair an unknown schema by writing an empty book over it.
		data = Book.empty_data()
		_home()
		phase = "blocked"
		return
	data = store
	if data.is_empty():
		data.merge(Book.empty_data())
	_snapshot = data.duplicate(true)
	_home()

func mount(_h, g):
	if leaving or _mounted:
		return
	_language = Callable(g, "toggle_language")
	_mount_size(g.get_viewport().get_visible_rect().size)
	stage.start(g, clampi(int(g.venues.coast.quality), 0, 2))
	_mounted = true
	stage.resize(field.size)
	sync()
	stage.pause(paused)

func _mount_size(size):
	if size == field.size or size.x < 1 or size.y < 1:
		return
	controls.cancel(self)
	field.size = size
	hot.clear()
	plan = Rect2()
	if _mounted:
		stage.resize(size)
		sync()

func tick(_h, dt):
	if leaving or paused:
		return
	var step = clampf(dt, 0, 0.08)
	notice = maxf(0, notice - step)
	if _mounted:
		stage.tick(step)

func draw(h):
	if leaving or not _mounted:
		return
	_mount_size(h.ui.get_viewport().get_visible_rect().size)
	if DisplayServer.get_name() != "headless":
		h.ui.draw_texture_rect(stage.viewport.get_texture(), field, false)
	hot.clear()
	plan = Rect2()
	ui.draw(h, self)

func input(_h, kind, p):
	if not leaving:
		controls.pointer(self, Controls.DESK, kind, p)

func capture_input(_g, _f, e) -> bool:
	if leaving:
		return false
	if not paused:
		controls.capture(self, e)
	return true

func suspend():
	if leaving:
		return
	controls.cancel(self)
	paused = true
	if _mounted:
		sync()
		stage.pause(true)

func resume():
	if leaving:
		return
	paused = false
	if _mounted:
		stage.pause(false)

func release():
	controls.cancel(self)
	paused = true
	leaving = true
	hot.clear()
	_save = Callable()
	_exit = Callable()
	_language = Callable()
	if _mounted:
		stage.clear()
		stage = Studio.new()
		_mounted = false

func sync():
	if _mounted:
		var held = loose
		if phase == "trim":
			held = loose.duplicate()
			held.max_length = loose.length
			held.length = preview
		stage.sync(w, angle, selected, held, phase)

# The art can choose a different render scale at each quality tier.
func bloom(i):
	return field.position + stage.bloom(i) * field.size / Vector2(stage.viewport.size)

func select(i):
	selected = i if i >= 0 and i < w.stems.size() else -1
	hot.clear()
	sync()

func pick(p):
	if not _mounted or phase != "bench":
		return
	var radius = clampf(field.size.y * 0.071, 26, 45)
	var hits = []
	for i in w.stems.size():
		var distance = p.distance_to(bloom(i))
		if distance <= radius:
			hits.append(i)
	# Bloom centers are reliable targets. When two flowers nearly coincide,
	# favor the near face and let a second tap reach the obscured one.
	hits.sort_custom(func(a, b):
		return _pick_distance(a, p) < _pick_distance(b, p))
	var index = -1
	if hits:
		index = hits.front()
		if hits.size() > 1 and selected == index and p.distance_to(bloom(hits[1])) < 16:
			index = hits[1]
	select(index)

func _pick_distance(i, p):
	return p.distance_to(bloom(i)) + stage.depth(i) * 2.0

func rotate_point(stem):
	return Vector2(stem.x, stem.z).rotated(-deg_to_rad(angle))

func aim(point):
	if phase != "place":
		return
	var local = point.limit_length().rotated(deg_to_rad(angle))
	loose.x = local.x
	loose.z = local.y
	sync()

func _warn(code):
	message = code
	notice = 3.2
	return false

# Keep the displayed draft and the host's checkpoint separate. Editing a stem,
# an interrupted drag or a failed write must not consume the original.
func _publish(candidate):
	if _saving or data != _snapshot or not Book.valid(candidate, null):
		return _warn("invalid")
	if not _save.is_null():
		if not _save.is_valid():
			return _warn("save")
		_saving = true
		var ok = _save.call(candidate.duplicate(true))
		_saving = false
		if ok != true:
			return _warn("save")
	data.draft = candidate.draft
	data.album = candidate.album
	_snapshot = data.duplicate(true)
	return true

func _checkpoint(work):
	var candidate = {"album":data.album, "draft":work.duplicate(true)}
	if candidate != _snapshot and not _publish(candidate):
		return false
	w = work
	return true

func _home():
	phase = "home"
	page = 0
	angle = 0
	selected = -1
	loose = {}
	notice = 0
	message = ""
	# A sample in the window, separate from the customer's album and draft.
	w = Book.blank(-1)
	# Fan the back row out, with shorter blooms facing the counter.
	for sample in [
		[3, 80, -0.67, -0.42], [1, 94, 0.02, -0.21], [5, 82, 0.68, -0.33],
		[4, 88, -0.35, -0.84], [7, 69, 0.36, -0.81], [7, 49, -0.83, 0.25],
		[2, 64, -0.28, 0.42], [6, 57, 0.69, 0.45], [0, 46, 0.20, 0.84]
	]:
		Book.insert(w, {"id":sample[0], "length":sample[1], "x":sample[2], "z":sample[3]})

func _begin(order):
	if not _checkpoint(Book.blank(order)):
		return false
	phase = "bench" if order < 0 else "brief"
	angle = 0
	return true

func _load_entry(i):
	page = posmod(i, data.album.size())
	w = data.album[page].duplicate(true)
	phase = "album"
	angle = 0
	return true

func _menu(key):
	if key == "album" and data.album:
		return _load_entry(0)
	if key == "continue" and data.draft:
		w = data.draft.duplicate(true)
		phase = "wrap" if w.wrap > 0 else "bench"
		if w.order >= 0 and w.stems.is_empty():
			phase = "brief"
		angle = 0
		return true
	if key != "free":
		if not key.begins_with("order") or not key.substr(5).is_valid_int():
			return false
		_target = int(key.substr(5))
		if _target < 0 or _target >= Book.ORDERS.size():
			return false
	else:
		_target = -1
	if not data.draft.is_empty():
		phase = "confirm"
		return true
	return _begin(_target)

func _brief(key):
	if key == "begin":
		phase = "bench"
		return true
	if key in ["avoid", "budget"]:
		var changed = w.duplicate(true)
		changed.asked = int(w.asked) | (2 if key == "avoid" else 1)
		return _checkpoint(changed)
	return false

func _take(id):
	if id < 0 or id >= Book.FLOWERS.size():
		return false
	if w.stems.size() >= Book.MAX_STEMS:
		return _warn("full")
	# Find a free starting spot after any manual repositioning or removal.
	loose = {"id":id, "length":100, "x":0.0, "z":0.0}
	for slot in SLOTS:
		loose.x = slot.x
		loose.z = slot.y
		if Book.fits(w, loose):
			break
	preview = LENGTHS[w.stems.size()]
	phase = "trim"
	selected = -1
	return true

func _bench(key):
	if key.begins_with("flower") and key.substr(6).is_valid_int():
		return _take(int(key.substr(6)))
	var changed = w.duplicate(true)
	match key:
		"vase":
			changed.vase = 1 - int(w.vase)
			return _checkpoint(changed)
		"review":
			if w.order < 0:
				return false
			selected = -1
			phase = "brief"
			return true
		"move", "recut", "remove":
			var stem = Book.remove(changed, selected)
			if stem.is_empty():
				return false
			if key == "remove":
				if not _checkpoint(changed):
					return false
			else:
				w = changed
				loose = stem
				preview = int(loose.length)
				phase = "trim" if key == "recut" else "place"
			selected = -1
			return true
		"pack":
			var result = Book.judge(w)
			if not result.ok:
				return _warn(result.issues.front())
			selected = -1
			# The seam and bow face the customer. The finished piece can
			# still be inspected from any angle, including in the album.
			angle = 0
			phase = "wrap"
			return true
	return false

func _tool(key):
	if key == "return":
		w = data.draft.duplicate(true)
		phase = "bench"
		loose = {}
		return true
	if phase == "trim":
		if key in ["shorter", "longer"]:
			preview = clampi(preview + (4 if key == "longer" else -4), 20, int(loose.length))
			return true
		if key == "cut" and Book.trim(loose, preview):
			phase = "place"
			return true
	elif key == "recut":
		phase = "trim"
		preview = int(loose.length)
		return true
	elif key == "insert":
		var changed = w.duplicate(true)
		if not Book.insert(changed, loose):
			return _warn("occupied")
		if not _checkpoint(changed):
			return false
		loose = {}
		phase = "bench"
		return true
	return false

func _wrap(key):
	var changed = w.duplicate(true)
	if key == "edit":
		changed.wrap = 0
		if not _checkpoint(changed):
			return false
		phase = "bench"
		return true
	if w.wrap < 3:
		if key != ["fold1", "fold2", "tie"][int(w.wrap)]:
			return false
		changed.wrap = int(w.wrap) + 1
		return _checkpoint(changed)
	if key != "deliver":
		return false
	var candidate = data.duplicate(true)
	if not Book.record(candidate, w):
		return _warn("invalid")
	if not _publish(candidate):
		return false
	phase = "done"
	return true

func back():
	match phase:
		"blocked", "home": act("exit")
		"place", "trim": act("return")
		"confirm": act("cancel")
		"wrap": act("edit")
		_: act("home")

func act(key):
	if paused or leaving or _saving:
		return false
	notice = 0
	message = ""
	var ok = _dispatch(key)
	if not leaving:
		if ok:
			hot.clear()
		sync()
	return ok

func _dispatch(key):
	if key == "exit":
		suspend()
		leaving = true
		if _exit.is_valid():
			_exit.call()
		return true
	if key == "language" and _language.is_valid():
		_language.call()
		return true
	if phase == "blocked":
		return false
	if key == "home":
		_home()
		return true
	if key in ["left", "right"] and phase in ["bench", "place", "album", "done"]:
		angle = fposmod(angle + (30 if key == "right" else -30), 360)
		return true
	match phase:
		"home": return _menu(key)
		"confirm":
			if key == "confirm":
				return _begin(_target)
			if key == "cancel":
				_home()
				return true
		"brief": return _brief(key)
		"bench": return _bench(key)
		"trim", "place": return _tool(key)
		"wrap": return _wrap(key)
		"album":
			if key in ["next", "prev"]:
				return _load_entry(page + (1 if key == "next" else -1))
	return false
