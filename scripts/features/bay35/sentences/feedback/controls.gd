extends RefCounted

# A pointer owns either the stage or one tile until release. Emulated mouse
# events must not play the same tile a second time on a touch device.
const MOUSE = -2
const DIRECT = -3
const HOLD = .43

var finger = -1
var pressed = ""
var point = Vector2.ZERO
var dragging = false
var _anchor = Vector2.ZERO
var _held = 0.
var _heard = false

func cancel():
 finger = -1
 pressed = ""
 dragging = false
 _held = 0.
 _heard = false

func _hit(a,p):
 for key in a.hot:
  if a.hot[key].has_point(p):return key
 if not a.card_open and a.phase != "result" and a.field.has_point(p):return "stage"
 return ""

func _tile(key):
 return key.begins_with("sentences:pick:") or key.begins_with("sentences:slot:")

func tick(a,dt):
 if dragging or _heard or not _tile(pressed):return
 _held += dt
 if _held >= HOLD:
  _heard = true
  a.read_tile(pressed)

func pointer(a,kind,p,id=DIRECT):
 if kind == "cancel":
  if id in [DIRECT,finger]:cancel()
  return
 if kind == "down" and finger == -1:
  if a.hot.is_empty():return
  pressed = _hit(a,p)
  if pressed == "":return
  finger = id
  _anchor = p
  point = p
  return
 if id != finger or finger == -1:return
 if p.distance_to(_anchor) > 7.:dragging = true
 if dragging and pressed == "stage" and not a.card_open:
  a.scene.rotate_view((p-point)/a.field.size)
 point = p
 if kind != "up":return
 var src = pressed
 var dst = _hit(a,p)
 var tap = not dragging and not _heard and src == dst
 var drop = dragging and _tile(src)
 cancel()
 if tap and src != "stage":a.command(src)
 elif drop and (dst.begins_with("sentences:slot:") or a.tray.has_point(p)):
  var index = int(dst.get_slice(":",2)) if dst.begins_with("sentences:slot:") else a.chunks.size()
  a.drop_tile(src,index)

func capture(a,e):
 if e is InputEventScreenTouch:
  pointer(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,e.index)
 elif e is InputEventScreenDrag:
  pointer(a,"move",e.position,e.index)
 elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
  pointer(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,MOUSE)
 elif e is InputEventMouseMotion and e.device != -1:
  pointer(a,"move",e.position,MOUSE)
 elif e is InputEventKey and e.pressed and not e.echo:
  if e.keycode in [KEY_ESCAPE,KEY_B]:
   cancel()
   a.back()
  elif finger == -1:
   _keyboard(a,e)

func _keyboard(a,e):
 var key = e.keycode
 if key == KEY_R or key == KEY_SPACE:
  a.command("sentences:listen")
  return
 if a.card_open:
  match key:
   KEY_LEFT:a.command("sentences:prev")
   KEY_RIGHT:a.command("sentences:more")
   KEY_ENTER,KEY_KP_ENTER:a.command("sentences:close")
  return
 var direction = -1 if key == KEY_LEFT else 1
 if key in [KEY_LEFT,KEY_RIGHT]:
  if a.phase == "menu":
   var index = posmod(a.ROOMS.find(a.room)+direction,a.ROOMS.size())
   a.command("sentences:room:"+a.ROOMS[index])
  elif not a.chunks.is_empty() and a.editable():
   var here = a.selected if a.selected >= 0 else (0 if direction > 0 else a.chunks.size()-1)
   var there = posmod(here+direction,a.chunks.size())
   if e.shift_pressed:a.drop_tile("sentences:slot:"+str(here),there)
   else:a.select_slot(there if a.selected >= 0 else here)
  return
 if key in [KEY_A,KEY_D,KEY_W,KEY_S] and a.phase != "result":
  a.scene.rotate_view(Vector2(int(key==KEY_D)-int(key==KEY_A),int(key==KEY_S)-int(key==KEY_W))*.065)
  return
 if key in [KEY_ENTER,KEY_KP_ENTER]:
  var action = "run"
  if a.phase == "menu":action = "start"
  elif a.phase == "result":action = "retry"
  elif a.phase == "observe" and a.verdict.ok:action = "next"
  a.command("sentences:"+action)
 elif key in [KEY_BACKSPACE,KEY_DELETE]:a.command("sentences:undo")
 elif key == KEY_C:a.command("sentences:card")
 elif key == KEY_P:a.command("sentences:replay")
 elif key == KEY_L:a.command("sentences:language")
 elif key >= KEY_0 and key <= KEY_9:
  a.command("sentences:pick:"+str(9 if key == KEY_0 else key-KEY_1))
 elif key == KEY_MINUS:a.command("sentences:pick:10")
 elif key == KEY_EQUAL:a.command("sentences:pick:11")
