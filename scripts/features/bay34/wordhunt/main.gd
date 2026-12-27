extends RefCounted

# A temporary activity inside the existing Word Park preview. Only the live
# WordParkBook owns progress, level completion and payment.
const Rounds = preload("res://scripts/features/bay34/wordhunt/rules/round.gd")
const Room = preload("res://scripts/features/bay34/wordhunt/art/room.gd")
const Portrait = preload("res://scripts/features/bay34/wordhunt/art/portrait.gd")
const HuntPanel = preload("res://scripts/features/bay34/wordhunt/feedback/panel.gd")
const Controls = preload("res://scripts/features/bay34/wordhunt/controls.gd")

var rounds = Rounds.new()
var scene
var panel = HuntPanel.new()
var controls = Controls.new()
var field = Rect2()
var hot = {}
var phase = "closed"
var leaving = true
var paused = false
var finger: int:
 get: return controls.finger

var room = ""
var review = false
var practice = true
var matches = {}
var target = -1
var word = []
var picked = []
var history = []
var earned = 0
var errors = 0
var save_failed = false
var hint = false
var last_spoken = ""
var voice_available = false
var location = ""
var card_words = []
var card_index = 0
var image
var portrait
var _portrait_view = Portrait.new()
var park
var _game
var _life
var _level = 0
var _selected_card = []
var _source = []
var _previous = ""
var _submitted = false
var _views = []
var _quality = 1

static func entry_label(g):
 return HuntPanel.entry_label(g)

func start(_h):
 release()
 leaving = false
 paused = false
 phase = "menu"
 practice = true
 room = ""
 _reset_round()

func mount(h,g):
 if leaving or _game != null:return false
 var source = g.venues.word_park
 if source == null or source.mode != "preview" or g.page != source.PAGE or source.cards.is_empty() or h.sim != g.sim:
  leaving = true
  return false
 _game = g
 _life = g.sim
 voice_available = not g.testing and not DisplayServer.tts_get_voices_for_language("en").is_empty()
 park = source
 _level = park.level
 review = park.review
 _selected_card = park.cards[park.spoken] if park.spoken in range(park.cards.size()) else []
 _quality = clampi(g.venues.coast.quality,0,2)
 # The street's reflection can have a different update policy to the main
 # viewport. Restore both exactly, including an already suspended host.
 var stage = g.venues.coast.stage
 if is_instance_valid(stage):
  for view in [stage.viewport,stage.reflection]:
   if is_instance_valid(view):
    _views.append([view,view.render_target_update_mode])
    view.render_target_update_mode = SubViewport.UPDATE_DISABLED
 g.clear_inputs()
 g.hitboxes.clear()
 g.focus = -1
 _resize()
 _menu()
 return not leaving

func _reset_round():
 target = -1
 word = []
 picked = []
 history = []
 earned = 0
 errors = 0
 save_failed = false
 hint = false
 location = ""
 last_spoken = ""
 card_words = []
 card_index = 0
 image = null
 _submitted = false

func _menu():
 _reset_round()
 _show("menu")
 var pool = rounds.catalog(park.book)
 _source = park.book.review_list() if review else park.cards
 matches.clear()
 var ids = park.book.progress.missed if review else {}
 if not review:
  for w in _source:ids[w[0]] = true
 var best = ""
 for name in pool:
  if pool[name].size() != 15:continue
  matches[name] = 0
  for item in pool[name]:
   if ids.has(item.id):matches[name] += 1
  if best == "" or matches[name] > matches[best]:best = name
 if best == "":
  leaving = true
  return
 _select(room if room in matches else best)

func _select(name):
 if not rounds.begin(park.book,name,review,_source):return
 if scene == null or name != room:
  if scene != null:scene.release()
  scene = Room.new()
  room = name
  scene.mount(_game,room,rounds.layout,_pixels(),_quality)
 else:
  scene.mark(-1,false)
  scene.reset_view()
  scene.arrange(rounds.layout)
 if paused:scene.suspend()

