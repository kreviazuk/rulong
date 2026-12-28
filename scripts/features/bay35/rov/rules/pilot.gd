extends RefCounted

# Local metres only. The convention is clockwise heading from north (-Z).
const LAUNCH := Vector3(0, 1.15, 7)
const ARM := 1.55
const DROP := 0.60
const CAPACITY := 3
const HULL := Vector3(0.57, 0.40, 0.57)
const MINIMUM := Vector3(-12, 0.68, -12)
const MAXIMUM := Vector3(12, 4.8, 12)
const TARGETS := [
 {"id": "case", "pos": Vector3(0, 0.55, 0), "zone": 0},
 {"id": "camera", "pos": Vector3(2.8, 0.38, -2.6), "zone": 0},
 {"id": "radio", "pos": Vector3(-6, 0.85, 1.8), "zone": 1},
 {"id": "lamp", "pos": Vector3(-8, 0.43, -4.8), "zone": 1},
 {"id": "compass", "pos": Vector3(6, 0.36, 2.5), "zone": 2},
 {"id": "bottle", "pos": Vector3(8, 0.68, -5), "zone": 2}
]

# The renderer and the hull/arm tests all use these same physical objects.
func _terrain() -> Array:
 return [
  {"kind": "beam", "box": AABB(Vector3(-2, 1.8, -0.28), Vector3(4, 0.45, 0.56))},
  {"kind": "post", "box": AABB(Vector3(-2, 0, -0.28), Vector3(0.36, 1.8, 0.56))},
  {"kind": "post", "box": AABB(Vector3(1.64, 0, -0.28), Vector3(0.36, 1.8, 0.56))},
  {"kind": "hull", "box": AABB(Vector3(-1.45, 0, 3.9), Vector3(2.3, 2.45, 0.35))},
  {"kind": "hull", "box": AABB(Vector3(-3.5, 0, -5.1), Vector3(5.1, 2.3, 0.5))},
  {"kind": "hull", "box": AABB(Vector3(3.85, 0, -4.1), Vector3(0.5, 1.5, 2.6))},
  {"kind": "reef", "box": AABB(Vector3(-8.7, 0, 0.5), Vector3(1.55, 2.6, 2.3))},
  {"kind": "reef", "box": AABB(Vector3(-5.4, 0, -2.5), Vector3(1.8, 1.7, 2.6))},
  {"kind": "reef", "box": AABB(Vector3(-10.6, 0, -6.4), Vector3(1.5, 3.2, 3.3))},
  {"kind": "reef", "box": AABB(Vector3(6.3, 0, -7.6), Vector3(3.5, 1.1, 1.2))},
  {"kind": "shelf", "box": AABB(Vector3(-0.55, 0, -0.46), Vector3(1.1, 0.25, 0.92))},
  {"kind": "shelf", "box": AABB(Vector3(-6.46, 0, 1.37), Vector3(0.92, 0.55, 0.86))},
  {"kind": "shelf", "box": AABB(Vector3(7.55, 0, -5.43), Vector3(0.9, 0.38, 0.86))}
 ]

func begin() -> Dictionary:
 return {
  "pos": LAUNCH, "vel": Vector3.ZERO, "yaw": 0.0, "spin": 0.0, "hold": false,
  "current": _water(LAUNCH, 0.0), "elapsed": 0.0, "battery": 100.0, "cargo": [],
  "targets": TARGETS.duplicate(true), "obstacles": _terrain(), "zone": 0,
  "fish": _patrol(0.0), "echoes": [], "focus": "case", "contact": false
 }

# Time-dependent water, weaker behind the reef, strongest in the grass channel.
func _water(p: Vector3, t: float) -> Vector3:
 var flow := 0.28 + 0.10 * smoothstep(2.0, 6.0, p.x) - 0.12 * smoothstep(3.0, 7.0, -p.x)
 return Vector3(flow + 0.035 * sin(0.6 * t + p.z), 0, 0.07 * sin(0.8 * t + p.x))

func _patrol(t: float) -> Vector3:
 return Vector3(4.60 - 1.65 * cos(t * 0.83), 0.60 + 0.15 * sin(t * 1.8), 3.0 + 0.56 * sin(t * 0.83))

func _forward(yaw: float) -> Vector3:
 return Vector3(sin(yaw), 0, -cos(yaw))

func step(s: Dictionary, dt: float, axes: Vector4) -> void:
 # Bound the travel of each step well below the narrowest wreck plate.
 s.contact = false
 while dt > 0.000001 and s.battery > 5.0:
  var delta := minf(dt, 1.0 / 60.0)
  _advance(s, delta, axes)
  dt -= delta

