extends RefCounted

# Floor coordinates are local to the reading room. The positive Z face of
# each stack is the only side with accessible spines.
const FRONT = {"A":Vector2(0,-3.25), "B":Vector2(0,.75), "C":Vector2(0,4.75), "desk":Vector2(5.55,4.89)}
const WALLS = Rect2(-4,-5.7,10.85,12.)
const FIXTURES = [
 Rect2(-2.1,-5.375,4.2,.75), Rect2(-2.1,-1.375,4.2,.75),
 Rect2(-2.1,2.625,4.2,.75), Rect2(4.2,2.5,2.7,1.0), Rect2(4.92,1.48,1.,1.),
 Rect2(3.92,-6.5,3.65,1.06), Rect2(-5.9,-6.5,1.8,1.06)
]
# Footprint in cart-local coordinates, including space for the walker's feet.
const PARKED = Rect2(-.89,-.56,1.78,1.21)
const HANDLE = .82
const START = Vector2(3.15,5.65)
const CLEARANCE = .37
const TURN = 7.5
var parked_at := START
var dock := Vector2.INF
var route: Array[Vector2] = []

func initial() -> Dictionary:
 route.clear()
 parked_at = START
 return {"point": START, "cart": START + Vector2.UP * HANDLE, "heading":0., "cart_heading":0.,
  "moving":false, "pushing":true, "zoom":"", "contrast":false, "selected":"", "scan":0.}

func clear_of_furniture(p: Vector2, clearance: float) -> bool:
 if not WALLS.has_point(p): return false
 for rect in FIXTURES:
  if rect.grow(clearance).has_point(p): return false
 return true

func near(pose: Dictionary, dest: String) -> bool:
 if dest == "cart": return pose.point.distance_to(parked_at) < .12 or pose.pushing
 return FRONT.has(dest) and pose.point.distance_to(dock) < .24 and dock.distance_to(FRONT[dest]) < 1.3

func _cart_local(pose: Dictionary, p: Vector2) -> Vector2:
 return (p-Vector2(pose.cart)).rotated(-pose.cart_heading)

func _on_foot(pose: Dictionary,p: Vector2) -> bool:
 return clear_of_furniture(p,CLEARANCE) and (pose.pushing or not PARKED.has_point(_cart_local(pose,p)))

func _crosses(r: Rect2,a: Vector2,b: Vector2) -> bool:
 var solid := AABB(Vector3(r.position.x,0.,r.position.y),Vector3(r.size.x,1.,r.size.y))
 return solid.intersects_segment(Vector3(a.x,.5,a.y),Vector3(b.x,.5,b.y)) != null

func _clear_path(pose: Dictionary, a: Vector2, b: Vector2, margin: float) -> bool:
 if not pose.pushing and _crosses(PARKED,_cart_local(pose,a),_cart_local(pose,b)): return false
 for rect in FIXTURES:
  if _crosses(rect.grow(margin),a,b): return false
 return true

