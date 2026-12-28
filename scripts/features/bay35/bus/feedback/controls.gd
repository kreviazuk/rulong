extends RefCounted

# Each thumb owns one side. Sliding from accelerator to brake, or through
# the steering dead zone, leaves the opposite hand undisturbed.
const MOUSE := -2
const STEER := ["bus:left", "bus:right"]
const PEDALS := ["bus:gas", "bus:brake"]
const HELD := {KEY_A:"bus:left", KEY_LEFT:"bus:left", KEY_D:"bus:right", KEY_RIGHT:"bus:right",
 KEY_W:"bus:gas", KEY_UP:"bus:gas", KEY_S:"bus:brake", KEY_DOWN:"bus:brake"}
const TAP := {KEY_C:"bus:view", KEY_R:"bus:recover", KEY_L:"bus:language", KEY_M:"bus:map",
 KEY_V:"bus:repeat", KEY_ESCAPE:"bus:exit", KEY_SPACE:"bus:door", KEY_ENTER:"bus:door"}
var _owners := {}
var _held := {}
var _keys := {}

func clear():
 _owners.clear()
 _held.clear()
 _keys.clear()

func down(id: String) -> bool:
 return id in _held.values() or id in _keys.values()

func axis() -> float:
 return float(down("bus:right")) - float(down("bus:left"))

func gas() -> bool:
 return down("bus:gas") and not brake()

func brake() -> bool:
 return down("bus:brake")

func touch(zones: Dictionary, kind: String, p: Vector2, id: int) -> String:
 if kind == "down":
  if _owners.has(id): return ""
  for action in zones:
   if not zones[action].has_point(p): continue
   var group = STEER if action in STEER else (PEDALS if action in PEDALS else [action])
   for other in _owners.values():
    if other in group: return ""
   _owners[id] = action
   _held[id] = action
   return ""
 if not _owners.has(id): return ""
 var original: String = _owners[id]
 if kind in ["up", "cancel"]:
  _owners.erase(id)
  _held.erase(id)
  if kind == "up" and original not in STEER and original not in PEDALS:
   if zones.has(original) and zones[original].has_point(p): return original
 elif kind in ["move", "drag"]:
  _held.erase(id)
  var group = STEER if original in STEER else (PEDALS if original in PEDALS else [original])
  for action in group:
   if zones.has(action) and zones[action].has_point(p): _held[id] = action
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
  var key = e.keycode
  if not e.pressed: _keys.erase(key)
  elif HELD.has(key) and zones.has(HELD[key]): _keys[key] = HELD[key]
  elif key in [KEY_1, KEY_2, KEY_3]:
   var number = key - KEY_1
   if zones.has("bus:day") and number < 2: return ["bus:day","bus:night"][number]
   for id in zones:
    if not id.begins_with("bus:answer:"): continue
    if number == 0: return id
    number -= 1
  elif key == KEY_ESCAPE and not zones.has("bus:exit"): return "bus:map"
  elif key in [KEY_SPACE, KEY_ENTER] and zones.has("bus:retry"): return "bus:retry"
  elif TAP.has(key): return TAP[key]
 return ""
