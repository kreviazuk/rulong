extends RefCounted

const SHORTCUTS={KEY_G:"go",KEY_C:"camera",KEY_H:"guide",KEY_R:"reset",
 KEY_ESCAPE:"exit",KEY_L:"language",KEY_F1:"help"}
const MOUSE=-2
var throttle=0.
var stick=Vector2.ZERO
var brake=false
var fingers={}
var _keys={}
var _axis=Vector2.ZERO

func clear(reset_power=false):
 fingers.clear()
 _keys.clear()
 _axis=Vector2.ZERO
 if reset_power:throttle=0.
 tick(0.)

func tick(dt):
 if not fingers.values().has("throttle"):
  throttle=clampf(throttle+dt*.72*(int(_keys.has(KEY_W))-int(_keys.has(KEY_S))),0.,1.)
 var right=int(_keys.has(KEY_D) or _keys.has(KEY_RIGHT))
 var left=int(_keys.has(KEY_A) or _keys.has(KEY_LEFT))
 var up=float(_keys.has(KEY_UP))-float(_keys.has(KEY_DOWN))*(1. if _keys.has(KEY_SHIFT) else .5)
 stick=(_axis+Vector2(right-left,up)).limit_length()
 brake=_keys.has(KEY_SPACE) or fingers.values().has("brake")

func touch(zones,kind,p,id)->String:
 if kind=="down":
  if fingers.has(id):return ""
  for key in zones:
   if zones[key].has_point(p) and not fingers.values().has(key):
    fingers[id]=key
    break
 if not fingers.has(id):return ""
 var zone=fingers[id]
 var box:Rect2=zones.get(zone,Rect2())
 if kind=="up" or kind=="cancel" or not box.has_area():
  fingers.erase(id)
  if zone=="stick":_axis=Vector2.ZERO
  tick(0.)
  if kind=="up" and box.has_point(p) and zone not in ["throttle","brake","stick"]:return zone
 elif kind in ["down","move"]:
  if zone=="throttle":throttle=clampf((box.end.y-p.y)/box.size.y,0.,1.)
  if zone=="stick":_axis=((p-box.get_center())*Vector2(2.,-2.)/box.size).limit_length()
  tick(0.)
 return ""

func capture(zones,e)->String:
 if e is InputEventScreenTouch:
  return touch(zones,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,e.index)
 if e is InputEventScreenDrag:return touch(zones,"move",e.position,e.index)
 if e is InputEventMouse and e.device!=-1:
  if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
   return touch(zones,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position,MOUSE)
  if e is InputEventMouseMotion:return touch(zones,"move",e.position,MOUSE)
 if e is InputEventKey and not e.echo:
  var key=e.keycode
  if e.pressed:
   if SHORTCUTS.has(key):return SHORTCUTS[key]
   if key>=KEY_0 and key<=KEY_9:throttle=(key-KEY_0)*.1
   elif key==KEY_END:throttle=1.
   else:_keys[key]=true
  else:_keys.erase(key)
  tick(0.)
 return ""
