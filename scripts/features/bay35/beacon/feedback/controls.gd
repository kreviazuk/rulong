extends RefCounted

# Fingers, mouse and keys share the same hold/cancel rules. Each gesture
# keeps its original owner even when the ship, camera or key moves.
const MOUSE := -2
const TUNE := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "near": Vector2.DOWN, "far": Vector2.UP}
const KEYS := {
	KEY_A: "left", KEY_LEFT: "left", KEY_D: "right", KEY_RIGHT: "right",
	KEY_W: "far", KEY_UP: "far", KEY_S: "near", KEY_DOWN: "near",
	KEY_SPACE: "signal", KEY_R: "repeat", KEY_F: "steady", KEY_L: "language", KEY_M: "mute"
}
const CAMERAS := ["room", "gallery", "sea"]
var grips := {}


func clear(_m):
	grips.clear()


func pressed(action: String) -> bool:
	for grip in grips.values():
		if grip.action == action:
			return true
	return false


func _tune(m, action: String, step: float):
	var axis: Vector2 = TUNE[action]
	m.adjust(axis.x * step, -axis.y * step)


func _start(m, id: int, action: String, p: Vector2, fine := false):
	if grips.has(id) or pressed(action):
		return
	grips[id] = {"action": action, "p": p, "delay": 0.30, "fine": fine}
	if action in TUNE or action == "signal":
		if fine and action in TUNE:
			_tune(m, action, 0.25)
		else:
			m.command("beacon:" + action)


func tick(m, dt: float):
	for grip in grips.values():
		if grip.action not in TUNE:
			continue
		grip.delay -= dt
		if grip.delay < 0.0:
			_tune(m, grip.action, minf(dt, -grip.delay) * (4.0 if grip.fine else 22.0))


func _hit(m, p: Vector2) -> String:
	for key in m.hot:
		if m.hot[key].has_point(p):
			return key
	return ""


func pointer(m, kind, p: Vector2, id: int):
	if kind == "down":
		if not p.is_finite() or not m.field.has_point(p):
			return
		var action := _hit(m, p)
		if action == "":
			if m.mode != "watch" or m.s.phase not in ["find", "aim", "signal"]:
				return
			action = "drag"
		_start(m, id, action, p)
		return
	if not grips.has(id):
		return
	var grip: Dictionary = grips[id]
	var action: String = grip.action
	var canceled: bool = kind == "cancel" or not p.is_finite()
	if not canceled and kind == "move" and action == "drag":
		var delta: Vector2 = p - grip.p
		grip.p = p
		m.adjust(delta.x * 0.16, -delta.y * 0.16)
		return
	if not canceled and kind == "move" and m.hot.has(action) and m.hot[action].grow(8.0).has_point(p):
		return
	grips.erase(id)
	var accepted: bool = not canceled and kind == "up" and _hit(m, p) == action
	if action == "signal":
		m.command("beacon:send" if accepted else "beacon:cancel")
	elif accepted and action not in TUNE:
		m.command("beacon:" + action.replace("mark", "boat"))


func _key(m, event: InputEventKey):
	if event.echo:
		return
	var key := event.keycode if event.keycode else event.physical_keycode
	var id := -100 - int(key)
	if not event.pressed:
		if grips.has(id):
			var grip: Dictionary = grips[id]
			grips.erase(id)
			if grip.action == "signal":
				m.command("beacon:send")
		return
	if key == KEY_ESCAPE or (key == KEY_P and m.mode in ["watch", "climb", "pause"]):
		m.back()
		return
	var action: String = KEYS.get(key, "")
	if key in [KEY_1, KEY_2, KEY_3]:
		action = ("shift" if m.mode == "desk" else "boat") + str(int(key) - KEY_1)
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		action = {"watch":"confirm", "climb":"skip", "pause":"resume", "replay":"log", "log":"desk"}.get(m.mode, "")
	elif key == KEY_TAB:
		action = CAMERAS[posmod(CAMERAS.find(m.camera_mode) + (-1 if event.shift_pressed else 1), 3)]
	if not m.hot.has(action):
		return
	if action in TUNE or action == "signal":
		_start(m, id, action, Vector2.ZERO, event.shift_pressed)
	else:
		m.command("beacon:" + action)


func capture(m, e):
	var offset: Vector2 = m.field.position
	if e is InputEventScreenTouch:
		pointer(m, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position + offset, e.index)
	elif e is InputEventScreenDrag:
		pointer(m, "move", e.position + offset, e.index)
	elif e is InputEventMouseButton and e.device != -1:
		if e.button_index == MOUSE_BUTTON_LEFT:
			pointer(m, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position + offset, MOUSE)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and m.hot.has("far"):
			_tune(m, "far" if e.button_index == MOUSE_BUTTON_WHEEL_UP else "near", 0.25 if e.shift_pressed else 1.0)
	elif e is InputEventMouseMotion and e.device != -1:
		pointer(m, "move", e.position + offset, MOUSE)
	elif e is InputEventKey:
		_key(m, e)
	return true
