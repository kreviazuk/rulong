extends RefCounted

# Owns only a workbench session. No Desk.open, money transaction or kitchen state.
const Book = preload("rules/book.gd")
const Studio = preload("art/studio.gd")
const CakePanel = preload("feedback/panel.gd")
const Controls = preload("feedback/controls.gd")
const PREFIX = "patisserie:"
const TOOLS = ["cream", "pink", "cocoa", "berry", "lemon", "mint"]
const REPAIR = {"fills":"stack", "ice":"ice", "pattern":"pipe", "ban":"pipe", "top":"pipe"}
const ROUND_SIZE = 3

var book = Book.new()
var panel = CakePanel.new()
var controls = Controls.new()
var stage
var field = Rect2(0, 0, 1000, 500)
var hot = {}
var phase = "order"
var mode = "order"
var ticket = 0
var unlocked = false
var changed = false
var result = {}
var scores = []
var best = 0
var angle = 0.0
var whole = false
var guide = true
var tool = "cream"
var nozzle = 1
var cursor = Vector2.ZERO
var held = false
var zh = false
var muted = false
var paused = true
var leaving = true
var message = ""
var notice = 0.0
var spin = 0.0
var _reset_until = 0.0
var _time = 0.0
var _revision = 0
var _ice_lane = 0
var _stamp = 0
var _game
var _exit = Callable()
var _speak = Callable()
var _night = false
var _contact = Vector2.ZERO
var _pen_dirty = false
var _quality = 1

static func entry_label(g) -> String:
	return CakePanel.entry(g.language.chinese)

func start(h):
	release()
	_exit = h.data.get("patisserie_exit", Callable())
	_speak = h.data.get("patisserie_speak", Callable())
	leaving = false
	paused = false
	muted = false
	unlocked = false
	best = 0
	_time = 0.0
	_home(0)

func mount(_h, g):
	if leaving or stage != null:
		return
	_game = g
	zh = g.language.chinese
	_night = g.s.time >= 1080 or g.s.time < 450
	# A transient unlock belongs to this life object, even if the counter
	# is closed and opened again. Life.s and its JSON are never touched.
	unlocked = g.sim.get_meta("patisserie_intro", false)
	best = g.sim.get_meta("patisserie_best", 0)
	g.clear_inputs()
	_mount_stage()

func _mount_stage():
	controls.cancel(self)
	if stage != null:
		stage.clear()
	_quality = clampi(_game.venues.coast.quality, 0, 2)
	stage = Studio.new()
	stage.start(_game, _quality)
	field.size = _game.get_viewport().get_visible_rect().size
	stage.resize(field.size)
	sync()
	stage.pause(paused)

func tick(_h, dt):
	if leaving or paused:
		return
	var step = clampf(dt, 0.0, 0.1)
	_time += step
	notice = maxf(0.0, notice - step)
	if notice == 0:
		message = ""
	if stage == null:
		return
	if _quality != clampi(_game.venues.coast.quality, 0, 2):
		_mount_stage()
	if _pen_dirty:
		sync()
	if spin > 0:
		var arc = minf(spin, step * TAU / 4.8)
		angle = fposmod(angle + arc, TAU)
		spin -= arc
		sync()
	stage.tick(step)

func draw(h):
	if leaving or stage == null:
		return
	var size = h.ui.get_viewport().get_visible_rect().size
	if size.x < 1 or size.y < 1:
		return
	if size != field.size:
		controls.cancel(self)
		field.size = size
		stage.resize(size)
		sync()
	zh = _game.language.chinese
	if DisplayServer.get_name() != "headless":
		h.ui.draw_texture_rect(stage.viewport.get_texture(), field, false)
	hot.clear()
	panel.draw(h, self)

func input(_h, kind, p):
	if not leaving and not paused:
		controls.pointer(self, -1, kind, p)

func capture_input(_g, _f, e) -> bool:
	if leaving:
		return false
	if not paused:
		controls.capture(self, e)
	return true

func suspend():
	if leaving or paused:
		return
	controls.cancel(self)
	pen_cancel()
	paused = true
	if stage != null:
		stage.pause(true)

func resume():
	if leaving or not paused:
		return
	paused = false
	if stage != null:
		stage.pause(false)

func release():
	controls.cancel(self)
	pen_cancel()
	paused = true
	leaving = true
	_game = null
	_exit = Callable()
	_speak = Callable()
	hot.clear()
	if stage != null:
		stage.clear()
		stage = null

func sync():
	_pen_dirty = false
	if stage != null:
		stage.sync({"phase":phase, "angle":angle, "fills":book.fills,
			"strokes":book.strokes, "tool":tool, "cursor":cursor, "held":held,
			"coverage":book.coverage(), "score":result.get("score", 0),
			"revision":_revision, "night":_night, "whole":whole})

