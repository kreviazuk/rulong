extends RefCounted

# Loan desk activity. The host retains the original visit, its camera, save
# callbacks and room input. Nothing in this scene owns a life or a Desk key.
const Shift = preload("rules/shift.gd")
const Room = preload("art/room.gd")
const Hud = preload("feedback/hud.gd")
const Aisles = preload("aisles.gd")
const Controls = preload("controls.gd")
const PREFIX = "library:"
const MISSING = Vector2(-100.,-100.)

var shift = Shift.new()
var aisles = Aisles.new()
var controls = Controls.new()
var pose := {}
var phase := "intro"
var paused := false
var leaving := true
var field := Rect2()
var hot := {}
var view: SubViewport
var room
var zh := false
var elapsed := 0.
var event := ""
var destination := ""
var confirm := false
var verify := false
var digits := ""
var muted := false
var hint := false
var stick := Vector2.ZERO
var detail := false
var dialogue: String:
 get:
  if shift.requests.is_empty(): return ""
  var r: Dictionary = shift.requests[shift.reader]
  if r.served: return ""
  return r.detail if detail else r.line

var _game
var _host: WeakRef
var _layer: CanvasLayer
var _surface: Control
var _panel
var _quality := -1
var _notice := 0.
var _collect := false
var _handoff := 0.
var _ratio := Vector2.ONE

static func entry_label(g) -> String:
 return Hud.entry_label(g.language.chinese)

func start(h):
 release()
 _host = weakref(h)
 leaving = false
 paused = false
 muted = false
 _reset("intro",false)

func _reset(next: String, rush: bool):
 _clear_controls()
 _silence()
 shift.reset(rush)
 pose = aisles.initial()
 phase = next
 elapsed = 0.
 _handoff = 0.
 _notice = 0.
 event = ""
 destination = ""
 _collect = false
 confirm = false
 verify = false
 hint = false
 detail = false
 digits = ""

func mount(h,g):
 if leaving: start(h)
 if is_instance_valid(_layer): _unmount()
 _game = g
 _game.clear_inputs()
 _panel = Hud.new()
 _layer = CanvasLayer.new()
 _layer.layer = 12
 _layer.name = "LibraryNight"
 g.add_child(_layer)
 _surface = Control.new()
 _surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _layer.add_child(_surface)
 _surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _surface.draw.connect(_paint)
 _surface.visibility_changed.connect(_freeze)
 _build()

func _build():
 _drop_view()
 _quality = clampi(_game.venues.coast.quality,0,2)
 view = SubViewport.new()
 view.name = "Returns"
 view.own_world_3d = true
 view.handle_input_locally = false
 view.gui_disable_input = true
 view.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][_quality]
 _layer.add_child(view)
 _resize()
 room = Room.new()
 room.mount(view,shift,_quality)
 _sync(0.)
 _freeze()

func _resize():
 _clear_controls()
 field = Rect2(Vector2.ZERO,_game.get_viewport().get_visible_rect().size)
 var area: float = [540000.,1160000.,1860000.][_quality]
 view.size = Vector2i((field.size * sqrt(area / maxf(field.get_area(),1.))).round())
 _ratio = Vector2(view.size)/field.size

func _freeze():
 if is_instance_valid(view):
  var hidden := leaving or paused or confirm or not _surface.is_visible_in_tree()
  view.render_target_update_mode = SubViewport.UPDATE_DISABLED if hidden else SubViewport.UPDATE_ALWAYS

func _clear_controls():
 controls.clear()
 stick = Vector2.ZERO
 hot.clear()

func suspend():
 if leaving: return
 paused = true
 # Keep the visible buttons mapped until the first resumed draw. Touch
 # ownership, including a half-finished drag, never survives focus loss.
 controls.clear()
 stick = Vector2.ZERO
 _silence()
 _freeze()

func resume():
 if leaving: return
 paused = false
 if is_instance_valid(_game) and field.size != _game.get_viewport().get_visible_rect().size:
  _resize()
 _freeze()
 _sync(0.)

func _drop_view():
 if room != null: room.release()
 room = null
 if is_instance_valid(view):
  view.render_target_update_mode = SubViewport.UPDATE_DISABLED
  view.queue_free()
 view = null

func _unmount():
 _drop_view()
 if is_instance_valid(_surface):
  _surface.draw.disconnect(_paint)
  _surface.visibility_changed.disconnect(_freeze)
 if is_instance_valid(_layer):
  _layer.hide()
  _layer.queue_free()
 _layer = null
 _surface = null
 _panel = null

