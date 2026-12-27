extends RefCounted

# The street consumes everything outside the notebook. While it is open, a
# single pointer owns the entire gesture, even if it leaves the preview.
const MOUSE = -2
const PREFIX = "mystery:"
const TURN = PREFIX + "turn"
const CARD = PREFIX + "card:"
var hot = {}
var pressed = ""
var focus = ""
var selected = ""
var pointer = -1
var start = Vector2.ZERO
var cursor = Vector2.ZERO
var angle = 0.
var dragged = false
var loop = PackedVector2Array()

func _clear():
	loop.clear()
	pointer = -1
	pressed = ""
	dragged = false

func cancel():
	_clear()
	selected = ""
	focus = ""

func _pick(point):
	for key in hot:
		if hot[key].has_point(point):
			return key
	return ""

func _select(g, m, key):
	if not hot.has(key):
		return
	if key.begins_with(CARD) and not m.record().sorted:
		if selected == "":
			selected = key
			return
		var other = selected
		selected = ""
		if other != key:
			m.swap(int(other.get_slice(":", 2)), int(key.get_slice(":", 2)))
		return
	selected = ""
	m.choose(g, key)

func _key(g, m, e):
	if not e.pressed or pointer != -1:
		return
	if e.keycode in [KEY_LEFT, KEY_RIGHT] and m.page == "item":
		m.rotate_to(m.angle + (.22 if e.keycode == KEY_RIGHT else -.22))
		return
	if e.echo:
		return
	match e.keycode:
		KEY_ESCAPE, KEY_B:
			m.choose(g, PREFIX + "back")
		KEY_L:
			_select(g, m, PREFIX + "lang")
		KEY_H:
			_select(g, m, PREFIX + "hint")
		KEY_F:
			_select(g, m, PREFIX + "flip")
		KEY_TAB, KEY_DOWN, KEY_UP, KEY_LEFT, KEY_RIGHT:
			var keys = hot.keys()
			keys.erase(TURN)
			if keys.is_empty():
				return
			var back = e.shift_pressed or e.keycode in [KEY_UP, KEY_LEFT]
			var old = keys.find(focus)
			focus = keys[posmod(old + (-1 if back else 1), keys.size())] if old >= 0 else keys[-1 if back else 0]
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_select(g, m, focus)

# A loop may start in the gutter. A winding test keeps a broad swipe or
# a loop around two adjacent notes from submitting a guess.
func _winds_around(p):
	var angle_sum = 0.
	for i in range(1, loop.size()):
		if loop[i].distance_to(p) < 10.:
			continue
		angle_sum += (loop[i - 1] - p).angle_to(loop[i] - p)
	return absf(angle_sum) > 4.8

func _circled():
	if loop.size() < 6 or loop[0].distance_to(loop[-1]) > 68.:
		return ""
	var found = ""
	for key in hot:
		if not key.begins_with(CARD):
			continue
		# A player may circle just the timestamp, the text or the whole note.
		var p = hot[key].get_center()
		if _winds_around(p) or _winds_around(p - Vector2(0, 35)) or _winds_around(p + Vector2(0, 42)):
			if found != "":
				return ""
			found = key
	return found

func input(g, m, e) -> bool:
	if e is InputEventKey:
		_key(g, m, e)
		return true
	var touch = e is InputEventScreenTouch or e is InputEventScreenDrag
	if not touch:
		if e is InputEventMouseButton:
			if e.button_index != MOUSE_BUTTON_LEFT:
				return true
		elif not e is InputEventMouseMotion:
			return true
		if e.device == -1:
			return true
	var id = e.index if touch else MOUSE
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if pointer == id:
			cursor = e.position
			if not loop.is_empty() and loop.size() < 180 and cursor.distance_to(loop[-1]) > 3.:
				loop.append(cursor)
			dragged = dragged or cursor.distance_to(start) > 12.
			if pressed == TURN and hot.has(TURN):
				m.rotate_to(angle + TAU * (cursor.x - start.x) / hot[TURN].size.x)
		return true
	if e.canceled:
		if pointer == id:
			if pressed == TURN:
				m.rotate_to(angle)
			cancel()
		return true
	if e.pressed:
		if pointer == -1:
			pressed = _pick(e.position)
			focus = ""
			start = e.position
			cursor = start
			angle = m.angle
			pointer = id
			if m.page == "board" and m.record().sorted and not m.record().circled:
				loop.append(start)
		return true
	if id != pointer:
		return true
	var traced = _circled()
	var from = pressed
	var to = _pick(e.position)
	var tap = not dragged and start.distance_to(e.position) <= 12.
	_clear()
	if traced != "":
		_select(g, m, traced)
		return true
	if from == TURN:
		return true
	if from.begins_with(CARD) and to.begins_with(CARD) and from != to and not m.record().sorted:
		selected = ""
		m.swap(int(from.get_slice(":", 2)), int(to.get_slice(":", 2)))
	elif from == to and tap:
		_select(g, m, from)
	return true
