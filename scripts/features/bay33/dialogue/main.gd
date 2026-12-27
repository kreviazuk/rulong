extends RefCounted

# The host registers screen/dialogue as a full-screen casual conversation.
# Learning.tick then leaves polling to this owner, including during a retry.
const PAGE = "screen/dialogue"
const LIMIT = 90.
const Turns = preload("res://scripts/features/bay33/dialogue/turn.gd")
const Book = preload("res://scripts/features/bay33/dialogue/rules/memory.gd")
const Scene = preload("res://scripts/features/bay33/dialogue/art/scene.gd")
const ChatPanel = preload("res://scripts/features/bay33/dialogue/feedback/panel.gd")
var scene = Scene.new()
var panel = ChatPanel.new()
var state = {"phase":"closed"}
var voice
var simulated = false
var memory_data = {}
var persist:Callable

var _book = Book.new()
var _game:WeakRef
var _life
var _old = {}
var _editor:LineEdit
# Remember only the chosen event ID for a later conversation in another
# location. Resolve it against the book again, never a cached sentence.
var _focus = {}
var _views = []
var _paused = false
var _press = {}
var _elapsed = 0.
var _quality = -1
var _hints = true
var _zh = false
var _retry = []
var _spoken = false

func attach(g,_f):
 if _game != null and (_game.get_ref() != g or not is_same(g.s,_life)):
  release()
  memory_data = {}
  _focus.clear()
  voice = null
 _game = weakref(g)
 _life = g.s
 if voice == null:voice = g.venues.learning.voice
 return true

# Only this branch's candidate value is cloned into the working snapshot.
# Never put an unregistered lights key in the running game's save.
func _update(g,forget_id=""):
 var copy = g.s.duplicate()
 copy.extensions = g.s.extensions.duplicate()
 copy.extensions.lights = copy.extensions.get("lights",{}).duplicate()
 copy.extensions.lights[Book.KEY] = memory_data.duplicate(true)
 var ok = _book.sync(copy,state.npc) if forget_id == "" else _book.forget(copy,state.npc,forget_id)
 if not ok:return false
 var next = copy.extensions.lights[Book.KEY]
 if next != memory_data and persist.is_valid() and persist.call(next.duplicate(true)) != true:
  state.note = "save_failed"
  return false
 memory_data = next
 state.events = _book.events(copy,state.npc)
 return true

func open(g,f,context):
 if not context is Dictionary or _paused or g.venues.screen_for(PAGE).is_empty():return false
 var who = Book.resident(g.s,context.get("npc"))
 if who < 1 or g.sim.source == "blocked":return false
 var place = context.get("place","Cafe" if g.room == 0 else "Harbor")
 if place not in ["Cafe","Harbor"]:return false
 var learn = g.venues.learning
 var switching = state.phase != "closed"
 if not switching:
  if learn.cafe_voice.active or not learn.chat.order.is_empty() or learn.voice.pending != "":return false
  if g.page == learn.PAGE and (learn.mode not in ["hub","contacts","chat","dialogue"] or (learn.mode == "chat" and not learn.chat.casual)):return false
  if is_instance_valid(learn.input) and not (g.page == learn.PAGE and learn.mode == "chat"):return false
 else:
  _close(g,true)
 attach(g,f)
 if voice.pending != "" or not Book.valid(memory_data,g.s):return false
 var npc = who-1
 _old = {"page":g.page,"chat":learn.chat,"mode":learn.mode}
 if g.page == learn.PAGE and learn.mode == "chat":
  # A direct street chat returns to the street; a directory visit to contacts.
  # Release its portrait and never restore a stale pre-forget sentence.
  if not g.testing:DisplayServer.tts_stop()
  learn.stage.release()
  learn.close_input()
  if learn.from_contacts:_old.mode = "contacts"
  else:
   _old.page = learn.origin
   _old.mode = ""
  _old.chat = Turns.Chat.new()
 learn.chat = Turns.Chat.new()
 if npc < 16:
  learn.chat.begin(g,npc,true)
 else:
  learn.chat.npc = npc
  learn.chat.casual = true
 learn.mode = "chat"
 g.display(PAGE)
 learn.make_input(g)
 _editor = learn.input
 _editor.text_submitted.connect(_submitted)
 state = {"npc":npc,"place":place,"name":learn.chat.name_of(g),"phase":"idle","panel":"chat",
  "line":"","last":"","source":"preset","note":"","turn":0,"confirm":"","events":[],"event":{},
  "words":[],"term":0,"meaning":"","correction":{},"sample":"","hints":_hints,"hint_zh":_zh,
  "mic":not g.testing and voice.has_mic()}
 _freeze(f)
 _mount(g,f)
 if not _update(g):state.note = "save_failed"
 var picked = _event(_focus.get(npc,""))
 if picked.is_empty() and state.events:picked = state.events.front()
 _topic(g,picked)
 return true

