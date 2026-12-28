extends RefCounted

# The host owns the room, room camera and pause reasons. Everything here,
# including the job book, lives only for the duration of one visit.
const Orders = preload("rules/orders.gd")
const Garage = preload("art/garage.gd")
const Lens = preload("lens.gd")
const BenchUI = preload("feedback/panel.gd")
const Controls = preload("feedback/controls.gd")
const ALIGN_TIME = 0.18
const DURATIONS = {
 "raise":1.32, "lower":1.24, "loosen":2.12, "remove":1.08,
 "fit:A":1.13, "fit:B":1.13, "fit:C":1.13, "tighten":2.12,
 "undo":0.64, "run":3.35,
}

var closed := true
var paused := false
var busy := false
var muted := false
var zh := false
var viewport: SubViewport
var camera: Camera3D
var lens := Lens.new()
var field := Rect2()
var area := Rect2()
var margin := 20.
var hot := {}
var view := {}
var elapsed := 0.
var notice := ""
var replay := 0.
var pointer := Vector2.INF
var pressed := ""

var _orders := Orders.new()
var _panel := BenchUI.new()
var _controls := Controls.new()
var _garage
var _g
var _quality := -1
var _voice := Callable()
var _speaking := false
var _notice_time := 0.
var _motion_time := 0.
var _duration := 0.
var _lead := 0.
var _settle := 0.
var _reduced := false

static func entry_label(g) -> String:
 return BenchUI.entry_label(g.language.chinese)

func start(_h):
 release()
 closed = false
 paused = false
 muted = false
 _new_order(0)

func mount(h, g):
 if closed: start(h)
 if is_instance_valid(viewport): _free_scene()
 _g = g
 _g.clear_inputs()
 zh = g.language.chinese
 _voice = h.pitstop_voice if h.has_method("pitstop_voice") else Callable()
 _build_scene()

func _build_scene():
 var coast = _g.venues.coast
 _quality = clampi(coast.quality, 0, 2)
 _reduced = coast.reduced_motion
 var night: bool = _g.s.time >= 1080 or _g.s.time < 360
 viewport = SubViewport.new()
 viewport.name = "PitstopWorkshop"
 viewport.own_world_3d = true
 viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][_quality]
 viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
 _g.add_child(viewport)
 var world := Node3D.new()
 viewport.add_child(world)
 camera = Camera3D.new()
 world.add_child(camera)
 camera.current = true
 _garage = Garage.new()
 _garage.build(world, _quality, night)
 lens.attach(camera, _garage)
 field = Rect2()
 _resize()
 _sync(0.)
 _freeze()

func _resize():
 var size: Vector2 = _g.get_viewport().get_visible_rect().size
 var safe := maxf(_g.margin, 18.)
 if size == field.size and margin == safe: return
 _clear_input()
 field = Rect2(Vector2.ZERO, size)
 margin = safe
 area = Rect2(0., 0., size.x - 300. - margin, size.y)
 var pixels: float = [350000., 805000., 1330000.][_quality]
 var scale := minf(1.75, sqrt(pixels / area.get_area()))
 viewport.size = Vector2i((area.size * scale).round())
 lens.resize(area, viewport.size)
 _layout()

func _freeze():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if closed or paused else SubViewport.UPDATE_ALWAYS

func _free_scene():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport = null
 camera = null
 _garage = null
 lens.detach()

func _clear_input():
 _controls.clear()
 pressed = ""
 cancel_drag()

func suspend():
 if closed or paused: return
 paused = true
 _clear_input()
 _stop_voice()
 _sync(0.)
 _freeze()

func resume():
 if closed: return
 paused = false
 _freeze()

func back():
 if closed: return
 closed = true
 _clear_input()
 _stop_voice()
 _freeze()

func release():
 back()
 _free_scene()
 if is_instance_valid(_g): _g.clear_inputs()
 _voice = Callable()
 _g = null
 paused = false
 busy = false
 hot.clear()
 view.clear()

func _stop_voice():
 if _speaking:
  if _voice.is_valid():
   _voice.call("")
  elif is_instance_valid(_g) and not _g.testing:
   DisplayServer.tts_stop()
 _speaking = false
 replay = 0.

