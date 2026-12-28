extends RefCounted

# Host owns the station interaction and stops ordinary walk/input dispatch.
# This layer only owns its own world, passengers, controls and per-shift score.
const Route = preload("route.gd")
const Shift = preload("rules/shift.gd")
const Scene = preload("art/scene.gd")
const Controls = preload("feedback/controls.gd")
const Dashboard = preload("feedback/panel.gd")
const Text = preload("feedback/words.tres")

var shift = Shift.new()
var controls = Controls.new()
var viewport: SubViewport
var field := Rect2()
var hot := {}
var menu := true
var cockpit := false
var paused := false
var leaving := true
var guide := false
var last_line := ""
var replay := 0.
var speaker := Callable()
var stop_speaker := Callable()
var muted := false
var _game
var _street
var _views := []
var _resume_outdoors := false
var _quality := -1
var _scene
var _layer: CanvasLayer
var _canvas: Control
var _hud = Dashboard.new()
var _versions := [0, 0]
var _speaking := false

static func entry_label(g) -> String:
 return Text.line("Sightseeing bus shifts", g.language.chinese)

static func station_label(g) -> String:
 return Text.line("Enter the station", g.language.chinese)

func start(_h):
 release()
 _versions = [0, 0]
 leaving = false
 muted = false
 _select(false, true)

func _select(night: bool, preview := false):
 _stop_line()
 menu = preview
 cockpit = false
 guide = false
 last_line = ""
 controls.clear()
 # The timetable already has the day street mounted. Starting it or
 # repeating the same run only resets the driver and passenger clocks.
 var reuse: bool = is_instance_valid(viewport) and shift.route.night == night
 shift.reset(shift.route if reuse else Route.new(night), _versions[int(night)])
 if not preview: _versions[int(night)] += 1
 if is_instance_valid(viewport) and not reuse: _build()

func mount(h, g):
 if leaving: start(h)
 if is_instance_valid(_game): _unmount()
 _game = g
 var f = g.venues.coast
 if not f.active or not is_instance_valid(f.stage):
  back()
  return
 g.clear_inputs()
 _street = f.stage
 for v in [_street.viewport, _street.reflection]:
  if is_instance_valid(v): _views.append([v, v.render_target_update_mode])
 _street.set_rendering(false)
 _resume_outdoors = f.integrated and not f.outdoors._paused
 if _resume_outdoors: f.outdoors.suspend()
 # The activity is drawn above the host. No outdoor hitboxes or coordinates
 # are changed. The same logical canvas is used by capture_input and draw.
 _layer = CanvasLayer.new()
 _layer.layer = 20
 g.add_child(_layer)
 _canvas = Control.new()
 _canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _layer.add_child(_canvas)
 _canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _canvas.draw.connect(_paint)
 _build()

func _build():
 _drop_scene()
 _quality = clampi(_game.venues.coast.quality, 0, 2)
 viewport = SubViewport.new()
 viewport.name = "BayBus"
 viewport.own_world_3d = true
 viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][_quality]
 viewport.mesh_lod_threshold = [3., 2., 1.5][_quality]
 _game.add_child(viewport)
 _resize()
 _scene = Scene.new()
 _scene.mount(viewport, shift.route, _quality)
 _freeze()
 _sync(0.)

func _resize():
 controls.clear()
 field.size = _game.get_viewport().get_visible_rect().size
 var budget: float = [526000., 1200000., 1944000.][_quality]
 viewport.size = Vector2i((field.size * sqrt(budget / maxf(field.get_area(), 1.))).round())

func _freeze():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if paused or leaving or guide else SubViewport.UPDATE_ALWAYS

func suspend():
 if leaving: return
 paused = true
 controls.clear()
 _stop_line()
 _freeze()

func resume():
 if leaving: return
 paused = false
 if is_instance_valid(_game) and _game.venues.coast.integrated:
  _game.venues.coast.outdoors.suspend()
 _freeze()

func _drop_scene():
 if _scene:
  _scene.release()
  _scene = null
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport = null

