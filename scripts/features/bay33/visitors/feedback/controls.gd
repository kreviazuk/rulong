extends RefCounted

# Never use a touch index for the physical mouse. Synthesized mouse events
# must not resolve an invitation a second time after the panel has changed.
const MOUSE = -2
const KEYS = {KEY_1:"accept", KEY_2:"defer", KEY_3:"decline", KEY_H:"hint",
	KEY_L:"language", KEY_I:"inside", KEY_ESCAPE:"back", KEY_B:"back"}
var pointer = -1
var pressed = ""
var start = Vector2.ZERO

func cancel():
	pointer = -1
	pressed = ""

func _key(m, key):
	if m.panel == "notice": return "open" if key == KEY_V else ""
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if m.panel == "reply": return "read"
		if m.panel == "result": return "close"
	return KEYS.get(key, "")

func _pick(targets, point):
	for name in targets:
		if targets[name].has_point(point): return name
	return ""

func capture(g, f, m, e) -> bool:
	var modal = m.panel != "notice"
	if e is InputEventKey:
		var op = _key(m, e.keycode)
		if op != "" and e.pressed and not e.echo and pointer == -1:
			m.command(g, f, "visitors:" + op)
		return modal or op != ""
	var touch = e is InputEventScreenTouch or e is InputEventScreenDrag
	if not touch:
		if e is InputEventMouseButton:
			if e.button_index != MOUSE_BUTTON_LEFT: return modal
		elif not e is InputEventMouseMotion: return modal
		if e.device == -1: return modal
	var id = e.index if touch else MOUSE
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if pointer != id: return modal
		if start.distance_to(e.position) > 18. or _pick(m.targets, e.position) != pressed:
			pressed = ""
		return true
	if e.canceled:
		if id != pointer: return modal
		cancel()
		return true
	if e.pressed:
		if pointer != -1: return modal or id == pointer
		var op = _pick(m.targets, e.position)
		if op == "": return modal
		start = e.position
		pressed = op
		pointer = id
		return true
	if id != pointer: return modal
	var action = pressed
	cancel()
	if action != "" and start.distance_to(e.position) <= 18. and _pick(m.targets, e.position) == action:
		m.command(g, f, "visitors:" + action)
	return true
