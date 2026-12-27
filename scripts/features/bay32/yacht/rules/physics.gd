extends RefCounted

# Metres on the same XZ chart used by the scene and instruments. Bearings
# increase clockwise from north. The southern quay closes the entire bay.
const HOME = Vector2(0,39)
const RESCUE = Vector2(19,-12)
const WRECK = Vector2(-24,-29)
const LIMIT = Vector2(64,54)
const PIERS = [Rect2(-13,26,10.8,22), Rect2(-64,47,128,7)]
const BUOYS = [
 Vector2(-8,17), Vector2(13,17), Vector2(-4,-5), Vector2(27,-5),
 Vector2(-11,-23), Vector2(10,-33), Vector2(37,21), Vector2(-37,5)]
const ROCKS = [Vector3(-34,24,7), Vector3(42,-24,8), Vector3(-50,-27,5), Vector3(26,34,4)]
const SHOALS = [
 Vector3(-34,24,15), Vector3(42,-24,16), Vector3(-50,-27,12),
 Vector3(26,34,10), Vector3(-24,-29,12)]
const BUOY_RADIUS = 0.55
const WRECK_RADIUS = 3.5
const RESCUE_RADIUS = 0.55
const DOCK_WIDTH = 2.8
const DOCK_LENGTH = 4.5
const DOCK_ANGLE = deg_to_rad(22.)
const DOCK_SPEED = 1.25
const DOCK_YAW = 0.43
const MAX_SPEED = 14.
const REVERSE_SPEED = 4.5
const STEP = 1./60.
# Each circle's distance forward of the keel centre and beam radius.
# Together they form a 6.6 m hull with a finer bow than stern.
const HULL = [
 Vector2(-2.26,1.04), Vector2(-1.25,1.25), Vector2(0,1.25),
 Vector2(1.25,1.19), Vector2(2.52,0.78)]

var pos := HOME
var heading := 0.
var speed := 0.
var velocity := Vector2.ZERO
var rudder := 0.
var yaw_rate := 0.
var clock := 0.
var height := 0.
var pitch := 0.
var roll := 0.
var shallow := false
var impact := 0.
var hits := 0
var guard_rescue := true

var _thrust := 0.
var _hit_delay := 0.
var _carry := 0.
var _fraction := 1.
var _normal := Vector2.ZERO
var _arm := 0.

func _init():
 reset()

func reset():
 clock = 0.
 hits = 0
 guard_rescue = true
 pose(HOME,0.)

func pose(at: Vector2, angle: float, initial_speed := 0.):
 pos = at
 heading = angle
 speed = initial_speed
 velocity = forward() * speed
 rudder = 0.
 yaw_rate = 0.
 _thrust = 0.
 _carry = 0.
 impact = 0.
 _hit_delay = 0.
 shallow = _sand() > 0.
 _trim()

func recover():
 # Tow into the fairway, still clear of the berth. Docking remains manual.
 pose(Vector2(3,22),PI)

func forward() -> Vector2:
 return Vector2(sin(heading),-cos(heading))

func can_dock() -> bool:
 return (pos.x >= PIERS[0].end.x + 1.24 and absf(pos.x) <= DOCK_WIDTH
  and absf(pos.y-HOME.y) <= DOCK_LENGTH and absf(sin(heading)) <= sin(DOCK_ANGLE)
  and velocity.length() <= DOCK_SPEED and absf(yaw_rate) <= DOCK_YAW)

static func wave(p: Vector2,t: float) -> float:
 return (0.17*sin(0.21*p.x+0.41*p.y-1.7*t) + 0.09*sin(0.64*p.x-0.27*p.y-2.2*t)
  + 0.045*sin(1.07*p.y+0.28*p.x+3.1*t))

func _sand() -> float:
 var depth_loss := 0.
 for zone in SHOALS:
  var distance := pos.distance_to(Vector2(zone.x,zone.y))
  depth_loss = maxf(depth_loss,smoothstep(0.,4.,zone.z-distance))
 return depth_loss

func _trim():
 # Fit the water plane at the bow, transom and gunwales. Positive pitch
 # lifts the bow. Bank inwards under lateral acceleration on the plane.
 var keel := forward() * 2.6
 var starboard := -keel.orthogonal() * 0.42
 var bow := wave(pos+keel,clock)
 var stern := wave(pos-keel,clock)
 height = (bow+stern)*0.25 + wave(pos,clock)*0.5 + 0.007*absf(speed)
 pitch = atan((bow-stern)/5.2) + 0.0045*speed
 roll = atan((wave(pos+starboard,clock)-wave(pos-starboard,clock))/2.184) - 0.015*speed*yaw_rate

func idle(dt: float):
 if dt <= 0. or not is_finite(dt): return
 clock += dt
 _trim()

func step(dt: float, throttle: float, steer: float):
 if dt <= 0. or not is_finite(dt): return
 _carry += minf(dt,1.)
 while _carry + 1.e-9 >= STEP:
  _carry -= STEP
  _advance(clampf(throttle,-1.,1.),clampf(steer,-1.,1.))
 _trim()

