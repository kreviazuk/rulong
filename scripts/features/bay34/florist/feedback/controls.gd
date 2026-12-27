extends RefCounted

# One gesture owns the tool until its matching up/cancel, even when a second
# finger lands over a button. Coordinates are logical viewport pixels.
const NONE = -3
const MOUSE = -2
const DESK = -1
var owner = NONE
var pressed = ""
var start = Vector2.ZERO
var moved = false
var angle = 0.0
var spot = Vector2.ZERO
var length = 0

func cancel(m):
	if owner != NONE:
		m.angle = angle
		m.preview = length
		if not m.loose.is_empty():
			m.loose.x = spot.x
			m.loose.z = spot.y
	_reset()

func _reset():
	owner = NONE
	pressed = ""
	moved = false

func _hit(m, p):
	for key in m.hot:
		if m.hot[key].has_point(p):
			return key
	return ""

func pointer(m, finger, kind, p):
	if kind == "cancel":
		if owner == finger or finger == DESK:
			cancel(m)
			m.sync()
		return
	if not p.is_finite() or m.paused or m.leaving:
		return
	if kind == "down" and owner == NONE and m.field.has_point(p):
		owner = finger
		pressed = _hit(m, p)
		if pressed == "" and m.phase == "place" and m.plan.has_point(p):
			pressed = "_plan"
		start = p
		angle = m.angle
		length = m.preview
		spot = Vector2(m.loose.x, m.loose.z) if m.loose else Vector2.ZERO
		moved = false
		return
	if owner != finger or kind not in ["move", "up"]:
		return
	var delta = p - start
	moved = moved or delta.length() > 6.0
	if pressed == "_plan":
		m.aim((p - m.plan.get_center()) / (m.plan.size.x * 0.5))
	elif pressed == "" and moved:
		match m.phase:
			"bench", "album", "done", "home":
				m.angle = fposmod(angle + delta.x * 235.0 / m.field.size.y, 360.0)
				m.sync()
			"trim":
				m.preview = clampi(roundi(20 + (p.y / m.field.size.y - 0.39) * 80 / 0.44), 20, int(m.loose.length))
				m.sync()
			"place":
				m.aim(spot.rotated(-deg_to_rad(angle)) + delta / (m.field.size.y * 0.18))
	if kind != "up":
		return
	var button = pressed
	var tap = not moved
	_reset()
	if not button.is_empty():
		if tap and button == _hit(m, p):
			m.act(button)
	elif m.phase == "bench" and tap:
		m.pick(p)
	elif m.phase == "wrap":
		# Each fold is a separate stroke. A new press is required to tie the bow.
		var span = m.field.size.y * 0.12
		match int(m.w.wrap):
			0:
				if delta.x > span: m.act("fold1")
			1:
				if delta.x < -span: m.act("fold2")
			2:
				if delta.y < -span: m.act("tie")

func _key(m, e):
	if not e.pressed or m.paused:
		return
	if e.keycode == KEY_ESCAPE and not e.echo:
		if owner != NONE:
			cancel(m)
			m.sync()
		else:
			m.back()
		return
	if owner != NONE:
		return
	var key = ""
	match e.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
			key = ("order" if m.phase == "home" else "flower") + str(e.keycode - KEY_1)
		KEY_LEFT, KEY_RIGHT:
			var left = e.keycode == KEY_LEFT
			if m.phase == "album":
				key = "prev" if left else "next"
			elif m.phase == "trim":
				key = "shorter" if left else "longer"
			else:
				key = "left" if left else "right"
		KEY_W, KEY_A, KEY_S, KEY_D:
			if m.phase == "place":
				var step = {KEY_W:Vector2.UP, KEY_A:Vector2.LEFT, KEY_S:Vector2.DOWN, KEY_D:Vector2.RIGHT}
				m.aim(m.rotate_point(m.loose) + step[e.keycode] * 0.08)
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			for primary in ["begin", "cut", "insert", "pack", "fold1", "fold2", "tie", "deliver"]:
				if primary in m.hot:
					key = primary
					break
		KEY_DELETE, KEY_BACKSPACE: key = "remove"
		KEY_R: key = "recut"
		KEY_L: key = "language"
		KEY_TAB:
			if m.phase == "bench" and m.w.stems.size() > 0:
				m.select((m.selected + 1) % m.w.stems.size())
	if key in m.hot and (not e.echo or key in ["left", "right", "shorter", "longer"]):
		m.act(key)

func capture(m, e):
	if e is InputEventKey:
		_key(m, e)
	elif e is InputEventScreenTouch:
		pointer(m, e.index, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position)
	elif e is InputEventScreenDrag:
		pointer(m, e.index, "move", e.position)
	elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		pointer(m, MOUSE, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position)
	elif e is InputEventMouseMotion and e.device != -1 and owner == MOUSE:
		pointer(m, MOUSE, "move", e.position)