func release():
 leaving = true
 _clear_controls()
 _silence()
 _unmount()
 if is_instance_valid(_game): _game.clear_inputs()
 _game = null
 _host = null
 paused = false
 pose.clear()
 shift = Shift.new()

func _close():
 var h = _host.get_ref() if _host != null else null
 if h != null: h.close()
 else: release()

func _silence():
 var h = _host.get_ref() if _host != null else null
 if h != null and h.has_method("silence"): h.silence()

func _read():
 if dialogue.is_empty(): return
 if muted:
  _say("muted")
  return
 _silence()
 var h = _host.get_ref() if _host != null else null
 if h == null or not h.has_method("speak") or not h.speak(dialogue): _say("no_voice")

func tick(_h,dt):
 if leaving or paused or not is_instance_valid(_game) or not is_finite(dt): return
 if _game.venues.coast.quality != _quality: _build()
 if field.size != _game.get_viewport().get_visible_rect().size: _resize()
 if not _surface.is_visible_in_tree() or confirm: return
 dt = clampf(dt,0.,.10)
 if _handoff > 0.:
  _handoff = maxf(0.,_handoff-dt)
  if _handoff == 0.:
   if phase == "end": pose.zoom = ""
   elif not muted: _read()
 if phase == "work":
  elapsed += dt
  _notice -= dt
  if _notice <= 0.: event = ""
  pose.scan = maxf(0.,pose.scan-dt)
  if not verify and _handoff <= 0.:
   stick = controls.axis()
   if stick != Vector2.ZERO:
    if pose.zoom == "desk": _silence()
    _cancel_route()
    pose.zoom = ""
   if aisles.step(pose,stick,dt,destination): _arrive()
 _sync(dt)

func _sync(dt: float):
 if room == null or leaving: return
 zh = _game.language.chinese
 room.sync(shift,pose,dt)
 _surface.queue_redraw()

func draw(_h):
 if is_instance_valid(_surface) and not leaving and not paused: _surface.queue_redraw()

func _paint():
 if leaving or not is_instance_valid(view): return
 _surface.draw_texture_rect(view.get_texture(),field,false)
 if _handoff <= 0.: hot = _panel.draw(_surface,self)

func center(action: String) -> Vector2:
 var key := action.trim_prefix(PREFIX)
 return hot[key].get_center() if hot.has(key) else MISSING

func world(key: String) -> Vector2:
 if room == null: return MISSING
 return room.screen(key)/_ratio

func _say(code: String):
 event = code
 _notice = 2.55

func _cancel_route():
 destination = ""
 aisles.route.clear()
 _collect = false
 pose.moving = false

func _go(dest: String, collect := false):
 if not aisles.FRONT.has(dest) and dest != "cart": return
 _cancel_route()
 _clear_controls()
 _silence()
 pose.zoom = ""
 pose.selected = ""
 if not aisles.plan(pose,dest):
  _say("far")
  return
 destination = dest
 _collect = collect
 _say("walking")
 if aisles.route.is_empty() and aisles.near(pose,dest): _arrive()

func _arrive():
 pose.moving = false
 if _collect:
  pose.pushing = true
  _say("pushing")
 else:
  pose.zoom = destination
  event = ""
  if destination == "desk" and not muted: _read()
 _cancel_route()
 _clear_controls()

func _toggle_cart():
 _silence()
 if pose.pushing:
  _cancel_route()
  pose.pushing = false
  pose.zoom = ""
  aisles.parked_at = pose.point
  _say("parked")
 else:
  _go("cart",true)

func _act(verb: String, arg := ""):
 var outcome: String = shift.act(verb,arg)
 _say(outcome)
 if outcome in ["scanned","reserved","served"]: pose.scan = .72
 if outcome == "taken": pose.selected = shift.hand
 if outcome in ["returned","desk","served","placed"]: pose.selected = ""
 if outcome == "asked":
  detail = not detail
  _read()
 if outcome == "reader":
  detail = shift.requests[shift.reader].asked
  _read()
 if outcome == "served":
  detail = shift.requests[shift.reader].asked
  # A new voice must not play while the previous reader is reaching
  # for the book. Ignore stale taps until the exchange has finished.
  _silence()
  _clear_controls()
  _handoff = .65
 if shift.done():
  _cancel_route()
  _clear_controls()
  _silence()
  # Keep the camera on the clasping hands or the insertion until the
  # last book lands. A completed shift cannot accept any more transactions.
  phase = "end"
  _handoff = .65 if outcome == "served" else .35
  verify = false
  digits = ""

