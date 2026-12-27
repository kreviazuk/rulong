extends RefCounted

# World X/Z in metres. The reference point is the main wheels' contact
# patch, so rotation and the flare do not lift the whole undercarriage.
const STRIP_X=-120.
const DECK=.184
const STAND_Z=-20.3
const LINE_Z=-12.4
const EXIT_Z=-35.
const LIFT_Z=-34.
const TOUCH_Z=-14.
const TURN=3.8
const APRON_X=STRIP_X+2.*TURN
const TAXI_OUT=LINE_Z-STAND_Z+PI*TURN
const TAXI_IN=STAND_Z-EXIT_Z+PI*TURN
const TAXI_SPEED=2.4
const ROTATE_SPEED=12.
const TOUCH_SPEED=11.
const CRUISE_SPEED=19.5

# Clockwise circuit. The north turn passes over the eastern, lower
# shoulder of Pine Ridge. Come back along Coast Avenue then over the sea.
const RADIUS=60.
const NORTH=LIFT_Z+80.
const DOWNWIND=NORTH+PI*RADIUS
const SOUTH=DOWNWIND+124.
const FINAL=SOUTH+PI*RADIUS
const TOUCH=FINAL+44.-TOUCH_Z
const CLIMB_END=122.
const CRUISE_HEIGHT=(CLIMB_END+21.-3.5)*.31
const DESCENT=CRUISE_HEIGHT/.158-20.

var _phase="parked"
# Metres along the current leg. All flight phases share one distance from
# lift-off. A missed approach rejoins the same track at the north turn.
var _distance=0.
var _speed=0.
var _power=.12
var _flap=0.
var _wait=0.
var _stand_time=0.
var _go_arounds=0
var _cycles=0
var _miss_start=INF
var _brake_room=0.
var _miss_height=0.
var _miss_pitch=0.
var _miss_slope=0.
var _rejected=false
var _pitch=0.

# Include a margin outside the edge lights and the swept wing tips on
# both turnoffs. This is solely a yield test. No walker or route is moved.
static func _inside(p:Vector2)->bool:
 return (absf(p.x-STRIP_X)<=5.25 and absf(p.y+34.)<=31.25) or (
  p.x>=-116.2 and p.x<=-108.9 and p.y>=-42.25 and p.y<=-5.25)

func _check_point(p:Vector2)->bool:
 if not _inside(p):return false
 if _grounded() and _speed>0.:
  var at:Vector3=sample().position
  # Reserve space for the airframe and for someone approaching at speed.
  var margin=maxf(0.,p.distance_to(Vector2(at.x,at.z))-7.)
  _brake_room=minf(_brake_room,margin)
 return true

func _crossing(actor)->bool:
 if not actor or not is_instance_valid(actor.body) or not actor.body.visible:return false
 var p:Vector3=actor.body.position
 return _check_point(Vector2(p.x,p.z))

func occupied(_g,f)->bool:
 _brake_room=INF
 var blocked=_check_point(f.point)
 var motion=f.stage.family
 if motion.family.size()>1 and _check_point(f.point+motion.companion_offset(f.heading)):blocked=true
 # The leader is already at f.point. A different family member can lead,
 # in which case the ordinary hero rig becomes one of the followers.
 for i in motion.family.size():
  if (i>0 or motion.walk_leader) and _crossing(motion.family[i]):blocked=true
 var trip=f.stroll
 if _crossing(trip.escort.adult):blocked=true
 if _crossing(trip.escort.child):blocked=true
 if _crossing(trip.pupil.child):blocked=true
 var neighbors=f.neighbors
 if neighbors.ben_stop==neighbors.ESCORT and _crossing(neighbors.actors.get(neighbors.BEN)):blocked=true
 if not blocked:_brake_room=0.
 return blocked

static func _taxi_angle(outbound:bool,distance:float)->float:
 var straight=LINE_Z-STAND_Z if outbound else 0.
 return clampf((distance-straight)/TURN,0.,PI)

# Shared geometry for the apron lights. Outbound starts on the stand,
# inbound starts on the centreline. Both arcs meet the straights tangent.
static func taxi_point(outbound:bool,distance:float)->Vector3:
 var d=clampf(distance,0.,TAXI_OUT if outbound else TAXI_IN)
 var a=_taxi_angle(outbound,d)
 var x=STRIP_X+TURN+TURN*cos(a)*(1. if outbound else -1.)
 var z=LINE_Z if outbound else EXIT_Z
 if outbound:z+=minf(0.,d-(LINE_Z-STAND_Z))+TURN*sin(a)
 else:z+=maxf(0.,d-PI*TURN)-TURN*sin(a)
 var y=lerpf(DECK,.15,smoothstep(3.88,4.8,x-STRIP_X))
 return Vector3(x,y,z)

# Integral of smoothstep gives an altitude profile with continuous
# vertical speed across rotation, level-off, descent and flare.
static func _ramp(d:float,length:float)->float:
 if d>=length:return d-length*.5
 var u=maxf(d,0.)/length
 return length*u*u*u*(1.-.5*u)

