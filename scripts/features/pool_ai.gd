extends RefCounted

const Table=preload("res://scripts/features/pool_table.gd")
const DIAMETER=Table.R*2.
const MARGIN=Vector2(Table.R,Table.R)
# Aim at the part of each pocket inside the cushions, even for a ball
# frozen to a long rail. The cue centre must be one diameter behind it.
static func _exit(ball,pocket):
 return ball.direction_to(pocket.clamp(MARGIN,Table.SIZE-MARGIN))

static func _clear(t,a,b,target):
 for i in range(1,16):
  if t.sunk[i] or i==target:continue
  var q=Geometry2D.get_closest_point_to_segment(t.pos[i],a,b)
  if q.distance_squared_to(t.pos[i])<DIAMETER*DIAMETER:return false
 return true

static func placement(t,targets):
 var best=INF
 var found=Vector2.ZERO
 for id in targets:
  var ball=t.pos[id]
  for pocket in Table.POCKETS:
   var axis=_exit(ball,pocket)
   var distance=ball.distance_to(pocket)
   if distance>=best or not _clear(t,ball,pocket,id):continue
   for space in [155.,88.,44.]:
    var p=ball-axis*space
    if not t.can_place(p) or not _clear(t,p,ball,id):continue
    found=p
    best=distance
    break
 if found!=Vector2.ZERO:return found
 # If no straight pot is available, leave a clear line to a legal ball.
 for id in targets:
  for i in 12:
   var p=t.pos[id]+Vector2.from_angle(i*TAU/12.)*95.
   if t.can_place(p) and _clear(t,p,t.pos[id],id):return p
 # The sixteen grid points are more than two diameters apart. Even a
 # completely blocked rack cannot cover them with fifteen object balls.
 for i in 16:
  var p=Vector2(200.+200.*(i%4),100.+100.*(i/4))
  if t.can_place(p):return p
 return Vector2.ZERO

static func shot(t,targets,opening,level,shots,previous_games):
 var rng=RandomNumberGenerator.new()
 rng.seed=2389+431*shots+8951*level+int(t.pos[0].x)+49999*previous_games
 var cue=t.pos[0]
 if opening:
  return {"dir":cue.direction_to(t.pos[1]).rotated(rng.randf_range(-.022,.022)),"power":.85+.06*level}
 var best=INF
 var angle=Vector2.ZERO
 var power=.57
 var fallback=Vector2.ZERO
 var nearest=INF
 for id in targets:
  var ball=t.pos[id]
  var straight=cue.direction_to(ball)
  var gap=cue.distance_to(ball)
  if gap<nearest and t.trace(straight).ball==id:
   fallback=straight
   nearest=gap
  for pocket in Table.POCKETS:
   var axis=_exit(ball,pocket)
   var ghost=ball-axis*DIAMETER
   if ghost!=ghost.clamp(MARGIN,Table.SIZE-MARGIN):continue
   var aim=cue.direction_to(ghost)
   var contact=aim.dot(axis)
   if contact<[.74,.53,.31][level]:continue
   var travel=ball.distance_to(pocket)
   # Speed squared falls linearly with distance; only the normal component
   # is transferred on contact. Prefer short and nearly straight attempts.
   var needed=cue.distance_to(ghost)+(travel+85.)/(contact*contact)
   var strength=sqrt(2.*Table.DRAG*needed)/Table.SPEED
   if strength>.97:continue
   var cost=needed+340.*(1.-contact)+rng.randf()*[470.,150.,15.][level]
   if cost>=best or t.trace(aim).ball!=id or not _clear(t,ball,pocket,id):continue
   best=cost
   angle=aim
   power=strength
 if angle==Vector2.ZERO:
  # Break up a cluster if all pocket paths are obstructed.
  angle=fallback if nearest<INF else cue.direction_to(t.pos[targets[rng.randi_range(0,targets.size()-1)]])
  angle=angle.rotated(rng.randf_range(-.12,.12) if nearest==INF else 0.)
  power=rng.randf_range(.62,.84)
 var spread=[.039,.016,.004][level]
 var touch=[.19,.11,.045][level]
 return {"dir":angle.rotated(rng.randf_range(-spread,spread)),
  "power":clampf(power*(1.+rng.randf_range(-touch,touch)),.24,1.)}
