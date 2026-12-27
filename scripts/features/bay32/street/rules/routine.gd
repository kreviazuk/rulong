extends RefCounted

# Excursions from the unnamed visitor pool. All coordinates use the same
# X/Z metres as CoastStage. Neither the public routes nor the grid are edited.
const Roads = preload("res://scripts/features/coast_motor_roads.gd")
const GAP_SQ = .78 * .78
const STRIDE = 1.04
const WALK_END = [Vector2(88.6,-39.3), Vector2(88.6,-38.1)]

# Each trail starts and ends on the same pedestrian island. Café visitors
# leave room for the northbound lane (x=8.36), the flower delivery
# between the stall and the tables (x=8.64 to 9.82) and the front door.
const SPOTS = [
 {"key":"cafe", "kind":"chat", "center":Vector2(10.83,-5.61), "duration":9.8,
  "starts":[Vector2(9.38,-11.02), Vector2(10.94,-7.95)],
  "targets":[Vector2(10.94,-6.32), Vector2(10.72,-4.90)],
  "exits":[Vector2(9.42,-11.24), Vector2(9.68,-10.2)]},
 {"key":"park", "kind":"walk", "center":Vector2(86.1,-38.7), "duration":6.4,
  "starts":[Vector2(80.38,-39.82), Vector2(78.69,-38.83)],
  "targets":[Vector2(83.6,-39.3), Vector2(83.6,-38.1)],
  "exits":[Vector2(90.7,-42.95), Vector2(87.24,-43.52)]},
 {"key":"chess", "kind":"chess", "center":Vector2(94.2,-34.35), "duration":14.5,
  "starts":[Vector2(88.85,-32.65), Vector2(99.17,-35.85)],
  "targets":[Vector2(93.36,-34.35), Vector2(95.04,-34.35)],
  "exits":[Vector2(88.7,-31.7), Vector2(99.8,-32.6)]},
 {"key":"bench", "kind":"sketch", "center":Vector2(-8.08,-.65), "duration":12.2,
  "starts":[Vector2(-8.13,-6.66)], "targets":[Vector2(-8.08,-.65)],
  "exits":[Vector2(-8.17,-11.89)]},
 {"key":"cafe_rain", "kind":"rain", "center":Vector2(10.63,-4.73), "duration":8.8,
  "starts":[Vector2(9.36,-11.6)], "targets":[Vector2(10.63,-4.73)],
  "exits":[Vector2(9.67,-12.85)]},
 {"key":"bench_rain", "kind":"rain", "center":Vector2(-8.17,-7.7), "duration":7.6,
  "starts":[Vector2(-8.11,.03)], "targets":[Vector2(-8.17,-7.7)],
  "exits":[Vector2(-8.34,-13.4)]},
 {"key":"park_rain", "kind":"rain", "center":Vector2(92.62,-40.09), "duration":8.5,
  "starts":[Vector2(86.4,-38.65)], "targets":[Vector2(92.62,-40.09)],
  "exits":[Vector2(98.4,-40.97)]}
]

func sites(_f):
 return SPOTS

func safe(f, p):
 if not p.is_finite() or Roads.road(p) or f.stage._blocked(p):return false
 if p.distance_squared_to(f.STOPS[0][1]) < 11.56:return false
 return f.stage.district.entrance(p) < 0

func _bearing(delta):
 return atan2(-delta.x,-delta.y)

func start(f, site, starts=[]):
 if starts.is_empty():starts = site.starts
 if starts.size() != site.targets.size():return {}
 var actors = []
 for i in starts.size():
  var p = starts[i]
  if not safe(f,p) or not safe(f,site.targets[i]) or not safe(f,site.exits[i]):return {}
  if i > 0 and p.distance_squared_to(starts[0]) < GAP_SQ:return {}
  var yaw = _bearing(site.targets[i]-p)
  actors.append({"pos":p,"yaw":yaw,"walking":false,"wait":0.,"speed":0.})
 return {"key":site.key, "site":site, "kind":site.kind, "center":site.center,
  "actors":actors, "phase":"approach", "elapsed":0., "age":0., "live":0.,
  "blend":0., "finish_from":0., "pace":0.}

func _phase(event, phase):
 event.phase = phase
 event.elapsed = 0.
 for actor in event.actors:
  actor.wait = 0.
  actor.walking = false
  actor.speed = 0.

func _finish(event):
 event.finish_from = event.blend
 _phase(event,"finish")

func _turn(actor, angle, dt):
 actor.yaw = lerp_angle(actor.yaw,angle,1. - exp(-dt * 8.))