static func _height(d:float)->float:
 if d<DOWNWIND:return .31*(_ramp(d,7.)-_ramp(d-CLIMB_END,42.))
 var left=TOUCH-d
 return .158*(_ramp(left,10.)-_ramp(left-DESCENT,50.))

static func _air_pitch(d:float)->float:
 if d<DOWNWIND:
  return lerpf(lerpf(.145,.327,smoothstep(0.,7.,d)),.023,smoothstep(CLIMB_END,CLIMB_END+42.,d))
 var left=TOUCH-d
 var descending=1.-smoothstep(DESCENT,DESCENT+50.,left)
 return lerpf(.023,-.073,descending)+.17*(1.-smoothstep(0.,13.,left))

func _miss():
 _miss_height=_height(_distance)
 _miss_slope=maxf(-_miss_height/3.,-.158*smoothstep(0.,10.,TOUCH-_distance))
 _miss_pitch=_pitch
 _miss_start=LIFT_Z-(TOUCH-_distance+TOUCH_Z)
 _distance=_miss_start
 _phase="go_around"
 _go_arounds+=1

func _recovery_slope()->float:
 # Pull up over 6 m, then blend into the regular climb over its last
 # 16 m. Match altitude and slope even for a last-second go-around.
 return (_height(CLIMB_END)-_miss_height-3.*_miss_slope-8.*.31)/(CLIMB_END-_miss_start-11.)

func _miss_altitude()->float:
 var slope=_recovery_slope()
 var d=_distance-_miss_start
 return (_miss_height+_miss_slope*d+(slope-_miss_slope)*_ramp(d,6.)
  +(.31-slope)*_ramp(_distance-CLIMB_END+16.,16.))

func _air_point()->Vector3:
 var d=_distance
 var h=DECK+(_miss_altitude() if is_finite(_miss_start) else _height(d))
 if d<NORTH:return Vector3(STRIP_X,h,LIFT_Z-d)
 var turn=clampf((d-NORTH)/RADIUS,0.,PI)
 if d<DOWNWIND:return Vector3(STRIP_X+RADIUS*(1.-cos(turn)),h,-80.-RADIUS*sin(turn))
 if d<SOUTH:return Vector3(STRIP_X+2.*RADIUS,h,-80.+d-DOWNWIND)
 if d<FINAL:
  turn=(d-SOUTH)/RADIUS
  return Vector3(STRIP_X+RADIUS*(1.+cos(turn)),h,44.+RADIUS*sin(turn))
 return Vector3(STRIP_X,h,TOUCH_Z+TOUCH-d)

func _air_yaw()->float:
 return -clampf((_distance-NORTH)/RADIUS,0.,PI)-clampf((_distance-SOUTH)/RADIUS,0.,PI)

func _bank()->float:
 var d=_distance
 var first=smoothstep(NORTH-12.,NORTH+12.,d)-smoothstep(DOWNWIND-12.,DOWNWIND+12.,d)
 # Level the wings by the start of final, including a go-around called
 # on the first frame the runway is checked.
 var second=smoothstep(SOUTH-12.,SOUTH+12.,d)-smoothstep(FINAL-24.,FINAL,d)
 return -(first+second)*atan2(_speed*_speed,9.81*RADIUS)

# Anticipate the turn while braking on the centreline. Unwind steering
# before take-off power, so a rejected departure starts straight too.
static func _steering(d:float)->float:
 return -.36*smoothstep(-.75,.75,d)*(1.-smoothstep(PI*TURN-1.5,PI*TURN,d))

func _grounded()->bool:
 return _phase in ["parked","taxi_out","takeoff","rollout","taxi_in"]

func sample()->Dictionary:
 var at:Vector3
 var yaw=PI
 var steer=0.
 var bank=0.
 match _phase:
  "parked":at=taxi_point(true,0.)
  "taxi_out","taxi_in":
   var outbound=_phase=="taxi_out"
   if _distance<0.:
    at=Vector3(STRIP_X,DECK,EXIT_Z-_distance)
    yaw=0.
   else:
    at=taxi_point(outbound,_distance)
    yaw=(PI if outbound else 0.)-_taxi_angle(outbound,_distance)
   steer=_steering(_distance-(LINE_Z-STAND_Z if outbound else 0.))
  "takeoff","rollout":
   var z=LINE_Z if _phase=="takeoff" else TOUCH_Z
   at=Vector3(STRIP_X,DECK,z-_distance)
   if _phase=="rollout":steer=_steering(_distance-(TOUCH_Z-EXIT_Z))
   yaw=0.
  _:
   at=_air_point()
   yaw=_air_yaw()
   bank=_bank()
 return {"phase":_phase,"position":at,"yaw":yaw,"pitch":_pitch,"bank":bank,
  "speed":_speed,"power":_power,"flap":_flap,"steer":steer,"grounded":_grounded(),
  "cycles":_cycles,"go_arounds":_go_arounds,"waiting":_wait>0.}

func _ahead(dt:float,speed:float):
 _distance+=.5*(_speed+speed)*dt
 _speed=speed