func _advance(throttle: float, steer: float):
 clock += STEP
 impact = move_toward(impact,0.,STEP*1.65)
 _hit_delay = maxf(0.,_hit_delay-STEP)
 var sand := _sand()
 shallow = sand > 0.
 var bow := forward()
 var starboard := -bow.orthogonal()
 var sway := velocity.dot(starboard)
 var surge := velocity.dot(bow)
 # The engine and rudder travel independently. Displacement drag increases
 # over sand; selecting the opposite gear gives strong reverse thrust.
 _thrust = move_toward(_thrust,throttle,STEP*5.5)
 rudder = move_toward(rudder,steer,STEP*2.9)
 var target := _thrust * (MAX_SPEED if _thrust > 0. else REVERSE_SPEED)
 target *= 1.-0.71*sand
 var reversing := surge*_thrust < 0.
 var accel := (6.8 if reversing else (4.4 if target < 0. else 5.9)) * absf(_thrust)
 if absf(target) < absf(surge):
  accel += 0.46 + absf(surge)*(0.42+0.018*minf(MAX_SPEED,absf(surge))+0.84*sand)
 surge = move_toward(surge,target,STEP*accel)
 # Reverse water flow reverses the helm. Rotational inertia outlasts
 # centering the rudder. Sideslip decays in world space after a turn.
 var flow := surge + _thrust*0.94
 var turn := clampf(flow/4.,-1.,1.) * (1.06-0.29*smoothstep(5.,MAX_SPEED,absf(surge)))
 yaw_rate = lerpf(yaw_rate,rudder*turn,1.-exp(-STEP*3.85))
 sway *= exp(-STEP*(4.5+0.12*absf(surge)+sand))
 velocity = bow*surge + starboard*sway
 # Orbital motion from the two main swells; no permanent current that
 # pushes an idling skipper away from a rescue or survey.
 var drift := Vector2(0.068,0.13)*cos(0.21*pos.x+0.41*pos.y-1.7*clock)
 drift += Vector2(0.09,-0.038)*cos(0.64*pos.x-0.27*pos.y-2.2*clock)
 _move((velocity+drift)*STEP,yaw_rate*STEP)
 speed = velocity.dot(forward())

# Sweep the full hull, including both ends as they turn. At 60 Hz the
# largest arc-to-chord deviation is under 0.2 mm, inside the 2 mm skin.
func _move(travel: Vector2, turn: float):
 var bow := forward()
 var rotated := bow.rotated(turn)
 _fraction = 1.
 for disc in HULL:
  var p: Vector2 = pos + bow*disc.x
  var d: Vector2 = travel + (rotated-bow)*disc.x
  var r: float = disc.y
  var before := _fraction
  _wall(LIMIT.x-r-p.x,d.x,Vector2.LEFT)
  _wall(LIMIT.x-r+p.x,-d.x,Vector2.RIGHT)
  _wall(LIMIT.y-r+p.y,-d.y,Vector2.DOWN)
  _wall(PIERS[1].position.y-r-p.y,d.y,Vector2.UP)
  _jetty(p,d,r)
  for rock in ROCKS:
   _circle(p-Vector2(rock.x,rock.y),d,r+rock.z)
  for buoy in BUOYS:
   _circle(p-buoy,d,r+BUOY_RADIUS)
  _circle(p-WRECK,d,r+WRECK_RADIUS)
  if guard_rescue: _circle(p-RESCUE,d,r+RESCUE_RADIUS)
  if _fraction < before: _arm = disc.x
 pos += travel*_fraction
 heading = wrapf(heading+turn*_fraction,-PI,PI)
 if _fraction >= 1.: return
 # A glancing blow slides along the face. A direct impact dissipates
 # headway and kicks the struck end away, leaving the helm usable.
 var inward := maxf(0.,-velocity.dot(_normal))
 var strength := inward + absf(_arm*yaw_rate)
 if strength > 0.34 and _hit_delay <= 0.:
  hits += 1
  impact = clampf(strength/8.,0.32,1.)
  _hit_delay = 0.65
 velocity += _normal * (inward*1.16)
 velocity *= 1.-minf(0.32,inward*0.035)
 var torque := bow.cross(_normal)*_arm
 if torque*yaw_rate < 0.: yaw_rate = 0.
 yaw_rate = clampf(yaw_rate+torque*inward*0.045,-1.1,1.1)
 pos += _normal*0.002

func _wall(gap: float, approach: float, normal: Vector2):
 if approach > 0. and gap < approach*_fraction:
  _fraction = maxf(0.,gap/approach)
  _normal = normal

func _jetty(p: Vector2, d: Vector2, r: float):
 # The swept circle sees four straight faces and four rounded corners.
 var pier: Rect2 = PIERS[0]
 if not pier.grow(r+d.length()).has_point(p): return
 var left := pier.position
 var right := pier.end
 if d.x != 0.:
  var t := ((left.x-r if d.x>0. else right.x+r)-p.x)/d.x
  var z := p.y+t*d.y
  if t >= 0. and t < _fraction and z >= left.y and z <= right.y:
   _fraction = t
   _normal = Vector2.LEFT if d.x>0. else Vector2.RIGHT
 if d.y != 0.:
  var t := ((left.y-r if d.y>0. else right.y+r)-p.y)/d.y
  var x := p.x+t*d.x
  if t >= 0. and t < _fraction and x >= left.x and x <= right.x:
   _fraction = t
   _normal = Vector2.UP if d.y>0. else Vector2.DOWN
 _circle(p-left,d,r)
 _circle(p-right,d,r)
 _circle(p-Vector2(left.x,right.y),d,r)
 _circle(p-Vector2(right.x,left.y),d,r)

func _circle(offset: Vector2, d: Vector2, radius: float):
 # First root of |offset + t*d| = radius. Reject receding contacts.
 var approach := -offset.dot(d)
 if approach <= 0.: return
 var gap := offset.length_squared()-radius*radius
 if gap >= 2.*approach*_fraction: return
 var discriminant := approach*approach-d.length_squared()*gap
 if discriminant < 0.: return
 var t := maxf(0.,gap/(approach+sqrt(discriminant)))
 if t < _fraction:
  _fraction = t
  _normal = (offset+d*t).normalized()
