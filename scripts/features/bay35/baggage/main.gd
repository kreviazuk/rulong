extends RefCounted

# Independent arrivals desk. The airport host still owns the route, ticket,
# street coordinates and back stack. None of these cases enters a life save.
const Desk = preload("rules/desk.gd")
const Hall = preload("art/scene.gd")
const Hud = preload("feedback/hud.gd")
const Controls = preload("feedback/controls.gd")
const Listening = preload("listening.gd")
const PREFIX = "baggage:"
const NONE = -3
const SLOP = 9.

var leaving := true
var paused := false
var field := Rect2(0,0,1000,500)
var area := Rect2()
var hot := {}
var viewport: SubViewport
var scene
var speaker := Callable()
var stop_speaker := Callable()

var _game
var _street
var _borrowed := []
var _resume_street := false
var _quality := -1
var _flights := []
var _desk
var _hud
var _controls := Controls.new()
var _voice
var _captions := true
var _serial := 0
var _completed := {}
var _v := {}
var _yaw := 0.
var _pointer := NONE
var _pressed := ""
var _picked := ""
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _dragging := false

static func entry_label(g) -> String:
 return Hud.entry_label(g.language.chinese)

func start(_h):
 release()
 leaving = false
 paused = false
 _serial = 0
 _yaw = 0.
 _captions = true
 _voice = Listening.new()
 _hud = Hud.new()
 # Keep unfinished work on the desk when looking at another arrival.
 for i in Desk.FLIGHTS.size():
  var desk = Desk.new()
  desk.reset(i)
  _flights.append(desk)
 _desk = _flights[0]
 _v = _desk.view()

func mount(h,g):
 if leaving or not is_instance_valid(g): return
 if _game != null: _unmount()
 var f = g.venues.coast
 if not f.active or not is_instance_valid(f.stage):
  back()
  return
 _game = g
 _street = f.stage
 g.clear_inputs()
 for screen in [_street.viewport,_street.reflection]:
  if is_instance_valid(screen): _borrowed.append([screen,screen.render_target_update_mode])
 _street.set_rendering(false)
 _resume_street = f.integrated and not f.outdoors._paused
 if _resume_street: f.outdoors.suspend()
 _voice.connect_voice(h,g,speaker,stop_speaker)
 _build(f)
 if not paused: _say("intro")
 _sync()

func _build(f):
 _discard_view()
 _quality = clampi(f.quality,0,2)
 viewport = SubViewport.new()
 viewport.name = "BaggageClaim"
 viewport.own_world_3d = true
 viewport.gui_disable_input = true
 viewport.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][_quality]
 _game.add_child(viewport)
 _resize()
 scene = Hall.new()
 viewport.add_child(scene)
 var night: bool = f.preview == 2 if f.preview >= 0 else (_game.s.time < 360 or _game.s.time >= 1170)
 scene.build(_quality,night,f.reduced_motion)
 _freeze()

func _resize():
 _clear_pointer()
 field.size = _game.get_viewport().get_visible_rect().size
 var side := clampf(field.size.x * .29,302.,360.)
 area = Rect2(0,0,field.size.x - side,field.size.y)
 var scale := sqrt([420000.,920000.,1550000.][_quality] / area.get_area())
 viewport.size = Vector2i((area.size * scale).round()).maxi(2)

func _freeze():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if paused or leaving else SubViewport.UPDATE_ALWAYS

func suspend():
 if leaving or paused: return
 paused = true
 _clear_pointer()
 _voice.silence()
 _freeze()
 _sync()

func resume():
 if leaving or not paused: return
 paused = false
 if is_instance_valid(_game):
  var f = _game.venues.coast
  if f.integrated: f.outdoors.suspend()
 _freeze()
 _sync()

func back():
 if leaving: return
 leaving = true
 _clear_pointer()
 _voice.silence()
 _freeze()

func _discard_view():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport = null
 scene = null

func _unmount():
 _discard_view()
 for saved in _borrowed:
  if is_instance_valid(saved[0]) and not saved[0].is_queued_for_deletion():
   saved[0].render_target_update_mode = saved[1]
 _borrowed.clear()
 if is_instance_valid(_game):
  var f = _game.venues.coast
  if _resume_street and f.active and f.stage == _street: f.outdoors.resume()
  _game.clear_inputs()
 _resume_street = false
 _game = null
 _street = null

func release():
 back()
 _unmount()
 _desk = null
 _flights.clear()
 _completed.clear()
 _voice = null
 _hud = null
 speaker = Callable()
 stop_speaker = Callable()
 hot.clear()
 _v = {}
 paused = false

func tick(_h,dt):
 if leaving or paused or not is_instance_valid(_game): return
 if not is_finite(dt) or dt < 0.: return
 var f = _game.venues.coast
 if not f.active or not is_instance_valid(_street) or f.stage != _street:
  back()
  return
 if f.quality != _quality: _build(f)
 if field.size != _game.get_viewport().get_visible_rect().size: _resize()
 dt = minf(dt,.25)
 _voice.tick(dt)
 _desk.tick(dt)
 _sync(dt)

