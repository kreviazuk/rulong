extends RefCounted

# Main-wheel contact in coastal metres. Unlike the background service the
# pilot owns the heading: zero is -Z, increasing clockwise, positive bank right.
const Field = preload("res://scripts/features/bay32/air/rules/flight.gd")
const X = Field.STRIP_X
const DECK = Field.DECK
const THRESHOLD = -4.5
const END = -63.5
const AIM = -18.0
const ROTATE = 11.0
const MIN_TOUCH = 9.0
const MAX_TOUCH = 14.5
const MAX_SINK = 3.6
const SLOPE = 0.17
const STEP = 1.0 / 120.0
const LIMITS = Rect2(-225.0, -225.0, 443.0, 505.0)
const CEILING = 90.0

var _phase := "taxi"
var _position := Field.taxi_point(true, 0.0)
var _heading := PI
var _speed := 0.0
var _pitch := 0.0
var _bank := 0.0
var _power := 0.0
var _flap := 0.0
var _climb := 0.0
var _wind := 0.6
var _taxi := 0.0
var _remainder := 0.0
var _warning := ""
var _reason := ""
var _landing_speed := 0.0
var _sink := 0.0
var _misses := 0
var _boost := 0.0
var _assisting := false
var _arrival := false

func reset(wind: float = 0.6) -> void:
 _phase = "taxi"
 _position = Field.taxi_point(true, 0.0)
 _heading = PI
 _speed = 0.0
 _pitch = 0.0
 _bank = 0.0
 _power = 0.0
 _flap = 0.0
 _climb = 0.0
 _wind = clampf(wind, -2.0, 2.0) if is_finite(wind) else 0.6
 _taxi = 0.0
 _remainder = 0.0
 _warning = ""
 _reason = ""
 _landing_speed = 0.0
 _sink = 0.0
 _misses = 0
 _boost = 0.0
 _assisting = false
 _arrival = false

func _approaching() -> bool:
 return (_phase == "air" and _arrival and _boost <= 0.0 and _position.z > -32.0 and _position.z < 150.0
  and absf(_position.x - X) < 30.0 and absf(_heading) < 0.9)

func _glide() -> float:
 return _position.y - DECK - SLOPE * maxf(0.0, _position.z - AIM)

func sample() -> Dictionary:
 return {"position":_position, "heading":_heading, "pitch":_pitch, "bank":_bank,
  "speed":_speed, "climb":_climb, "wind":_wind, "flap":_flap, "power":_power,
  "phase":_phase, "warning":_warning, "reason":_reason, "go_arounds":_misses,
  "landing_speed":_landing_speed, "sink":_sink, "approach":_approaching(),
  "assist":_assisting, "offset":_position.x - X, "glide":_glide(),
  "grounded":_phase in ["taxi", "roll", "landed", "parked"]}

func go_around() -> bool:
 if not _approaching():
  return false
 _misses += 1
 _boost = 3.5
 _assisting = false
 _arrival = false
 _warning = "go_around"
 return true

func _retry(reason: String) -> void:
 _phase = "retry"
 _reason = reason
 _warning = ""
 _assisting = false

func step(dt: float, controls: Dictionary, blocked: bool) -> void:
 if not is_finite(dt) or dt <= 0.0:
  return
 var throttle = clampf(controls.throttle, 0.0, 1.0)
 var pitch = clampf(controls.pitch, -1.0, 1.0)
 var roll = clampf(controls.roll, -1.0, 1.0)
 if not is_finite(throttle + pitch + roll):
  return
 # Discard long OS pauses; a normal frame may carry several substeps.
 _remainder += minf(dt, 0.25)
 var steps = floori(_remainder / STEP + 1.0e-8)
 _remainder = maxf(0.0, _remainder - steps * STEP)
 for i in steps:
  if _phase == "retry":
   break
  _warning = ""
  if _phase == "air":
   _fly(throttle, pitch, roll, controls.get("guided", true), blocked)
  else:
   _ground(throttle, pitch, roll, controls.brake, blocked)

