extends RefCounted

# A finger keeps its original assignment through a drag, even off the rail.
# Buttons require down and up on the same live target.
const TRAVEL = 52.
const MOUSE = -2
const AXES = ["steer", "throttle"]
const DRIVE = [KEY_W, KEY_S, KEY_A, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT]
const SHORTCUT = {
	KEY_SPACE: "hook", KEY_X: "detach", KEY_C: "rear", KEY_R: "radio",
	KEY_H: "hint", KEY_L: "language", KEY_1: "mission0", KEY_2: "mission1", KEY_3: "mission2"
}
const ENTER = {"desk": "launch", "review": "next", "pause": "resume"}
var fingers = {}
var keys = {}
var slow = false

func clear(m):
	fingers.clear()
	keys.clear()
	slow = false
	m.steer = 0.
	m.throttle = 0.

func pressed(action):
	for grip in fingers.values():
		if grip.action == action:
			return true
	return false

func _apply(m):
	if m.mode != "sail":
		return
	var ahead = int(keys.has(KEY_W) or keys.has(KEY_UP))
	var reverse = int(keys.has(KEY_S) or keys.has(KEY_DOWN))
	m.throttle = (ahead - reverse) * (.6 if slow else 1.)
	m.steer = float(int(keys.has(KEY_D) or keys.has(KEY_RIGHT)) - int(keys.has(KEY_A) or keys.has(KEY_LEFT)))
	for grip in fingers.values():
		if grip.action == "steer":
			m.steer = clampf((grip.at.x - grip.center.x) / TRAVEL, -1., 1.)
		elif grip.action == "throttle":
			m.throttle = clampf((grip.center.y - grip.at.y) / TRAVEL, -1., 1.)

func _hit(m, p):
	for key in m.buttons:
		if m.buttons[key].has_point(p):
			return key
	return ""

func pointer(m, kind, p, id):
	if kind == "down":
		if fingers.has(id) or not p.is_finite() or not m.field.has_point(p):
			return
		var action = _hit(m, p)
		if action == "" or pressed(action):
			return
		fingers[id] = {"action": action, "at": p, "center": m.buttons[action].get_center()}
	elif fingers.has(id):
		var grip = fingers[id]
		if kind == "cancel" or not p.is_finite():
			fingers.erase(id)
		elif kind == "move":
			if grip.action in AXES:
				grip.at = p
			elif _hit(m, p) != grip.action:
				fingers.erase(id)
		elif kind == "up":
			fingers.erase(id)
			if grip.action not in AXES and _hit(m, p) == grip.action:
				m.command(grip.action)
				return
	_apply(m)

func _key(m, e):
	if e.echo:
		return
	var key = e.keycode if e.keycode else e.physical_keycode
	if key in DRIVE:
		if e.pressed and m.mode == "sail":
			keys[key] = true
		else:
			keys.erase(key)
		slow = e.pressed if key == KEY_SHIFT else (e.shift_pressed or keys.has(KEY_SHIFT))
		_apply(m)
	elif e.pressed:
		if key == KEY_ESCAPE or (key == KEY_P and m.mode in ["sail", "pause"]):
			m.back()
		elif key in [KEY_ENTER, KEY_KP_ENTER] and ENTER.has(m.mode):
			m.command(ENTER[m.mode])
		elif key == KEY_TAB and m.mode == "desk":
			m.command("mission%d" % posmod(m.s.mission + (-1 if e.shift_pressed else 1), 3))
		elif SHORTCUT.has(key):
			m.command(SHORTCUT[key])

func capture(m, e):
	var offset = m.field.position
	if e is InputEventScreenTouch:
		var kind = "cancel" if e.canceled else ("down" if e.pressed else "up")
		pointer(m, kind, e.position + offset, e.index)
	elif e is InputEventScreenDrag:
		pointer(m, "move", e.position + offset, e.index)
	elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		var kind = "cancel" if e.canceled else ("down" if e.pressed else "up")
		pointer(m, kind, e.position + offset, MOUSE)
	elif e is InputEventMouseMotion and e.device != -1:
		pointer(m, "move", e.position + offset, MOUSE)
	elif e is InputEventKey:
		_key(m, e)
	return true
