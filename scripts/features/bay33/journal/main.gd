extends RefCounted

const Exposure = preload("exposure.gd")
const Phone = Exposure.Phone
const Book = preload("rules/book.gd")
const Rig = preload("art/rig.gd")
const Controls = preload("feedback/controls.gd")
const Layout = preload("feedback/layout.gd")

var page = ""
var mode = "scene"
var timer = 0
var countdown = -1.
var grid = true
var hints = false
var index = 0
var turn = 0.
var data = {}
var album = []
var pending = []
var textures = {}
var note = ""
var entry = {}
var clue = ""
var place = ""
var message = ""
var readbacks = 0
var hot = {}
var canvas:Control
var editor:TextEdit
var rig = Rig.new()
var controls = Controls.new()
var layout = Layout.new()

var _g
var _f
var _street
var _restore = {}
var _persist = Callable()
var _mock = Callable()
var _phone = {}
var _draft = {}
var _variant = 0
var _message_time = 0.
var _paused = false
var _capturing = 0
var _writing = false

func attach(g,f):
 if page != "" and (g != _g or f != _f): release()
 return g != null and f != null and g.venues.coast == f

func open(g,f,context={}) -> bool:
 if page != "" or not context is Dictionary or not attach(g,f): return false
 if not context.get("persist",Callable()) is Callable or not context.get("mock",Callable()) is Callable: return false
 if not f.active or g.page != f.PAGE or f.mode != "walk" or not is_instance_valid(f.stage): return false
 if not g.sim.is_solo() or g.sim.source == "blocked" or g.venues.lights.opened: return false
 if not g.s.extensions.get("lights",{}) is Dictionary: return false
 if f.stroll.active() or f.commons.on_site or not Phone.Walk.route(g.s).is_empty():
  g.notice(g.language.display("Finish your walk first"))
  return false
 var source = Phone.read(g.s)
 var book = context.get("data",g.s.extensions.get("lights",{}).get(Book.KEY,{}))
 if not Phone.valid(source,g.s) or not Book.valid(book,g.s):
  g.notice(g.language.display("Please restore your save."))
  return false
 _g = g
 _f = f
 _street = f.stage
 _persist = context.get("persist",Callable())
 if g.testing: _mock = context.get("mock",Callable())
 _phone = source.duplicate(true)
 album = _phone.get("album",[])
 data = Book.clean(book,album)
 index = clampi(int(context.get("index",0)),0,maxi(0,album.size()-1))
 readbacks = 0
 timer = 0
 place = _place_name()
 _restore = {"input":g.is_processing_input(),"process":g.is_processing(),"hud":g.ui.visible,
   "view":_street.viewport.render_target_update_mode}
 if is_instance_valid(_street.reflection): _restore.mirror = _street.reflection.render_target_update_mode
 g.clear_inputs()
 if not context.get("managed",false):
  g.set_process(false)
  g.set_process_input(false)
 g.ui.hide()
 canvas = Control.new()
 canvas.name = "TravelJournal"
 canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
 g.ui.get_parent().add_child(canvas)
 canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 canvas.draw.connect(_paint)
 _street.resize(canvas.size)
 rig.mount(g,f)
 mode = "scene"
 _go("album" if context.get("page") == "album" else "camera")
 return true

func _place_name():
 # District names cover open roads. Refine only within the actual door area.
 for i in _f.guide.NAMES.size():
  var door = _f.guide.goal(_street.district,i)
  if door != null and door.distance_to(_f.point) <= 2.4: return _f.guide.NAMES[i]
 return _street.district.name_at(_f.point)

func _live() -> bool:
 return is_instance_valid(_g) and _f != null and _f.active and _g.page == _f.PAGE and _f.mode == "walk" and is_instance_valid(_street) and _f.stage == _street and is_instance_valid(_street.viewport) and not _street.viewport.is_queued_for_deletion()

func _render():
 if _live(): _street.set_rendering(page == "camera" and not _paused)

func _paint():
 if not _live() or page == "": return
 hot.clear()
 if page == "camera":
  canvas.draw_texture_rect(_street.viewport.get_texture(),Rect2(Vector2.ZERO,canvas.size),false)
 if _capturing == 0: layout.paint(self,_g)

func draw(_game,_coast) -> bool:
 if page == "": return false
 if is_instance_valid(canvas) and not _paused: canvas.queue_redraw()
 return true

func capture_input(_game,_coast,event) -> bool:
 if page == "": return false
 if _paused or _writing: return true
 if not _live():
  release()
  return true
 return controls.input(self,event)