func _pixels():
 var width = mini([960,1600,1920][_quality],_game.get_window().size.x)
 return Vector2i(width,roundi(width * field.size.y / field.size.x))

func _resize():
 var area = _game.get_viewport().get_visible_rect()
 if field == area:return
 field = area
 controls.cancel()
 hot.clear()
 if scene != null:scene.resize(_pixels())

func _show(next):
 phase = next
 controls.cancel()
 hot.clear()

func _ask():
 if rounds.remaining() == 0:
  _stop()
  _show("result")
  scene.suspend()
  return
 target = rounds.layout.find(rounds.current())
 word = park.book.words[rounds.current().id]
 location = scene.location(target)
 picked = []
 hint = false
 _submitted = false
 save_failed = false
 _show("find")
 _listen(word)

func _listen(w):
 if w.is_empty():return
 last_spoken = w[2].replace(" / ",", ")
 # Smoke still dispatches to the game's silent speech path. With no voice
 # on a device, keep the written question visible without a blocking notice.
 if voice_available or _game.testing:park.speak(_game,w)

func _sentence(text):
 if text.is_empty():return
 last_spoken = text
 if voice_available or _game.testing:_game.speak(text)

func _stop():
 if last_spoken != "" and voice_available:
  DisplayServer.tts_stop()
 last_spoken = ""

func _answer(slot):
 if phase != "find" or _submitted or slot < 0 or slot >= rounds.layout.size():return
 _submitted = true
 var correct = slot == target
 var payout = 0 if practice else _submit(correct)
 save_failed = payout < 0
 if save_failed:
  _submitted = false
  return
 picked = park.book.words[rounds.layout[slot].id]
 history.append({"word":word,"picked":picked,"correct":correct,"payout":payout,"location":location})
 earned += payout
 if not correct:errors += 1
 _show("hit" if correct else "miss")
 scene.mark(slot,correct)
 _listen(picked)

# submit() calls Life.save() itself on a change. Undo its small working set
# in place on failure. Never overwrite a newer slot or invent a second award.
func _submit(correct):
 var book = park.book
 if _life != _game.sim or _life.choosing or _life.source == "blocked":return -1
 var record = _life.s.extensions.get(book.KEY)
 if not book.valid(record) or not is_same(record,book.progress):return -1
 var id = word[book.ID]
 var known = record.known.has(id)
 var missed = record.missed.has(id)
 var changed = (not known or missed) if correct else not missed
 var cash = _life.s.cash
 var pay = _life.s.pay
 var before = record.missed.duplicate() if missed else {}
 var reward = book.submit(_life,word,correct)
 if not changed or not _life.local or _life.saved:return reward
 _life.s.cash = cash
 _life.s.pay = pay
 if not known:record.known.erase(id)
 if missed:
  # Preserve the original ordering of the review queue.
  record.missed = before
 else:record.missed.erase(id)
 book.sync(_life)
 return -1

func _advance():
 var slots = rounds.layout.duplicate()
 rounds.record(phase == "hit")
 scene.mark(-1,false)
 if slots != rounds.layout:scene.arrange(rounds.layout)
 if scene.zoom > 1.:scene.reset_view()
 _ask()

func _cards(words,index=0):
 if words.is_empty():return
 _previous = phase
 card_words = words
 _show("card")
 scene.suspend()
 _page(index)

func _page(index):
 card_index = posmod(index,card_words.size())
 var card = card_words[card_index]
 var part = park.regions.get(card[0])
 image = park.visual(part) if part is Array and part.size() >= 3 and part[0] == card[2] else null
 # Keep the original picture lookup authoritative. Missing scans can still
 # show the exact object the learner just saw, without storing a new image.
 var slot = -1
 if image == null:
  for i in rounds.layout.size():
   if rounds.layout[i].id == card[0]:
    slot = i
    break
 if slot < 0:
  portrait = null
  _portrait_view.release()
 else:portrait = _portrait_view.show(scene,slot)
 _listen(card)

