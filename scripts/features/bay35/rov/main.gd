extends RefCounted

# A single deployment, hosted over the existing beach menu. The game owns
# navigation, the slot and the audio device. Our coordinates never leave s.
const Pilot = preload("rules/pilot.gd")
const Ocean = preload("art/ocean.gd")
const Hud = preload("feedback/panel.gd")
const MODES = ["chase", "cockpit", "arm"]
const ARM_SECONDS := 2.2
const CHECK_HEIGHT := 4.65
const RECALL_HEIGHT := 5.4
const NO_MARK := Vector2(-1, -1)

var pilot = Pilot.new()
var panel = Hud.new()
var ocean
var vp: SubViewport
var s := {}
var closed := true
var leaving: bool:
 get: return closed
var paused: bool:
 get: return s.get("paused", false)

var _game
var _street
var _saved_views := []
var _wake_street := false
var _background := false
var _speak := Callable()
var _silence := Callable()
var _manual_pause := false
var _return_from := Vector3.ZERO
var _clearance := Vector3.ZERO
var _note_time := 0.0

static func entry_label(g) -> String:
 return Hud.entry_label(g.language.chinese)

func start(_h):
 release()
 closed = false
 _brief("case", false)

func choose_radio():
 if not closed and s.get("phase")=="check":_brief("radio",s.muted)

func _brief(mission: String, muted: bool):
 panel.reset()
 s = pilot.begin()
 s.merge({
  "phase":"check", "diagnostics":[], "phase_time":0.0, "time":0.0, "duration":0.0,
  "meters":0.0, "misses":0, "scans":0, "trail":[], "mission":mission,
  "arm":0.0, "caught":"", "view":"chase", "ping":99.0, "note":"",
  "ready":"scan", "occluded":false, "aim":{}, "sonar":[], "marker":NO_MARK,
  "axes":Vector4.ZERO, "low":false, "paused":false, "chinese":false,
  "muted":muted, "reduced":false, "quality":1, "size":Vector2.ZERO, "margin":20.0
 })
 s.pos.y = CHECK_HEIGHT
 s.focus = mission
 _note_time = 0.0
 _manual_pause = false

func mount(h, g):
 if closed: start(h)
 if _game != null: _unmount()
 _game = g
 # Test hosts may supply a silent recorder. Never fall back to a device
 # during smoke runs; an integrated manual session can use the normal voice.
 if h is Object and h.has_method("speak"):
  _speak = Callable(h, "speak")
 elif not g.testing:
  _speak = g.speak
 if h is Object and h.has_method("stop_speech"):
  _silence = Callable(h, "stop_speech")
 g.clear_inputs()
 _mount_world()

func _mount_world():
 var f = _game.venues.coast
 if not f.active or not is_instance_valid(f.stage):
  back()
  return
 _street = f.stage
 for v in [_street.viewport, _street.reflection, _game.venues.pastimes.stage.view]:
  if is_instance_valid(v):
   _saved_views.append([v, v.render_target_update_mode])
   v.render_target_update_mode = SubViewport.UPDATE_DISABLED
 _wake_street = f.integrated and not f.outdoors._paused
 if _wake_street: f.outdoors.suspend()
 s.quality = clampi(f.quality, 0, 2)
 s.reduced = f.reduced_motion
 vp = SubViewport.new()
 vp.name = "WhiteSandROV"
 vp.own_world_3d = true
 vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][s.quality]
 _game.add_child(vp)
 _resize()
 ocean = Ocean.new()
 ocean.build(vp, s, s.quality)
 _preflight()
 _freeze()
 _sync(0.0)

func _preflight():
 # Exercise the real sonar on a test signal without revealing any target
 # or deducting power. A failed actuator must not launch a broken dive.
 var probe = pilot.begin()
 var rig = ocean.sub
 s.diagnostics = [
  s.battery > 5.0 and rig.wheels.size() == 2,
  pilot.scan(probe).size() >= 2 and vp.get_camera_3d() == ocean.camera,
  is_instance_valid(rig.wrist) and rig.fingers.size() == 2 and rig.samples.size() == s.targets.size()
 ]

func _resize():
 panel.reset()
 s.size = _game.get_viewport().get_visible_rect().size
 s.margin = maxf(14.0, _game.margin)
 var budget: float = [540000.0, 1250000.0, 1936000.0][s.quality]
 var scale := sqrt(budget / maxf(1.0, s.size.x * s.size.y))
 vp.size = Vector2i((s.size * scale).round()).maxi(2)

