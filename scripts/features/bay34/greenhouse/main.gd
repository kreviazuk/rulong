extends RefCounted

const Garden = preload("rules/garden.gd")
const Stage = preload("art/stage.gd")
const Hud = preload("feedback/panel.gd")
const NO_POINTER = -100

var stage
var panel
var spec := {}
var area := Rect2()
var hot := {}
var centers := []
var notice := 0.
var error := ""
var event := ""
var leaving := true
var paused := true

var _host: WeakRef
var _g
var _record := {}
var _source := {}
var _finger := NO_POINTER
var _quality := -1
var _rest_guard := 0.

func start(h):
 release()
 _host = weakref(h)
 stage = Stage.new()
 panel = Hud.new()
 leaving = false
 paused = false
 error = ""
 event = ""
 notice = 0.
 _read(h)

func mount(h,g):
 if leaving or is_instance_valid(_g): return
 _g = g
 _quality = clampi(g.venues.coast.quality,0,2)
 spec.quality = _quality
 stage.start(g,spec)
 _resize()
 _refresh(h)
 stage.update(spec,0.)
 _render()

# An optional host adapter owns persistence. A bare Desk can display a
# preview, but cannot write a new and as yet unregistered extension.
func _current(h):
 return h.greenhouse_record() if h.has_method("greenhouse_record") else h.data

func _trial(h) -> bool:
 return not h.sim.is_solo() or not h.sim.housed()

func _read(h):
 var day = int(h.s.day)
 var trial = _trial(h)
 var saved = {} if trial else _current(h)
 var damaged = not saved is Dictionary or (not saved.is_empty() and \
  (not Garden.valid(saved,h.s) or saved.trial))
 _source = {} if damaged else saved.duplicate(true)
 _record = Garden.fresh(day,trial) if _source.is_empty() else _source.duplicate(true)
 spec = {"selected":1 if trial else 0, "invalid":damaged}
 _refresh(h)
 if damaged: _message("invalid")
 elif not _source.is_empty(): _advance(h)

func _refresh(h):
 var chosen = spec.selected
 var invalid = spec.invalid
 spec = Garden.view(_record)
 spec.merge({"selected":chosen, "invalid":invalid, "today":int(h.s.day),
  "quality":maxi(_quality,0), "time":int(h.s.time), "rain":h.sim.weather()=="Light rain",
  "can_rest":not invalid and not spec.trial and h.has_method("greenhouse_can_rest") and h.greenhouse_can_rest(),
  "drag":-1, "pointer":Vector2.ZERO, "pour":0.})
 hot.clear()

func _message(reason: String, action := "") -> bool:
 error = reason
 event = action if reason.is_empty() else ""
 notice = 2.3 if not reason.is_empty() else 1.5
 return reason.is_empty()

func _save(h, next: Dictionary) -> bool:
 if not next.trial:
  if not h.has_method("greenhouse_save") or not h.greenhouse_save(next):
   return _message("save")
  _source = next.duplicate(true)
 _record = next
 _refresh(h)
 return true

# Day advancement never spends resources. A failed disk write keeps both
# the original record and its day; the next explicit action retries from it.
func _advance(h):
 var day = int(h.s.day)
 if day < _record.day:
  _refresh(h)
  _message("rollback")
 elif day > _record.day:
  var next = _record.duplicate(true)
  Garden.advance(next,day)
  if _source.is_empty():
   _record = next
   _refresh(h)
  elif not _save(h,next):
   _refresh(h)
  else:
   _message("","rest")
 else:
  _refresh(h)
  error = ""

# Recheck the lease just before every operation, including pointer-up.
# A gesture on a sample pot can never target the resident's old batch.
func _sync(h) -> bool:
 if spec.trial != _trial(h) or (not spec.trial and not spec.invalid and _current(h) != _source):
  _cancel()
  _read(h)
  if not spec.invalid: _message("changed")
  return false
 if int(h.s.day) != spec.today:
  _cancel()
  _advance(h)
  return false
 if int(h.s.time) != spec.time:
  spec.time = int(h.s.time)
  spec.rain = h.sim.weather() == "Light rain"
 return true

