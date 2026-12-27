extends RefCounted

const DRAG := 80.0
const KEYS := {
 KEY_LEFT:"left", KEY_A:"left", KEY_RIGHT:"right", KEY_D:"right",
 KEY_SPACE:"brake", KEY_DOWN:"brake", KEY_S:"brake",
 KEY_1:"lesson", KEY_2:"pine", KEY_3:"race",
 KEY_R:"checkpoint", KEY_G:"guide", KEY_C:"calm", KEY_P:"pause",
 KEY_ESCAPE:"leave", KEY_ENTER:"confirm", KEY_KP_ENTER:"confirm"
}

var steer := 0.0
var brake := false
var _touches := {}
var _keys := {}

func clear():
 _keys.clear()
 _touches.clear()
 steer = 0.0
 brake = false

func _read():
 steer = float(_keys.values().has("right")) - float(_keys.values().has("left"))
 brake = _keys.values().has("brake")
 for contact in _touches.values():
  if contact.op == "brake":brake = true
  if contact.op == "steer":steer = contact.value

func _hit(p:Vector2,hot:Dictionary) -> String:
 for op in hot:
  if hot[op].has_point(p):return op
 return ""

# Once captured, a steering finger can cross the brake without losing the
# turn. An extra finger cannot move the origin of an existing drag.
func pointer(id:int,kind:String,p:Vector2,hot:Dictionary) -> String:
 var result := ""
 if kind == "cancel" or not p.is_finite():
  _touches.erase(id)
 elif kind == "down":
  _touches.erase(id)
  var op := _hit(p,hot)
  if op == "" and (hot.has("steer") or hot.has("skip")):op = "steer"
  if op == "steer":
   for contact in _touches.values():
    if contact.op == "steer":op = ""
  if op != "":_touches[id] = {"op":op, "start":p, "value":0.0}
 elif _touches.has(id):
  var touch:Dictionary = _touches[id]
  if kind == "move":
   if touch.op == "steer":touch.value = clampf((p.x-touch.start.x)/DRAG,-1.0,1.0)
   elif touch.op != "brake" and p.distance_to(touch.start)>16.0:_touches.erase(id)
  elif kind == "up":
   _touches.erase(id)
   if touch.op not in ["steer","brake"] and p.distance_to(touch.start)<=16.0 and _hit(p,hot)==touch.op:
    result = touch.op
 _read()
 return result

func _key(e:InputEventKey,hot:Dictionary) -> String:
 var code = e.keycode if e.keycode else e.physical_keycode
 if e.echo or not KEYS.has(code):return ""
 if not e.pressed:
  _keys.erase(code)
  _read()
  return ""
 if _keys.has(code):return ""
 var op:String = KEYS[code]
 if op == "pause" and hot.has("continue"):return "continue"
 if op not in ["left","right","brake"]:return op
 if hot.has("steer") or (hot.has("skip") and op != "brake"):
  _keys[code] = op
  _read()
 return ""

func event(e,hot:Dictionary) -> String:
 if e is InputEventKey:return _key(e,hot)
 if e is InputEventScreenTouch:
  return pointer(e.index,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,hot)
 if e is InputEventScreenDrag:return pointer(e.index,"move",e.position,hot)
 # Ignore the compatibility mouse events synthesized by a touch device.
 if e is InputEventMouseButton and e.device!=-1:
  var kind := "cancel" if e.canceled else ("down" if e.pressed else "up")
  if e.button_index==MOUSE_BUTTON_LEFT:return pointer(-1,kind,e.position,hot)
  # Keep the left drag captured during a one-handed right-button skid.
  if e.button_index==MOUSE_BUTTON_RIGHT and hot.has("brake"):
   return pointer(-3,kind,hot.brake.get_center(),hot)
 if e is InputEventMouseMotion and e.device!=-1:return pointer(-1,"move",e.position,hot)
 return ""
