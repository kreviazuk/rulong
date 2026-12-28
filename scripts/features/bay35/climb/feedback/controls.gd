extends RefCounted

# Only the finger that picked a limb may place it. Crossing a button while
# dragging never activates that button, and a canceled drag commits nothing.
const NONE := -2
const KEYS := {
	KEY_A:"left", KEY_LEFT:"left", KEY_S:"center", KEY_DOWN:"center",
	KEY_D:"right", KEY_RIGHT:"right", KEY_R:"repeat", KEY_H:"hint",
	KEY_V:"side", KEY_Z:"undo", KEY_C:"calm", KEY_P:"practice"
}
var _finger := NONE
var _origin := Vector2.ZERO
var _last := Vector2.ZERO
var _button := ""
var _source := -1
var _tap := -1
var _moved := false

func clear():
	_finger = NONE
	_button = ""
	_source = -1
	_tap = -1
	_moved = false

func _hit(p:Vector2, hot:Dictionary) -> String:
	for key in hot:
		if hot[key].has_point(p):
			return key
	return ""

# Resolve projected contacts by proximity, rejecting ambiguous overlaps.
# A target behind the margin or any toolbar is never a valid drop zone.
func _blocked(p:Vector2, hot:Dictionary, m:Dictionary) -> bool:
	if _hit(p, hot) != "":
		return true
	for panel in m.covered:
		if panel.has_point(p):
			return true
	return false

func _hold(p:Vector2, hot:Dictionary, m:Dictionary) -> int:
	var field := Rect2(Vector2.ZERO, m.size)
	if m.menu or m.phase != "climb" or not field.has_point(p) or _blocked(p, hot, m):
		return -1
	var best := -1
	var near := INF
	var next := INF
	for i in m.points.size():
		var at:Vector2 = m.points[i]
		if not field.has_point(at) or _blocked(at, hot, m):
			continue
		var d := at.distance_to(p)
		if d < near:
			next = near
			near = d
			best = i
		elif d < next:
			next = d
	return best if near <= 22.0 and next - near > 2.0 else -1

func pointer(id:int, kind:String, p:Vector2, hot:Dictionary, m:Dictionary) -> Array:
	if kind == "cancel" or not p.is_finite():
		if _finger == id:
			clear()
			m.drag = Vector2(-1,-1)
		return []
	if kind == "down":
		if _finger != NONE:
			return []
		_finger = id
		_origin = p
		_last = p
		_button = _hit(p, hot)
		if _button.begins_with("climb:limb"):
			_source = int(_button.right(1))
		elif _button.is_empty() and m.phase == "climb" and not m.menu:
			_tap = _hold(p, hot, m)
			_source = m.s.grip.find(_tap)
		return []
	if id != _finger:
		return []
	var dx := p.x - _last.x
	_last = p
	var started := not _moved and _origin.distance_to(p) > 9.0
	_moved = _moved or started
	if kind == "move":
		if m.phase == "summit" and not m.menu and _button.is_empty():
			return ["climb:turn", dx]
		if _source >= 0 and _moved:
			m.drag = p
			if started:
				return ["climb:limb%d" % _source]
		return []
	if kind != "up":
		return []
	var result := []
	var target := _hold(p, hot, m)
	if _source >= 0 and _moved:
		if target >= 0 and target != m.s.grip[_source]:
			result = ["climb:hold", _source, target]
	elif not _moved:
		if _button != "" and _hit(p, hot) == _button:
			result = [_button]
		elif _tap == target and target >= 0:
			if _source >= 0:
				result = ["climb:limb%d" % _source]
			elif m.selected >= 0:
				result = ["climb:hold", m.selected, target]
	clear()
	m.drag = Vector2(-1,-1)
	return result

func _key(e:InputEventKey, hot:Dictionary, m:Dictionary) -> Array:
	if not e.pressed or e.echo:
		return []
	var key := e.keycode if e.keycode else e.physical_keycode
	if key == KEY_ESCAPE:
		return ["climb:back"]
	if _finger != NONE:
		return []
	var code:String = KEYS.get(key, "")
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		for name in ["resume","lesson","skip","route0"]:
			if hot.has("climb:"+name):
				return ["climb:"+name]
	if key >= KEY_1 and key <= KEY_4:
		code = ("route" if m.phase == "select" else "limb") + str(key - KEY_1)
	if m.phase == "summit" and code in ["left","right"]:
		code = "prev" if code == "left" else "next"
	return ["climb:"+code] if hot.has("climb:"+code) else []

func event(e, hot:Dictionary, m:Dictionary) -> Array:
	if e is InputEventKey:
		return _key(e, hot, m)
	if e is InputEventScreenTouch:
		return pointer(e.index, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position, hot, m)
	if e is InputEventScreenDrag:
		return pointer(e.index, "move", e.position, hot, m)
	if e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		return pointer(-1, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position, hot, m)
	if e is InputEventMouseMotion and e.device != -1:
		return pointer(-1, "move", e.position, hot, m)
	return []
