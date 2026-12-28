extends RefCounted

# The island host lends us its canvas and dispatches events. All coordinates,
# the simulated night and the watchbook stay local to this visit.
const Watch = preload("rules/watch.gd")
const Scene = preload("art/scene.gd")
const Hud = preload("feedback/panel.gd")
const Controls = preload("feedback/controls.gd")
const Ambience = preload("feedback/ambience.gd")
const Review = preload("review.gd")
const DESIGN := Vector2(1000, 500)
const CLIMB_SECONDS := 4.0
const ACTION := "beacon:enter"
const STATION := 18

var watch = Watch.new()
var s: Dictionary:
	get: return watch.s
var controls = Controls.new()
var scene = Scene.new()
var review = Review.new()
var ambience = Ambience.new()
var panel = Hud.new()
var field := Rect2(Vector2.ZERO, DESIGN)
var hot := {}
var view: SubViewport
var quality := 1
var leaving := true
var paused := false
var mode := "closed"
var camera_mode := "stairs"
var climb := 0.0
var simulated := false
var steady := false
var muted := false
var zh := false
var completed := [0, 0, 0]
var radio_count := 0
var radio_time := 0.0
var speaker := Callable()
var stop_speaker := Callable()
var _speaking := false
var _previous := ""
var _game: WeakRef


static func entry_label(g) -> String:
	return Hud.label(g.language.chinese)


func start(_h):
	release()
	leaving = false
	paused = false
	completed = [0, 0, 0]
	radio_count = 0
	steady = false
	muted = false
	_desk()


func mount(_h, g):
	if leaving:
		return
	_unmount()
	_game = weakref(g)
	g.clear_inputs()
	zh = g.language.chinese
	simulated = g.s.time >= 360 and g.s.time < 1170
	if not speaker.is_valid() and not g.testing:
		speaker = g.speak
		stop_speaker = DisplayServer.tts_stop
	quality = clampi(g.venues.coast.quality, 0, 2)
	view = SubViewport.new()
	view.name = "BeaconNight"
	view.own_world_3d = true
	view.handle_input_locally = false
	view.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
	g.add_child(view)
	_resize(g.get_viewport().get_visible_rect().size)
	scene = Scene.new()
	scene.mount(view, quality)
	ambience.mount(g)
	_sync(0.0)
	_refresh()


func _resize(size: Vector2):
	var rect := Rect2(-((size - DESIGN) * 0.5).round(), size)
	if field != rect:
		field = rect
		_clear()
	var scale := minf([1024., 1620., 2048.][quality] / maxf(size.x, 1.0), [1., 1.5, 2.][quality])
	var pixels := Vector2i((size * scale).round()).maxi(2)
	if view.size != pixels:
		view.size = pixels
		_refresh()


func _refresh():
	if not is_instance_valid(view):
		return
	if leaving or paused:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif mode == "pause":
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _sync(dt: float):
	if is_instance_valid(view):
		var state = review.frame() if mode == "replay" else s
		scene.sync(state, camera_mode, climb, steady, dt)
		if not paused and mode != "pause":
			ambience.sync(self, dt)


func _silence():
	if _speaking and stop_speaker.is_valid():
		stop_speaker.call()
	_speaking = false
	radio_time = 0.0


func _radio():
	_silence()
	var line := Hud.message(s)
	if line.is_empty():
		return
	radio_count += 1
	radio_time = clampf(line.length() * 0.065, 2.6, 6.0)
	if not muted and speaker.is_valid():
		speaker.call(line)
		_speaking = true


func _clear():
	controls.clear(self)
	watch.cancel()
	hot.clear()


func _unmount():
	ambience.release()
	_clear()
	_silence()
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		scene.release()
		view.queue_free()
	view = null


func suspend():
	if leaving:
		return
	paused = true
	ambience.freeze()
	_clear()
	_silence()
	_refresh()


func resume():
	if leaving:
		return
	paused = false
	_refresh()


func release():
	leaving = true
	mode = "closed"
	_unmount()
	review.clear()
	_game = null
	speaker = Callable()
	stop_speaker = Callable()


func _show(next: String):
	_clear()
	mode = next
	_refresh()