func _unmount():
 _stop_line()
 _drop_scene()
 if is_instance_valid(_layer):
  _layer.visible = false
  _layer.queue_free()
 _canvas = null
 _layer = null
 for pair in _views:
  if is_instance_valid(pair[0]) and not pair[0].is_queued_for_deletion():
   pair[0].render_target_update_mode = pair[1]
 _views.clear()
 if is_instance_valid(_game):
  var f = _game.venues.coast
  if _resume_outdoors and f.active and f.stage == _street: f.outdoors.resume()
  _game.clear_inputs()
 _resume_outdoors = false
 _street = null
 _game = null

func release():
 leaving = true
 paused = false
 guide = false
 controls.clear()
 hot.clear()
 _unmount()
 speaker = Callable()
 stop_speaker = Callable()

func back() -> bool:
 if leaving: return false
 if guide:
  _command("bus:map")
  return true
 leaving = true
 controls.clear()
 _stop_line()
 _freeze()
 return true

func tick(_h, dt):
 if paused or leaving or not is_instance_valid(viewport): return
 if not is_finite(dt) or dt < 0.: return
 var f = _game.venues.coast
 if not f.active or not is_instance_valid(f.stage) or f.stage != _street:
  guide = false
  back()
  return
 if _quality != f.quality: _build()
 if field.size != _game.get_viewport().get_visible_rect().size: _resize()
 dt = minf(dt, .25)
 replay = maxf(0., replay - dt)
 if not menu and not guide and shift.phase != "done":
  var previous: int = shift.question
  var waiting: bool = shift.pending
  var phase: String = shift.phase
  shift.step(dt, controls.axis(), controls.gas(), controls.brake())
  if (not waiting and shift.pending) or phase != shift.phase: controls.clear()
  if shift.question != previous and shift.question >= 0: _announce()
 _sync(0. if guide else dt)

func _sync(dt: float):
 if not is_instance_valid(viewport) or leaving: return
 if not guide: _scene.tick(shift, dt, cockpit, menu)
 hot = _hud.layout(self, _game.margin)
 _canvas.queue_redraw()

func draw(_h):
 if is_instance_valid(_canvas): _canvas.queue_redraw()

func _paint():
 if leaving or not is_instance_valid(viewport): return
 _canvas.draw_texture_rect(viewport.get_texture(), field, false)
 _hud.paint(_canvas, self, _game.language.chinese)

func _stop_line():
 if _speaking:
  if stop_speaker.is_valid(): stop_speaker.call()
  elif not speaker.is_valid() and is_instance_valid(_game) and not _game.testing: DisplayServer.tts_stop()
 _speaking = false
 replay = 0.

func _announce():
 controls.clear()
 last_line = Text.requests[shift.question]
 _read_line()

func _read_line():
 _stop_line()
 if last_line.is_empty(): return
 replay = 2.
 if muted: return
 if speaker.is_valid():
  speaker.call(last_line)
  _speaking = true
 elif not _game.testing:
  _game.speak(last_line)
  _speaking = true

func _command(id: String):
 if id.is_empty() or not hot.has(id): return
 match id:
  "bus:exit": back()
  "bus:day", "bus:night": _select(id == "bus:night")
  "bus:retry": _select(shift.route.night)
  "bus:lines": _select(false, true)
  "bus:language": _game.toggle_language()
  "bus:view": cockpit = not cockpit
  "bus:map":
   controls.clear()
   guide = not guide
   _freeze()
  "bus:repeat": _read_line()
  "bus:mute":
   muted = not muted
   if muted: _stop_line()
   elif shift.question >= 0: _read_line()
  _:
   var previous: int = shift.question
   var phase: String = shift.phase
   shift.act(id)
   if shift.phase != phase or shift.closing or id == "bus:recover": controls.clear()
   if shift.question != previous:
    if shift.question >= 0: _announce()
    else: _stop_line()
 _sync(0.)

func capture_input(_g, _f, e) -> bool:
 if leaving: return false
 if not paused: _command(controls.capture(hot, e))
 return true

func input(_h, kind, p):
 if leaving or paused: return
 if kind == "cancel": controls.clear()
 else: _command(controls.touch(hot, kind, p, 0))
