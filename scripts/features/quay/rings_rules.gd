extends RefCounted

# Metres in the booth. A Vector2 on the deck stores x and z.
const START=Vector3(0,.43,4.99)
const FLOOR=.09
const INNER=.998
const TUBE=.062
const OUTER=INNER+2.*TUBE
const RADII=[.429,.486,.545]
const GRAVITY=14.4
const VALUE=[80,140,240]
const SCALE=64.
# Leave room for the full outside diameter between the wooden rails.
const FAR_LEFT=Vector2(-6.12,-4.02)+Vector2.ONE*OUTER
const NEAR_RIGHT=Vector2(6.12,3.76)-Vector2.ONE*OUTER
const REST=.79
const COUNT=6
const BONUS=20
const EPSILON=.000001

static func row(i:int)->int:
 return 0 if i<4 else (1 if i<7 else 2)

static func spot(i:int,t:float)->Vector2:
 if i<4:return Vector2((i-1.5)*3.11,2.11)
 if i<7:return Vector2((i-5)*3.48+.612*sin(1.29*t),-.112)
 return Vector2((i-7.5)*4.28,-2.41)

static func contact(pos:Vector2)->Vector3:
 return Vector3(pos.x,FLOOR,pos.y)

# Same orthographic basis as the camera. Clamp the centre to the play area.
static func screen(at:Vector3)->Vector2:
 return Vector2(500.,225.)+Vector2(at.x,.6*at.z-.8*at.y)*SCALE

static func aim(pixel:Vector2)->Vector2:
 var plane=(pixel-Vector2(500.,225.))/SCALE
 var pos=Vector2(plane.x,(plane.y+.8*FLOOR)/.6)
 return pos.clamp(FAR_LEFT,NEAR_RIGHT)

static func rebound(pos:Vector2)->Vector2:
 # Reflect only the part of the loose ring's travel beyond the rail.
 var edge=pos.clamp(FAR_LEFT,NEAR_RIGHT)
 return edge+(edge-pos)*.45

static func travel(goal:Vector2)->float:
 return .597+goal.distance_to(Vector2(START.x,START.z))*.063

static func velocity(goal:Vector2)->Vector3:
 var duration=travel(goal)
 return (contact(goal)-START)/duration+Vector3.UP*(.5*GRAVITY*duration)

# Use elapsed seconds for both the aiming dots and the actual flight.
static func position_at(goal:Vector2,elapsed:float)->Vector3:
 if elapsed<=0.:return START
 if elapsed>=travel(goal):return contact(goal)
 return START+velocity(goal)*elapsed+Vector3.DOWN*(.5*GRAVITY*elapsed*elapsed)

# The caller splits the frame at touchdown. Captured prizes stay where they
# were caught, even as the other prizes on the rail keep moving.
static func resolve(goal:Vector2,clock:float,rings:Dictionary,streak:int)->Dictionary:
 var target=-1
 var nearest=INF
 for i in 9:
  var pos:Vector2=rings[i] if rings.has(i) else spot(i,clock)
  var distance=goal.distance_to(pos)
  if distance<nearest and distance<=OUTER+RADII[row(i)]+EPSILON:
   target=i
   nearest=distance
 if target<0:return {"outcome":"miss","target":-1,"earned":0}
 var lane=row(target)
 var intrusion:float=nearest+RADII[lane]-INNER
 if intrusion<=EPSILON:
  if rings.has(target):return {"outcome":"repeat","target":target,"earned":0}
  return {"outcome":"hit","target":target,"earned":VALUE[lane]+BONUS*streak}
 # Barely clipping the inside lip is a near catch. Landing squarely on
 # the prize or hitting it from outside sends the hoop bouncing away.
 var outcome="graze" if intrusion<=2.*TUBE+EPSILON else "bounce"
 return {"outcome":outcome,"target":target,"earned":0}