func _freeze(f):
 var targets = []
 if is_instance_valid(f.stage):targets.append_array([f.stage.viewport,f.stage.reflection])
 if f.mode == "home" and is_instance_valid(f.home.stage):targets.append(f.home.stage.viewport)
 for view in targets:
  if not is_instance_valid(view):continue
  if not _views.any(func(row):return row[0] == view):
   _views.append([view,view.render_target_update_mode])
  view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _mount(g,f):
 _quality = f.quality
 scene.mount(g,f,state.npc,{"npc":state.npc,"place":state.place})
 scene.pose("think" if state.phase == "waiting" else "listen")

func _submitted(text):
 var g = _game.get_ref()
 if is_instance_valid(g) and _owns_editor(g):command(g,g.venues.coast,"dialogue:send",text)

func _owns_editor(g):
 return is_instance_valid(_editor) and g.venues.learning.input == _editor

func _stop_speech():
 if _spoken:DisplayServer.tts_stop()
 _spoken = false

func _say(g,text):
 if not g.testing and text != "":
  g.speak(text)
  _spoken = true

func _topic(g,event):
 _stop_speech()
 _retry = []
 state.event = event
 state.last = ""
 state.correction = {}
 state.phase = "idle"
 state.source = "preset"
 state.line = Turns.opening(state,int(g.s.day))
 state.words = []
 state.meaning = ""
 state.confirm = ""
 var learn = g.venues.learning
 var chat = learn.chat
 chat.history.clear()
 chat.last = ""
 chat.line = [state.line,""]
 chat.opening = state.line
 chat.correction = {}
 learn.input.clear()
 _panel(g,"chat")
 scene.pose("speak")

func _panel(g,kind):
 state.panel = kind
 var input = g.venues.learning.input
 if input.has_focus():input.release_focus()
 input.visible = kind == "chat" and state.phase != "bye"
 state.sample = panel.sample(state)
 panel.layout(g,state,input)
 _press.clear()
 g.hitboxes.clear()
 g.ui.queue_redraw()

func _send(g,text,retry=false):
 var learn = g.venues.learning
 var chat = learn.chat
 if voice.pending != "" or state.phase not in ["idle","reply"]:return false
 var line = Turns.World.clean(text.left(120))
 if line.is_empty():
  state.note = "empty"
  return false
 if not retry:
  _retry = chat.history.duplicate(true)
  learn.input.clear()
 if learn.input.has_focus():learn.input.release_focus()
 _stop_speech()
 state.note = ""
 state.last = line
 state.correction = Turns.recast(line)
 chat.last = line
 chat.correction = state.correction
 state.phase = "waiting"
 _elapsed = 0.
 scene.pose("think")
 # Use the coast plug-in only. No desktop helper, model path, network or
 # fallback model. Tests explicitly supply their scripted MapleVoice device.
 if not simulated and (g.testing or OS.get_name() != "Android" or not Engine.has_singleton("MapleVoice")):
  _finish(g,"missing")
 else:
  voice.ask(Turns.prompt(g,state,_retry,chat.opening))
 return true

func _finish(g,source,answer=""):
 var chat = g.venues.learning.chat
 state.source = source
 state.phase = "reply"
 state.line = answer if answer != "" else Turns.preset(state)
 state.sample = panel.sample(state)
 chat.line = [state.line,""]
 # A cancelled retry leaves the exchange still visible on screen intact.
 chat.history = _retry.duplicate(true)
 chat.history.append([state.last,state.line])
 if chat.history.size() > 2:chat.history.pop_front()
 chat.live = source == "model"
 chat.local_reply = answer == ""
 scene.pose("speak")
 _say(g,state.line)

func _cancel():
 if state.phase in ["waiting","mic"]:
  voice.cancel()
  state.phase = "idle"
  state.source = "cancelled"
  _elapsed = 0.
  scene.pose("listen")