func _ground_step(dt:float):
 match _phase:
  "parked":
   _stand_time+=dt
   if _stand_time>=3.:
    _phase="taxi_out"
    _stand_time=0.
  "taxi_out":
   _ahead(dt,move_toward(_speed,TAXI_SPEED,1.4*dt))
   if _distance>=TAXI_OUT:
    _distance-=TAXI_OUT
    _phase="takeoff"
  "takeoff":
   var accel=(ROTATE_SPEED*ROTATE_SPEED-TAXI_SPEED*TAXI_SPEED)/(2.*(LINE_Z-LIFT_Z))
   _ahead(dt,_speed+accel*dt)
   _pitch=.145*smoothstep(13.,LINE_Z-LIFT_Z,_distance)
   if _distance>=LINE_Z-LIFT_Z:
    _distance-=LINE_Z-LIFT_Z
    _phase="climb"
  "rollout":
   var decel=(TOUCH_SPEED*TOUCH_SPEED-TAXI_SPEED*TAXI_SPEED)/(2.*(TOUCH_Z-EXIT_Z))
   _ahead(dt,move_toward(_speed,TAXI_SPEED,decel*dt))
   _pitch=move_toward(_pitch,0.,dt*.124)
   if _distance>=TOUCH_Z-EXIT_Z:
    _distance-=TOUCH_Z-EXIT_Z
    _phase="taxi_in"
  "taxi_in":
   var target=minf(TAXI_SPEED,sqrt(maxf(0.,2.8*(TAXI_IN-_distance))))
   _ahead(dt,move_toward(_speed,target,1.4*dt))
   if _distance>=TAXI_IN:
    _phase="parked"
    _distance=0.
    _speed=0.
    if not _rejected:_cycles+=1
    _rejected=false

func _air_step(dt:float):
 if _phase=="go_around":
  var end_speed=lerpf(ROTATE_SPEED,CRUISE_SPEED,smoothstep(0.,95.,NORTH))
  _ahead(dt,lerpf(TOUCH_SPEED,end_speed,smoothstep(_miss_start,NORTH,_distance)))
  _pitch=lerpf(_miss_pitch,atan(_recovery_slope())+.04,smoothstep(0.,7.,_distance-_miss_start))
  if _distance>=NORTH:_phase="climb"
  return
 var accelerate=smoothstep(0.,95.,_distance)
 var decelerate=smoothstep(SOUTH-15.,FINAL,_distance)
 _ahead(dt,lerpf(lerpf(ROTATE_SPEED,CRUISE_SPEED,accelerate),TOUCH_SPEED,decelerate))
 if _distance>=CLIMB_END:_miss_start=INF
 _pitch=_air_pitch(_distance)
 if is_finite(_miss_start):
  _pitch=lerpf(atan(_recovery_slope())+.04,.327,smoothstep(CLIMB_END-16.,CLIMB_END,_distance))
 if _distance>=TOUCH:
  _phase="rollout"
  _distance-=TOUCH
 elif _distance>=TOUCH-16.:_phase="landing"
 elif _distance>=FINAL:_phase="approach"
 elif _distance>=CLIMB_END+42.:_phase="cruise"

func step(dt:float,blocked:bool)->void:
 if dt<=0.:return
 if blocked and _phase in ["approach","landing"]:_miss()
 if _grounded():
  _wait=.8 if blocked else maxf(0.,_wait-dt)
  if _wait>0.:
   _pitch=move_toward(_pitch,0.,dt*.3)
   # Reject a stopped take-off. Taxi the remaining centreline to the
   # exit instead of trying to lift off with too little runway left.
   if _phase=="takeoff":
    _phase="taxi_in"
    _distance-=LINE_Z-EXIT_Z
    _rejected=true
   if _speed>0.:
    var speed=maxf(0.,_speed-15.*dt)
    var room=_brake_room
    if _phase=="taxi_out":room=minf(room,TAXI_OUT-_distance)
    elif _phase=="taxi_in":room=minf(room,TAXI_IN-_distance)
    elif _phase=="rollout":room=minf(room,TOUCH_Z-EXIT_Z-_distance)
    var advance=minf(room,(_speed+speed)*.5*dt)
    _distance+=advance
    _brake_room-=advance
    _speed=0. if advance>=room else speed
  else:_ground_step(dt)
 else:_air_step(dt)
 var throttle=.32
 var flaps=0.
 match _phase:
  "parked":throttle=.12
  "taxi_out":flaps=.4
  "takeoff","climb","go_around":
   throttle=1.
   flaps=.4*(1.-smoothstep(12.,52.,_distance))
  "cruise":
   throttle=.66-.26*smoothstep(SOUTH-15.,FINAL,_distance)
   flaps=smoothstep(SOUTH+65.,FINAL,_distance)
  "approach","landing":
   throttle=.4-.25*smoothstep(TOUCH-16.,TOUCH,_distance)
   flaps=1.
  "rollout":
   throttle=.15
   flaps=1.-smoothstep(5.,21.,_distance)
 _power=move_toward(_power,.14 if _wait>0. else throttle,1.6*dt)
 _flap=move_toward(_flap,flaps,.65*dt)