func _read():
 _stop_voice()
 replay = 3.5
 if muted: return
 var line: String = BenchUI.sentence(view.order)
 if _voice.is_valid():
  _voice.call(line)
  _speaking = true
 elif not _g.testing:
  _g.speak(line)
  _speaking = true

func _new_order(index: int):
 _clear_input()
 _stop_voice()
 _orders.reset(posmod(index, Orders.JOBS.size()))
 lens.reset()
 busy = false
 _settle = 0.
 elapsed = 0.
 notice = ""
 _notice_time = 0.
 _snapshot()
 _sync(0.)
 _layout()

func _snapshot():
 view = _orders.snapshot()
 view.merge({
  "action":"", "progress":0., "lift":1. if view.phase == "service" else 0.,
  "before":{}, "drag":Vector3.INF, "tool":"", "yaw":lens.yaw,
  "from_hand":Vector3.INF, "align":1.,
 })

func _say(code: String):
 notice = code
 _notice_time = 2.4 if code != "" else 0.

func _begin(cmd: String, previous: Dictionary, hand: Vector3):
 busy = true
 _motion_time = 0.
 _duration = DURATIONS[cmd]
 _lead = 0.
 view.before = previous
 view.action = cmd
 if cmd == "raise":
  lens.frame(view.selected, false)
  view.lift = 0.
 elif cmd == "lower":
  if not lens.wide: _lead = 0.48
  lens.frame(view.selected, false)
  view.lift = 1.
 elif cmd == "run":
  lens.frame(view.selected, false)
 elif hand.is_finite():
  # Continue the gesture from the actual release point, including when
  # working from the wide view. Hold wheel travel until the tool docks.
  _lead = ALIGN_TIME
  view.from_hand = hand
  view.align = 0.
 elif lens.wide:
  _lead = 0.56
  lens.frame(view.selected, true)

func _animate(dt: float):
 if _settle > 0.:
  _settle = maxf(0., _settle - dt)
  if _settle <= 0.:
   busy = false
   _layout()
  return
 if view.action == "": return
 _motion_time += dt
 if view.from_hand.is_finite(): view.align = minf(1., _motion_time / ALIGN_TIME)
 var t := clampf((_motion_time - _lead) / _duration, 0., 1.)
 # Return to the customer as the rollers coast down, so the result
 # reaction is visible even after repairing a wheel on the other side.
 if view.action == "run" and view.progress < 0.78 and t >= 0.78:
  lens.frame(-1, false)
 view.progress = t
 if view.action == "raise": view.lift = smoothstep(0., 1., t)
 if view.action == "lower": view.lift = 1. - smoothstep(0., 1., t)
 if t < 1.: return
 # Let the rig land on the exact endpoint even if the last frame was slow.
 _garage.update(view, 0.)
 var action: String = view.action
 if action == "run":
  _orders.finish_run()
 elif action == "raise":
  lens.frame(view.selected, true)
  _settle = 0.64
 _snapshot()
 busy = _settle > 0.
 _layout()

func _sync(dt: float):
 if _garage == null: return
 view.yaw = lens.yaw
 _garage.update(view, dt)
 lens.update(dt, view.selected, view.lift, _reduced)
 view.yaw = lens.yaw

func _layout():
 if not field.has_area() or closed: return
 hot = _panel.layout(self)

func tick(_h, dt):
 if closed or paused or not is_instance_valid(_g) or not is_finite(dt) or dt < 0.: return
 if _quality != clampi(_g.venues.coast.quality, 0, 2):
  _free_scene()
  _build_scene()
 _resize()
 dt = minf(dt, 0.1)
 zh = _g.language.chinese
 elapsed += dt
 replay = maxf(0., replay - dt)
 _notice_time = maxf(0., _notice_time - dt)
 if _notice_time <= 0.: notice = ""
 _animate(dt)
 _sync(dt)

