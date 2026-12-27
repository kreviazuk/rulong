extends RefCounted

# Shopkeepers stand 1.12 m off the centre of a shared street. The stock
# walkers only notice Alex within 1 m of their feet, but a coupe stops more
# than 2 m away. Give their existing sidestep time to clear its whole width.
# Crossing pedestrians keep priority. Neither routes nor anchors are changed.
const Roads=preload("res://scripts/features/coast_motor_roads.gd")

static func anticipate(f,dt):
 if f.point.x<5.:return
 var axis=Roads.forward(f.heading)
 var side=Roads.right(f.heading)
 var neighbors=f.neighbors
 for id in neighbors.actors:
  if not neighbors.actors[id].body.visible or not neighbors.paths.has(id):continue
  if id==neighbors.BEN and neighbors.ben_stop!=-1:continue
  var p=neighbors.paths[id]
  if p.indoors or not p.route.is_empty():continue
  _step(f,p,axis,side,dt,4.)
 var crowd=neighbors.crowd
 for id in crowd.active:
  var p=crowd.people[id]
  # Only those already walking along our street can move to its verge.
  if absf(Roads.forward(p.yaw).dot(axis))<.85:continue
  _step(f,p,axis,side,dt,3.7)

static func _step(f,p,axis,side,dt,return_speed):
 var rest=p.pos-p.aside
 var delta=rest-f.point
 if rest.x<8. or absf(delta.dot(axis))>6.6:return
 var lateral=delta.dot(side)
 if absf(lateral)>1.73:return
 # The street animation already eases aside back to zero on every frame.
 # Allow for that easing while a car still occupies this part of the road.
 var shoulder=side*signf(lateral)*(1.73-absf(lateral))
 var goal=p.aside.move_toward(shoulder,dt*1.85)
 if goal.is_zero_approx():return
 var next=goal+goal.normalized()*dt*return_speed
 if (rest+next).x<8. or f.stage._blocked(rest+next):return
 p.aside=next
 p.pos=rest+next