func _ground(throttle: float, pull: float, roll: float, brake: bool, blocked: bool) -> void:
 var stopping = brake or blocked or _phase in ["landed", "parked"]
 _power = move_toward(_power, 0.0 if stopping else throttle, STEP * 1.8)
 _flap = move_toward(_flap, 0.0 if _phase == "parked" else 0.4, STEP * 0.55)
 if _phase == "parked":
  return
 if blocked:
  _warning = "occupied"
 var old_speed = _speed
 if _phase == "taxi":
  # Follow the painted taxi line, with player-controlled speed and brakes.
  _speed = move_toward(_speed, 0.0 if stopping else 4.0 * _power, STEP * (8.0 if stopping else 2.6))
  _taxi = minf(Field.TAXI_OUT, _taxi + (old_speed + _speed) * 0.5 * STEP)
  _position = Field.taxi_point(true, _taxi)
  _heading = wrapf(PI + Field._taxi_angle(true, _taxi), -PI, PI)
  if _taxi >= Field.TAXI_OUT:
   _phase = "roll"
  return
 var decel = 12.0 if brake or blocked else 0.9
 var acceleration = 4.2 * _power + 0.5
 var target = 16.0 * _power + 4.0 * smoothstep(0.0, 0.3, _power)
 _speed = move_toward(_speed, 0.0 if stopping else target, STEP * (decel if stopping else acceleration))
 var distance = (old_speed + _speed) * 0.5 * STEP
 var steering = roll * 0.23 if _phase == "roll" else 0.0
 _heading = lerpf(_heading, steering, 1.0 - exp(-distance * 0.24))
 _position += Vector3(sin(_heading), 0.0, -cos(_heading)) * distance
 _bank = move_toward(_bank, 0.0, 0.6 * STEP)
 var nose_up = maxf(0.0, pull) * smoothstep(6.0, ROTATE, _speed) if not stopping else 0.0
 _pitch = move_toward(_pitch, 0.18 * nose_up, 0.65 * STEP)
 if absf(_position.x - X) > 3.75:
  _retry("off_strip")
 elif _position.z < END:
  _retry("overrun")
 elif _phase == "landed":
  if _speed <= 0.0:
   _phase = "parked"
  else:
   _warning = "brake"
 elif not stopping and _speed >= ROTATE:
  _warning = "rotate"
  if pull > 0.22:
   _phase = "air"
   _climb = 1.2
   _warning = ""

# Capture is limited to a plausible final approach, with less tolerance
# near the threshold. The stick always wins over the optional flight director.
func _capture() -> bool:
 var range_left = maxf(0.0, _position.z - AIM)
 return (_approaching() and _position.z <= 140.0 and _speed >= MIN_TOUCH and _speed <= 15.0
  and absf(_heading) <= 0.53 and absf(_position.x - X) <= minf(16.0, 2.6 + 0.25 * range_left)
  and _glide() >= -minf(12.0, range_left * 0.125 + 1.0)
  and _glide() <= minf(20.0, range_left * 0.14 + 1.0))

func _fly(throttle: float, pull: float, roll: float, guided: bool, blocked: bool) -> void:
 # A departing aircraft can be inside the approach cone for a few frames.
 # Re-arm only on a southbound leg beyond the runway threshold.
 if _position.z > 0.0 and absf(_heading) > PI * 0.5:
  _arrival = true
 var final = _approaching()
 if blocked and final and _position.z < 52.0 and _position.y < 20.0:
  go_around()
  final = false
 _assisting = guided and _capture() and absf(roll) < 0.15 and absf(pull) < 0.15
 var escape = _boost > 0.0
 if escape:
  _boost = maxf(0.0, _boost - STEP)
  throttle = 1.0
  pull = 0.85
 _power = move_toward(_power, throttle, STEP * 1.6)
 var flap_target = 1.0 if final and _speed < 15.0 else 0.4 * (1.0 - smoothstep(4.0, 14.0, _position.y))
 _flap = move_toward(_flap, flap_target, STEP * 0.7)
 # Propeller thrust, energy traded for climb, and additional turning drag.
 var trim = 4.0 + 16.0 * _power - 0.85 * pull - 0.6 * absf(_bank)
 var acceleration = clampf((trim - _speed) * 1.5, -4.0, 4.5)
 _speed += acceleration * STEP
 var desired_bank = 0.57 * roll
 var desired_climb = pull * 0.36 * _speed
 if _assisting:
  var correction = clampf((X - _position.x) * 0.65, -4.0, 4.0)
  var crab = asin((correction - _wind) / _speed)
  desired_bank = clampf((crab - _heading) * 2.4, -0.42, 0.42)
  desired_climb = clampf(-SLOPE * _speed - 0.72 * _glide(), -0.36 * _speed, 2.7)
 # Low airspeed progressively takes away pitch and roll authority.
 var lift = smoothstep(5.5, 8.5, _speed)
 desired_bank *= lift
 desired_climb = lerpf(-5.0, desired_climb, lift)
 _bank = lerpf(_bank, desired_bank, 1.0 - exp(-STEP / 0.24))
 _heading = wrapf(_heading + 9.81 * tan(_bank) * STEP / _speed, -PI, PI)
 _climb = lerpf(_climb, desired_climb, 1.0 - exp(-STEP / 0.23))
 # Limit downward travel on a late missed approach without teleporting.
 if escape:
  _climb = maxf(_climb, (DECK - _position.y) * 3.0)
 _climb = minf(_climb, (CEILING - _position.y) * 1.5)
 var flare = 0.19 * (1.0 - smoothstep(0.1, 3.0, _position.y)) if final else 0.0
 _pitch = lerpf(_pitch, atan2(_climb, _speed) + 0.04 + flare, 1.0 - exp(-STEP / 0.12))
 var velocity = Vector3(sin(_heading) * _speed + _wind, _climb, -cos(_heading) * _speed)
 _position += velocity * STEP
 _check_airspace(velocity, blocked, escape)