func project(p:Vector2) -> Vector2:
	return stage.project(p)

func local(p:Vector2) -> Vector2:
	return stage.local(p)

func _hint(id:String) -> bool:
	message = id
	notice = 2.2
	return false

func _set_phase(value:String) -> bool:
	phase = value
	whole = false
	spin = 0.0
	_reset_until = 0.0
	if phase == "ice":
		tool = "ice"
	elif phase == "pipe" and tool == "ice":
		tool = "cream"
	elif phase == "cut":
		angle = 0.0
		result = book.judge(changed)
	return true

func _begin(index:int, kind:String) -> bool:
	ticket = posmod(index, Book.ORDERS.size())
	mode = kind
	changed = false
	angle = 0.0
	tool = "cream"
	nozzle = 1
	guide = kind != "free"
	_stamp = 0
	_ice_lane = 0
	result = {}
	book.reset(ticket, kind == "free")
	_revision += 1
	return _set_phase("stack" if kind == "free" else "confirm")

func _home(index:int) -> bool:
	scores.clear()
	_begin(index, "order")
	return _set_phase("order")

func back():
	if paused or leaving:
		return
	if held:
		controls.cancel(self)
		pen_cancel()
		return
	act(PREFIX + ("exit" if phase == "order" else "back"))

func _previous() -> bool:
	match phase:
		"order": return _close()
		"confirm", "result": return _home(ticket)
		"stack":
			if mode == "free":
				return _home(ticket)
			return _set_phase("confirm")
		"ice": return _set_phase("stack")
		"pipe": return _set_phase("ice")
		"change", "cut": return _set_phase("pipe")
	return false

func _close() -> bool:
	suspend()
	leaving = true
	if _exit.is_valid():
		_exit.call()
	return true

# The tip belongs to the tool. Capture its size on contact so changing
# tips never edits earlier rosettes, fruit or the coverage brush.
func _touch_cake(p:Vector2) -> bool:
	if not book.begin(tool, p):
		return false
	if mode == "free" and tool in ["cream", "pink", "cocoa"]:
		book.strokes.back().width = [0.039, 0.064, 0.094][nozzle]
	return true

func pen_down(screen:Vector2) -> bool:
	if held or paused or leaving or stage == null or phase not in ["ice", "pipe"]:
		return false
	var p = local(screen)
	if not p.is_finite() or p.length_squared() > 1.0:
		return false
	_reset_until = 0.0
	message = ""
	if not _touch_cake(p):
		return _hint("full")
	_contact = screen
	cursor = p
	held = true
	_revision += 1
	sync()
	return true

func _sample(p:Vector2):
	if not held:
		return
	if book.move(p) or not book.active:
		_revision += 1
	if not book.active:
		held = false
		if p.length_squared() <= 1.0:
			_hint("full")
	elif tool not in Book.TOPPINGS:
		cursor = p

func pen_move(screen:Vector2):
	if held:
		_contact = screen
		_sample(local(screen))
		# Retain every input sample. Only rebuild the live mesh once per
		# rendered frame when a stylus reports faster than the display.
		_pen_dirty = true

func pen_up(screen:Vector2):
	if held:
		_sample(local(screen))
		if book.end():
			_revision += 1
		held = false
		sync()

func pen_cancel():
	if held:
		held = false
		book.cancel()
		_revision += 1
		sync()

# The nozzle stays fixed in screen space. Trace an arc in cake space even
# if a large rotation arrives as one event from the second finger.
func turn(delta:float):
	if leaving or paused or not is_finite(delta):
		return
	spin = 0.0
	var arc = clampf(delta, -TAU, TAU)
	if held:
		var from = local(_contact)
		var pieces = maxi(1, ceili(absf(arc) / 0.075))
		for i in range(1, pieces + 1):
			_sample(from.rotated(arc * i / pieces))
	angle = fposmod(angle + arc, TAU)
	sync()

# A tap applies one real spatula pass or one real decoration. The same
# sample budget, undo and judgement apply to touch and keyboard users.
func _assist() -> bool:
	if phase == "ice":
		var y = (_ice_lane % 5 - 2) * 0.38
		var reach = sqrt(0.99 - y*y) * (1.0 if _ice_lane % 2 == 0 else -1.0)
		if not book.begin(tool, Vector2(-reach, y)):
			return _hint("full")
		book.move(Vector2(reach, y))
		_ice_lane += 1
	else:
		var dots = book.remaining_targets()
		var p = Vector2.ZERO
		if tool in Book.TOPPINGS:
			var fruit = 0
			for stroke in book.strokes:
				if stroke.tool in Book.TOPPINGS:
					fruit += 1
			if fruit > 0:
				p = Vector2.from_angle(TAU * (fruit - 1) / 8.0) * 0.34
		elif mode != "free" and not dots.is_empty():
			p = dots.front()
		else:
			p = Vector2.from_angle(TAU * _stamp / 24.0) * 0.8
			_stamp += 1
		if not _touch_cake(p):
			return _hint("full")
	book.end()
	_revision += 1
	return true

