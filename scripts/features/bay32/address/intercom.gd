extends RefCounted

# Picking the little brass buttons is an alternative to the single nearby
# action. Distinct flats can share a doorway, relatives can share a button.
const RADIUS=21.
var pointer=-1
var pressed=Vector2.ZERO
var unit=""
var dragged=false

func cancel():
 pointer=-1
 unit=""
 dragged=false

func position(f,porches,id):
 if not porches or not porches.buttons.has(id):return Vector2.INF
 var bell=porches.buttons[id]
 if not bell.site.node.is_visible_in_tree():return Vector2.INF
 var camera=f.stage.cam
 var front=bell.site.node.basis.z
 if front.dot(camera.position-bell.pos)<=0. or not camera.is_position_in_frustum(bell.pos):return Vector2.INF
 return camera.unproject_position(bell.pos)

func _pick(g,f,module,p):
 if g.get_hit(p)!="" or module.nearby(g,f).is_empty():return ""
 var best=RADIUS
 var selected=""
 var door=module._near_door(f)
 for row in door.people:
  var screen=module.bell_position(g,f,row.id)
  var dist=p.distance_to(screen)
  if dist>=best:continue
  best=dist
  selected=row.unit
 return selected

func capture(g,f,module,event):
 var mouse=event is InputEventMouseButton or event is InputEventMouseMotion
 if mouse and event.device==-1:return false
 if not mouse and not (event is InputEventScreenTouch or event is InputEventScreenDrag):return false
 var finger=99 if mouse else event.index
 if event is InputEventScreenDrag or event is InputEventMouseMotion:
  if finger!=pointer:return false
  if event.position.distance_to(pressed)>RADIUS:dragged=true
  return true
 if mouse and event.button_index!=MOUSE_BUTTON_LEFT:return false
 if not mouse and event.canceled:
  if finger!=pointer:return false
  cancel()
  return true
 if event.pressed:
  if f.mode!="walk" or pointer>=0 or g.joystick_id>=0 or g.tap_id>=0:return false
  var hit=_pick(g,f,module,event.position)
  if hit=="":return false
  pointer=finger
  pressed=event.position
  unit=hit
  return true
 if finger!=pointer:return false
 var selected=unit
 var tap=not dragged and event.position.distance_to(pressed)<=RADIUS
 cancel()
 if tap and _pick(g,f,module,event.position)==selected:module.ring_unit(g,f,selected)
 return true
