extends RefCounted

# Temporary climbing session. The coast host owns routing and dismissal.
const Summit = preload("summit.gd")
const Highlights = preload("highlights.gd")
const Run = preload("rules/run.gd")
const World = preload("art/world.gd")
const Hud = preload("feedback/hud.gd")
const Controls = preload("feedback/controls.gd")
const PIXELS := [540000.0, 1120000.0, 1880000.0]

var run := Run.new()
var m := {}
var vp:SubViewport
var leaving := true
var paused := false
var speaker := Callable()

var _game
var _camera:Camera3D
var _quality := -1
var _world
var _hud := Hud.new()
var _controls := Controls.new()
var _street := Summit.new()
var _reel := Highlights.new()
var _duration := 0.0
var _notice := 0.0
var _leaning := false
var _settled := false
var _best := {}
var _matched := {}

static func can_enter(g) -> bool:
	return Summit.available(g)

static func entry_label(g) -> String:
	return Hud.entrance(g.language.chinese)

func start(_h):
	release()
	leaving = false
	run.begin(0, false)
	m = {
		"phase":"lesson", "s":run.s, "size":Vector2(1000, 500), "margin":22.0,
		"clock":0.0, "calm":false, "side":false, "yaw":0.0, "chinese":false,
		"selected":-1, "motion":1.0, "previous":{}, "falling":false, "crest":0.0,
		"night":false, "rain":false, "menu":false, "practice":false,
		"reason":"", "hint":[], "guided":false, "points":[], "reachable":[],
		"total":0, "best":_best, "matched":0, "clip":0, "clips":0,
		"drag":Vector2(-1,-1), "miss":-1, "repeat":0.0,
	}

func mount(_h, g):
	if leaving or _game != null:
		return
	if not _street.hold(g):
		leaving = true
		return
	_game = g
	var f = g.venues.coast
	m.calm = f.reduced_motion
	m.night = f.stage.hours == 2
	m.rain = f.stage.rain
	# The activity host combines focus and application-pause notifications.
	vp = SubViewport.new()
	vp.name = "CloudPeakWall"
	vp.own_world_3d = true
	vp.gui_disable_input = true
	vp.handle_input_locally = false
	g.add_child(vp)
	_build()

func _build():
	_cancel()
	if _world != null:
		var old := vp.get_child(0)
		vp.remove_child(old)
		old.queue_free()
	_quality = clampi(_game.venues.coast.quality, 0, 2)
	vp.msaa_3d = Viewport.MSAA_DISABLED if _quality == 0 else Viewport.MSAA_2X
	_resize()
	var root := Node3D.new()
	vp.add_child(root)
	_camera = Camera3D.new()
	root.add_child(_camera)
	_camera.current = true
	_world = World.new()
	_world.build(root, _camera, _quality, m)
	_sync(0.0)

func _resize():
	var size:Vector2 = _game.get_viewport().get_visible_rect().size
	if m.size != size:
		_cancel()
		m.size = size
	var scale := sqrt(PIXELS[_quality] / (size.x * size.y))
	var pixels := Vector2i((size * scale).round())
	if vp.size != pixels:
		vp.size = pixels
	m.margin = _game.margin
	m.chinese = _game.language.chinese

func _render():
	if is_instance_valid(vp):
		var freeze:bool = leaving or paused or m.menu
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if freeze else SubViewport.UPDATE_ALWAYS

func _sync(dt:float):
	if leaving or not is_instance_valid(vp):
		return
	_resize()
	_render()
	if not paused and not m.menu:
		_world.sync(m, dt)
		m.points.clear()
		if m.phase == "climb":
			# Project the same 3-D targets in both camera modes, in logical pixels.
			var scale:Vector2 = m.size / Vector2(vp.size)
			for p in m.s.holds:
				m.points.append(_camera.unproject_position(p) * scale if not _camera.is_position_behind(p) else Vector2(-100,-100))
	_hud.layout(m)