func _repeat() -> bool:
	var line = panel.sentence(self)
	if not muted:
		if _speak.is_valid():
			_speak.call(line)
		elif _game != null and not _game.testing:
			_game.speak(line)
	_hint("replay")
	return true

func act(id:String) -> bool:
	if leaving or paused or not id.begins_with(PREFIX):
		return false
	var key = id.trim_prefix(PREFIX)
	if key == "exit":
		return _close()
	if key in ["turn_l", "turn_r"]:
		turn(PI / 12.0 if key == "turn_r" else -PI / 12.0)
		return true
	if held:
		return false
	if key != "reset":
		_reset_until = 0.0
	message = ""
	notice = 0.0
	var old_phase = phase
	var ok = _dispatch(key)
	if not leaving:
		if phase != old_phase:
			hot.clear()
		sync()
	return ok

func _dispatch(key:String) -> bool:
	match key:
		"back": return _previous()
		"language":
			if _game == null:
				return false
			_game.toggle_language()
			zh = _game.language.chinese
			return true
		"listen": return _repeat()
		"mute":
			muted = not muted
			return true
	match phase:
		"order":
			if key == "accept":
				return _set_phase("confirm")
			if unlocked:
				match key:
					"prev", "next_order":
						return _home(ticket + (1 if key == "next_order" else -1))
					"free": return _begin(ticket, "free")
					"challenge":
						scores.clear()
						return _begin(ticket + 1, "challenge")
		"confirm":
			if key.begins_with("answer:"):
				if key.trim_prefix("answer:") != book.order.fills.front():
					return _hint("wrong")
				return _set_phase("stack")
		"stack", "ice", "pipe": return _work(key)
		"change":
			if key == "agree":
				changed = true
				return _set_phase("pipe")
		"cut", "result":
			if key == "spin":
				spin = TAU if spin <= 0 else 0.0
				return true
			if key == "whole":
				whole = not whole
				angle = 0.0
				spin = 0.0
				return true
			if phase == "cut":
				if key == "submit":
					return _submit()
				var issue = key.trim_prefix("fix:")
				if key.begins_with("fix:") and issue in result.missing:
					return _set_phase(REPAIR[issue])
			else:
				match key:
					"home": return _home(ticket)
					"redo":
						if mode == "challenge":
							# Replay the entire fixed set, never bank the same order twice.
							var first = ticket - 4 * (scores.size() - 1)
							scores.clear()
							return _begin(first, mode)
						return _begin(ticket, mode)
					"continue":
						if mode == "challenge" and scores.size() < ROUND_SIZE:
							return _begin(ticket + 4, "challenge")
	return false

func _work(key:String) -> bool:
	if key == "next":
		match phase:
			"stack": return _set_phase("ice")
			"ice": return _set_phase("pipe")
			"pipe":
				if mode != "free" and not changed and book.order.change != "":
					return _set_phase("change")
				return _set_phase("cut")
	if key == "undo":
		if not book.undo(phase):
			return _hint("empty")
		if phase == "ice":
			_ice_lane = maxi(0, _ice_lane - 1)
		_revision += 1
		return true
	if key == "reset":
		if _reset_until <= _time:
			_reset_until = _time + 2.2
			return _hint("reset")
		_reset_until = 0.0
		if not book.clear_layer(phase):
			return _hint("empty")
		if phase == "ice":
			_ice_lane = 0
		if phase == "pipe":
			_stamp = 0
		_revision += 1
		return true
	if phase == "stack":
		if key.begins_with("fill:"):
			if not book.add_fill(key.trim_prefix("fill:")):
				return _hint("full")
			_revision += 1
			return true
	elif key == "assist":
		return _assist()
	elif phase == "pipe":
		if key == "size" and mode == "free":
			nozzle = (nozzle + 1) % 3
			return true
		if key == "guide":
			guide = not guide
			return true
		if key.begins_with("tool:") and key.trim_prefix("tool:") in TOOLS:
			tool = key.trim_prefix("tool:")
			return true
	return false

func _submit() -> bool:
	# Only reachable from the cut preview. Changing phase consumes the receipt.
	if mode == "challenge":
		scores.append(result.score)
		if scores.size() == ROUND_SIZE:
			best = maxi(best, scores.reduce(func(a, b): return a + b, 0))
			if _game != null:
				_game.sim.set_meta("patisserie_best", best)
	elif mode == "order" and ticket == 0:
		unlocked = true
		if _game != null:
			_game.sim.set_meta("patisserie_intro", true)
	angle = 0.0
	return _set_phase("result")
