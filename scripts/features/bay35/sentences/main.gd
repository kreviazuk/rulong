extends "res://scripts/features/bay35/sentences/lesson.gd"

const Stage = preload("res://scripts/features/bay35/sentences/art/stage.gd")
const SentencePanel = preload("res://scripts/features/bay35/sentences/feedback/panel.gd")
const Controls = preload("res://scripts/features/bay35/sentences/feedback/controls.gd")
const PREFIX = "sentences:"

var panel = SentencePanel.new()
var controls = Controls.new()
var scene
var park
var phase = "closed"
var paused = false
var leaving = true
var bounds = Rect2()
var field = Rect2()
var tray = Rect2()
var hot = {}
var finger: int:
 get:return controls.finger
var card_open = false
var card_index = 0
var card_words = []
var image
var last_spoken = ""
var muted = false
var hint = false
var _game
var _life
var _quality = 1
var _views = []
var _replaying = false
var _saved_focus = -1

static func entry_label(g):
 return SentencePanel.entry_label(g)

func start(_h):
 release()
 leaving = false
 paused = false
 phase = "menu"
 muted = false

func mount(h,g):
 if leaving or _game != null:return false
 var source = g.venues.word_park
 if h.sim != g.sim or source == null or g.page != source.PAGE or source.mode != "preview" or source.cards.is_empty():
  leaving = true
  return false
 park = source
 _game = g
 _life = g.sim
 _quality = clampi(g.venues.coast.quality,0,2)
 _saved_focus = g.focus
 var street = g.venues.coast.stage
 if is_instance_valid(street):
  for view in [street.viewport,street.reflection]:
   if is_instance_valid(view):
    _views.append([view,view.render_target_update_mode])
    view.render_target_update_mode = SubViewport.UPDATE_DISABLED
 g.clear_inputs()
 g.hitboxes.clear()
 g.focus = -1
 read_source(park)
 _resize()
 if not _choose(room):
  release()
  return false
 return true

func _resize():
 var area = _game.get_viewport().get_visible_rect()
 if bounds == area:return
 bounds = area
 var side = clampf(bounds.size.x*.46,486.,580.)
 field = Rect2(bounds.position,Vector2(bounds.size.x-side,bounds.size.y))
 _cancel()
 if scene != null:scene.resize(_pixels())

func _pixels():
 var window = _game.get_window().size
 var scale = minf(float(window.x)/bounds.size.x,float([680,1100,1500][_quality])/field.size.x)
 return Vector2i((field.size*scale).round().max(Vector2(2,2)))

func _cancel():
 controls.cancel()
 hot.clear()

func _set_phase(next):
 phase = next
 _cancel()

func _choose(choice,repeat_misses=false):
 var change = scene == null or choice != room
 if not plan(park.book,choice,repeat_misses):return false
 if change:
  if scene != null:scene.release()
  scene = Stage.new()
  scene.mount(_game,room,_pixels(),_quality)
 scene.prepare(task)
 scene.resume()
 hint = false
 _set_phase("menu")
 return true

func _begin():
 _set_phase("build")
 _speak(task.target)

func _advance():
 _stop()
 hint = false
 if history.size() >= LENGTH:
  scene.suspend()
  _set_phase("result")
 else:
  reset_question()
  scene.prepare(task)
  _begin()

func _run():
 if not editable() or chunks.is_empty() or phase == "observe":return
 selected = -1
 verdict = rules.judge(task,chunks)
 if not verdict.ok:attempts += 1
 if verdict.steps.is_empty():
  _set_phase("observe")
  return
 _play(false)

func _play(replay,compare=false):
 _replaying = replay
 comparing = compare
 _set_phase("acting")
 scene.play(alternative.verdict.steps if comparing else verdict.steps)
 _speak(shown_sentence())

func _finished():
 if not _replaying:
  if verdict.ok:complete_question()
  else:alternative = {"chunks":chunks.duplicate(),"verdict":verdict}
 _set_phase("observe")

func _rewind():
 _stop()
 scene.prepare(task)
 _replaying = false
 verdict = {}
 selected = -1
 _set_phase("build")

func editable():
 return not card_open and (phase == "build" or (phase == "observe" and not verdict.ok))

func select_slot(i):
 if not editable() or i < 0 or i >= chunks.size():return
 selected = i
 _speak(chunks[i])

func _changed():
 if phase == "observe":scene.prepare(task)
 verdict = {}
 _set_phase("build")

func drop_tile(src,index):
 if not editable() or paused or leaving:return
 var i = _index(src.trim_prefix(PREFIX))
 if src.begins_with(PREFIX+"slot:"):
  if move_token(i,index):_changed()
 elif src.begins_with(PREFIX+"pick:"):
  if add_token(i,index):
   _changed()
   _speak(task.bank[i])

func read_tile(key):
 var op = key.trim_prefix(PREFIX)
 var words = task.bank if op.begins_with("pick:") else chunks
 var i = _index(op)
 if i >= 0 and i < words.size():_speak(words[i])

func _speak(text):
 if text.is_empty():return
 last_spoken = text
 if not muted:_game.speak(text)

func _stop():
 if last_spoken != "" and not muted and is_instance_valid(_game) and not _game.testing:
  DisplayServer.tts_stop()
 last_spoken = ""

