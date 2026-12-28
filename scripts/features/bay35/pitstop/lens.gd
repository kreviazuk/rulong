extends RefCounted

# Vehicle space: -Z is forward. The handedness of a wheel never comes
# from its screen X, including when the player crosses the nose or tail.
const OPENING = -2.18
const INCLINE = 0.32
const SIDE = [-1., 1., -1., 1.]
const FACE = 0.15
const INVALID = Vector2(-9999., -9999.)

var yaw := OPENING
var pitch := INCLINE
var zoom := 1.
var wide := true
var _goal := OPENING
var _tilt := INCLINE
var _near := 0.
var _focus := Vector3.ZERO
var _camera: Camera3D
var _stage
var _area := Rect2()
var _pixels := Vector2.ONE

func attach(cam: Camera3D, stage):
 _camera = cam
 _stage = stage
 cam.set_perspective(37., 0.055, 48.)

func reset():
 yaw = OPENING
 pitch = INCLINE
 zoom = 1.
 wide = true
 _goal = yaw
 _tilt = pitch
 _focus = Vector3.ZERO
 _near = 0.

func resize(area: Rect2, pixels: Vector2i):
 _area = area
 _pixels = Vector2(pixels)

func frame(i: int, detail: bool):
 wide = not detail
 zoom = 1.
 _tilt = 0.135 if detail else INCLINE
 if i < 0:
  _goal = OPENING
 else:
  var side: float = SIDE[i]
  _goal = side * (PI * 0.5 + (0.5 if detail else 0.23) * (1. if i < 2 else -1.))

func orbit(delta: Vector2, i: int):
 yaw = wrapf(yaw - TAU * delta.x / _area.size.x, -PI, PI)
 if not wide and i >= 0:
  yaw = clampf(yaw, SIDE[i] * PI * 0.5 - 0.74, SIDE[i] * PI * 0.5 + 0.74)
 _goal = yaw
 pitch = clampf(pitch + delta.y * 1.55 / _area.size.y, 0.045 if not wide else 0.13, 0.52 if not wide else 0.78)
 _tilt = pitch

func update(dt: float, i: int, lift: float, reduced: bool):
 if not is_instance_valid(_camera): return
 var turn := 1. - exp(-9. * dt)
 var slide := 1. - exp(-8. * dt)
 if reduced and dt > 0.:
  turn = 1.
  slide = 1.
 yaw = wrapf(lerp_angle(yaw, _goal, turn), -PI, PI)
 pitch = lerpf(pitch, _tilt, turn)
 var near := not wide and i >= 0
 # Pull out around the body before crossing to the opposite axle. The
 # wheel stays visible when the player switches sides from a close-up.
 var reach := 1. if near else 0.
 if near: reach *= 1. - smoothstep(0.2, 1.5, absf(angle_difference(yaw, _goal)))
 _near = lerpf(_near, reach, slide)
 var focus := Vector3(0., 0.73 + 0.65 * lift, 0.)
 var target := focus
 if near:
  target = _stage.wheel_pos(i) + Vector3(SIDE[i] * FACE, 0., 0.)
 if _focus == Vector3.ZERO:
  _focus = target
 _focus = _focus.lerp(target, slide)
 var subject := focus.lerp(_focus, _near)
 var ratio := _area.size.x / _area.size.y
 # Expand the vertical field of view on 4:3 screens. Pulling the
 # camera back instead can cross a wall in the workshop.
 var extent := lerpf(maxf(1., 1.24 / ratio), maxf(1., 1.02 / ratio), _near)
 _camera.fov = rad_to_deg(2. * atan(tan(deg_to_rad(18.5)) * extent))
 var distance := lerpf(6.74, 2.18, _near) / zoom
 var arm := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
 _camera.position = subject + arm * distance
 _camera.look_at(subject)

func _rim(i: int) -> Vector3:
 return _stage.wheel_pos(i) + Vector3(SIDE[i] * FACE, 0., 0.)

func screen(i: int) -> Vector2:
 if not is_instance_valid(_camera) or i < 0 or i >= 4: return INVALID
 var hub := _rim(i)
 if _camera.is_position_behind(hub): return INVALID
 return _area.position + _camera.unproject_position(hub) * _area.size / _pixels

func visible(i: int) -> bool:
 if not is_instance_valid(_camera) or i < 0 or i >= 4: return false
 return _camera.position.x * SIDE[i] > absf(_rim(i).x) + 0.06 and _area.has_point(screen(i))

func radius(i: int) -> float:
 if not visible(i): return 0.
 var top := _camera.unproject_position(_rim(i) + _camera.global_basis.y * 0.425)
 return screen(i).distance_to(_area.position + top * _area.size / _pixels)

func pick(p: Vector2) -> int:
 if not _area.has_point(p): return -1
 var best := 1.
 var hit := -1
 for i in 4:
  if not visible(i): continue
  var r := radius(i)
  var face := absf((_camera.position - _rim(i)).normalized().x)
  var delta := p - screen(i)
  var axes := Vector2(maxf(26., r * face + 9.), maxf(26., r + 6.))
  var d := (delta / axes).length_squared()
  if d <= best:
   best = d
   hit = i
 return hit

func hand(p: Vector2, i: int) -> Vector3:
 if not visible(i) or not _area.has_point(p): return Vector3.INF
 # Keep a dragged part on a plane parallel to the glass just ahead of the
 # hub. The same projection is used at both aspect ratios and every LOD.
 var depth := (_rim(i) - _camera.position).dot(-_camera.global_basis.z) - 0.27
 return _camera.project_position((p - _area.position) * _pixels / _area.size, maxf(0.45, depth))

func detach():
 _camera = null
 _stage = null
