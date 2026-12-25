extends RefCounted

# Coordinates in the cabinet are metres. X goes right, +Z is towards
# the player. Grip quality is determined by distance, never by a dice roll.
const TOYS=[Vector2(-1.4,-.6),Vector2(.2,-.4),Vector2(1.6,-.6),Vector2(-.4,.6),Vector2(.8,.6)]
const BIN=Vector2(-1.57,.53)
const DECK=.96
const TRAY=.17
const HIGH=3.08
const LOW=1.77
const STEP=.2
const HOLD=.15
const SLIP=.31
const LIMIT=Vector2(1.6,.6)
var aim=Vector2.ZERO
var carriage=Vector2.ZERO
var height=HIGH
var grip=0.
var toy=-1
var feet=Vector3.ZERO
var roll=0.
var phase="aim"
var elapsed=0.
var fall_from=0.
var gap=INF

func adjust(dir):
 if phase!="aim":return
 aim=(aim+dir*STEP).clamp(-LIMIT,LIMIT)

func nearest():
 var best=-1
 var distance=INF
 for i in TOYS.size():
  var d=aim.distance_to(TOYS[i])
  if d<distance:
   best=i
   distance=d
 return best

func drop():
 if phase!="aim":return
 var i=nearest()
 gap=aim.distance_to(TOYS[i])
 if gap<=SLIP:
  toy=i
  feet=Vector3(TOYS[i].x,DECK,TOYS[i].y)
 change("down" if carriage==aim else "align")

func change(next):
 phase=next
 elapsed=0.

func advance(dt):
 elapsed+=dt
 match phase:
  "aim","align":
   carriage=carriage.move_toward(aim,dt*2.6)
   if phase=="align" and carriage==aim:change("down")
  "down":
   height=lerpf(HIGH,LOW,smoothstep(0.,.68,elapsed))
   if elapsed>=.68:change("close")
  "close":
   grip=smoothstep(0.,.29,elapsed)
   if elapsed>=.29:change("lift")
  "lift":
   var t=smoothstep(0.,.78,elapsed)
   height=lerpf(LOW,HIGH,t)
   if toy>=0:
    feet.y=DECK+height-LOW
    if gap>HOLD:
     roll=t*.55
     if t>=.52:
      fall_from=feet.y
      change("slip")
   if phase=="lift" and t>=1.:
    if toy<0:change("miss")
    else:change("carry")
  "slip":
   grip=1.-smoothstep(0.,.18,elapsed)
   height=move_toward(height,HIGH,dt*1.6)
   roll=lerpf(.29,0.,smoothstep(0.,.47,elapsed))
   feet.y=maxf(DECK,fall_from-4.9*elapsed*elapsed)
   if is_equal_approx(feet.y,DECK) and height==HIGH:change("lost")
  "carry":
   var t=smoothstep(0.,1.24,elapsed)
   carriage=aim.lerp(BIN,t)
   var swing=sin(t*TAU)*.065
   roll=-swing*1.6
   feet=Vector3(carriage.x+swing,DECK+HIGH-LOW,carriage.y)
   if t>=1.:change("open")
  "open":
   grip=1.-smoothstep(0.,.25,elapsed)
   if elapsed>=.19:
    fall_from=feet.y
    change("fall")
  "fall":
   grip=0.
   feet.y=maxf(TRAY,fall_from-4.9*elapsed*elapsed)
   if is_equal_approx(feet.y,TRAY):
    var inside=Vector2(feet.x,feet.z).distance_to(BIN)<.16
    change("landed" if inside else "lost")