func _freeze():
 if is_instance_valid(vp):
  vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if closed or paused else SubViewport.UPDATE_ALWAYS

func _pause_state():
 panel.reset()
 s.axes = Vector4.ZERO
 s.paused = _manual_pause or _background
 if s.paused and _silence.is_valid(): _silence.call()
 _freeze()
 panel.layout(s)

func suspend():
 if closed: return
 _background = true
 _pause_state()

func resume():
 if closed: return
 _background = false
 if is_instance_valid(_game) and _game.venues.coast.integrated:
  _game.venues.coast.outdoors.suspend()
 _pause_state()

func _remove_world():
 ocean = null
 if is_instance_valid(vp):
  vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
  vp.queue_free()
 vp = null
 for record in _saved_views:
  if is_instance_valid(record[0]) and not record[0].is_queued_for_deletion():
   record[0].render_target_update_mode = record[1]
 _saved_views.clear()
 if is_instance_valid(_game):
  var f = _game.venues.coast
  if _wake_street and f.active and f.stage == _street: f.outdoors.resume()
  _game.clear_inputs()
 _wake_street = false
 _street = null

func _unmount():
 _remove_world()
 _game = null
 if _silence.is_valid(): _silence.call()
 _speak = Callable()
 _silence = Callable()

func release():
 closed = true
 panel.reset()
 _unmount()
 s.clear()
 _manual_pause = false
 _background = false

func back():
 if closed: return
 closed = true
 panel.reset()
 _freeze()

func tick(_h, dt):
 if closed or paused or not is_instance_valid(_game): return
 if not is_finite(dt) or dt < 0.0: return
 var f = _game.venues.coast
 if not f.active or not is_instance_valid(f.stage):
  back()
  return
 if f.stage != _street or f.quality != s.quality:
  _remove_world()
  _mount_world()
 if s.size != _game.get_viewport().get_visible_rect().size: _resize()
 dt = minf(dt, 0.25)
 s.time += dt
 s.phase_time += dt
 s.ping += dt
 _note_time -= dt
 if _note_time <= 0.0: s.note = ""
 match s.phase:
  "descend":
   s.pos.y = lerpf(CHECK_HEIGHT, Pilot.LAUNCH.y, smoothstep(0.0, 2.0, s.phase_time))
   if s.phase_time >= 2.0:
    _phase("dive")
    s.trail.append(s.pos)
  "dive":
   s.duration += dt
   if s.arm > 0.0:
    _grapple(dt)
   else:
    var last: Vector3 = s.pos
    s.axes = panel.axes()
    pilot.step(s, dt, s.axes)
    s.meters += s.pos.distance_to(last)
    if s.trail.back().distance_to(s.pos) >= 0.24:
     s.trail.append(s.pos)
     # Bound memory across long low-thrust deployments without losing launch.
     if s.trail.size() > 512: s.trail = s.trail.slice(0, s.trail.size(), 2)
    if s.battery <= 5.0: _recall(true)
  "return":
   var t: float = s.phase_time / 2.4
   var delay := 0.30 if _clearance != _return_from else 0.0
   if t < delay:
    s.pos = _return_from.lerp(_clearance, smoothstep(0.0, delay, t))
   else:
    s.pos = _clearance
    s.pos.y = lerpf(_clearance.y, RECALL_HEIGHT, smoothstep(delay, 1.0, t))
   if t >= 1.0: _phase("report")
 _sync(dt)

func _phase(next: String):
 panel.reset()
 s.phase = next
 s.phase_time = 0.0
 s.axes = Vector4.ZERO
 s.note = ""

func _recall(emergency: bool):
 s.low = emergency
 s.view = "chase"
 s.vel = Vector3.ZERO
 s.spin = 0.0
 s.trail.append(s.pos)
 _return_from = s.pos
 _clearance = _return_from
 # Slide out from underneath the crossbeam before lifting the vehicle.
 for obstacle in s.obstacles:
  if obstacle.kind != "beam": continue
  var box: AABB = obstacle.box
  if s.pos.y >= box.position.y: continue
  var channel := box.grow(Pilot.HULL.z + 0.03)
  if s.pos.x <= channel.position.x or s.pos.x >= channel.end.x: continue
  if s.pos.z > channel.position.z and s.pos.z < channel.end.z:
   _clearance.z = channel.position.z if s.pos.z < box.get_center().z else channel.end.z
 _phase("return")