func _touchdown(blocked: bool) -> void:
 _position.y = DECK
 _landing_speed = _speed
 _sink = maxf(0.0, -_climb)
 _climb = 0.0
 _assisting = false
 if absf(_position.x - X) > 3.75:
  _retry("off_strip")
 elif _position.z > THRESHOLD:
  _retry("short")
 elif _position.z < END:
  _retry("overrun")
 elif blocked:
  _retry("occupied")
 elif absf(_heading) > 0.27:
  _retry("heading")
 elif absf(_bank) > 0.24:
  _retry("bank")
 elif _speed > MAX_TOUCH:
  _retry("fast")
 elif _speed < MIN_TOUCH:
  _retry("slow")
 elif _sink > MAX_SINK:
  _retry("hard")
 else:
  _phase = "landed"
  _warning = "brake"

func _check_airspace(velocity: Vector3, blocked: bool, escape: bool) -> void:
 var p = Vector2(_position.x, _position.z)
 var track = Vector2(velocity.x, velocity.z)
 # Allow for reaction, roll-in and the greater turn radius at high speed.
 var ahead = p + track * (2.4 + _speed * 0.17)
 if not LIMITS.has_point(p):
  _retry("boundary")
 elif _position.y <= DECK:
  _touchdown(blocked)
 elif _position.y < _clearance(p):
  _retry("terrain")
 elif escape:
  _warning = "go_around"
 elif _speed < 8.5:
  _warning = "stall"
 elif not LIMITS.has_point(ahead):
  _warning = "boundary"
 elif _position.y > CEILING - 3.0:
  _warning = "ceiling"
 elif _approaching():
  if blocked:
   _warning = "occupied"
  elif _speed > MAX_TOUCH:
   _warning = "fast"
  elif _speed < MIN_TOUCH:
   _warning = "slow"
  elif _climb < -MAX_SINK and _position.y < 7.0:
   _warning = "steep"
  elif _assisting:
   _warning = "assist"
  elif absf(_position.x - X) > 3.75 or absf(_heading) > 0.27:
   _warning = "align"
 elif _position.y + 1.5 * _climb < _clearance(p + track * 1.5) + 3.0 and (_climb <= 0.0 or _position.y > 3.0):
  _warning = "terrain"

# Conservative no-fly volumes for the toy-scale landmarks, not collision
# against the street's navigation mesh. The runway corridor stays clear.
static func _clearance(p: Vector2) -> float:
 if p.distance_squared_to(Vector2(-55, -9)) < 25.0:
  return 12.5
 if p.distance_squared_to(Vector2(-106, -21)) < 25.0:
  return 10.5
 if absf(p.x + 104.0) < 7.0 and absf(p.y + 34.0) < 11.0:
  return 6.0
 if absf(p.x + 111.5) < 5.0 and absf(p.y + 48.0) < 6.0:
  return 4.0
 if absf(p.x + 54.0) < 13.0 and absf(p.y - 49.5) < 6.0:
  return 23.0
 if p.y > 145.0:
  var bridge = (p - Vector2(-75.0, 176.0)).rotated(-deg_to_rad(7.0))
  var u = absf(bridge.x)
  if u < 80.0 and absf(bridge.y) < 8.0:
   if absf(u - 36.0) < 5.0:
    return 32.0
   return 14.0 + 17.0 * pow(minf(u / 36.0, 1.0), 2.0) if u < 36.0 else maxf(11.0, 31.0 - (u - 36.0) * 0.6)
  if p.x > 27.0 and p.x < 88.0 and p.y < 194.0:
   return 43.0
  if p.y < 210.0 and (p.x < -129.0 or p.x > -19.0):
   return 20.0
 if p.y < -103.0 and p.x > -200.0 and p.x < -18.0:
  return lerpf(1.0, 36.0, smoothstep(103.0, 160.0, -p.y))
 if p.x > -18.0 and p.x < 160.0 and p.y < 42.0 and p.y > -104.0:
  return 13.0
 return 0.0