func _at(dest: String) -> bool:
 return destination == "" and pose.zoom == dest and aisles.near(pose,dest)

func _reader(n: int):
 if not _at("desk"): return
 var count: int = shift.requests.size()
 for i in count:
  var index := (n+i)%count
  if not shift.requests[index].served:
   _act("reader",str(index))
   break

func _verify(op: String,arg: String):
 match op:
  "cancel": verify = false
  "digit":
   if arg.length() == 1 and arg.is_valid_int() and digits.length() < 3: digits += arg
  "erase": digits = digits.left(maxi(0,digits.length()-1))
  "give":
   if digits.length() == 3:
    _act("give",digits)
    verify = event == "wrong_ticket"
    digits = ""

func _work(op: String, arg: String):
 match op:
  "go": _go(arg)
  "push": _toggle_cart()
  "wide":
   _cancel_route()
   pose.zoom = ""
   _silence()
  "contrast": pose.contrast = not pose.contrast
  "hint": hint = not hint
  "undo","scan": _act(op)
  "reader":
   if arg.is_valid_int() and int(arg) >= 0 and int(arg) < shift.requests.size(): _reader(int(arg))
  "next": _reader(shift.reader+1)
  "ask","listen","desk","verify","match":
   if not _at("desk"):
    _say("far")
    return
   match op:
    "ask","desk": _act(op)
    "listen": _read()
    "verify":
     if shift.hand != "" and shift.origin == "desk":
      verify = true
      digits = ""
      event = ""
    "match":
     # The barcode belongs to the copy in hand. It never changes the selected reader.
     if shift.hand == "": return
     var owner: int = shift.books[shift.hand].hold
     var ticket: String = shift.requests[owner].ticket if owner >= 0 else ""
     pose.scan = .72
     _act("give",ticket)

func command(action: String):
 if leaving or paused or _handoff > 0. or action.is_empty(): return
 var op := action.get_slice(":",0)
 var arg := action.get_slice(":",1)
 if op == "exit":
  back()
  return
 if confirm:
  if op == "yes":
   _close()
   return
  if op != "no": return
  confirm = false
  _freeze()
 elif verify: _verify(op,arg)
 elif op == "lang": _game.toggle_language()
 elif op == "mute":
  muted = not muted
  if muted: _silence()
 elif phase == "intro" and op in ["begin","rush"]:
  _reset("work",op == "rush")
 elif phase == "end" and op == "again":
  _reset("intro",false)
 elif phase == "work": _work(op,arg)
 hot.clear()
 _sync(0.)

func back() -> bool:
 if leaving: return false
 if paused or _handoff > 0.: return true
 _clear_controls()
 if verify:
  verify = false
  digits = ""
 elif confirm:
  confirm = false
 elif phase != "work":
  _close()
  return true
 elif shift.hand != "":
  _act("undo")
 else:
  confirm = true
  _silence()
 _freeze()
 _sync(0.)
 return true

func pick(p: Vector2) -> String:
 if phase != "work" or confirm or verify or not field.has_point(p) or destination != "": return ""
 return room.pick(p*_ratio)

func interact(key: String):
 if phase != "work" or confirm or verify or destination != "" or key.is_empty(): return
 var arg := key.get_slice(":",1)
 match key.get_slice(":",0):
  "row": _go(arg)
  "cart": _go("cart")
  "desk":
   if _at("desk") and shift.hand != "": _act("desk")
   else: _go("desk")
  "reader":
   if not _at("desk"): _go("desk")
   elif arg.is_valid_int() and int(arg) >= 0: _reader(int(arg))
  "book":
   if not shift.books.has(arg): return
   var loc: String = shift.books[arg].loc
   if loc in ["hand","out"]: return
   var zone: String = loc if loc in ["cart","desk"] else loc.left(1)
   if _at(zone): _act("take",arg)
   elif pose.zoom == "": _go(zone)
   else: _say("far")
  "slot":
   var row := arg.left(1)
   if not aisles.FRONT.has(row): return
   if _at(row): _act("place",arg)
   elif pose.zoom == "": _go(row)
   else: _say("far")
 hot.clear()
 _sync(0.)

func capture_input(_g,_f,e) -> bool:
 if leaving: return false
 if not paused and _handoff <= 0.: controls.capture(self,e)
 return true

func input(_h,kind,p):
 if leaving: return false
 if paused or _handoff > 0.: return true
 if kind == "cancel": _clear_controls()
 elif kind.begins_with(PREFIX): command(kind.trim_prefix(PREFIX))
 else: controls.touch(self,kind,p,0)
 return true
