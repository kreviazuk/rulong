extends RefCounted

# Short, free dispatches on the harbor's own launch. Never open a save key
# or complete a Quay game. The tally belongs to this visit to the radio desk.
const Voyage = preload("rules/voyage.gd")
const Sea = preload("art/sea.gd")
const Controls = preload("feedback/controls.gd")
const Hud = preload("feedback/panel.gd")
const DESIGN = Vector2(1000, 500)

var voyage = Voyage.new()
var s: Dictionary:
	get: return voyage.s
var controls = Controls.new()
var sea = Sea.new()
var panel = Hud.new()
var view: SubViewport
var field = Rect2(Vector2.ZERO, DESIGN)
var buttons = {}
var quality = 1
var mode = "closed"
var paused = false
var leaving = true
var throttle = 0.
var steer = 0.
var rear = false
var located = false
var hint = false
var radio_count = 0
var radio_time = 0.
var notice = ""
var completed = [0, 0, 0]
var zh = false
var _notice_time = 0.
var _game: WeakRef
var speaker = Callable()
var stop_speaker = Callable()
var _speaking = false

static func label(chinese: bool):
	return Hud.label(chinese)

func start(_h):
	release()
	completed = [0, 0, 0]
	radio_count = 0
	hint = false
	paused = false
	leaving = false
	_prepare(0, false)

func mount(_h, g):
	if leaving:
		return
	_clear_view()
	_game = weakref(g)
	if not speaker.is_valid():
		speaker = g.speak
		if not g.testing:
			stop_speaker = DisplayServer.tts_stop
	zh = g.language.chinese
	quality = clampi(g.venues.coast.quality, 0, 2)
	view = SubViewport.new()
	view.name = "RescueHarbor"
	view.own_world_3d = true
	view.handle_input_locally = false
	view.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
	g.add_child(view)
	_resize(g.get_viewport().get_visible_rect().size)
	sea.mount(view, quality)
	_sync(0.)
	_render()

func _resize(size):
	var area = Rect2(-((size - DESIGN) * .5).round(), size)
	if field != area:
		field = area
		controls.clear(self)
		buttons.clear()
	var scale = minf([1024., 1600., 2048.][quality] / size.x, [.94, 1.4, 1.85][quality])
	var pixels = Vector2i((scale * size).round()).maxi(2)
	if view.size != pixels:
		view.size = pixels
		_render()

func _sync(dt):
	if is_instance_valid(view):
		sea.sync(s, "sail" if mode == "pause" else mode, rear, steer, dt)

func _render():
	if is_instance_valid(view):
		if paused or leaving:
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif mode == "pause":
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _silence():
	radio_time = 0.
	if _speaking and stop_speaker.is_valid():
		stop_speaker.call()
	_speaking = false

func _radio():
	_silence()
	radio_count += 1
	radio_time = 4.6
	if speaker.is_valid():
		speaker.call(Hud.call_line(s.mission))
		_speaking = true

func suspend():
	paused = true
	controls.clear(self)
	_silence()
	_render()

func resume():
	if not leaving:
		paused = false
		_render()

func _clear_view():
	controls.clear(self)
	buttons.clear()
	_silence()
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		sea.release()
		view.queue_free()
	view = null

func release():
	leaving = true
	mode = "closed"
	_clear_view()
	_game = null
	speaker = Callable()
	stop_speaker = Callable()

func _show(next):
	mode = next
	controls.clear(self)
	buttons.clear()
	_render()

func _prepare(index, deploy):
	_silence()
	voyage.reset(index)
	located = false
	rear = false
	notice = ""
	_notice_time = 0.
	_show("sail" if deploy else "desk")
	_sync(0.)
	if deploy:
		_radio()

func _tell(code):
	notice = code
	_notice_time = 3.2 if code == "broken" else 1.7

func back():
	match mode:
		"desk": return command("exit")
		"review": return command("desk")
		"sail": return command("pause")
		"pause": return command("resume")
	return false

func command(id):
	if paused or leaving:
		return false
	match id:
		"exit":
			if mode == "sail": return false
			leaving = true
			suspend()
		"language":
			var g = _game.get_ref() if _game != null else null
			if not g: return false
			g.toggle_language()
			zh = g.language.chinese
		"hint":
			hint = not hint
		"radio":
			if mode == "pause": return false
			_radio()
		"mission0", "mission1", "mission2":
			if mode != "desk": return false
			_prepare(int(id.right(1)), false)
		"launch":
			if mode != "desk": return false
			_prepare(s.mission, true)
		"next":
			if mode != "review": return false
			_prepare((s.mission + 1) % Voyage.CALLS.size(), true)
		"desk", "retry":
			if mode not in ["review", "pause"]: return false
			_prepare(s.mission, id == "retry")
		"pause":
			if mode != "sail": return false
			_silence()
			_show("pause")
		"resume":
			if mode != "pause": return false
			_show("sail")
		"rear":
			if mode != "sail": return false
			rear = not rear
			_sync(0.)
		"hook":
			if mode != "sail" or s.towing or s.near < 0: return false
			_tell("linked" if voyage.hook() else s.reason)
			located = located or s.towing
			_sync(0.)
		"detach":
			if mode != "sail" or not voyage.detach(): return false
			_tell("released")
			_sync(0.)
		_:
			return false
	return true

func input(_h, kind, p):
	if kind == "cancel":
		controls.clear(self)
	elif not paused and not leaving:
		controls.pointer(self, kind, p, -3)

func capture_input(_g, _f, e):
	if leaving:
		return false
	if not paused:
		controls.capture(self, e)
	return true

func tick(_h, dt):
	if paused or leaving or mode == "pause" or not is_finite(dt) or dt <= 0.:
		return
	var delta = minf(.1, dt)
	radio_time = maxf(0., radio_time - delta)
	_notice_time = maxf(0., _notice_time - delta)
	if _notice_time == 0.:
		notice = ""
	if mode == "sail":
		var breaks = s.breaks
		voyage.step(delta, steer, throttle)
		if s.breaks > breaks:
			_tell("broken")
		if s.done:
			completed[s.mission] += 1
			rear = false
			_silence()
			_show("review")
	_sync(delta)

func draw(h):
	buttons.clear()
	if leaving or not is_instance_valid(view):
		return
	_resize(h.ui.get_viewport().get_visible_rect().size)
	zh = h.ui.get_meta("maple_language").chinese
	h.ui.draw_texture_rect(view.get_texture(), field, false)
	panel.draw(h, self)
