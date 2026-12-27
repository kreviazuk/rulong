extends RefCounted

# Temporary activity at Flower Island Park. The host owns input dispatch and
# the return to the park. No Desk key, camera permissions or career writes.
const Flight = preload("rules/flight.gd")
const Scene = preload("art/scene.gd")
const Lens = preload("lens.gd")
const Controls = preload("feedback/controls.gd")
const Hud = preload("feedback/hud.gd")
const MARKS = Lens.MARKS
const INFLATE_SECONDS = 1.5
const FLIGHT_PHASES = ["tether", "free", "hunt", "land"]

var flight = Flight.new()
var field := Rect2(0, 0, 1000, 500)
var hot := {}
var leaving := false
var paused := false
var phase := "board"
var dusk := false
var route := 0
var reduced := false
var aiming := false
var close := false
var hint := false
var found := []
var photos := []
var wrong := 0
var peak := 0.0
var yaw := 0.0
var pitch := 0.0
var focus := ""
var event := ""
var inflation := 1.0
var viewport: SubViewport
var camera: Camera3D
var burn: bool:
 get: return _controls.burn and not vent
var vent: bool:
 get: return _controls.vent
var target: String:
 get: return flight.targets[found.size()] if phase == "hunt" else ""
var aim_delta: Vector2:
 get:
  if target.is_empty(): return Vector2.ZERO
  var bearing := angles(target)
  return Vector2(angle_difference(yaw, bearing.x), bearing.y - pitch)
var frame_radius: float:
 get: return field.size.y * Lens.RING

var _controls = Controls.new()
var _hud = Hud.new()
var _game
var _street
var _scene
var _quality := 1
var _views := []
var _resume_outdoors := false
var _active := false
var _elapsed := 0.0
var _event_time := 0.0
var _orbit := Vector2.ZERO

static func entry_label(g) -> String:
 return Hud.entry_label(g.language.chinese)

func angles(id: String) -> Vector2:
 return Lens.angles(flight, id)

func turn_scale() -> float:
 return (2.35 if aiming else 3.25) / field.size.x

func start(_h):
 release()
 _active = true
 leaving = false
 reduced = false
 dusk = false
 route = 0
 _board()

func _board():
 _controls.clear()
 phase = "board"
 flight.reset(route)
 found.clear()
 photos.clear()
 peak = 0.0
 wrong = 0
 hint = false
 close = false
 aiming = false
 event = ""
 focus = ""
 inflation = 1.0
 yaw = 0.36
 pitch = 0.25
 _elapsed = 0.0

func mount(h, g):
 if not _active: start(h)
 if _game != null: _unmount()
 _game = g
 reduced = g.venues.coast.reduced_motion
 g.clear_inputs()
 _mount_scene()

func _mount_scene():
 var f = _game.venues.coast
 if not f.active or not is_instance_valid(f.stage):
  leaving = true
  return
 _street = f.stage
 for view in [_street.viewport, _street.reflection]:
  if is_instance_valid(view): _views.append([view, view.render_target_update_mode])
 _street.set_rendering(false)
 _resume_outdoors = f.integrated and not f.outdoors._paused
 if _resume_outdoors: f.outdoors.suspend()
 _quality = clampi(f.quality, 0, 2)
 viewport = SubViewport.new()
 viewport.name = "FlowerIslandBalloon"
 viewport.own_world_3d = true
 viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][_quality]
 viewport.mesh_lod_threshold = [3.0, 2.0, 1.5][_quality]
 _game.add_child(viewport)
 _resize()
 _scene = Scene.new()
 viewport.add_child(_scene)
 camera = Camera3D.new()
 camera.set_perspective(43., 0.08, 940.)
 _scene.add_child(camera)
 camera.current = true
 _scene.build(_street, _quality, camera, dusk)
 _freeze()
 _sync()

func _resize():
 field.size = _game.get_viewport().get_visible_rect().size
 var pixels: float = [560000., 1230000., 1944000.][_quality]
 viewport.size = Vector2i((field.size * sqrt(pixels / field.get_area())).round())
 _controls.clear()

func _freeze():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if paused or leaving else SubViewport.UPDATE_ALWAYS

func suspend():
 if not _active: return
 paused = true
 _controls.clear()
 _freeze()

func resume():
 if not _active: return
 paused = false
 if is_instance_valid(_game) and _game.venues.coast.integrated:
  _game.venues.coast.outdoors.suspend()
 _freeze()

func _unmount():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport = null
 camera = null
 _scene = null
 for item in _views:
  if is_instance_valid(item[0]) and not item[0].is_queued_for_deletion():
   item[0].render_target_update_mode = item[1]
 _views.clear()
 if is_instance_valid(_game):
  var f = _game.venues.coast
  if _resume_outdoors and f.active and f.stage == _street: f.outdoors.resume()
  _game.clear_inputs()
 _resume_outdoors = false
 _street = null

