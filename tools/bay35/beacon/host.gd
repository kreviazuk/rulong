extends Control

# Preview-only adapter. Leave the existing island action (including Rowan and
# booked trips) alone. Offer this island menu only when the slot is vacant.
const Main = preload("res://scripts/features/bay35/beacon/main.gd")
const Desk = preload("res://scripts/features/lights/desk.gd")
const ISLAND = 18
const OPEN = "beacon:island"
const BOARD = "beacon:enter"
const CLOSE = "beacon:close"
var g
var f
var menu = false
var zones = {}
var automated = false
var heard = []
var _voice = ""
var hud = Desk.new()
var desk
var activity:
	get: return desk.game if desk else null
var _views = {}
var _running = false
var _listening = false
var _finger = -1
var _action = ""
var _background = false
var _unfocused = false

func setup(game, auto):
	g = game
	f = g.venues.coast
	automated = auto
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_meta("maple_language", g.language)
	hud.ui = self

func available():
	return f.active and f.mode == "walk" and is_instance_valid(f.stage) and g.page == f.PAGE \
		and g.room < 0 and g.sim.is_solo() and g.sim.source != "blocked" and not g.sim.choosing \
		and not f.stroll.active() and not f.commons.on_site and not g.venues.lights.opened \
		and f.guide.destination < 0 and f.point.distance_to(f.guide.goal(f.stage.district, ISLAND)) <= 2.25 \
		and f.action(g).is_empty()

func origin():
	return ((size - Vector2(1000, 500)) * .5).round()

func _draw():
	zones.clear()
	if activity:
		draw_set_transform(origin())
		activity.draw(desk)
		draw_set_transform(Vector2.ZERO)
		return
	if not menu and not available():
		return
	var place = g.language.display(f.guide.NAMES[ISLAND])
	if not menu:
		var point = Vector2(size.x - g.margin - 227, size.y - 78)
		_button(OPEN, Rect2(point, Vector2(227, 52)), place)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("08192778"))
	var mid = size * .5
	hud.box(mid.x - 206, mid.y - 87, 412, 174, "102d42f8", 22)
	hud.text(place, mid.x, mid.y - 38, 24, "fff7e4", 280)
	zones[CLOSE] = Rect2(mid + Vector2(144, -69), Vector2(44, 44))
	var p = zones[CLOSE].get_center()
	for sign_ in [-1, 1]:
		var arm = Vector2(7, 7 * sign_)
		draw_line(p - arm, p + arm, Color("ffebc2"), 2.5, true)
	_button(BOARD, Rect2(mid + Vector2(-174, -1), Vector2(348, 58)), Main.entry_label(g))

func _button(id, rect, title):
	zones[id] = rect
	hud.btn(rect.position.x, rect.position.y, rect.size.x, rect.size.y, title, "ffd27b", "123347", 19)

func _dispatch(id):
	if id == CLOSE:
		leave()
		return
	if activity or not available():
		return
	if id == OPEN and not menu:
		_running = g.is_processing()
		_listening = g.is_processing_input()
		g.set_process(false)
		g.set_process_input(false)
		g.clear_inputs()
		for view in g.find_children("*", "SubViewport", true, false):
			_views[view] = view.render_target_update_mode
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		menu = true
	elif id == BOARD and menu:
		menu = false
		desk = Desk.new()
		desk.sim = g.sim
		desk.s = g.s
		desk.ui = self
		desk.begin(Main, {})
		if automated:
			activity.speaker = _listen
		else:
			_enable_manual_voice()
		activity.mount(desk, g)
	zones.clear()
	queue_redraw()

# The real game wires g.speak. This standalone preview runs under --smoke,
# so only an explicit, interactive --voice session may use the local voice.
func _enable_manual_voice():
	var args = OS.get_cmdline_user_args()
	if automated or "--voice" not in args or "--auto" in args or "--visual" in args \
			or DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy":
		return
	var voices = DisplayServer.tts_get_voices_for_language("en")
	if not voices.is_empty():
		_voice = voices[0]
		activity.speaker = _speak
		activity.stop_speaker = DisplayServer.tts_stop

func _speak(line):
	DisplayServer.tts_speak(line, _voice, 80, 1.0, .9, 0, true)

func _listen(line):
	heard.append(line)

func leave():
	if not activity and not menu:
		return
	if activity:
		activity.release()
	desk = null
	menu = false
	_finger = -1
	_action = ""
	zones.clear()
	for view in _views:
		if is_instance_valid(view):
			view.render_target_update_mode = _views[view]
	_views.clear()
	g.clear_inputs()
	g.set_process(_running)
	g.set_process_input(_listening)
	g.ui.queue_redraw()
	queue_redraw()

func _exit_tree():
	if activity:
		activity.release()
	desk = null
	_views.clear()

func _input(e):
	if not is_instance_valid(g):
		return
	var key = e is InputEventKey and e.pressed and not e.echo
	if key and e.keycode == KEY_F8:
		leave()
		get_tree().quit()
		return
	if menu or activity:
		get_viewport().set_input_as_handled()
	if activity:
		activity.capture_input(g, f, e)
		if activity.leaving:
			leave()
		queue_redraw()
		return
	if key:
		if menu and e.keycode == KEY_ESCAPE:
			leave()
		elif e.keycode in [KEY_ENTER, KEY_SPACE] and available():
			get_viewport().set_input_as_handled()
			_dispatch(BOARD if menu else OPEN)
		return
	var id = -1
	if e is InputEventScreenTouch:
		id = e.index
	elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		id = 99
	else:
		return
	if e.pressed and not e.canceled and _finger < 0:
		for name_ in zones:
			if zones[name_].has_point(e.position) and available():
				_finger = id
				_action = name_
				get_viewport().set_input_as_handled()
				return
	elif id == _finger and (e.canceled or not e.pressed):
		_finger = -1
		get_viewport().set_input_as_handled()
		if not e.canceled and zones.get(_action, Rect2()).has_point(e.position):
			_dispatch(_action)

func _process(dt):
	if not automated:
		advance(dt)
	queue_redraw()

func advance(dt):
	if not activity:
		return
	desk.step(dt)
	if activity.leaving:
		leave()

func _notification(what):
	if not automated and is_instance_valid(g):
		focus_event(what)

func _system_back(current):
	if activity != current or (not activity and not menu):
		return
	# Main receives the same Android system notification even when _input
	# is disabled. Restore the retained walking scene before handling Back.
	if g.page == f.PAGE and f.mode == "menu":
		f.back(g)
	if activity:
		activity.back()
	if menu or (activity and activity.leaving):
		leave()

func focus_event(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED: _background = true
		NOTIFICATION_APPLICATION_RESUMED: _background = false
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = true
		NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if activity or menu:
				_system_back.call_deferred(activity)
			return
		_: return
	_finger = -1
	_action = ""
	if activity:
		if _background or _unfocused:
			activity.suspend()
		else:
			activity.resume()