# Visibility graph of the corners of expanded shelves. Prefer generous turns
# on the main aisles. A walker who has wandered into a corner can still leave.
func plan(pose: Dictionary, dest: String) -> bool:
 route.clear()
 if not FRONT.has(dest) and dest != "cart": return false
 var goal: Vector2 = parked_at if dest == "cart" else FRONT[dest]
 if dest == "cart" and pose.pushing: return true
 # If the trolley is parked in front of the desired section, stand beside
 # it. Do not drag it along with the librarian or walk through its handle.
 if not _on_foot(pose,goal):
  for offset in [.65,-.65,1.21,-1.21]:
   if _on_foot(pose,goal+Vector2(offset,0)):
    goal.x += offset
    break
  if not _on_foot(pose,goal): return false
 dock = goal
 var from: Vector2 = pose.point
 if from.distance_to(goal) < .01: return true
 for clearance in [.96, CLEARANCE]:
  if not clear_of_furniture(from,clearance) or not clear_of_furniture(goal,clearance): continue
  var vertices: Array[Vector2] = [from, goal]
  if not pose.pushing:
   var bounds := PARKED.grow(.025)
   for x in [bounds.position.x,bounds.end.x]:
    for z in [bounds.position.y,bounds.end.y]:
     var point: Vector2 = pose.cart+Vector2(x,z).rotated(pose.cart_heading)
     if clear_of_furniture(point,clearance): vertices.append(point)
  for rect in FIXTURES:
   var bounds: Rect2 = rect.grow(clearance+.025)
   for x in [bounds.position.x,bounds.end.x]:
    for z in [bounds.position.y,bounds.end.y]:
     var corner := Vector2(x,z)
     if clear_of_furniture(corner,clearance): vertices.append(corner)
  var open := [0]
  var cost := {0:0.}
  var via := {}
  while not open.is_empty():
   var i: int = open.pop_back()
   for j in range(1,vertices.size()):
    if i == j: continue
    var d: float = cost[i] + vertices[i].distance_to(vertices[j])
    if d >= cost.get(j,INF) or not _clear_path(pose,vertices[i],vertices[j],clearance): continue
    cost[j] = d
    via[j] = i
    if j != 1 and not open.has(j): open.append(j)
  if via.has(1):
   var j := 1
   while j != 0:
    route.push_front(vertices[j])
    j = via[j]
   return true
 return false

func _cart_at(p: Vector2, angle: float) -> Vector2:
 return p + Vector2.UP.rotated(angle) * HANDLE

# Project the rotated, 1.30 m wide tray onto the two floor axes. Checking
# only the centre lets the outer wheel cut through a shelf at a corner.
func _fits(front: Vector2, angle: float) -> bool:
 if not WALLS.has_point(front): return false
 var extent := Vector2.RIGHT.rotated(angle).abs()*.65 + Vector2.UP.rotated(angle).abs()*.31
 var tray := Rect2(front-extent,extent*2.)
 for obstacle in FIXTURES:
  if tray.intersects(obstacle): return false
 return true

func _steer(pose: Dictionary, desired: float, dt: float) -> bool:
 var turn := rotate_toward(pose.heading,desired,TURN*dt)
 if not pose.pushing:
  pose.heading = turn
  return true
 # At the end of a narrow aisle roll the cart along the free side of the
 # stack instead of letting it clip through the end cap as the walker turns.
 for i in 25:
  var side := ceilf(float(i)*.5) * PI/12. * (1. if i%2 == 0 else -1.)
  var front := _cart_at(pose.point,turn+side)
  if _fits(front,turn+side):
   pose.cart = front
   pose.cart_heading = turn + side
   pose.heading = pose.cart_heading
   return true
 return false

func step(pose: Dictionary, direction: Vector2, dt: float, dest: String) -> bool:
 var at: Vector2 = pose.point
 var automatic := dest != ""
 pose.moving = false
 if automatic and route.is_empty():
  var yaw: float = pose.cart_heading if dest == "cart" else 0.
  _steer(pose,yaw,dt)
  return absf(angle_difference(pose.heading,yaw)) < .01
 if automatic: direction = at.direction_to(route.front())
 if direction.is_zero_approx(): return false
 # Slow into bends and let the caster wheels turn before the next straight.
 var speed := (2.65 if automatic else 2.1) * dt
 if automatic:
  var turn := absf(angle_difference(pose.heading,atan2(direction.x,-direction.y)))
  speed *= lerpf(1.,.35,smoothstep(.34,1.8,turn))
  speed *= lerpf(.48,1.,smoothstep(.0,.55,at.distance_to(route.front())))
 var next := at + direction.limit_length() * speed
 if automatic:
  next = at.move_toward(route.front(),speed)
 else:
  if not _on_foot(pose,Vector2(next.x,at.y)): next.x = at.x
  if not _on_foot(pose,next): next.y = at.y
 pose.point = next
 pose.moving = not next.is_equal_approx(at)
 if not _steer(pose,atan2(direction.x,-direction.y),dt):
  pose.point = at
  pose.moving = false
 elif automatic and next.is_equal_approx(route.front()):
  route.pop_front()
 return false
