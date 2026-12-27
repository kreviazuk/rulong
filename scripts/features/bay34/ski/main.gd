extends RefCounted

# Optional activity on top of the paid trip. There is no Desk.open, save,
# ticket action or change to the life clock anywhere in this session.
const Itinerary = preload("itinerary.gd")
const Run = preload("rules/run.gd")
const World = preload("art/world.gd")
const Hud = preload("feedback/hud.gd")
const Controls = preload("feedback/controls.gd")
const ASCENT := 12.0
const SCALE := [0.90, 1.35, 1.65]

var m := {}
var leaving := true
var paused := false
var vp: SubViewport
var _game
var _quality := -1
var _world: World
var _trip := Itinerary.new()
var _run := Run.new()
var _hud := Hud.new()
var _controls := Controls.new()

static func can_enter(g) -> bool:
	return Itinerary.available(g)

static func entry_label(g) -> String:
	return Hud.entrance(g.language.chinese)

func start(h):
	release()
	if not Itinerary.arrived(h):
		return
	leaving = false
	paused = false
	_run.begin("pine")
	m = {
		"phase": "queue", "s": _run.s, "lift": 0.0, "clock": 0.0, "look": 0.0,
		"size": Vector2(1000, 500), "guide": true, "calm": false, "chinese": false,
		"steer": 0.0, "brake": false, "menu": false, "lesson_done": false,
		"best": {}, "total": 0.0, "penalty": 0.0, "record": false, "flash": 0.0
	}

func mount(h, g):
	if leaving or _game != null:
		return
	if not _trip.hold(h, g):
		leaving = true
		return
	_game = g
	m.calm = g.venues.coast.reduced_motion
	vp = SubViewport.new()
	vp.name = "FrostpineLift"
	vp.own_world_3d = true
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	g.add_child(vp)
	_build()
	_render()

func _build():
	_clear_input()
	_quality = clampi(_game.venues.coast.quality, 0, 2)
	vp.msaa_3d = Viewport.MSAA_DISABLED if _quality == 0 else Viewport.MSAA_2X
	_layout()
	if _world != null:
		# Keep the viewport and run, swap only the camera and scenery.
		var old := vp.get_child(0)
		vp.remove_child(old)
		old.queue_free()
	var root := Node3D.new()
	vp.add_child(root)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	_world = World.new()
	_world.build(root, camera, _quality)
	_world.sync(m, 0.0)

func _layout():
	var size: Vector2 = _game.get_viewport().get_visible_rect().size
	if m.size != size:
		_clear_input()
		m.size = size
	var pixels := Vector2i((size * SCALE[_quality]).round())
	if vp.size != pixels:
		vp.size = pixels
	m.chinese = _game.language.chinese
	_hud.layout(m)

func _render():
	if is_instance_valid(vp):
		var frozen: bool = paused or leaving or m.menu
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if frozen else SubViewport.UPDATE_ALWAYS

func _clear_input():
	_controls.clear()
	if not m.is_empty():
		m.steer = 0.0
		m.brake = false

func suspend():
	if leaving:
		return
	paused = true
	_clear_input()
	_render()

func resume():
	if leaving:
		return
	paused = false
	_clear_input()
	_trip.freeze()
	_render()

func release():
	leaving = true
	_clear_input()
	_render()
	if is_instance_valid(vp):
		vp.queue_free()
		if vp.is_inside_tree():
			vp.get_parent().remove_child(vp)
	vp = null
	_world = null
	_hud.hot.clear()
	_trip.restore(_game)
	_game = null
	paused = false
	m.clear()

func draw(h):
	if leaving or not is_instance_valid(vp):
		return
	if m.size != _game.view or m.chinese != _game.language.chinese:
		_layout()
	h.ui.draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, m.size), false)
	_hud.draw(h, m)

func rect(id: String) -> Rect2:
	return _hud.hot.get(id, Rect2())

func _ascent():
	_run.begin("pine")
	m.s = _run.s
	m.phase = "lift"
	m.lift = 0.0
	m.look = 0.0

func _summit():
	m.lift = 1.0
	m.look = 0.0
	m.phase = "summit"
	_clear_input()

func _launch(route: String):
	_run.begin(route)
	m.s = _run.s
	m.phase = "run"
	m.record = false
	m.flash = 0.0
	m.total = 0.0
	m.penalty = 0.0

func _descend(dt: float):
	var s: Dictionary = m.s
	if s.status != "running":
		return
	var passed: int = s.passed
	_run.step(dt, m.steer, m.brake)
	if s.passed > passed:
		m.flash = 1.0
	if s.route != "lesson":
		m.penalty = s.missed * 3.0 + s.falls * 5.0
		m.total = s.elapsed + m.penalty
	if s.status != "running":
		_clear_input()
	if s.status == "finished":
		m.phase = "result"
		if s.route == "lesson":
			m.lesson_done = true
		elif m.total < m.best.get(s.route, INF):
			m.best[s.route] = m.total
			m.record = true

func tick(_h, dt: float):
	if leaving or paused or _game == null:
		return
	if not _trip.current(_game):
		leaving = true
		_render()
		return
	_trip.freeze()
	if m.menu or not is_finite(dt) or dt <= 0.0:
		return
	if _quality != _game.venues.coast.quality:
		_build()
	dt = minf(dt, 0.1)
	m.clock += dt
	m.flash = maxf(0.0, m.flash - dt * 1.7)
	match m.phase:
		"lift":
			m.lift = minf(1.0, m.lift + dt / ASCENT)
			m.look = lerpf(m.look, m.steer, 1.0 - exp(-dt * 5.0))
			if m.lift >= 1.0:
				_summit()
		"run":
			_descend(dt)
	_layout()
	_world.sync(m, dt)

func _confirm() -> String:
	if m.menu:
		return "continue"
	match m.phase:
		"queue": return "board"
		"lift": return "skip"
		"run": return "resume"
		"result": return "again"
	return ""

func _action(id: String):
	m.steer = _controls.steer
	m.brake = _controls.brake
	if id == "confirm":
		id = _confirm()
	if id == "leave":
		leaving = true
		_clear_input()
		_render()
		return
	if not _hud.hot.has(id):
		return
	match id:
		"guide":
			m.guide = not m.guide
		"calm":
			m.calm = not m.calm
		"language":
			_game.toggle_language()
		"pause", "continue":
			m.menu = id == "pause"
			_clear_input()
			_render()
		"board", "again":
			_clear_input()
			_ascent()
		"skip":
			_summit()
		"lesson", "pine", "race":
			_clear_input()
			_launch(id)
		"checkpoint", "resume":
			_clear_input()
			_run.recover(id == "checkpoint")
			m.flash = 0.0
	_layout()
	_world.sync(m, 0.0)

func input(_h, kind, p):
	if kind == "cancel":
		_clear_input()
	elif not leaving and not paused and _game != null:
		_action(_controls.pointer(-2, kind, p, _hud.hot))

func capture_input(g, _f, e) -> bool:
	if leaving or _game == null or g != _game:
		return false
	if not paused:
		_action(_controls.event(e, _hud.hot))
	return true
