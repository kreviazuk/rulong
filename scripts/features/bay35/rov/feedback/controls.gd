extends RefCounted

# A press owns one contact until the same pointer lifts. Turning never
# consumes the translation stick, even when the two drags cross.
const THRUST = [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_R,KEY_F]
const KEYS = {
 KEY_SPACE:"rov:hold", KEY_X:"rov:grab", KEY_V:"rov:view", KEY_G:"rov:scan",
 KEY_TAB:"rov:next", KEY_H:"rov:return", KEY_P:"rov:pause", KEY_L:"rov:language",
 KEY_M:"rov:mute", KEY_T:"rov:repeat", KEY_N:"rov:mission"
}
const HELD = ["rov:up","rov:down","rov:left","rov:right","rov:stick"]
const THROW = 46.0
var rectangles := {}
var actions: Array[String] = []
var _owners := {}
var _keys := {}
var _stick := Vector2.ZERO

func reset():
 _owners.clear()
 _keys.clear()
 _stick = Vector2.ZERO
 actions.clear()

func _held(id: String) -> bool:
 return _owners.values().has(id)

func _axis(positive, negative) -> float:
 return float(_keys.has(positive)) - float(_keys.has(negative))

func axes() -> Vector4:
 if not rectangles.has("rov:stick"): return Vector4.ZERO
 var plane := (_stick + Vector2(_axis(KEY_D,KEY_A),_axis(KEY_S,KEY_W))).limit_length()
 var lift := _axis(KEY_R,KEY_F) + float(_held("rov:up")) - float(_held("rov:down"))
 var rudder := _axis(KEY_E,KEY_Q) + float(_held("rov:right")) - float(_held("rov:left"))
 return Vector4(plane.x,clampf(lift,-1.,1.),-plane.y,clampf(rudder,-1.,1.))

func _steer(p: Vector2):
 var delta: Vector2 = p - rectangles["rov:stick"].get_center()
 var push := inverse_lerp(5.,THROW,clampf(delta.length(),5.,THROW))
 _stick = delta.normalized() * push

func _touch(id: int, kind: String, p: Vector2) -> bool:
 if kind == "down":
  if _owners.has(id): return true
  for button in rectangles:
   if rectangles[button].has_point(p):
    if _held(button): return true
    _owners[id] = button
    if button == "rov:stick": _steer(p)
    return true
  return false
 if not _owners.has(id): return false
 var button: String = _owners[id]
 if kind == "cancel" or kind == "up" or not rectangles.has(button):
  _owners.erase(id)
  if button == "rov:stick": _stick = Vector2.ZERO
  if kind == "up" and button not in HELD and rectangles.get(button,Rect2()).has_point(p):
   actions.append(button)
 elif button == "rov:stick":
  _steer(p)
 elif not rectangles[button].grow(10.).has_point(p):
  _owners.erase(id)
 return true

func tap(kind: String, p: Vector2) -> bool:
 return _touch(-3,kind,p)

func capture(e, point: Vector2) -> bool:
 if e is InputEventScreenTouch:
  return _touch(e.index,"cancel" if e.canceled else ("down" if e.pressed else "up"),point)
 if e is InputEventScreenDrag: return _touch(e.index,"move",point)
 if e is InputEventMouse and e.device != -1:
  if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
   return _touch(-2,"cancel" if e.canceled else ("down" if e.pressed else "up"),point)
  if e is InputEventMouseMotion: return _touch(-2,"move",point)
 if e is InputEventKey and not e.echo:
  var code = e.keycode if e.keycode else e.physical_keycode
  if not e.pressed:
   _keys.erase(code)
   return true
  if code in THRUST and rectangles.has("rov:stick"):
   _keys[code] = true
   return true
  var command: String = KEYS.get(code,"")
  if code == KEY_ESCAPE: command = "rov:pause" if rectangles.has("rov:pause") else "rov:exit"
  if code in [KEY_ENTER,KEY_KP_ENTER]: command = "rov:launch" if rectangles.has("rov:launch") else "rov:retry"
  if rectangles.has(command):
   actions.append(command)
   return true
 return false
