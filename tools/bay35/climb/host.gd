extends Control

# Test-only join at the existing summit. Nothing is drawn over the walk
# HUD. Only the actual Sun action at stop 20 gains a choice of activities.
const Climb = preload("res://scripts/features/bay35/climb/main.gd")
const SUMMIT = 20
const DOOR = "screen/coast/sun"
const CLIMB = "climb:enter"
const CARD = "climb:postcard"
const CLOSE = "climb:close"
var g
var f
var ui:
	get: return self
var s:
	get: return g.s
var sim:
	get: return g.sim
var activity
var zones := {}
var speech := []
var menu := false
var automated := false
var _running := false
var _listening := false
var _finger := -1
var _pressed := ""
var _unfocused := false
var _background := false

func setup(game, auto: bool):
	g = game
	f = game.venues.coast
	automated = auto
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func available() -> bool:
	return f.mode == "walk" and Climb.can_enter(g) and f.action(g) == "sun"

func _pill(rect: Rect2, color: Color, radius: int):
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)

func _button(id: String, rect: Rect2, label: String, color: Color):
	zones[id] = rect
	_pill(rect, color, 19)
	var center := rect.position + Vector2(0, rect.size.y * .5 + 6)
	draw_string(g.FONT, center, label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 19, g.INK)

func _draw():
	zones.clear()
	if activity:
		activity.draw(self)
	elif menu:
		var p := (size * .5).round()
		draw_rect(Rect2(Vector2.ZERO, size), Color("11243183"))
		_pill(Rect2(p - Vector2(214, 114), Vector2(428, 228)), g.PAPER, 25)
		draw_string(g.FONT, p - Vector2(177, 66), g.language.display(f.guide.NAMES[SUMMIT]),
			HORIZONTAL_ALIGNMENT_LEFT, 290, 23, g.INK)
		var x := p + Vector2(169, -73)
		zones[CLOSE] = Rect2(x - Vector2(23, 23), Vector2(46, 46))
		draw_circle(x, 20, g.PALE, true, -1, true)
		for sign_x in [-1, 1]:
			var d := Vector2(7 * sign_x, 7)
			draw_line(x - d, x + d, g.INK, 2.5, true)
		_button(CARD, Rect2(p - Vector2(183, 36), Vector2(366, 56)),
			g.language.display(g.venues.sun.label(g, f)), g.MINT)
		_button(CLIMB, Rect2(p + Vector2(-183, 31), Vector2(366, 56)), Climb.entry_label(g), g.GOLD)

func speak(line: String):
	# No operating system speech, microphone or changes to learning records.
	speech.append(line)

func _choose(id: String):
	if id == CLOSE:
		leave()
		return
	if activity or not available():
		return
	if id == DOOR and not menu:
		_running = g.is_processing()
		_listening = g.is_processing_input()
		g.clear_inputs()
		g.set_process(false)
		g.set_process_input(false)
		menu = true
	elif id == CARD and menu:
		leave()
		g.activate(DOOR)
	elif id == CLIMB and menu:
		menu = false
		activity = Climb.new()
		activity.start(self)
		activity.speaker = speak
		activity.mount(self, g)
		if activity.leaving:
			leave()
	zones.clear()
	queue_redraw()

func leave():
	if not activity and not menu:
		return
	if activity:
		activity.release()
	activity = null
	menu = false
	_finger = -1
	zones.clear()
	g.clear_inputs()
	g.set_process(_running)
	g.set_process_input(_listening)
	g.ui.queue_redraw()
	queue_redraw()

func _target(p: Vector2) -> String:
	if not menu:
		return DOOR if g.get_hit(p) == DOOR and available() else ""
	for id in zones:
		if zones[id].has_point(p):
			return id
	return ""

func _input(e):
	if not is_instance_valid(g):
		return
	var key = e is InputEventKey and e.pressed and not e.echo
	if key and e.keycode == KEY_F8 and not automated:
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
			_choose(CLIMB if menu else DOOR)
		return
	var id := -1
	if e is InputEventScreenTouch:
		id = e.index
	elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		id = 99
	else:
		return
	if _finger >= 0:
		get_viewport().set_input_as_handled()
		if id == _finger and (not e.pressed or e.canceled):
			_finger = -1
			if not e.canceled and _target(e.position) == _pressed:
				_choose(_pressed)
		return
	if e.pressed and not e.canceled:
		_pressed = _target(e.position)
		if not _pressed.is_empty():
			_finger = id
			get_viewport().set_input_as_handled()

func _process(dt):
	if not automated:
		advance(dt)

func advance(dt):
	if not activity:
		return
	g.view = get_viewport().get_visible_rect().size
	activity.tick(self, dt)
	if activity.leaving:
		leave()
	queue_redraw()

func _notification(what):
	if not automated and is_instance_valid(g):
		focus_event(what)

func _back(current):
	if activity != current or (not menu and not activity):
		return
	# The application root also receives Android Back with _input disabled.
	if g.page == f.PAGE and f.mode == "menu":
		f.back(g)
	if activity:
		activity.back()
		if activity.leaving:
			leave()
	else:
		leave()

func focus_event(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED: _background = true
		NOTIFICATION_APPLICATION_RESUMED: _background = false
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = true
		NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if menu or activity:
				_back.call_deferred(activity)
			return
		_: return
	_finger = -1
	if activity:
		if _background or _unfocused:
			activity.suspend()
		else:
			activity.resume()