func _face(event, i, dt):
 var actor = event.actors[i]
 var angle = 1.34
 match event.kind:
  "chess", "chat":angle = _bearing(event.actors[1-i].pos - actor.pos)
  "walk":angle = -PI*.5
  "rain":angle = .82 if event.key == "cafe_rain" else (-1.9 if event.key == "bench_rain" else 2.48)
 _turn(actor,angle,dt)

# A passer-by can enter an actor's safety radius between ticks. In that
# case permit a step only if it separates them, never a step through them.
func _clear(f, p, q, occupied, other):
 if other != null and q.distance_squared_to(other) < GAP_SQ:return false
 for obstacle in occupied:
  var dist = q.distance_squared_to(obstacle)
  if dist < GAP_SQ and dist <= p.distance_squared_to(obstacle):return false
 return safe(f,q)

func _move(actor, q, dt):
 var delta = q - actor.pos
 actor.walking = delta.length_squared() > .00000001
 actor.speed = delta.length()/dt
 if actor.walking:
  _turn(actor,_bearing(delta),dt)
  actor.pos = q

func _towards(f, event, i, goal, dt, occupied):
 var actor = event.actors[i]
 var partner = event.actors[1-i].pos if event.actors.size() == 2 else null
 var p = actor.pos
 var speed = 1.65 if event.kind == "rain" else 1.23 + .08*i
 var q = p.move_toward(goal,speed*dt)
 if not _clear(f,p,q,occupied,partner):
  # Let somebody cross first. If they stay, pass around their shoulder
  # on the same pavement. A fully occupied arrival spot times out below.
  actor.wait += dt
  q = p
  if actor.wait > .36 and p.distance_squared_to(goal) > .5:
   for angle in [.67,-.67,1.35,-1.35]:
    var side = (goal-p).normalized().rotated(angle)
    var step = p + side * speed * dt
    if _clear(f,p,step,occupied,partner) and _clear(f,p,p+side*.18,occupied,partner):
     q = step
     break
 else:
  actor.wait = 0.
 _move(actor,q,dt)
 return actor.pos == goal

# Both feet travel at the same pace on the park path. A blocked partner
# pauses the other as well. They turn back to one another while waiting.
func _together(f, event, dt, occupied):
 var step = minf(5.,event.pace + dt*STRIDE)
 var next = []
 for i in 2:
  var p = event.actors[i].pos
  var q = event.site.targets[i].move_toward(WALK_END[i],step)
  if not _clear(f,p,q,occupied,null):break
  next.append(q)
 var blocked = next.size() != 2
 if not blocked:event.pace = step
 for i in 2:
  var actor = event.actors[i]
  _move(actor,actor.pos if blocked else next[i],dt)
  if not actor.walking:
   var look = _bearing(event.actors[1-i].pos-actor.pos)
   _turn(actor,look,dt)

func _tick(f, event, dt, occupied, stop):
 event.age += dt
 event.elapsed += dt
 if event.phase == "approach" and (stop or event.elapsed > 9.):
  _phase(event,"leave")
 if event.phase == "live":
  if stop or event.elapsed >= event.site.duration:
   _finish(event)
  else:
   event.live = event.elapsed
   event.blend = smoothstep(0.,1.,event.elapsed)
   if event.kind == "walk":
    _together(f,event,dt,occupied)
   else:
    for i in event.actors.size():
     _face(event,i,dt)
     for p in occupied:
      if event.actors[i].pos.distance_squared_to(p) < .66*.66:
       _finish(event)
       return false
 elif event.phase == "finish":
  event.blend = event.finish_from * (1. - smoothstep(0.,1.,event.elapsed))
  if event.elapsed >= 1.:_phase(event,"leave")
 else:
  var leaving = event.phase == "leave"
  var goals = event.site.exits if leaving else event.site.targets
  var arrived = true
  for i in event.actors.size():
   if not _towards(f,event,i,goals[i],dt,occupied):arrived = false
   elif not leaving:_face(event,i,dt)
  if arrived:
   if leaving:return true
   _phase(event,"live")
  if leaving and event.elapsed > 10.:return true
 return event.age >= 29.8

func advance(f, event, dt, occupied, stop=false):
 if not is_finite(dt) or dt <= 0.:return false
 # Keep the same clearance guarantee on a slow frame or a fast-forward.
 while dt > 0.:
  var piece = minf(.06,dt)
  if _tick(f,event,piece,occupied,stop):return true
  dt -= piece
 return false