func back():
 if phase == "card":
  image = null
  portrait = null
  _portrait_view.release()
  card_words = []
  _show(_previous)
  if not paused and phase != "result":scene.resume()
 else:
  leaving = true
  controls.cancel()
  hot.clear()

func command(op):
 if paused or leaving or _game == null:return
 match op:
  "back","exit":back()
  "language":
   _game.toggle_language()
   hot.clear()
  "listen":
   if phase == "card":_listen(card_words[card_index])
   elif phase in ["find","hit","miss"]:_listen(word)
  "play_pick":
   if phase in ["hit","miss"]:_listen(picked)
  "cafe","market","home":
   if phase == "menu" and op in matches and op != room:_select(op)
  "practice","scored":
   if phase == "menu":
    practice = op == "practice"
    _ask()
  "cards":
   if phase == "menu":_cards(rounds.fallback)
  "hint":
   if phase == "find":
    hint = not hint
    if hint:_sentence(panel.prompt(self))
  "sample":
   if phase == "card":_sentence(panel.example(card_words[card_index]))
  "zoom_in","zoom_out","reset":
   if phase == "find":
    if op == "reset":scene.reset_view()
    else:scene.magnify(1. if op == "zoom_in" else -1.)
  "next":
   if phase in ["hit","miss"]:_advance()
  "card":
   if phase in ["hit","miss"]:_cards([word] if phase == "hit" else [word,picked])
  "prev","more":
   if phase == "card":_page(card_index + (1 if op == "more" else -1))
  "again":
   if phase == "result":
    scene.resume()
    _menu()
  _:
   if phase == "result" and op.begins_with("recap:"):
    var index = op.trim_prefix("recap:")
    if index.is_valid_int() and int(index) in range(history.size()):
     var words = []
     for row in history:
      if row.word not in words:words.append(row.word)
     _cards(words,words.find(history[int(index)].word))

func try_pick(p):
 if phase != "find" or not field.has_point(p):return
 var pixel = (p-field.position)*Vector2(scene.viewport.size)/field.size
 _answer(scene.pick(pixel))

func input(_h,kind,p):
 if leaving or paused or _game == null:return false
 controls.pointer(self,kind,p)
 return true

func capture_input(g,_f,e):
 if g != _game or leaving:return false
 if not paused:controls.capture(self,e)
 return true

func tick(_h,dt):
 if leaving or _game == null or paused:return
 _resize()
 if phase not in ["card","result"]:scene.tick(clampf(dt,0.,.067))

func draw(_h):
 if _game == null or scene == null:return
 var old = _game.origin
 _game.origin = Vector2.ZERO
 hot.clear()
 _game.ui.draw_texture_rect(scene.viewport.get_texture(),field,false)
 panel.draw(_game,self)
 _game.origin = old

func suspend():
 paused = true
 controls.cancel()
 _stop()
 if scene != null:scene.suspend()

func resume():
 if leaving:return
 paused = false
 if scene != null and phase not in ["card","result"]:scene.resume()

func release():
 suspend()
 _portrait_view.release()
 leaving = true
 phase = "closed"
 hot.clear()
 if scene != null:
  scene.release()
  scene = null
 for pair in _views:
  if is_instance_valid(pair[0]):pair[0].render_target_update_mode = pair[1]
 _views.clear()
 if is_instance_valid(_game) and _game.sim == _life and _game.page == park.PAGE:
  _game.clear_inputs()
  park.book.sync(_life)
  park.preview(_game,_level,review)
  if park.mode == "preview":park.spoken = park.cards.find(_selected_card)
 _source = []
 _selected_card = []
 park = null
 _life = null
 _game = null
 image = null
 portrait = null
 field = Rect2()