func release():
 _active = false
 _controls.clear()
 if _game != null: _unmount()
 _game = null
 hot.clear()
 photos.clear()
 paused = false

func tick(_h, dt):
 if not _active or leaving or paused or not is_instance_valid(_game): return
 if not is_finite(dt) or dt < 0.: return
 var f = _game.venues.coast
 if not f.active or not is_instance_valid(f.stage):
  back()
  return
 if _street != f.stage or _quality != f.quality:
  _unmount()
  _mount_scene()
 if field.size != _game.get_viewport().get_visible_rect().size: _resize()
 dt = minf(dt, 0.25)
 _elapsed += dt
 _event_time -= dt
 if _event_time <= 0.: event = ""
 if phase in FLIGHT_PHASES:
  # Leave time to recognise silhouettes, while allowing the wind and
  # both valves to keep working through the viewfinder.
  inflation = minf(1., _elapsed / INFLATE_SECONDS)
  if inflation >= 1.:
   var rescues: int = flight.rescues
   var misses: int = flight.misses
   flight.step(dt * (0.2 if aiming else 1.0), burn, vent, phase)
   peak = maxf(peak, flight.altitude)
   if flight.rescues > rescues:
    _message("rescue", 2.4)
    if aiming: _aim(false)
   elif flight.misses > misses: _message("miss", 2.4)
   if flight.landed:
    phase = "review"
    _controls.clear()
    event = ""
    yaw = 0.36
    pitch = 0.25
 _sync()

func _sync():
 if not is_instance_valid(viewport): return
 focus = Lens.frame(camera, self)
 var fire: bool = burn or (phase == "tether" and inflation < 1.) or (flight.recovering and flight.speed > 0.)
 _scene.rig.visible = not aiming
 _scene.sync(flight.pos, flight.altitude, inflation, fire, vent, flight.pad, flight.radius,
  _elapsed, reduced, phase in ["tether", "board"])
 hot = _hud.layout(self, _game.margin)

func draw(h):
 if not _active or leaving or not is_instance_valid(viewport): return
 h.ui.draw_texture_rect(viewport.get_texture(), field, false)
 _hud.draw(h.ui, self, _game.language.chinese)

func _message(id: String, seconds := 1.6):
 event = id
 _event_time = seconds

func _aim(enabled: bool):
 aiming = enabled
 if aiming:
  _orbit = Vector2(yaw, pitch)
  pitch = 0.31
 else:
  yaw = _orbit.x
  pitch = _orbit.y

func _snap():
 if focus != target:
  wrong += 1
  _message("empty" if focus.is_empty() else "wrong")
  return
 photos.append(Lens.print_photo(viewport))
 found.append(focus)
 _message("found", 1.1)
 if found.size() == flight.targets.size():
  _aim(false)
  _controls.clear()
  phase = "land"
  hint = false
  yaw = 0.55
  pitch = 0.46

func back():
 if not _active: return
 leaving = true
 _controls.clear()
 _freeze()

func _command(op: String):
 var motion: Vector2 = _controls.take_drag()
 if op.is_empty() and motion == Vector2.ZERO: return
 if phase in FLIGHT_PHASES and motion.is_finite() and motion != Vector2.ZERO:
  yaw = wrapf(yaw + motion.x * turn_scale(), -PI, PI)
  pitch = clampf(pitch + motion.y * turn_scale(), -0.24 if aiming else 0.16, 1.56 if aiming else 0.98)
 if op == "exit":
  back()
  return
 if hot.has(op):
  match op:
   "language": _game.toggle_language()
   "motion": reduced = not reduced
   "close": close = not close
   "hint": hint = not hint
   "dawn", "dusk":
    dusk = op == "dusk"
    _scene.set_dusk(dusk)
   "route":
    route = (route + 1) % Flight.FIELDS.size()
    flight.reset(route)
   "start":
    phase = "tether"
    _elapsed = 0.
    inflation = 0.
    _controls.clear()
   "next":
    if phase == "tether" and flight.altitude >= 5.: phase = "free"
    elif phase == "free" and not flight.recovering:
     close = false
     phase = "hunt"
   "aim":
    if not flight.recovering: _aim(not aiming)
   "snap":
    if aiming and not flight.recovering: _snap()
   "again": _board()
 _sync()

func capture_input(_g, _f, e) -> bool:
 if not _active: return false
 if not paused and not leaving: _command(_controls.capture(hot, e))
 return true

func input(_h, kind, p):
 if not _active or paused or leaving: return
 if kind == "cancel":
  _controls.clear()
  _sync()
 else:
  _command(_controls.touch(hot, kind, p, 0))