func draw(_h):
 if leaving or not is_instance_valid(viewport): return
 var origin: Vector2 = _game.origin
 _game.origin = Vector2.ZERO
 _game.ui.draw_texture_rect(viewport.get_texture(),area,false)
 _hud.draw(_game,_v,hot)
 _game.origin = origin

func view() -> Dictionary:
 return _v.duplicate(true)

func points() -> Dictionary:
 var result := {}
 if is_instance_valid(scene):
  var positions: Dictionary = scene.points()
  for id in positions: result[id] = area.position + area.size * positions[id]
 return result

func desk_point() -> Vector2:
 if not is_instance_valid(scene): return Vector2.ZERO
 return area.position + area.size * scene.desk_uv()

func _sync(dt := 0.):
 if not is_instance_valid(scene): return
 _v = _desk.view()
 _v.completed = _completed.size()
 _v.field = field
 _v.area = area
 _v.zh = _game.language.chinese
 _v.yaw = _yaw
 _v.serial = _serial
 _v.pressed = _pressed
 _v.drag_id = _picked if _dragging else ""
 _v.drag_uv = ((_last - area.position) / area.size).clampf(0.,1.)
 _voice.annotate(_v)
 _v.captions = _captions or _voice.muted
 scene.sync(_v,dt)
 _v.desk = desk_point()
 hot = _hud.layout(_v,field,area,_game.margin)
 _game.ui.queue_redraw()

func _say(kind: String):
 var state: Dictionary = _desk.view()
 state.quiz = _voice.pending != ""
 _voice.say(kind,_hud.speech(state,kind))

func command(action: String):
 if leaving or paused or not hot.has(action) or not action.begins_with(PREFIX): return
 _clear_pointer()
 var op := action.trim_prefix(PREFIX)
 match op:
  "exit":
   back()
   return
  "lang": _game.toggle_language()
  "mute": _voice.toggle_mute()
  "cc": _captions = not _captions
  "listen": _voice.replay()
  "cancel": _voice.cancel()
  "verify","scan":
   if _v.asked and ((op == "verify" and _v.flipped) or (op == "scan" and _v.held == "")):
    _voice.begin(op,_v.request.tag)
    _say("ask")
   else: _apply(op)
  _:
   if op.begins_with("digit:"):
    var pending: String = _voice.answer(op.trim_prefix("digit:"),_v.request.tag)
    if pending == "": _say("correction")
    else: _apply(pending)
   else: _apply(op)
 _sync()

func _apply(op: String):
 if op.begins_with("flight:"):
  var target := op.get_slice(":",1).to_int()
  if _desk == _flights[target]: return
  _desk = _flights[target]
  _yaw = 0.
  _voice.cancel()
  var state: Dictionary = _desk.view()
  _say(state.event if state.done else ("ask" if state.asked else "intro"))
 else:
  _desk.act(op)
  var state: Dictionary = _desk.view()
  if state.complete: _completed[state.index] = true
  elif op == "replay": _completed.erase(state.index)
  if op in ["return","flip","next","replay","give"] or op.begins_with("take:"): _yaw = 0.
  if state.event in ["ask","detail","given","delayed","intro"]: _say(state.event)
  elif state.event in ["other_owner","wrong_tag","wrong_flight"]: _say("correction")
 _serial += 1

func capture_input(_g,_f,e) -> bool:
 if _game == null: return false
 if not paused and not leaving: _controls.capture(self,e)
 return true

func input(_h,kind,p):
 if leaving or paused: return
 if kind == "cancel":
  _clear_pointer()
  _sync()
 elif p is Vector2: pointer(kind,p,0)

func _clear_pointer():
 _pointer = NONE
 _pressed = ""
 _picked = ""
 _dragging = false

func pointer(kind: String,p: Vector2,id: int):
 if leaving or paused or not is_instance_valid(scene): return
 if kind == "down":
  if _pointer != NONE or not p.is_finite(): return
  _start = p
  _last = p
  _pointer = id
  for key in hot:
   if hot[key].has_point(p):
    _pressed = key
    _sync()
    return
  if not area.has_point(p) or _v.done or _v.quiz:
   _clear_pointer()
   return
  if _v.held == "":
   _picked = scene.pick((p - area.position) / area.size)
   if _picked == "": _clear_pointer()
  return
 if _pointer != id: return
 if kind == "cancel" or not p.is_finite():
  _clear_pointer()
  _sync()
  return
 if kind not in ["up","move","drag"]: return
 var delta := p - _last
 _last = p
 if _pressed == "":
  if p.distance_to(_start) > SLOP: _dragging = true
  if _dragging and _v.held != "": _yaw = wrapf(_yaw + delta.x * .017,-PI,PI)
 if kind == "up":
  var key := _pressed
  var picked := _picked
  var dragged := _dragging
  _clear_pointer()
  if key != "" and hot.has(key) and hot[key].has_point(p):
   command(key)
   return
  if picked != "" and area.has_point(p):
   # The moving belt must not steal a pressed bag. A short tap transfers
   # it too, so precise dragging is optional on small screens.
   if not dragged or p.distance_to(desk_point()) <= clampf(area.size.y*.13,58.,96.):
    _apply("take:" + picked)
 _sync()
