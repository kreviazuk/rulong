extends RefCounted

# Buttons, spatula/nozzle and turntable have distinct owners. Lifting one
# finger never transfers its role to another finger already on the screen.
const NONE = -3
const MOUSE = -2
const DESK = -1
var button = NONE
var pressed = ""
var pen = NONE
var wheel = NONE
var focus = ""
var _last_x = 0.0
var _start = Vector2.ZERO

func cancel(m):
	if pen != NONE:
		m.pen_cancel()
	pen = NONE
	wheel = NONE
	button = NONE
	pressed = ""
	focus = ""

func _hit(m, p):
	for key in m.hot:
		if m.hot[key].has_point(p):
			return key
	return ""

func pointer(m, id, kind, p):
	if kind == "cancel" or not p.is_finite():
		if id == DESK:
			cancel(m)
		elif id == pen:
			m.pen_cancel()
			pen = NONE
		elif id == wheel:
			wheel = NONE
		elif id == button:
			pressed = ""
			button = NONE
		return
	if m.leaving or m.paused:
		return
	if kind == "down":
		if button != NONE or id == pen or id == wheel or not m.field.has_point(p):
			return
		focus = ""
		var key = _hit(m, p)
		if pen == NONE and wheel == NONE and key != "":
			pressed = key
			button = id
			_start = p
		elif pen == NONE and key == "" and m.phase in ["ice", "pipe"] and m.local(p).length_squared() <= 1.000001:
			if m.pen_down(p):
				pen = id
		elif wheel == NONE and m.phase in ["stack", "ice", "pipe", "cut", "result"]:
			wheel = id
			_last_x = p.x
		return
	if kind not in ["move", "up"]:
		return
	if id == pen:
		if kind == "up":
			pen = NONE
			m.pen_up(p)
		else:
			m.pen_move(p)
	elif id == wheel:
		var dx = p.x - _last_x
		_last_x = p.x
		if dx != 0:
			m.turn(dx * TAU / (m.field.size.x * 0.48))
		if kind == "up":
			wheel = NONE
	elif id == button:
		if p.distance_to(_start) > 14:
			pressed = ""
		if kind == "up":
			var key = pressed
			button = NONE
			pressed = ""
			if key != "" and key == _hit(m, p):
				m.act(key)

func _key(m, e):
	if not e.pressed or m.paused or m.leaving:
		return
	if e.keycode == KEY_ESCAPE and not e.echo:
		if pen != NONE or button != NONE or wheel != NONE:
			cancel(m)
		else:
			m.back()
		return
	if button != NONE or wheel != NONE:
		return
	if pen != NONE:
		if e.keycode in [KEY_LEFT, KEY_RIGHT]:
			m.turn(PI / 12.0 if e.keycode == KEY_RIGHT else -PI / 12.0)
		return
	var key = ""
	match e.keycode:
		KEY_TAB:
			var keys = m.hot.keys()
			if not keys.is_empty():
				var i = keys.find(focus)
				if i < 0 and e.shift_pressed:
					i = 0
				focus = keys[posmod(i + (-1 if e.shift_pressed else 1), keys.size())]
			return
		KEY_ENTER, KEY_KP_ENTER:
			if focus in m.hot:
				key = focus.trim_prefix(m.PREFIX)
			else:
				for name in ["accept", "next", "agree", "submit", "continue", "home"]:
					if m.PREFIX + name in m.hot:
						key = name
						break
		KEY_SPACE: key = "assist"
		KEY_LEFT: key = "prev" if m.phase == "order" else "turn_l"
		KEY_RIGHT: key = "next_order" if m.phase == "order" else "turn_r"
		KEY_BACKSPACE, KEY_Z: key = "undo"
		KEY_L: key = "language"
		KEY_M: key = "mute"
		KEY_R: key = "listen"
		KEY_G: key = "guide"
		KEY_S: key = "size"
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var i = e.keycode - KEY_1
			if m.phase == "pipe":
				key = "tool:" + m.TOOLS[i]
			elif m.phase in ["stack", "confirm"] and i < m.book.FILLINGS.size():
				key = ("fill:" if m.phase == "stack" else "answer:") + m.book.FILLINGS[i]
	if m.PREFIX + key in m.hot and (not e.echo or key in ["turn_l", "turn_r"]):
		if focus != m.PREFIX + key:
			focus = ""
		var prev = m.phase
		m.act(m.PREFIX + key)
		if prev != m.phase:
			focus = ""

func capture(m, e):
	if e is InputEventKey:
		_key(m, e)
	elif e is InputEventScreenTouch:
		pointer(m, e.index, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position)
	elif e is InputEventScreenDrag:
		pointer(m, e.index, "move", e.position)
	elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		pointer(m, MOUSE, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position)
	elif e is InputEventMouseMotion and e.device != -1:
		pointer(m, MOUSE, "move", e.position)