func _advance(s: Dictionary, dt: float, axes: Vector4) -> void:
 s.elapsed += dt
 s.fish = _patrol(s.elapsed)
 s.current = _water(s.pos, s.elapsed)
 var load_factor: float = 1.0 + 0.12 * s.cargo.size()
 var response := 1.0 - exp(-dt * (12.0 if s.hold else 4.1) / load_factor)
 var turn := clampf(axes.w, -1.0, 1.0)
 s.spin = lerpf(s.spin, turn * (1.12 if s.hold else 1.68), response)
 s.yaw = wrapf(s.yaw + dt * s.spin, -PI, PI)
 var front := _forward(s.yaw)
 var plane := (front * axes.z + front.cross(Vector3.UP) * axes.x).limit_length()
 var lift := clampf(axes.y, -1.0, 1.0)
 var goal: Vector3 = (plane * (1.65 if s.hold else 2.75) + Vector3.UP * lift * 1.28) / load_factor
 if not s.hold:
  # Empty the boat is slightly buoyant. Each recovery throws off its trim.
  goal += s.current
  goal.y += 0.032 - 0.025 * s.cargo.size()
 s.vel = s.vel.lerp(goal, response)
 # No drift remains once the station-keeping controller has braked.
 if s.hold and goal.is_zero_approx() and s.vel.length_squared() < 0.000001:
  s.vel = Vector3.ZERO
 _move(s, dt)
 s.zone = 1 if s.pos.x <= -4 else (2 if s.pos.x >= 4 else 0)
 var demand := plane.length_squared() + absf(lift) + 0.35 * absf(turn)
 var trim: float = 0.07 + s.current.length_squared() if s.hold else 0.0
 s.battery = maxf(0.0, s.battery - (0.20 + (0.45 * demand + trim) * load_factor) * dt)

# Resolve each component separately to slide along a timber while steering out.
func _move(s: Dictionary, dt: float) -> void:
 var p: Vector3 = s.pos
 var v: Vector3 = s.vel
 for axis in 3:
  if is_zero_approx(v[axis]): continue
  var next := p
  next[axis] += dt * v[axis]
  var edge := clampf(next[axis], MINIMUM[axis], MAXIMUM[axis])
  if edge != next[axis]:
   next[axis] = edge
   v[axis] = 0.0
   s.contact = true
  var body := AABB(next - HULL, HULL * 2.0)
  for obj in s.obstacles:
   if not body.intersects(obj.box): continue
   next = p
   v[axis] = 0.0
   s.contact = true
   break
  p = next
 s.pos = p
 s.vel = v

func _target(s: Dictionary, id: String) -> Dictionary:
 for item in s.targets:
  if item.id == id: return item
 return {}

func scan(s: Dictionary) -> Array:
 # Two strongest distant returns plus every near-field contact. The sonar
 # sees around wreckage, whereas neither the vehicle nor the jaws can.
 var signals := []
 for item in s.targets:
  if item.id in s.cargo: continue
  signals.append({"id": item.id, "distance": s.pos.distance_to(item.pos)})
 signals.sort_custom(func(a, b): return a.distance < b.distance)
 s.echoes.clear()
 for hit in signals:
  if hit.distance <= 7.8 or s.echoes.size() < 2: s.echoes.append(hit.id)
 s.focus = s.echoes.front() if not s.echoes.is_empty() else ""
 s.battery = maxf(s.battery - 0.55, 0.0)
 return s.echoes

func bearing(s: Dictionary, id: String) -> Dictionary:
 var item := _target(s, id)
 if item.is_empty(): return {}
 var delta: Vector3 = item.pos - s.pos
 var tip := _forward(s.yaw) * ARM + Vector3.DOWN * DROP
 return {
  "distance": delta.length(), "angle": angle_difference(s.yaw, atan2(delta.x, -delta.z)),
  "dy": delta.y + DROP, "reach": delta.distance_to(tip)
 }

func blocked(s: Dictionary, a: Vector3, b: Vector3) -> bool:
 for obj in s.obstacles:
  var box: AABB = obj.box
  if box.grow(0.06).intersects_segment(a, b) != null: return true
 return false

func check(s: Dictionary, id: String) -> String:
 if id in s.cargo: return "duplicate"
 if s.cargo.size() >= CAPACITY: return "full"
 var item := _target(s, id)
 if item.is_empty() or not id in s.echoes: return "scan"
 if blocked(s, s.pos, item.pos): return "blocked"
 var b := bearing(s, id)
 if b.distance > 2.22: return "far"
 if absf(b.angle) > deg_to_rad(18.0): return "aim"
 if absf(b.dy) > 0.36: return "depth"
 if b.reach > 0.50: return "far"
 var tip: Vector3 = s.pos + _forward(s.yaw) * ARM + Vector3.DOWN * DROP
 if blocked(s, s.pos, tip): return "blocked"
 var nearest := Geometry3D.get_closest_point_to_segment(s.fish, s.pos, item.pos)
 if nearest.distance_to(s.fish) < 0.48 or tip.distance_to(s.fish) < 0.48: return "fish"
 # The target is stationary, but yaw can swing the jaws even at zero surge.
 if s.vel.length() > 0.20 or absf(s.spin) * ARM > 0.20: return "fast"
 return "ok"

func collect(s: Dictionary, id: String) -> String:
 var result := check(s, id)
 if result == "ok":
  s.cargo.append(id)
  s.echoes.erase(id)
  s.battery = maxf(0.0, s.battery - 1.2)
 return result