func tick(g,f,dt):
 if page == "": return false
 if not _live() or g != _g or f != _f:
  release()
  return false
 if _paused: return true
 turn = move_toward(turn,0.,dt*6.)
 if _message_time > 0.:
  _message_time -= dt
  if _message_time <= 0.: message = ""
 if page == "camera":
  _street.resize(canvas.size)
  if not rig.tick(dt,countdown):
   _cancel()
   if mode != "pair" or not rig.choose("selfie"):
    release()
    return false
   mode = "selfie"
   _tell("Your neighbor moved away.")
  elif _capturing > 0:
   _capturing -= 1
   if _capturing == 0: _expose()
  elif countdown >= 0.:
   countdown = maxf(0.,countdown-dt)
   if countdown <= 0.: _arm()
 return draw(g,f)

func _arm():
 # Allow a whole rendered frame at the final pose before reading the 3D
 # viewport. Neither this Control nor the street HUD is part of that texture.
 countdown = 0.
 _capturing = 2
 controls.cancel()
 hot.clear()

func _cancel():
 countdown = -1.
 _capturing = 0
 controls.cancel()

func _tell(line):
 message = line
 _message_time = 2.6

func _expose():
 _cancel()
 var shot = Exposure.new()
 readbacks += 1
 if not shot.expose(_g,_phone,place,_mock):
  _tell("Could not take this photo. Try another angle.")
  return
 pending = shot.photo
 textures[-1] = shot.view
 var sky = _g.sky.weather(_g.s) if _f.preview < 0 else ("Light rain" if _f.preview == 2 else "Clear")
 _draft = {"mode":mode,"who":rig.who,"weather":sky}
 _go("review")

func pan(delta):
 if page == "camera" and countdown < 0.: rig.drag(delta)

func zoom_by(factor):
 if page == "camera" and countdown < 0.: rig.magnify(factor)

func suspend():
 if page == "" or _paused: return
 _paused = true
 _cancel()
 if is_instance_valid(editor): editor.release_focus()
 _render()

func resume():
 if page == "" or not _paused: return
 if not _live():
  release()
  return
 _paused = false
 _render()
 canvas.queue_redraw()

func _drop_editor():
 if is_instance_valid(editor):
  editor.release_focus()
  editor.hide()
  editor.queue_free()
 editor = null

func _go(next):
 turn = 0.
 _cancel()
 hot.clear()
 message = ""
 if next != "edit": _drop_editor()
 if next not in ["review","full"]:
  pending = []
  _draft = {}
  textures.erase(-1)
 if next == "camera":
  textures.clear()
  entry = {}
  note = ""
  clue = ""
 elif next == "album":
  entry = Book.entry(data,album,index)
  note = entry.get("text","")
  clue = Book.hint(data,album,index)
 elif next == "edit":
  _variant = 0
  editor = TextEdit.new()
  editor.name = "Line"
  editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
  editor.text = note if note != "" else Book.suggest(data,album,index,_variant)
  canvas.add_child(editor)
  editor.set_caret_column(editor.text.length())
  if not DisplayServer.is_touchscreen_available(): editor.grab_focus()
 page = next
 _render()
 canvas.queue_redraw()

func photo(slot):
 if slot == -1: return textures.get(-1)
 if slot < 0 or slot >= album.size(): return null
 if not textures.has(slot):
  for old in textures.keys():
   if old != -1 and (page == "full" or absi(old-index)>1):
    textures.erase(old)
  textures[slot] = Exposure.decode(album[slot])
 return textures[slot]

func _try_save(phone,book) -> bool:
 # The host owns the save boundary: it must persist both proposed values
 # together before any live phone data changes. Never register a test key.
 if _writing or not _persist.is_valid() or not _g.sim.is_solo() or _g.sim.source == "blocked": return false
 if _phone != Phone.read(_g.s) or not Phone.valid(phone,_g.s) or not Book.valid(book,_g.s): return false
 _writing = true
 var ok = _persist.call(phone.duplicate(true),book.duplicate(true))
 _writing = false
 if ok != true: return false
 _g.s.extensions.get_or_add("lights",{})["phone"] = phone.duplicate(true)
 _phone = phone
 album = phone.album
 data = book
 return true

