extends RefCounted

# Pointer ownership lasts from press to release. Neither a drag, an interrupted
# gesture nor the release of a second finger may answer a question.
const MOUSE = 99
const DIRECT = 100
var finger = -1
var _origin = Vector2.ZERO
var _last = Vector2.ZERO
var _key = ""
var _dragged = false
var _second = -1
var _other = Vector2.ZERO

func cancel():
 finger = -1
 _second = -1
 _key = ""
 _dragged = false

func _at(a,p):
 for key in a.hot:
  if a.hot[key].has_point(p):return key
 if a.phase == "find" and a.field.has_point(p):return "_room"
 return ""

func pointer(a,kind,p,id=DIRECT):
 if kind == "cancel":
  if id == DIRECT or id == finger or id == _second:cancel()
  return
 if kind == "down" and finger < 0:
  if a.hot.is_empty():return
  finger = id
  _origin = p
  _last = p
  _key = _at(a,p)
  return
 if kind == "down" and id != finger and _second < 0 and _key == "_room":
  _second = id
  _other = p
  _dragged = true
  return
 if _second >= 0 and id in [finger,_second]:
  if kind == "move":
   var span = _last.distance_to(_other)
   if id == finger:_last = p
   else:_other = p
   a.scene.magnify((_last.distance_to(_other)-span)/100.)
  elif kind == "up":
   if id == finger:
    finger = _second
    _last = _other
   _second = -1
  return
 if id != finger:return
 if p.distance_to(_origin) > 7.:_dragged = true
 if kind == "move":
  if _key == "_room" and _dragged:a.scene.orbit(p - _last)
  _last = p
 elif kind == "up":
  var tapped = _key if not _dragged and _key == _at(a,p) else ""
  cancel()
  if tapped == "_room":a.try_pick(p)
  elif tapped != "":a.command(tapped)

func capture(a,e):
 if e is InputEventScreenTouch:
  pointer(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,e.index)
 elif e is InputEventScreenDrag:
  pointer(a,"move",e.position,e.index)
 elif e is InputEventMouseMotion and e.device != -1:
  pointer(a,"move",e.position,MOUSE)
 elif e is InputEventMouseButton and e.device != -1:
  if e.button_index == MOUSE_BUTTON_LEFT:
   pointer(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,MOUSE)
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   cancel()
   a.command("zoom_in" if e.button_index == MOUSE_BUTTON_WHEEL_UP else "zoom_out")
 elif e is InputEventKey and e.pressed:
  if not e.echo and e.keycode in [KEY_ESCAPE,KEY_B]:
   a.back()
   return
  if finger >= 0:return
  if a.phase == "find":
   match e.keycode:
    KEY_LEFT,KEY_A:a.scene.orbit(Vector2(-38,0))
    KEY_RIGHT,KEY_D:a.scene.orbit(Vector2(38,0))
    KEY_UP,KEY_W:a.scene.orbit(Vector2(0,-30))
    KEY_DOWN,KEY_S:a.scene.orbit(Vector2(0,30))
  if e.echo:return
  match e.keycode:
   KEY_R,KEY_SPACE:a.command("listen")
   KEY_H:a.command("hint")
   KEY_ENTER,KEY_KP_ENTER:a.command("next")
   KEY_0:a.command("reset")
   KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:a.command("zoom_in")
   KEY_MINUS,KEY_KP_SUBTRACT:a.command("zoom_out")
   KEY_LEFT:a.command("prev")
   KEY_RIGHT:a.command("more")
