extends RefCounted

# Metres from the starting dock, lateral offset, event at the crossing plane.
# Both the harbor and the instruments read this same chart.
const FINISH=600.
const EDGE=8.3
const GATE=0
const WAVE=1
const BOOM=2
const COURSE=[
 [25.,-2.,GATE],[48.,-3.5,BOOM],[66.,3.5,GATE],[95.,2.,WAVE],
 [135.,-3.,GATE],[154.,0.,BOOM],[176.,-5.,GATE],[201.,-4.,BOOM],
 [222.,4.5,GATE],[251.,3.,WAVE],[290.,-3.5,GATE],[313.,-4.,BOOM],
 [332.,3.,GATE],[360.,0.,BOOM],[381.,5.,GATE],[411.,4.,BOOM],
 [433.,-2.5,WAVE],[474.,-5.,GATE],[502.,-3.,BOOM],[524.,4.,GATE],
 [543.,3.,BOOM],[566.,-3.5,GATE],[588.,0.,GATE]]
const GATES=12
const POST=3.2
const CLEAR=2.07
const RAMP=2.2
const BLOCK=2.9
const FLIGHT=23.
const STEP=1./120.
const TIME_LIMIT=55.

var score=0
var done=false
var timed_out=false
var racing=false
var steering=0.
var x=0.
var vx=0.
var speed=0.
var distance=0.
var elapsed=0.
var carry=0.
var cursor=0
var gates=0
var jumps=0
var bumps=0
var combo=0
var lift_at=-100.
var _hull_height=0.
var boost=0.
var hit=0.
var notice=""
var until=0.
var result=[]
var trail=[]

func _init():
 restart()

func restart():
 done=false
 timed_out=false
 racing=false
 steering=0.
 x=0.
 vx=0.
 speed=0.
 distance=0.
 elapsed=0.
 carry=0.
 score=0
 cursor=0
 gates=0
 jumps=0
 bumps=0
 combo=0
 lift_at=-100.
 _hull_height=0.
 boost=0.
 hit=0.
 notice=""
 until=0.
 result.resize(COURSE.size())
 result.fill(0)
 trail.resize(18)
 trail.fill(Vector2.ZERO)

func launch():
 if done or racing:return
 racing=true
 _tell("Off the dock!")

func _tell(text):
 notice=text
 until=elapsed+.95

func _bump(text,kick):
 if hit>0.:return
 bumps+=1
 combo=0
 hit=.52
 boost=0.
 speed=minf(speed,maxf(6.,speed*.42))
 vx=kick
 _tell(text)

func _cross(mark,offset):
 var err=absf(offset)
 var points=0
 match mark[2]:
  GATE:
   if err<CLEAR:
    combo+=1
    gates+=1
    points=900+mini(combo-1,4)*100+(200 if err<.75 else 0)
    _tell(("Bullseye" if err<.75 else "Clean gate")+"   +%d"%points)
   elif err<=POST+1.12:
    _bump("Buoy hit!",signf(offset)*(4. if err>POST else -4.))
   else:
    combo=0
    _tell("Missed gate")
  WAVE:
   if err<=RAMP:
    jumps+=1
    lift_at=mark[0]
    boost=1.7
    speed=maxf(21.,speed)
    points=1450
    _tell("Wave jump   +1450")
  BOOM:
   if err<=BLOCK:
    _bump("Boom hit!",signf(offset)*5.)
 score+=points
 result[cursor]=points if points else -1

func height():
 return _hull_height

func _surface_height():
 var d=distance-lift_at
 if d>=0. and d<FLIGHT:
  var t=d/FLIGHT
  return (1.-t)*(1.04+9.*t)
 if cursor<COURSE.size():
  var mark=COURSE[cursor]
  if mark[2]==WAVE and mark[0]-distance<5.:
   # A metre of hull on either side can skim the lip without earning a jump.
   var contact=1.-smoothstep(RAMP,RAMP+1.,absf(mark[1]-x))
   return (1.-(mark[0]-distance)/5.)*1.04*contact
 return 0.

func tick(dt):
 if not racing or dt<=0. or not is_finite(dt):return
 carry+=dt
 while carry+1.e-9>=STEP and racing:
  carry-=STEP
  _advance()

func _advance():
 var old=distance
 var prev=x
 elapsed+=STEP
 hit=maxf(0.,hit-STEP)
 boost=maxf(0.,boost-STEP)
 var target=25. if boost>0. else 19.7-absf(vx)*.09
 if absf(x)>EDGE-.2:target=10.
 speed=move_toward(speed,target,STEP*11.)
 var airborne=distance-lift_at<FLIGHT
 var turn=clampf(steering,-1.,1.)*(6. if airborne else 10.7)
 vx=move_toward(vx,turn,STEP*(20. if airborne else 49.))
 x+=vx*STEP
 if absf(x)>=EDGE:
  x=signf(x)*EDGE
  vx=0.
  # Holding against the pier slows the boat, but only arrival is an impact.
  if absf(prev)<EDGE:_bump("Watch the pier!",-signf(x)*4.)
 distance+=speed*STEP
 # The shortest gap is 12 m and the fastest step moves less than 21 cm.
 if cursor<COURSE.size():
  var mark=COURSE[cursor]
  if distance>=mark[0]:
   var cross_x=lerpf(prev,x,(mark[0]-old)/(distance-old))
   _cross(mark,cross_x-mark[1])
   cursor+=1
 # Settle glancing contacts over several steps. Keep the full flight arc.
 _hull_height=move_toward(_hull_height,_surface_height(),STEP*(11. if old-lift_at<FLIGHT else 6.))
 if distance>=FINISH:
  var fraction=(FINISH-old)/(distance-old)
  x=lerpf(prev,x,fraction)
  elapsed-=(1.-fraction)*STEP
  distance=FINISH
  score+=1000+roundi(maxf(0.,50.-elapsed)*180.)
  _finish()
 elif elapsed+1.e-9>=TIME_LIMIT:
  elapsed=TIME_LIMIT
  timed_out=true
  _finish()
 if distance-trail[0].y>.4:
  trail.push_front(Vector2(x,distance))
  trail.pop_back()

func _finish():
 score=clampi(score,0,999999)
 done=true
 racing=false
 steering=0.
 carry=0.
