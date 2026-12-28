extends RefCounted

# A tool is captured by just one pointer. Only a look gesture can add a
# second finger, and neither finger of a pinch can become a wheel tap.
const NONE = -3
const MOUSE = -2
const TRAVEL = 6.
const TOOLS = ["loosen", "remove", "fit:A", "fit:B", "fit:C", "tighten"]
const SHORTCUTS = {
 KEY_1:"wheel:0", KEY_2:"wheel:1", KEY_3:"wheel:2", KEY_4:"wheel:3",
 KEY_A:"fit:A", KEY_B:"fit:B", KEY_C:"fit:C", KEY_Z:"undo", KEY_R:"repeat",
 KEY_LEFT:"left", KEY_RIGHT:"right", KEY_V:"wide", KEY_M:"mute", KEY_L:"lang",
 KEY_ESCAPE:"exit", KEY_Q:"mark", KEY_N:"clear"
}
const DURING_ACTION = ["exit", "restart", "lang", "mute", "repeat"]

var _owner := NONE
var _second := NONE
var _other := Vector2.ZERO
var _start := Vector2.ZERO
var _point := Vector2.ZERO
var _key := ""
var _moved := false

func clear():
 _owner = NONE
 _second = NONE
 _moved = false
 _key = ""

func _enabled(a, id: String) -> bool:
 return a.hot.has(id) and (not a.busy or id in DURING_ACTION)

func _hit(a, p: Vector2) -> String:
 for id in a.hot:
  if a.hot[id].has_point(p): return id
 return "look" if a.area.has_point(p) else ""

func _cancel(a):
 clear()
 a.pressed = ""
 a.cancel_drag()

func touch(a, kind: String, p: Vector2, id: int):
 if kind == "cancel" or not p.is_finite():
  if id == _owner or id == _second: _cancel(a)
  return
 if kind == "down":
  if _owner != NONE:
   if _key == "look" and id != _owner and _second == NONE and _hit(a,p) == "look":
    _second = id
    _other = p
    _moved = true
   return
  var key := _hit(a,p)
  if key != "look" and not _enabled(a,key): return
  if a.busy and key == "look": return
  _owner = id
  _start = p
  _point = p
  _key = key
  a.pressed = key
  return
 if _owner == NONE or (id != _owner and id != _second): return
 if _second != NONE:
  if kind == "up":
   if id == _owner:
    _owner = _second
    _point = _other
   _second = NONE
   return
  var distance := _point.distance_to(_other)
  if id == _owner: _point = p
  else: _other = p
  var next := _point.distance_to(_other)
  if minf(distance,next) > 15.: a.magnify(next / distance)
  return
 var motion := p - _point
 _point = p
 if not _moved and p.distance_to(_start) > TRAVEL:
  _moved = true
  motion = p - _start
 if _moved and _key == "look": a.orbit(motion)
 if _moved and _key in TOOLS: a.hold(_key,p)
 if kind != "up":
  a.pressed = _key if _hit(a,p) == _key else ""
  return
 var target := _key
 var drag := _moved
 clear()
 a.pressed = ""
 if target == "look":
  if not drag: a.tap_wheel(p)
 elif drag and target in TOOLS:
  a.drop(p)
 elif _hit(a,p) == target and _enabled(a,target):
  a.act(target)

func _keyboard(a, code: int):
 if _owner != NONE:
  if code == KEY_ESCAPE: _cancel(a)
  return
 if code == KEY_UP or code == KEY_DOWN:
  a.magnify(1.12 if code == KEY_UP else 1. / 1.12)
  return
 if code == KEY_T:
  for id in ["loosen","remove","tighten"]:
   if _enabled(a,id):
    a.act(id)
    return
  return
 if code == KEY_SPACE or code == KEY_ENTER:
  # Never auto-answer the complaint, or pick a spare on behalf of the player.
  for id in ["accept","remove","tighten","run","retry","next","raise","lower"]:
   if _enabled(a,id):
    a.act(id)
    return
  return
 var op: String = SHORTCUTS.get(code,"")
 if _enabled(a,op): a.act(op)

func capture(a,e):
 if e is InputEventScreenTouch:
  touch(a, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position, e.index)
 elif e is InputEventScreenDrag:
  touch(a, "drag", e.position, e.index)
 elif e is InputEventMouse and e.device != -1:
  if e is InputEventMouseButton:
   if e.button_index == MOUSE_BUTTON_LEFT:
    touch(a, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position, MOUSE)
   elif e.pressed and _owner == NONE and a.area.has_point(e.position):
    if e.button_index == MOUSE_BUTTON_WHEEL_UP: a.magnify(1.1)
    elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: a.magnify(1. / 1.1)
  elif e is InputEventMouseMotion:
   touch(a, "drag", e.position, MOUSE)
 elif e is InputEventKey and e.pressed and not e.echo:
  _keyboard(a,e.keycode)