func _poll(g,dt):
 _elapsed += dt
 if _elapsed >= LIMIT:
  if state.phase == "mic":
   _cancel()
   state.note = "mic_error"
  else:
   voice.cancel()
   _finish(g,"timeout")
  return
 var result = voice.poll()
 if result == "":return
 if state.phase == "mic":
  state.phase = "idle"
  if result.begins_with("heard:"):
   g.venues.learning.input.text = result.substr(6).left(120)
   state.note = "check"
  else:state.note = "mic_error"
  scene.pose("listen")
  return
 if result == "cancelled":
  _cancel()
  return
 if result == "model_missing":
  _finish(g,"missing")
  return
 if result == "empty" or result.trim_prefix("answer:").strip_edges().is_empty():
  _finish(g,"empty")
  return
 var answer = Turns.answer(result,state)
 if answer == "" or (not simulated and voice.reply_model != "Qwen3-4B"):
  _finish(g,"error")
 else:
  _finish(g,"mock" if simulated else "model",answer)

func tick(g,f,dt):
 if state.phase == "closed":return
 if g.page != PAGE or not _owns_editor(g) or not is_same(_life,g.s):
  _close(g,g.page == PAGE)
  return
 if _paused:return
 if _quality != f.quality:
  scene.release()
  _mount(g,f)
 _freeze(f)
 if state.phase == "bye":
  _elapsed += dt
  if _elapsed >= .72:
   _close(g,true)
   return
 elif state.phase in ["waiting","mic"]:_poll(g,dt)
 scene.tick(g,f,dt)
 panel.layout(g,state,g.venues.learning.input)

func draw(g,_f):
 if state.phase == "closed" or g.page != PAGE:return false
 g.origin = Vector2.ZERO
 scene.draw(g)
 panel.draw(g,state,g.venues.learning.input)
 return true

func _words(g):
 var words = []
 for m in Turns.Guard._re("[A-Za-z]+(?:'[A-Za-z]+)?").search_all(state.line.replace("’","'")):
  var word = m.get_string().to_lower()
  if word not in words:words.append(word)
  if words.size() == 24:break
 if words.is_empty():return
 state.words = words
 _word(g,0)
 _panel(g,"words")

func _word(g,index):
 if index < 0 or index >= state.words.size():return
 state.term = index
 var learn = g.venues.learning
 if learn.Book.lexicon.is_empty():
  learn.Book.lexicon = JSON.parse_string(FileAccess.get_file_as_string("res://data/lookup.json"))
 var old = [learn.words,learn.term]
 learn.words = state.words
 learn.term = index
 state.meaning = learn.meaning(g.language)
 learn.words = old[0]
 learn.term = old[1]

func _event(id):
 for event in state.events:
  if event.id == id:return event
 return {}

func _forget(g,id):
 if id == "" or _event(id).is_empty():return false
 _cancel()
 if not _update(g,id):
  state.note = "save_failed"
  return false
 if _focus.get(state.npc) == id:_focus.erase(state.npc)
 voice.cancel()
 # Clear even another topic's short-lived turns. No editor, retry buffer or
 # prompt should retain a sentence from the deleted exchange.
 state.note = "forgot"
 _topic(g,state.events.front() if state.events else {})
 scene.pose("nod")
 return true

func command(g,f,action,value=""):
 if state.phase == "closed" or g.page != PAGE or _paused or not action.begins_with("dialogue:"):return false
 var op = action.get_slice(":",1)
 var id = action.get_slice(":",2)
 var input = g.venues.learning.input
 if op == "back":return back(g,f)
 if state.phase == "bye":return false
 if op == "bye":
  _cancel()
  _stop_speech()
  state.phase = "bye"
  state.line = "See you soon, Dad!" if state.npc == 15 else "See you around!"
  state.note = ""
  _elapsed = 0.
  scene.pose("bye")
  _panel(g,"chat")
  return true
 if op == "forget":return _forget(g,value)
 if op == "cancel" and state.phase in ["waiting","mic"]:
  _cancel()
  return true
 if op == "mic" and state.mic and state.panel == "chat" and state.phase != "waiting":
  if input.has_focus():input.release_focus()
  if state.phase == "mic" and voice.pending != "listening":
   _cancel()
   return true
  if state.phase != "mic":
   _elapsed = 0.
   state.phase = "mic"
   state.note = ""
   scene.pose("listen")
  voice.mic(g)
  return true
 if state.phase in ["waiting","mic"]:return false
 if state.panel != "chat":
  match op:
   "word":
    if not id.is_valid_int():return false
    _word(g,int(id))
   "say_word":
    if state.panel == "words":_say(g,state.words[state.term])
   "recall","erase":
    var selected = _event(id)
    if selected.is_empty() or state.panel != "memories":return false
    if op == "recall":
     state.note = ""
     _focus[state.npc] = id
     _topic(g,selected)
    else:
     state.confirm = id
     _panel(g,"confirm")
   "confirm":
    if state.panel != "confirm":return false
    return _forget(g,state.confirm)
   _:return false
  return true
 state.note = ""
 match op:
  "send":return _send(g,value if value != "" else input.text)
  "retry":
   if state.last == "":return false
   return _send(g,state.last,true)
  "example","recast":
   input.text = state.correction.get("sentence",state.sample) if op == "recast" else state.sample
   input.caret_column = input.text.length()
   scene.pose("nod")
  "hints":
   _hints = not _hints
   state.hints = _hints
  "hint_zh":
   _zh = not _zh
   state.hint_zh = _zh
  "topic":
   state.turn += 1
   _focus.erase(state.npc)
   _topic(g,{})
  "memories":_panel(g,"memories")
  "words":_words(g)
  "listen":
   _say(g,state.line)
   scene.pose("speak")
  _:return false
 return true