func _grab():
 var result: String = pilot.check(s, s.focus)
 if result != "ok":
  _note(result)
  s.misses += 1
  return
 # Hold the frame of reference until the arm is safely back inside.
 s.vel = Vector3.ZERO
 s.spin = 0.0
 s.axes = Vector4.ZERO
 s.arm = 0.00001
 s.note = ""
 panel.reset()

func _grapple(dt: float):
 var before: float = s.arm
 s.arm = minf(1.0, before + dt / ARM_SECONDS)
 if before < 0.45 and s.arm >= 0.45:
  var result: String = pilot.collect(s, s.focus)
  if result == "ok": s.caught = s.focus
  else:
   s.misses += 1
   _note(result)
 if s.arm >= 1.0:
  s.arm = 0.0
  if not s.caught.is_empty():
   s.focus = "" if s.echoes.is_empty() else s.echoes[0]
   _note("saved")
   s.caught = ""
  if s.battery <= 5.0: _recall(true)

func _sync(dt: float):
 if not is_instance_valid(vp) or closed: return
 s.chinese = _game.language.chinese
 s.reduced = _game.venues.coast.reduced_motion
 ocean.sync(s, dt)
 s.marker = NO_MARK
 s.aim = {}
 s.occluded = false
 s.sonar.clear()
 if s.phase == "dive":
  for id in s.echoes:
   var hit: Dictionary = pilot.bearing(s, id)
   hit.id = id
   s.sonar.append(hit)
   if id != s.focus: continue
   s.aim = hit
   for item in s.targets:
    if item.id == id:
     s.occluded = pilot.blocked(s, s.pos, item.pos)
     s.marker = ocean.project(item.pos)
     break
  s.ready = pilot.check(s, s.focus)
 panel.layout(s)

func draw(h):
 if closed or not is_instance_valid(vp): return
 h.ui.draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, s.size), false)
 panel.draw(h.ui, s)

func _note(key: String):
 s.note = key
 _note_time = 2.0

func _repeat():
 if not s.muted and _speak.is_valid():
  var english: String = panel.line(s)
  if not english.is_empty(): _speak.call(english)

func action(id: String):
 if closed or _background or not is_instance_valid(_game): return
 if id == "rov:exit":
  back()
  return
 if id == "rov:pause":
  _manual_pause = not _manual_pause
  _pause_state()
  return
 if paused and id != "rov:language": return
 match id:
  "rov:language": _game.toggle_language()
  "rov:mute":
   s.muted = not s.muted
   if s.muted and _silence.is_valid(): _silence.call()
  "rov:repeat":
   _note("repeat")
   _repeat()
  "rov:mission":
   if s.phase == "check":
    for i in s.targets.size():
     if s.targets[i].id == s.mission:
      s.mission = s.targets[(i+1) % s.targets.size()].id
      s.focus = s.mission
      break
  "rov:launch":
   if s.phase == "check" and s.diagnostics.size() == 3 and not false in s.diagnostics:
    _phase("descend")
  "rov:retry":
   if s.phase == "report":
    var quality: int = s.quality
    _brief(s.mission, s.muted)
    s.quality = quality
    _resize()
    _preflight()
  _:
   if s.phase != "dive": return
   if id == "rov:view":
    s.view = MODES[(MODES.find(s.view) + 1) % MODES.size()]
   elif s.arm > 0.0: _note("busy")
   else: _pilot_action(id)
 _sync(0.0)

func _pilot_action(id: String):
 match id:
  "rov:hold":
   s.hold = not s.hold
   _note("hold" if s.hold else "drift")
  "rov:scan":
   pilot.scan(s)
   s.scans += 1
   s.ping = 0.0
   if s.battery <= 5.0:
    _recall(true)
    return
   _note("scan" if not s.echoes.is_empty() else "empty")
   _sync(0.0)
   _repeat()
  "rov:next":
   if not s.echoes.is_empty():
    s.focus = s.echoes[(s.echoes.find(s.focus) + 1) % s.echoes.size()]
    s.note = ""
   else: _note("scan")
  "rov:grab": _grab()
  "rov:return": _recall(false)

func _dispatch():
 while not panel.actions.is_empty() and not closed:
  action(panel.actions.pop_front())

func capture_input(_g, _f, e) -> bool:
 if closed: return false
 if _background: return true
 var point: Vector2 = e.position if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse else Vector2.ZERO
 panel.capture(e, point)
 _dispatch()
 return true

func input(_h, kind, p):
 if closed or _background: return
 if kind == "cancel":
  panel.reset()
  return
 panel.tap(kind, p)
 _dispatch()