func _open_cards(ids):
 card_words = []
 for id in ids:
  if park.book.words.has(id) and park.book.words[id] not in card_words:
   card_words.append(park.book.words[id])
 if card_words.is_empty():return
 card_open = true
 scene.suspend()
 _page(0)

func _page(i):
 _cancel()
 card_index = posmod(i,card_words.size())
 var word = card_words[card_index]
 var part = park.regions.get(word[0]) if park.regions is Dictionary else null
 image = park.visual(part) if part is Array and part.size() >= 3 and part[0] == word[2] else null
 _speak(word[2].replace(" / ",", "))

func _close_cards():
 _stop()
 image = null
 card_open = false
 card_words = []
 _cancel()
 if not paused and phase != "result":scene.resume()

func _index(op):
 var number = op.get_slice(":",1)
 return int(number) if number.is_valid_int() and op.count(":") == 1 else -1

func command(key):
 if leaving or paused or _game == null or not key.begins_with(PREFIX):return
 var op = key.trim_prefix(PREFIX)
 match op:
  "exit","back":back()
  "language":
   _game.toggle_language()
   _cancel()
  "mute":
   _stop()
   muted = not muted
  "listen":
   if card_open:_speak(card_words[card_index][2].replace(" / ",", "))
   elif phase != "result":_speak(task.target)
  _:
   if card_open:
    match op:
     "close":_close_cards()
     "prev":_page(card_index-1)
     "more":_page(card_index+1)
   elif op == "card":
    _open_cards(source_ids if phase == "menu" else task.ids+source_ids)
   elif phase == "menu":
    if op == "start":_begin()
    elif op.begins_with("room:") and op.trim_prefix("room:") in ROOMS:
     _choose(op.trim_prefix("room:"))
   elif phase == "result":
    if op == "again":
     round_index += 1
     _choose(room)
    elif op == "retry":
     round_index += 1
     if _choose(ROOMS[(ROOMS.find(room)+1)%ROOMS.size()],true):_begin()
    elif op.begins_with("recap:"):
     var i = _index(op)
     if i >= 0 and i < history.size():_open_cards(history[i].task.ids)
   else:_exercise(op)

func target_words():
 return task.target.replace(",","").replace(".","").replace("“","").replace("”","").split(" ",false)

func _exercise(op):
 if op.begins_with("word:"):
  var i = _index(op)
  var words = target_words()
  if i >= 0 and i < words.size():_speak(words[i])
 elif op == "hint":
  hint = not hint
  if hint:_speak(task.target)
 elif op == "read":_speak(shown_sentence())
 elif op == "compare" and phase == "observe" and verdict.ok and not alternative.is_empty():
  _play(true,true)
 elif op == "undo" and phase == "acting":
  if _replaying:
   # Cancelling a replay restores the settled pose without grading again.
   _stop()
   comparing = false
   scene.play(verdict.steps)
   scene.tick(scene.BEAT*scene.items.size())
   _set_phase("observe")
  else:_rewind()
 elif op == "replay" and phase == "observe" and not verdict.steps.is_empty():_play(true)
 elif op == "next" and phase == "observe" and verdict.ok:_advance()
 elif editable():
  match op:
   "run":_run()
   "undo":
    if undo_edit():_changed()
   "clear":
    if not chunks.is_empty() and _commit_edit([]):_changed()
   "edit":_rewind()
   _:
    var i = _index(op)
    if op.begins_with("pick:"):
     if add_token(i,selected):
      _changed()
      _speak(task.bank[i])
    elif op.begins_with("slot:"):
     if selected == i:selected = -1
     else:select_slot(i)

func back():
 if card_open:_close_cards()
 else:
  leaving = true
  _cancel()
  _stop()

func input(_h,kind,p):
 if leaving or _game == null:return false
 if not paused:controls.pointer(self,kind,p)
 return true

func capture_input(g,_f,e):
 if g != _game or leaving:return false
 if not paused:controls.capture(self,e)
 return true

func tick(_h,dt):
 if leaving or paused or _game == null:return
 _resize()
 if phase == "result" or card_open:return
 var elapsed = clampf(dt,0.,.067)
 controls.tick(self,elapsed)
 scene.tick(elapsed)
 if phase == "acting" and not scene.busy:_finished()

func draw(_h):
 if leaving or scene == null:return
 var saved = _game.origin
 _game.origin = Vector2.ZERO
 hot.clear()
 _game.ui.draw_texture_rect(scene.viewport.get_texture(),field,false)
 panel.draw(_game,self)
 _game.origin = saved

func suspend():
 paused = true
 _cancel()
 _stop()
 if scene != null:scene.suspend()

func resume():
 if leaving:return
 paused = false
 if scene != null and not card_open and phase != "result":scene.resume()

func release():
 suspend()
 leaving = true
 phase = "closed"
 if scene != null:
  scene.release()
  scene = null
 for pair in _views:
  if is_instance_valid(pair[0]):pair[0].render_target_update_mode = pair[1]
 _views.clear()
 # Preview, exact source card and learning state stayed live throughout.
 if is_instance_valid(_game) and _game.sim == _life and _game.page == park.PAGE:
  _game.clear_inputs()
  _game.hitboxes.clear()
  _game.focus = _saved_focus
  _game.ui.queue_redraw()
 _game = null
 _life = null
 park = null
 bounds = Rect2()
 field = Rect2()
 card_open = false
 card_words = []
 image = null
 tasks = []
 history = []
 source_ids = []
 reset_question()