# The real LineEdit receives GUI events after _input. Consume the same events
# in the street router so typing, swiping or cancelling cannot move Alex.
func capture_input(g,f,e):
 if state.phase == "closed" or g.page != PAGE:return false
 if _paused or state.phase == "bye":return true
 var input = g.venues.learning.input
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode == KEY_ESCAPE:
   if input.has_focus():input.release_focus()
   else:back(g,f)
  elif not input.has_focus() and state.panel == "chat":
   if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:command(g,f,"dialogue:send")
   elif e.keycode == KEY_R:command(g,f,"dialogue:listen")
   elif e.keycode == KEY_T:input.grab_focus()
  return true
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if not _press.is_empty() and _press.id == (e.index if e is InputEventScreenDrag else -1):
   if e.position.distance_to(_press.point)>18:_press.clear()
  return true
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  if e is InputEventMouseButton and (e.device == -1 or e.button_index != MOUSE_BUTTON_LEFT):return true
  var pointer = e.index if e is InputEventScreenTouch else -1
  var action = g.get_hit(e.position)
  if e.canceled:
   _press.clear()
  elif e.pressed:
   if not _press.is_empty():
    _press.clear()
   elif action.begins_with("dialogue:"):
    _press = {"id":pointer,"point":e.position,"action":action}
  elif not _press.is_empty() and _press.id == pointer:
   var valid = _press.action == action and e.position.distance_to(_press.point)<=18
   _press.clear()
   if valid:command(g,f,action)
 return true

func back(g,_f):
 if state.phase == "closed":return false
 if state.panel == "confirm":
  state.confirm = ""
  state.note = ""
  _panel(g,"memories")
 elif state.panel != "chat":_panel(g,"chat")
 else:_close(g,true)
 return true

func suspend():
 if state.phase == "closed" or _paused:return
 _paused = true
 _press.clear()
 _cancel()
 _stop_speech()
 scene.suspend()
 var g = _game.get_ref()
 if is_instance_valid(g):
  var input = g.venues.learning.input
  if is_instance_valid(input) and input.has_focus():input.release_focus()

func resume():
 if not _paused:return
 _paused = false
 if state.phase != "closed":scene.resume()

func _close(g,restore):
 # Learning.show may already have cancelled our request and installed the
 # next shop's chat and editor. Do not cancel or close that replacement.
 var owns = is_instance_valid(g) and _owns_editor(g)
 if owns:
  _cancel()
  _stop_speech()
 else:
  _spoken = false
  if is_instance_valid(_editor) and not _editor.is_queued_for_deletion():_editor.queue_free()
 _editor = null
 scene.release()
 for row in _views:
  if is_instance_valid(row[0]) and not row[0].is_queued_for_deletion():
   row[0].render_target_update_mode = row[1]
 _views.clear()
 _press.clear()
 _retry = []
 _paused = false
 state = {"phase":"closed"}
 if owns and not _old.is_empty():
  var learn = g.venues.learning
  learn.close_input()
  learn.chat = _old.chat
  learn.mode = _old.mode
  if restore and g.page == PAGE and g.is_inside_tree() and not g.is_queued_for_deletion():
   g.display(_old.page)
 _old = {}

func release():
 if state.phase != "closed":_close(_game.get_ref(),true)