func command(action: String, arg := -1) -> bool:
 if leaving or paused: return false
 if action == "exit":
  leaving = true
  _cancel()
  _render()
  return true
 if action == "lang":
  _g.toggle_language()
  return true
 var h = _host.get_ref()
 if h == null or not _sync(h): return false
 if action == "select":
  if arg < 0 or arg >= spec.pots.size(): return false
  if spec.selected != arg:
   spec.selected = arg
   hot.clear()
   notice = 0.
  return true
 if spec.invalid: return _message("invalid")
 if spec.today < spec.day: return _message("rollback")
 if action == "rest":
  if _rest_guard > 0.: return false
  if not spec.can_rest or not h.greenhouse_rest(): return _message("changed")
  _rest_guard = .42
  _sync(h)
  return true
 var idx = spec.selected
 var next = _record.duplicate(true)
 var reason = Garden.act(next,spec.today,action,idx,arg)
 if not reason.is_empty(): return _message(reason)
 if not _save(h,next): return false
 if action == "move": spec.selected = arg
 if is_instance_valid(stage.viewport): stage.animate(action,idx,arg)
 return _message("",action)

func _resize():
 var box = Rect2(Vector2.ZERO,_g.get_viewport().get_visible_rect().size)
 var q = clampi(_g.venues.coast.quality,0,2)
 if box == area and q == _quality: return
 _cancel()
 area = box
 _quality = q
 spec.quality = q
 stage.resize(area,q)
 centers = stage.centers()
 hot.clear()

func tick(h,dt: float):
 if leaving or paused or not is_instance_valid(_g): return
 var step = clampf(dt,0.,.08)
 _resize()
 _sync(h)
 _rest_guard = maxf(0.,_rest_guard-step)
 notice = maxf(0.,notice-step)
 panel.tick(self,step)
 stage.update(spec,step)
 centers = stage.centers()

func draw(_h):
 if leaving or not is_instance_valid(_g) or not is_instance_valid(stage.viewport): return
 _resize()
 _g.ui.draw_texture_rect(stage.viewport.get_texture(),area,false)
 panel.draw(_g,self)

func _cancel():
 _finger = NO_POINTER
 if panel != null and not spec.is_empty(): panel.cancel(self)

func input(_h,kind,p):
 if kind == "cancel":
  _cancel()
 elif not paused and not leaving and p.is_finite():
  panel.pointer(self,kind,p)

func capture_input(g,_f,e) -> bool:
 if leaving or g != _g: return false
 if paused: return true
 if e is InputEventKey:
  if e.pressed and not e.echo:
   _cancel()
   panel.key(self,e.keycode if e.keycode else e.physical_keycode)
  return true
 var touch = e is InputEventScreenTouch or e is InputEventScreenDrag
 if not touch and (not e is InputEventMouse or e.device == -1): return true
 if e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT: return true
 var id = e.index if touch else -1
 if _finger != NO_POINTER and id != _finger: return true
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if _finger == id: input(null,"move",e.position)
 elif e.canceled or not e.position.is_finite():
  _cancel()
 elif e.pressed:
  if _finger == NO_POINTER:
   _finger = id
   input(null,"down",e.position)
 elif _finger == id:
  _finger = NO_POINTER
  input(null,"up",e.position)
 return true

func _render():
 if stage != null and is_instance_valid(stage.viewport):
  stage.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if paused or leaving else SubViewport.UPDATE_ALWAYS

func suspend():
 paused = true
 _cancel()
 _render()

func resume():
 if leaving: return
 paused = false
 _cancel()
 _render()

func release():
 leaving = true
 suspend()
 if stage != null: stage.clear()
 stage = null
 panel = null
 _g = null
 _host = null
 area = Rect2()
 hot.clear()
 centers = []
 spec = {}
 _record = {}
 _source = {}
 _quality = -1
 _rest_guard = 0.
