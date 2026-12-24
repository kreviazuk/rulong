extends RefCounted

# Signal phases
const GREEN: int = 0
const AMBER: int = 1
const CLEAR: int = 2
const WALK: int = 3
const FINISH: int = 4

# Phase timings in seconds and comfortable braking limit in m/s^2
const GREEN_DAY: float = 11.0
const GREEN_NIGHT: float = 16.0
const GREEN_MIN: float = 2.0
const AMBER_TIME: float = 2.0
const CLEAR_MIN: float = 1.1
const WALK_TIME: float = 8.5
const WALK_START_MIN: float = 6.8
const FINISH_TIME: float = 2.5
const COMFORT_DECEL: float = 4.5
const EPS: float = 1e-6

# Public controller state
var phase: int = GREEN
var elapsed: float = 0.0
var pending: bool = false
var cycles: int = 0

# Latest world flags cached from advance for queries
var _occupied: bool = false
var _night: bool = false

# Debounced pedestrian call button, queues once if walk cannot safely start now
func request_walk() -> void:
 if pending:
  return
 if phase == WALK and may_start():
  return
 pending = true

# Vehicle signal aspect: 0 green, 1 amber, 2 red
func light() -> int:
 if phase == GREEN:
  return 0
 if phase == AMBER:
  return 1
 return 2

# Ceil of remaining seconds in the current phase, clamped to >= 0
func remaining() -> float:
 return maxf(_phase_duration() - elapsed,0.0)

func seconds_left() -> int:
 var rem: float = _phase_duration() - elapsed
 if rem <= EPS:
  return 0
 return ceili(rem - EPS)

# Step state machine forward by a physics substep
func advance(dt: float, occupied: bool, people: bool, night: bool) -> void:
 _occupied = occupied
 _night = night
 if dt > 0.0:
  elapsed += dt
 match phase:
  GREEN:
   if elapsed + EPS >= _green_duration():
    phase = AMBER
    elapsed = 0.0
  AMBER:
   if elapsed + EPS >= AMBER_TIME:
    phase = CLEAR
    elapsed = 0.0
  CLEAR:
   if elapsed + EPS >= CLEAR_MIN:
    if occupied:
     # Hold all-red clearance until vehicles leave the crossing
     elapsed = CLEAR_MIN
    else:
     phase = WALK
     elapsed = 0.0
     pending = false
  WALK:
   if elapsed + EPS >= WALK_TIME:
    phase = FINISH
    elapsed = 0.0
  FINISH:
   if elapsed + EPS >= FINISH_TIME:
    if people:
     # Hold vehicle red while pedestrians remain on the crossing
     elapsed = FINISH_TIME
    else:
     phase = GREEN
     elapsed = 0.0
     cycles += 1

# True only when WALK is active, crossing is clear of vehicles, and >= 6.8s remain
func may_start() -> bool:
 if phase != WALK or _occupied:
  return false
 return WALK_TIME - elapsed + EPS >= WALK_START_MIN

# Signal stop check for vehicles using signed bumper-to-stop-line distance
func must_stop(distance: float, speed: float) -> bool:
 if distance < -0.0001:
  return false
 var aspect: int = light()
 if aspect == 0:
  return false
 if aspect == 2:
  return true
 var v: float = maxf(speed, 0.0)
 var stop_dist: float = (v * v) / (2.0 * COMFORT_DECEL)
 return distance >= stop_dist

func _green_duration() -> float:
 if pending:
  return GREEN_MIN
 if _night:
  return GREEN_NIGHT
 return GREEN_DAY

func _phase_duration() -> float:
 match phase:
  GREEN:
   return _green_duration()
  AMBER:
   return AMBER_TIME
  CLEAR:
   return CLEAR_MIN
  WALK:
   return WALK_TIME
  FINISH:
   return FINISH_TIME
 return 0.0