func point(id:int) -> Vector2:
	return m.points[id] if not leaving and id >= 0 and id < m.points.size() else Vector2(-100,-100)

func rect(id:String) -> Rect2:
	return _hud.hot.get(id, Rect2())

func draw(h):
	if leaving or not is_instance_valid(vp):
		return
	if m.chinese != _game.language.chinese or m.size != _game.get_viewport().get_visible_rect().size:
		_sync(0.0)
	h.ui.draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, m.size), false)
	_hud.draw(h.ui, m)

func _cancel():
	_controls.clear()
	if not m.is_empty():
		m.drag = Vector2(-1,-1)

func suspend():
	if leaving:
		return
	paused = true
	_cancel()
	_render()

func resume():
	if leaving:
		return
	paused = false
	_cancel()
	if _street.current(_game):
		_street.freeze(_game)
		_sync(0.0)

func release():
	leaving = true
	paused = false
	_cancel()
	_render()
	if is_instance_valid(vp):
		vp.queue_free()
		if vp.is_inside_tree():
			vp.get_parent().remove_child(vp)
	vp = null
	_camera = null
	_world = null
	_street.restore(_game)
	_game = null
	speaker = Callable()
	_hud.hot.clear()
	_reel.reset()
	_best.clear()
	_matched.clear()
	m.clear()

func _message(code:String, miss := -1):
	m.reason = code
	m.miss = miss
	_notice = 2.8 if code != "" else 0.0

func _pose():
	m.motion = 1.0
	m.previous = {}
	m.falling = false
	_leaning = false
	_duration = 0.0

func _targets():
	m.reachable.clear()
	if m.selected >= 0 and m.phase == "climb":
		for id in run.s.holds.size():
			if run.check(m.selected, id) == "":
				m.reachable.append(id)
	m.hint = run.hint() if m.phase == "climb" and not run.s.won else []

func _begin(route:int, select := false):
	# The course mesh belongs to the route, not to a particular attempt.
	var rebuild:bool = _world == null or route != run.s.route or _quality != _game.venues.coast.quality
	_cancel()
	_pose()
	_message("")
	_reel.reset()
	_settled = false
	_matched.clear()
	run.begin(route, m.practice)
	m.s = run.s
	m.phase = "select" if select else "climb"
	m.menu = false
	m.guided = m.practice
	m.side = false
	m.selected = -1
	m.matched = 0
	m.repeat = 0.0
	m.yaw = 0.0
	m.crest = 0.0
	_targets()
	if rebuild:
		_build()
	else:
		_sync(0.0)

func _animate(old:Dictionary, slip := false, lean := false):
	m.s = run.s
	m.falling = slip
	m.previous = old
	m.motion = 0.0
	_leaning = lean
	_duration = 0.22 if lean else (0.95 if slip else 0.42)
	if not lean:
		m.selected = -1
		_reel.save(old, m.s, slip, m.side)
	_targets()

func _move(limb:int, id:int):
	if limb < 0 or limb >= 4:
		return
	var old:Dictionary = run.s.duplicate(true)
	var code:String = run.move(limb, id)
	if code == "stamina":
		_message(code)
		_animate(old, true)
	elif code != "":
		m.selected = limb
		_targets()
		_message(code, id)
	else:
		# Only the first correct response to a particular English cue counts,
		# even after a slip, an undo or repeated taps.
		if m.hint == [limb, id, old.lean]:
			_matched[Vector2i(limb, id)] = true
			m.matched = _matched.size()
		_message("checkpoint" if run.s.checkpoint > old.checkpoint else "")
		_animate(old)

func _finish():
	if _settled:
		return
	_settled = true
	m.total += 1
	var s:Dictionary = run.s
	if not s.practice:
		_best[s.route] = mini(s.moves, _best.get(s.route, s.moves))
	_summit(false)

func _summit(replayed:bool):
	_cancel()
	_pose()
	_message("")
	m.s = run.s
	m.phase = "summit"
	m.side = false
	m.crest = 1.0 if replayed or m.calm else 0.0