func _keep():
 var phone = _phone.duplicate(true)
 if phone.is_empty(): phone = {"chat":{},"post":0,"topic":0,"order":[],"album":[]}
 var book = data
 if album.size() >= Phone.CAP:
  if page != "full": return _go("full")
  book = Book.remove(book,album,album.size()-1)
  phone.album.pop_back()
 phone.album.push_front(pending)
 book = Book.record(book,phone.album,_g.s,_draft.mode,_draft.who,pending[4],_draft.weather)
 if Book.entry(book,phone.album,0).is_empty() or not _try_save(phone,book):
  return _tell("Could not save. Please try again.")
 index = 0
 textures = {0:textures[-1]}
 _go("album")
 _tell("Photo saved.")

func _delete():
 var phone = _phone.duplicate(true)
 var book = Book.remove(data,album,index)
 phone.album.remove_at(index)
 if not _try_save(phone,book): return _tell("Could not save. Please try again.")
 textures.clear()
 index = maxi(0,mini(album.size()-1,index))
 _go("album")
 _tell("Photo deleted.")

func _save_line():
 var line = editor.text.strip_edges()
 if not Book.line_ok(line): return _tell("Use one English line, up to 160 characters.")
 var book = Book.write(data,album,index,line)
 if Book.entry(book,album,index).get("text") != line or not _try_save(_phone,book):
  return _tell("Could not save. Please try again.")
 _go("album")
 _tell("Entry saved.")

func action(id) -> bool:
 if page == "" or _paused or _writing or not id.begins_with("journal:"): return false
 if not _live():
  release()
  return false
 var op = id.trim_prefix("journal:")
 if op == "back": return back(_g,_f)
 if _capturing > 0 or countdown >= 0.: return false
 canvas.queue_redraw()
 if op == "lang":
  _g.toggle_language()
  return true
 if op == "hint" and page in ["album","edit"]:
  hints = not hints
  return true
 match page:
  "camera":
   match op:
    "scene","selfie","pair":
     if rig.choose(op):
      mode = op
      message = ""
     else:
      _tell("Stand closer to a neighbor.")
    "grid": grid = not grid
    "timer": timer = 3 if timer == 0 else 0
    "in": zoom_by(1.16)
    "out": zoom_by(1./1.16)
    "shutter":
     if timer > 0: countdown = float(timer)
     else: _arm()
    "album": _go("album")
    _: return false
  "review":
   match op:
    "keep": _keep()
    "retake": _go("camera")
    _: return false
  "full":
   if op != "replace": return false
   _keep()
  "album":
   if op == "camera": _go("camera")
   elif album.is_empty(): return false
   elif op in ["next","prev"]:
    var step = 1 if op == "next" else -1
    if index+step < 0 or index+step >= album.size(): return false
    index += step
    _go("album")
    if not _f.reduced_motion: turn = float(step)
   elif op == "edit": _go("edit")
   elif op == "enlarge": _go("large")
   elif op == "delete": _go("delete")
   else: return false
  "delete":
   if op == "confirm": _delete()
   elif op == "delete_cancel": _go("album")
   else: return false
  "edit":
   if op == "suggest":
    _variant = (_variant+1)%3
    editor.text = Book.suggest(data,album,index,_variant)
    editor.set_caret_column(editor.text.length())
    message = ""
   elif op == "save": _save_line()
   else: return false
  _: return false
 return true

func back(_game,_coast) -> bool:
 if page == "" or _writing: return false
 if not _live():
  release()
  return true
 if countdown >= 0.:
  _cancel()
  canvas.queue_redraw()
  return true
 match page:
  "edit","large","delete": _go("album")
  "full": _go("review")
  "album": _go("camera")
  "camera","review": release()
 return true

func release():
 _cancel()
 _paused = false
 _drop_editor()
 if is_instance_valid(canvas):
  canvas.hide()
  canvas.draw.disconnect(_paint)
  canvas.queue_free()
 canvas = null
 if page != "":
  rig.release()
  if is_instance_valid(_g):
   if is_instance_valid(_street) and _f.stage == _street:
    if is_instance_valid(_street.viewport): _street.viewport.render_target_update_mode = _restore.view
    if is_instance_valid(_street.reflection): _street.reflection.render_target_update_mode = _restore.mirror
   _g.clear_inputs()
   _g.set_process_input(_restore.input)
   _g.set_process(_restore.process)
   if is_instance_valid(_g.ui):
    _g.ui.visible = _restore.hud
    _g.ui.queue_redraw()
 hot.clear()
 textures.clear()
 album = []
 pending = []
 data = {}
 entry = {}
 message = ""
 note = ""
 clue = ""
 page = ""
 _draft = {}
 _restore = {}
 _phone = {}
 _persist = Callable()
 _mock = Callable()
 _g = null
 _f = null
 _street = null
