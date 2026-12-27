extends RefCounted

# Coast X/Z metres. Each forecast is the drift of a continuous vent, including
# the heat still in the envelope, the climb we have to arrest and the flare.
const START := Vector2(-63, -60)
const LIMIT := 24.0
const CEILING := 36.0
const STEP := 1.0 / 60.0
const RETURN_TIME := 2.4
const APPROACH := 16.0
const NEUTRAL := 0.4
const FIELDS := [
 [Vector2(0.12, 1.72), Vector2(-0.86, 0.60), Vector2(1.3, -2.85)],
 [Vector2(-0.68, 1.56), Vector2(0.96, 0.39), Vector2(-1.45, -2.28)],
 [Vector2(0.75, 1.44), Vector2(-1.05, -0.45), Vector2(0.46, 2.8)]
]
const TRAILS := [
 ["lighthouse", "bridge", "pier"],
 ["tower", "wheel", "lighthouse"],
 ["pier", "tower", "bridge"]
]

var pad := Vector2(-63, -50.5)
var radius := 4.5
var pos := START
var altitude := 0.0
var speed := 0.0
var heat := 0.0
var wind := Vector2.ZERO
var forecast := START
var layers: Array[Vector2] = []
var layer := 0
var targets: Array = []
var misses := 0
var rescues := 0
var landed := false
var recovering := false
var _elapsed := 0.0
var _from := START
var _height := 0.0
var _gate := START
var _remainder := 0.0

func reset(index: int) -> void:
 var route := posmod(index, FIELDS.size())
 layers.assign(FIELDS[route])
 targets = TRAILS[route].duplicate()
 pos = START
 altitude = 0.0
 speed = 0.0
 heat = 0.0
 wind = layers[0]
 layer = 0
 forecast = START
 misses = 0
 rescues = 0
 landed = false
 recovering = false
 _remainder = 0.0
 # Return upwind, never shift the target or warp onto the lawn.
 _gate = pad - _drift(Vector3(APPROACH, 0, NEUTRAL))

func _wind(y: float) -> Vector2:
 var low := layers[0].lerp(layers[1], smoothstep(12.0, 14.0, y))
 return low.lerp(layers[2], smoothstep(22.0, 24.0, y))

# x = height, y = vertical speed, z = heat. A burst of hot air lingers after
# the burner is closed. Venting takes precedence if both valves are held.
func _lift(v: Vector3, dt: float, burn: bool, vent: bool, top: float) -> Vector3:
 var goal := 0.0 if vent else (1.0 if burn else NEUTRAL)
 v.z = move_toward(v.z, goal, dt * (1.05 if vent else (0.77 if burn else 0.38)))
 var rate := 9.5 * v.z - 4.4
 v.y = lerpf(v.y, rate, 1.0 - exp(-2.1 * dt))
 # A final cushion of warm air slows the basket over the grass.
 v.y = maxf(v.y, -1.1 - v.x * 0.94)
 v.x = clampf(v.x + v.y * dt, 0.0, top)
 if v.x == top or v.x == 0.0:
  v.y = 0.0
 return v

func _drift(v: Vector3) -> Vector2:
 var drift := Vector2.ZERO
 # Coarser than the controller, but identical dynamics. A complete descent
 # from the ceiling, even at full heat, takes less than twelve seconds.
 const DT := 1.0 / 24.0
 for i in 300:
  if v.x <= 0.0: break
  v = _lift(v, DT, false, true, CEILING)
  drift += _wind(v.x) * DT
 return drift

func _recover(outside: bool) -> void:
 if outside:
  rescues += 1
 else:
  misses += 1
 _from = pos
 _height = altitude
 _elapsed = 0.0
 recovering = true

func _return(dt: float) -> void:
 _elapsed += dt
 var t := minf(1.0, _elapsed / RETURN_TIME)
 var a := smoothstep(0.0, 1.0, t)
 # Regain height before crossing the beach, then ease into the approach.
 var height := lerpf(_height, APPROACH, a) + maxf(0.0, APPROACH - _height) * 0.27 * sin(PI * t) ** 2
 speed = (height - altitude) / dt
 altitude = height
 pos = _from.lerp(_gate, smoothstep(0.12, 1.0, t))
 heat = lerpf(0.95, NEUTRAL, a)
 if t >= 1.0:
  recovering = false
  speed = 0.0

func _advance(burn: bool, vent: bool, phase: String) -> void:
 if recovering:
  _return(STEP)
  return
 var tether := phase == "tether"
 var floor_y := 14.0 if phase == "hunt" else (6.0 if phase == "free" else 0.0)
 var v := _lift(Vector3(altitude, speed, heat), STEP, burn, vent, 9.0 if tether else CEILING)
 # The safety burner keeps sightseeing clear of trees, without a jump when
 # switching tasks below the new height floor.
 if v.x < floor_y:
  v.x = minf(floor_y, altitude + maxf(2.7, v.y) * STEP)
  v.y = (v.x - altitude) / STEP
  v.z = maxf(v.z, NEUTRAL)
 altitude = v.x
 speed = v.y
 heat = v.z
 if tether: return
 pos += _wind(altitude) * STEP
 if pos.distance_to(START) >= LIMIT:
  pos = START + (pos - START).limit_length(LIMIT)
  _recover(true)
 elif phase == "land" and altitude <= 1.8 and speed <= 0.0:
  # Never touch down at sea. Abort before the basket reaches the surface.
  if (pos + _drift(v)).distance_to(pad) > radius:
   _recover(false)
  elif altitude <= 0.0:
   landed = true

func step(dt: float, burn: bool, vent: bool, phase: String) -> void:
 if landed or not is_finite(dt) or dt <= 0.0 or phase not in ["tether", "free", "hunt", "land"]:
  return
 _remainder += dt
 while _remainder + 1e-9 >= STEP and not landed:
  _remainder -= STEP
  _advance(burn, vent, phase)
 layer = 0 if altitude < 13.0 else (1 if altitude < 23.0 else 2)
 wind = _wind(altitude)
 forecast = pos + _drift(Vector3(altitude, speed, heat))