func tick(_h, dt:float):
	if leaving or paused or _game == null:
		return
	if not _street.current(_game):
		leaving = true
		_render()
		return
	if m.menu or not is_finite(dt) or dt <= 0.0:
		return
	if _quality != _game.venues.coast.quality:
		_build()
	dt = minf(dt, 0.1)
	m.clock += dt
	m.repeat = maxf(0.0, m.repeat - dt)
	if _notice > 0.0:
		_notice -= dt
		if _notice <= 0.0:
			_message("")
	match m.phase:
		"climb":
			if m.motion < 1.0:
				m.motion = minf(1.0, m.motion + dt / _duration)
				if m.motion >= 1.0:
					_pose()
					if run.s.won:
						_finish()
		"summit":
			m.crest = minf(1.0, m.crest + dt / 1.6)
		"replay":
			if _reel.step(m, dt):
				_summit(true)
	_sync(dt)

func back():
	if leaving or paused:
		return
	_cancel()
	if m.phase == "replay" and not m.menu:
		_summit(true)
	else:
		m.menu = not m.menu
	_sync(0.0)

func _repeat():
	var cue:String = _hud.cue(m)
	m.repeat = 1.4
	if not cue.is_empty():
		if speaker.is_valid():
			speaker.call(cue)
		elif not _game.testing:
			_game.say_english(cue)

func _climb(id:String, op:Array):
	# While a hand is in flight no second pointer can advance the rules.
	# A weight transfer, however, can flow immediately into the next reach.
	if m.motion < 1.0 and not _leaning:
		return
	match id:
		"limb0", "limb1", "limb2", "limb3":
			m.selected = int(id.right(1))
			_message("")
			_targets()
		"hold":
			_move(op[1], op[2])
		"left", "center", "right":
			var lean := ["left", "center", "right"].find(id) - 1
			if lean != m.s.lean:
				var old:Dictionary = run.s.duplicate(true)
				_message(run.shift(lean))
				_animate(old, false, true)
		"undo":
			var old:Dictionary = run.s.duplicate(true)
			if run.undo():
				_message("")
				_animate(old)
			else:
				_message("anchor")
		"retry":
			var old:Dictionary = run.s.duplicate(true)
			run.fall()
			_message("slip")
			_animate(old, true)
		"side":
			_cancel()
			m.side = not m.side
		"hint":
			m.guided = not m.guided
			_message("")
		"repeat":
			_repeat()

func _command(op:Array):
	if op.is_empty() or paused or leaving or not is_instance_valid(vp):
		return
	var id:String = op[0].trim_prefix("climb:")
	if id == "back":
		back()
		return
	if id not in ["turn", "hold"] and not _hud.hot.has(op[0]):
		return
	match id:
		"exit":
			leaving = true
			_cancel()
			_render()
			return
		"resume":
			m.menu = false
			_cancel()
		"routes", "lesson":
			_begin(run.s.route, true)
		"language":
			_game.toggle_language()
		"calm":
			m.calm = not m.calm
		"practice":
			m.practice = not m.practice
		"route0", "route1", "route2":
			_begin(int(id.right(1)))
		"turn", "prev", "next":
			if m.phase == "summit" and not m.menu:
				var delta:float = op[1] * TAU / m.size.x if id == "turn" else (PI/6 if id == "next" else -PI/6)
				m.yaw = wrapf(m.yaw + delta, -PI, PI)
		"replay":
			_reel.start(m)
		"skip":
			_summit(true)
		_:
			if m.phase == "climb" and not m.menu:
				_climb(id, op)
	_sync(0.0)

func capture_input(_g, _f, e) -> bool:
	if leaving or _game == null:
		return false
	if not paused:
		_command(_controls.event(e, _hud.hot, m))
	return true

func input(_h, kind, p):
	if leaving or paused or _game == null:
		return
	if kind == "cancel":
		_cancel()
	else:
		_command(_controls.pointer(0, kind, p, _hud.hot, m))
