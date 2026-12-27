extends RefCounted

# Only the finger that pressed a button can release it. A second finger on
# the viewfinder turns the gesture into a pinch, never into a shutter press.
var fingers = {}
var pressed = ""
var start = Vector2.ZERO
var moved = false

func cancel():
 fingers.clear()
 pressed = ""
 moved = false

func hit(j, p):
 for id in j.hot:
  if j.hot[id].has_point(p): return id
 return ""

func input(j,e) -> bool:
 if e is InputEventKey:
  if e.pressed and e.keycode == KEY_ESCAPE:
   if not e.echo: j.action("journal:back")
   return true
  if j.page == "edit":
   if e.keycode == KEY_ENTER and (e.ctrl_pressed or e.meta_pressed):
    if e.pressed and not e.echo: j.action("journal:save")
    return true
   return false # let TextEdit own typing, selection, and IME events
  if not e.pressed: return true
  if j.page == "camera" and j.countdown < 0:
   match e.keycode:
    KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
     var axis = {KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}
     j.pan(axis[e.keycode]*24.)
     return true
    KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:
     j.zoom_by(1.12)
     return true
    KEY_MINUS,KEY_KP_SUBTRACT:
     j.zoom_by(1./1.12)
     return true
  if e.echo: return true
  var shortcuts = {KEY_H:"back",KEY_B:"back",KEY_G:"grid",KEY_T:"timer",KEY_A:"album",
    KEY_1:"scene",KEY_2:"selfie",KEY_3:"pair",KEY_LEFT:"prev",KEY_RIGHT:"next",
    KEY_E:"edit",KEY_R:"retake",KEY_SPACE:"shutter"}
  if e.keycode == KEY_ENTER:
   shortcuts[KEY_ENTER] = {"camera":"shutter","review":"keep","album":"edit"}.get(j.page,"")
  var id = "journal:"+shortcuts.get(e.keycode,"")
  if id in j.hot or id == "journal:back": j.action(id)
  return true
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  var touch = e is InputEventScreenTouch
  if not touch and e.device == -1: return j.page != "edit"
  if j.page == "edit" and is_instance_valid(j.editor) and j.editor.get_global_rect().has_point(e.position):
   if not e.pressed: cancel()
   return false
  if not touch and e.button_index != MOUSE_BUTTON_LEFT:
   if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    j.zoom_by(1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1./1.12)
   return true
  var finger = e.index if touch else -2
  if e.canceled:
   cancel()
  elif e.pressed:
   if fingers.is_empty():
    pressed = hit(j,e.position)
    start = e.position
    moved = false
   elif not pressed.is_empty() or hit(j,e.position) != "" or fingers.size() >= 2:
    return true
   else: moved = true
   fingers[finger] = e.position
  elif fingers.has(finger):
   fingers.erase(finger)
   if fingers.is_empty():
    var op = pressed
    var travel = e.position-start
    var click = not moved and travel.length() <= 18.
    cancel()
    if click and op != "" and op == hit(j,e.position):
     j.action(op)
    elif j.page == "album" and op in ["","journal:enlarge"] and absf(travel.x)>56. and absf(travel.x)>absf(travel.y)*2.:
     j.action("journal:next" if travel.x<0. else "journal:prev")
  return true
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  var finger = e.index if e is InputEventScreenDrag else -2
  if not fingers.has(finger): return j.page != "edit"
  var prev = fingers[finger]
  fingers[finger] = e.position
  moved = moved or start.distance_to(e.position)>18.
  if pressed != "": return true
  if fingers.size()==2:
   for other in fingers:
    if other != finger:
     var gap = prev.distance_to(fingers[other])
     if gap>10.: j.zoom_by(clampf(e.position.distance_to(fingers[other])/gap,.75,1.33))
  else:
   j.pan((e.position-prev)*1000./maxf(j.canvas.size.x,1.))
  return true
 return true
