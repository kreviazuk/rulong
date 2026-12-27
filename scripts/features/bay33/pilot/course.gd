extends RefCounted

# A flight plan points the way but never writes to the airframe. Sightings
# count in either order, including with the director switched off.
const Field=preload("res://scripts/features/bay32/air/rules/flight.gd")
const TOWER=Vector3(-55.,38.,-9.)
const BRIDGE=Vector3(-75.,38.,176.)
const BASE=Vector3(Field.STRIP_X,38.,144.)
const LAND=Vector3(Field.STRIP_X,Field.DECK,-18.)
const CLIMB=Vector3(Field.STRIP_X,16.,-78.)
var seen=0
var goal=""
var target=Vector3.ZERO
var _outbound=true
var _circuit=false
var _missed=0

func _point(id,point):
 goal=id
 target=point

func track(s):
 var p:Vector3=s.position
 if s.phase!="air":
  _point(s.phase,LAND)
  return
 var pos=Vector2(p.x,p.z)
 var tower=pos.distance_to(Vector2(TOWER.x,TOWER.z))<=27. and p.y>=14.
 var bridge=pos.distance_to(Vector2(BRIDGE.x,BRIDGE.z))<=34. and p.y>=32.
 if tower:seen|=1
 if bridge:seen|=2
 if s.go_arounds>_missed:
  _missed=s.go_arounds
  _outbound=true
  _circuit=true
 if p.z<=-72. or absf(s.heading)>.65:_outbound=false
 if tower:_circuit=false
 if s.approach:
  _point("final",LAND)
 elif _outbound:
  _point("climb",CLIMB)
 elif _circuit or (seen&1)==0:
  _point("tower",TOWER)
 elif (seen&2)==0:
  _point("bridge",BRIDGE)
 elif p.z>145. or (p.z>10. and absf(s.offset)<21. and absf(s.heading)<.95):
  _point("base",BASE)
 else:
  # On a second circuit continue south before turning north. Avoid a
  # shortcut across the runway that would leave no room to descend.
  _point("downwind",Vector3(-69.,38.,158.))
