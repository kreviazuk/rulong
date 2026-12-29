extends RefCounted

# All positions use the same logical viewport coordinates as g.get_hit().
# Keep map contacts separate from the street's camera and joystick.
enum Zone { FIXED, MAP, LIST }
const MOUSE=-1
const SLOP=8.
const WHEEL_STEP=1.24
const ROW_STEP=46.
var _contacts={}
var _zone=Zone.FIXED
var _down=Vector2.ZERO
var _target=""
var _dragged=false

func reset():
 _contacts.clear()
 _zone=Zone.FIXED
 _target=""
 _dragged=false

func _area(atlas,p):
 if atlas.list_rect.has_point(p):return Zone.LIST
 if atlas.view.bounds.has_point(p):return Zone.MAP
 return Zone.FIXED

func _press(g,atlas,id,p):
 if _contacts.has(id):reset()
 if _contacts.is_empty():
  g.focus=-1
  _down=p
  _zone=_area(atlas,p)
  _target=g.get_hit(p)
  _dragged=false
 else:
  # From this point on no lift, in either order, may select a destination.
  _dragged=true
  if _area(atlas,p)!=_zone:_zone=Zone.FIXED
 _contacts[id]=p

func _release(g,atlas,id,p):
 if not _contacts.has(id):return
 _contacts.erase(id)
 if not _contacts.is_empty():return
 var tap=not _dragged and p.distance_to(_down)<=SLOP and _area(atlas,p)==_zone
 var target=_target
 reset()
 if tap and target==g.get_hit(p):atlas.tap(g,target,p)

func _move(atlas,id,p):
 if not _contacts.has(id):return
 var before=_contacts[id]
 _contacts[id]=p
 if p==before or _zone==Zone.FIXED or _contacts.size()>2:return
 if _contacts.size()==2:
  if _zone!=Zone.MAP:return
  var ids=_contacts.keys()
  var other=_contacts[ids[1] if ids[0]==id else ids[0]]
  # Translate the old midpoint to the new one after zooming about it.
  # Both operations are incremental so lifting either finger is seamless.
  var span=other.distance_to(before)
  var next=other.distance_to(p)
  if minf(span,next)>12.:atlas.view.zoom_by(next/span,(before+other)*.5)
  atlas.view.pan((p-before)*.5)
  atlas.moved()
  return
 if not _dragged:
  if p.distance_to(_down)<=SLOP:return
  before=_down
  _dragged=true
 if _zone==Zone.LIST:
  atlas.scroll_by(before.y-p.y)
 else:
  atlas.view.pan(p-before)
  atlas.moved()

func _wheel(g,atlas,e):
 if not e.pressed:return
 var direction=1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.
 var steps=direction*(e.factor if e.factor>0. else 1.)
 g.focus=-1
 if not _contacts.is_empty():_dragged=true
 match _area(atlas,e.position):
  Zone.LIST:atlas.scroll_by(-steps*ROW_STEP)
  Zone.MAP:
   atlas.view.zoom_by(pow(WHEEL_STEP,clampf(steps,-6.,6.)),e.position)
   atlas.moved()

func capture(g,e,atlas)->bool:
 if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
  # A touch can also emit a synthetic mouse click (and vice versa).
  if e.device==InputEvent.DEVICE_ID_EMULATION:return true
  if not e.position.is_finite():
   reset()
   return true
 elif not e is InputEventGesture:return false
 if e is InputEventScreenTouch:
  if e.canceled:reset()
  elif e.pressed:_press(g,atlas,e.index,e.position)
  else:_release(g,atlas,e.index,e.position)
 elif e is InputEventScreenDrag:_move(atlas,e.index,e.position)
 elif e is InputEventMouseButton:
  if e.canceled:reset()
  elif e.button_index==MOUSE_BUTTON_LEFT:
   if e.pressed:_press(g,atlas,MOUSE,e.position)
   else:_release(g,atlas,MOUSE,e.position)
  elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:_wheel(g,atlas,e)
 elif e is InputEventMouseMotion:_move(atlas,MOUSE,e.position)
 elif e is InputEventGesture:
  g.focus=-1
  if not _contacts.is_empty():_dragged=true
  var zone=_area(atlas,e.position)
  if e is InputEventMagnifyGesture and zone==Zone.MAP and e.factor>0. and is_finite(e.factor):
   atlas.view.zoom_by(e.factor,e.position)
   atlas.moved()
  elif e is InputEventPanGesture and e.delta.is_finite():
   if zone==Zone.LIST:atlas.scroll_by(e.delta.y*ROW_STEP)
   elif zone==Zone.MAP:
    atlas.view.pan(-e.delta*ROW_STEP)
    atlas.moved()
 return true