func draw(h):
 if closed or not is_instance_valid(viewport): return
 _resize()
 zh = _g.language.chinese
 h.ui.draw_set_transform(Vector2.ZERO)
 h.ui.draw_texture_rect(viewport.get_texture(), area, false)
 _layout()
 _panel.draw(h.ui, self, zh)

func rect(id: String) -> Rect2:
 return hot.get(id.trim_prefix("pitstop:"), Rect2())

func wheel_screen(i: int) -> Vector2:
 return lens.screen(i)

func tap_wheel(p: Vector2) -> bool:
 if closed or paused or busy or view.phase not in ["inspect", "service"]: return false
 var i := lens.pick(p)
 for j in 4:
  if _panel.marker_rect(self, j).has_point(p):
   i = j
   break
 if i < 0: return false
 return _apply("wheel:%d" % i, true)

func orbit(delta: Vector2):
 if busy or paused or closed or not delta.is_finite(): return
 lens.orbit(delta, view.selected)
 _sync(0.)

func magnify(factor: float):
 if busy or paused or closed or not is_finite(factor): return
 lens.zoom = clampf(lens.zoom * factor, 0.88, 1.28)
 _sync(0.)

func hold(cmd: String, p: Vector2):
 if busy or paused or closed or view.phase != "service" or not p.is_finite(): return
 if cmd not in ["loosen","remove","fit:A","fit:B","fit:C","tighten"] or not hot.has(cmd): return
 pointer = p
 view.tool = cmd
 var centre := wheel_screen(view.selected)
 var attraction := 1. - smoothstep(0., maxf(25., lens.radius(view.selected) * 0.7), centre.distance_to(p))
 view.drag = lens.hand(p.lerp(centre, attraction * 0.55), view.selected)
 _sync(0.)

func cancel_drag():
 pointer = Vector2.INF
 if view.has("tool"):
  view.tool = ""
  view.drag = Vector3.INF

func drop(p: Vector2) -> bool:
 if closed or paused or busy or view.tool == "": return false
 var cmd: String = view.tool
 var hand: Vector3 = view.drag
 var i: int = view.selected
 cancel_drag()
 if not area.has_point(p) or not lens.visible(i) or p.distance_to(wheel_screen(i)) > maxf(39., lens.radius(i) + 12.):
  _say("miss")
  _sync(0.)
  return false
 return _apply(cmd, false, hand)

func input(_h, kind, p):
 if closed: return false
 if not paused: _controls.touch(self, kind, p, 0)
 return true

func capture_input(_game, _coast, e) -> bool:
 if closed: return false
 if not paused: _controls.capture(self, e)
 return true

func act(id: String) -> bool:
 if closed or paused: return false
 var cmd := id.trim_prefix("pitstop:")
 match cmd:
  "exit": back()
  "lang":
   _g.toggle_language()
   zh = _g.language.chinese
  "mute":
   muted = not muted
   if muted: _stop_voice()
  "repeat": _read()
  "restart": _new_order(view.order)
  "demo": _new_order(0)
  "next","prev":
   if view.phase != "intake" and not (cmd == "next" and view.phase == "result" and view.passed): return false
   _new_order(view.order + (1 if cmd == "next" else -1))
  "left","right":
   if busy: return false
   orbit(Vector2(area.size.x * (-1. if cmd == "left" else 1.) / 12., 0.))
  "wide":
   if busy or view.phase != "service": return false
   lens.frame(view.selected, lens.wide)
  _: return _apply(cmd, false)
 _layout()
 return true

func _apply(cmd: String, direct: bool, hand := Vector3.INF) -> bool:
 if closed or paused or busy: return false
 var previous := _orders.snapshot()
 var changed := _orders.apply(cmd)
 _snapshot()
 _say(view.reason)
 if changed:
  if cmd == "accept":
   _read()
  elif cmd.begins_with("wheel:"):
   if view.phase == "service":
    lens.frame(view.selected, true)
    if previous.selected != view.selected:
     _settle = 0.62
     busy = true
   elif not direct:
    lens.frame(view.selected, false)
  elif cmd in DURATIONS or cmd == "retry":
   _begin("raise" if cmd == "retry" else cmd, previous, hand)
 _sync(0.)
 _layout()
 return changed