func _desk():
	_silence()
	review.clear()
	watch.reset(0)
	climb = 0.0
	camera_mode = "stairs"
	_show("desk")


func _arrive():
	climb = 1.0
	camera_mode = "gallery"
	_show("watch")
	_radio()


func back() -> bool:
	match mode:
		"desk": return command("exit")
		"climb", "watch": return command("pause")
		"pause": return command("resume")
		"log": return command("desk")
		"replay": return command("log")
	return false


func adjust(degrees: float, meters: float):
	if not leaving and not paused and mode == "watch":
		watch.adjust(degrees, meters)


func command(action: String) -> bool:
	if paused or leaving:
		return false
	var id := action.trim_prefix("beacon:")
	match id:
		"exit":
			if mode not in ["desk", "pause", "log"]: return false
			suspend()
			leaving = true
			return true
		"language":
			var g = _game.get_ref() if _game != null else null
			if not g: return false
			g.toggle_language()
			zh = g.language.chinese
		"steady":
			steady = not steady
		"mute":
			muted = not muted
			if muted: _silence()
		"shift0", "shift1", "shift2":
			if mode != "desk": return false
			watch.reset(int(id.right(1)))
			_show("climb")
		"skip":
			if mode != "climb": return false
			_arrive()
		"pause":
			if mode not in ["climb", "watch"]: return false
			_previous = mode
			ambience.freeze()
			_silence()
			_show("pause")
		"resume":
			if mode != "pause": return false
			_show(_previous)
		"desk":
			if mode not in ["pause", "log"]: return false
			_desk()
		"replay":
			if mode != "log" or review.duration <= 0.0: return false
			review.elapsed = 0.0
			camera_mode = "sea"
			_show("replay")
		"log":
			if mode != "replay": return false
			_show("log")
		_:
			if mode != "watch" or not _on_watch(id): return false
	_sync(0.0)
	return true


func _on_watch(id: String) -> bool:
	match id:
		"room", "gallery", "sea":
			camera_mode = id
		"boat0", "boat1":
			var before: String = s.phase
			watch.select(int(id.right(1)))
			if before != s.phase: _radio()
		"left": adjust(-1.0, 0.0)
		"right": adjust(1.0, 0.0)
		"near": adjust(0.0, -1.0)
		"far": adjust(0.0, 1.0)
		"signal": return watch.press()
		"cancel": watch.cancel()
		"send":
			watch.release_signal()
			if s.phase == "return" and review.tracks.size() == s.proof.size():
				review.begin(s)
				_radio()
		"repeat": _radio()
		"confirm":
			if not watch.confirm(): return false
			_silence()
			if s.phase == "done":
				completed[s.shift] += 1
				_show("log")
			else:
				camera_mode = "gallery"
				_radio()
		_: return false
	return true


func tick(_h, dt):
	if leaving or paused or mode == "pause" or not is_finite(dt) or dt <= 0.0:
		return
	var delta := minf(dt, 0.1)
	radio_time = maxf(0.0, radio_time - delta)
	match mode:
		"climb":
			climb = minf(1.0, climb + delta / CLIMB_SECONDS)
			if climb >= 0.999999: _arrive()
		"watch":
			controls.tick(self, delta)
			var phase: String = s.phase
			watch.step(delta)
			if phase == "return":
				review.record(s)
			if phase != s.phase:
				_radio()
		"replay":
			review.elapsed = minf(review.duration, review.elapsed + delta)
			if review.elapsed >= review.duration: _show("log")
	_sync(delta)


func draw(h):
	hot.clear()
	if leaving or not is_instance_valid(view):
		return
	_resize(h.ui.get_viewport().get_visible_rect().size)
	var g = _game.get_ref()
	if g: zh = g.language.chinese
	h.ui.draw_texture_rect(view.get_texture(), field, false)
	panel.draw(h, self)


func input(_h, kind, p):
	if kind == "cancel":
		_clear()
	elif not paused and not leaving:
		controls.pointer(self, kind, p, -3)


func capture_input(_g, _f, e) -> bool:
	if leaving:
		return false
	if not paused:
		if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B:
			back()
		else:
			controls.capture(self, e)
	return true
