extends RefCounted

# Keep the stick and one pointing finger independent. Never let a release
# from an old overlay click through to the spines behind it.
const MOUSE = -2
const NONE = -99
const MOVE = {KEY_A:Vector2.LEFT, KEY_D:Vector2.RIGHT, KEY_W:Vector2.UP, KEY_S:Vector2.DOWN,
 KEY_LEFT:Vector2.LEFT, KEY_RIGHT:Vector2.RIGHT, KEY_UP:Vector2.UP, KEY_DOWN:Vector2.DOWN}
const KEYS = {KEY_L:"lang", KEY_M:"mute", KEY_C:"contrast", KEY_F:"scan", KEY_R:"listen",
 KEY_Q:"ask", KEY_H:"hint", KEY_Z:"undo", KEY_SPACE:"push", KEY_TAB:"wide",
 KEY_1:"go:cart", KEY_2:"go:A", KEY_3:"go:B", KEY_4:"go:C", KEY_5:"go:desk"}
var _keys := {}
var _pad := NONE
var _finger := NONE
var _held := ""
var _book := ""
var _start := Vector2.ZERO
var _anchor := Vector2.ZERO
var _axis := Vector2.ZERO
var _radius := 1.

func clear():
 _keys.clear()
 _held = ""
 _book = ""
 _pad = NONE
 _finger = NONE
 _axis = Vector2.ZERO

func axis() -> Vector2:
 var result := _axis
 for key in _keys: result += MOVE[key]
 return result.limit_length()

func _target(a,p: Vector2) -> String:
 for key in a.hot:
  if a.hot[key].has_point(p): return key
 return ""

func _steer(p: Vector2):
 _axis = ((p-_anchor)/_radius).limit_length()
 if _axis.length() < .14: _axis = Vector2.ZERO

func touch(a,kind: String,p: Vector2,id: int):
 if kind == "down":
  if id == _finger or id == _pad: return
  var action := _target(a,p)
  if action == "stick":
   if _pad != NONE: return
   _pad = id
   _anchor = a.hot.stick.get_center()
   _radius = maxf(1.,a.hot.stick.size.x*.4)
   _steer(p)
  elif _finger == NONE and not action.begins_with("block:"):
   _finger = id
   _held = action
   _start = p
   _book = a.pick(p) if action.is_empty() else ""
  return
 if id == _pad:
  if kind in ["drag","move"]: _steer(p)
  elif kind in ["cancel","up"]:
   _pad = NONE
   _axis = Vector2.ZERO
  return
 if id != _finger or kind not in ["cancel","up"]: return
 _finger = NONE
 var action := _held
 var source := _book
 _held = ""
 _book = ""
 if kind == "cancel": return
 var target := _target(a,p)
 if action != "":
  if action == target: a.command(action)
  return
 if target != "": return
 var key: String = a.pick(p)
 if key == source and _start.distance_to(p) <= 24.:
  a.interact(key)
 elif source.begins_with("book:") and key.begins_with("slot:") and a.shift.hand == "":
  # A drag within the current stack and a pair of taps obey the same rules.
  a.interact(source)
  if a.shift.hand == source.get_slice(":",1): a.interact(key)
 elif a.shift.hand != "" and key.begins_with("slot:"):
  a.interact(key)

func capture(a,e):
 if e is InputEventScreenTouch:
  touch(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,e.index)
 elif e is InputEventScreenDrag:
  touch(a,"drag",e.position,e.index)
 elif e is InputEventMouse and e.device != -1:
  if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
   touch(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,MOUSE)
  elif e is InputEventMouseMotion: touch(a,"drag",e.position,MOUSE)
 elif e is InputEventKey and not e.echo:
  var key: int = e.keycode if e.keycode != KEY_NONE else e.physical_keycode
  if not e.pressed:
   _keys.erase(key)
   return
  if key == KEY_ESCAPE:
   a.back()
   return
  if a.phase == "work" and not a.confirm and not a.verify and MOVE.has(key):
   _keys[key] = true
   return
  var op: String = KEYS.get(key,"")
  if a.verify and key >= KEY_0 and key <= KEY_9: op = "digit:" + str(key-KEY_0)
  elif a.verify and key == KEY_BACKSPACE: op = "erase"
  elif key in [KEY_ENTER,KEY_KP_ENTER]:
   for choice in ["begin","give","again","no"]:
    if a.hot.has(choice):
     op = choice
     break
  if a.hot.has(op): a.command(op)
