extends RefCounted

# Keep touch ownership until release. A second finger can work a valve
# without stealing the first finger's view, even as it crosses a button.
const MOUSE = -2
const SHORTCUTS = {KEY_C:"close", KEY_ESCAPE:"exit", KEY_L:"language", KEY_F:"aim", KEY_H:"hint", KEY_M:"motion"}
var _owners := {}
var _keys := {}
var _last := Vector2.ZERO
var _drag := Vector2.ZERO
var burn: bool:
 get: return _keys.has(KEY_W) or _owners.values().has("burn")
var vent: bool:
 get: return _keys.has(KEY_S) or _owners.values().has("vent")

func clear():
 _owners.clear()
 _keys.clear()
 _drag = Vector2.ZERO

func take_drag() -> Vector2:
 var delta := _drag
 _drag = Vector2.ZERO
 return delta

func touch(zones: Dictionary, kind: String, p: Vector2, id: int) -> String:
 if kind == "down":
  if _owners.has(id): return ""
  for action in zones:
   if zones[action].has_point(p):
    if not _owners.values().has(action): _owners[id] = action
    return ""
  if not _owners.values().has("look"):
   _owners[id] = "look"
   _last = p
  return ""
 if not _owners.has(id): return ""
 var action: String = _owners[id]
 if kind in ["up", "cancel"]:
  _owners.erase(id)
  if kind == "up" and action not in ["burn", "vent", "look"] and zones.has(action) and zones[action].has_point(p):
   return action
 elif action == "look" and kind in ["drag", "move"]:
  _drag += p - _last
  _last = p
 return ""

func capture(zones: Dictionary, e) -> String:
 if e is InputEventScreenTouch:
  return touch(zones, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position, e.index)
 if e is InputEventScreenDrag: return touch(zones, "drag", e.position, e.index)
 if e is InputEventMouse and e.device != -1:
  if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
   return touch(zones, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position, MOUSE)
  if e is InputEventMouseMotion: return touch(zones, "drag", e.position, MOUSE)
 if e is InputEventKey and not e.echo:
  var code = e.keycode
  if not e.pressed:
   _keys.erase(code)
  elif code in [KEY_W, KEY_S] and zones.has("burn"):
   _keys[code] = true
  elif code in [KEY_SPACE, KEY_ENTER]:
   for action in ["snap", "aim", "next", "start", "again"]:
    if zones.has(action): return action
  elif SHORTCUTS.has(code) and zones.has(SHORTCUTS[code]):
   return SHORTCUTS[code]
 return ""
