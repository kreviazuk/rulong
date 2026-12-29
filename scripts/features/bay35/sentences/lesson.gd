extends RefCounted

const Rules = preload("res://scripts/features/bay35/sentences/rules/round.gd")
const ROOMS = ["kitchen","classroom","beach"]
const LENGTH = 5
var rules = Rules.new()
var room = ""
var review = false
var source_ids = []
var matches = {}
var priority = []
var tasks = []
var task = {}
var history = []
var verdict = {}
var chunks = []
var selected = -1
var attempts = 0
var round_index = 0
var first_pass = 0
var alternative = {}
var comparing = false
var _edits = []

# Keep the preview order, including which homonym was selected. Never sort
# the live list, sync a save or use the quiz reward pipeline.
func read_source(park):
 review = park.review
 source_ids = []
 if park.spoken >= 0 and park.spoken < park.cards.size():
  source_ids.append(park.cards[park.spoken][0])
 for card in park.cards:
  if not source_ids.has(card[0]):source_ids.append(card[0])
 priority = []
 if park.spoken >= 0 and not source_ids.is_empty():priority.append(source_ids[0])
 var missed = park.book.progress.get("missed",{})
 for id in source_ids:
  if missed.has(id) and id not in priority:priority.append(id)
 var supported = {}
 for name in ROOMS:supported[name] = {}
 for row in rules.catalog(park.book):
  for id in row.ids:supported[row.room][id] = true
 room = ROOMS[0]
 matches = {}
 for name in ROOMS:
  matches[name] = 0
  for id in source_ids:
   if supported[name].has(id):matches[name] += 1
  if matches[name] > matches[room]:room = name
 # A selected card takes priority over a popular theme.
 if park.spoken >= 0:
  for name in ROOMS:
   if supported[name].has(source_ids[0]):
    room = name
    break
 if matches[room]==0 and not source_ids.is_empty():
  var idx = park.book.owner.get(source_ids[0],-1)
  if idx>=0:
   var area = park.book.areas[park.book.levels[idx].zone].title
   if area in ["Food","Home","Family"]:room = "kitchen"
   elif area in ["Travel","Explore","Leisure"]:room = "beach"
   else:room = "classroom"
 round_index = 0

func plan(book,choice,repeat_misses=false):
 var lessons = []
 if repeat_misses:
  for row in history:
   if not row.correct:lessons.append(rules.retheme(row.task,choice))
 var fresh = rules.build(book,choice,source_ids,round_index,priority)
 if fresh.size() != LENGTH:return false
 var chosen = {}
 for row in lessons:chosen[row.id] = true
 for row in fresh:
  if lessons.size() >= LENGTH:break
  if not chosen.has(row.id):
   lessons.append(row)
   chosen[row.id] = true
 if lessons.size() != LENGTH:return false
 room = choice
 tasks = lessons
 history = []
 first_pass = 0
 reset_question()
 return true

func reset_question():
 task = tasks[history.size()] if history.size() < tasks.size() else {}
 attempts = 0
 alternative = {}
 comparing = false
 chunks = []
 verdict = {}
 selected = -1
 _edits.clear()

func complete_question():
 if history.size() == tasks.size() or tasks[history.size()].id != task.id:return
 var clean = attempts == 0
 history.append({"task":task,"answer":chunks.duplicate(),"errors":attempts,"correct":clean})
 if clean:first_pass += 1

func available(index):
 var token = task.bank[index]
 return chunks.count(token) < task.bank.count(token) or (selected >= 0 and chunks[selected] == token)

func _commit_edit(arr,focus=-1):
 if arr == chunks:return false
 _edits.append(chunks)
 if _edits.size() > 24:_edits.pop_front()
 chunks = arr
 selected = focus
 return true

func add_token(index,at=-1):
 if index < 0 or index >= task.bank.size():return false
 var token = task.bank[index]
 if chunks.count(token) >= task.bank.count(token):return false
 var arr = chunks.duplicate()
 if at >= 0 and at < arr.size():arr[at] = token
 elif arr.size() < task.bank.size():arr.append(token)
 else:return false
 return _commit_edit(arr)

func move_token(index,at):
 if index < 0 or index >= chunks.size():return false
 var arr = chunks.duplicate()
 var word = arr.pop_at(index)
 var into = clampi(at,0,arr.size())
 arr.insert(into,word)
 return _commit_edit(arr,into)

func undo_edit():
 if selected >= 0:
  var arr = chunks.duplicate()
  arr.remove_at(selected)
  return _commit_edit(arr)
 if _edits.is_empty():return false
 chunks = _edits.pop_back()
 return true

func shown_chunks():
 return alternative.chunks if comparing else chunks

func shown_sentence():
 return _as_sentence(shown_chunks())

func sentence():
 return _as_sentence(chunks)

func _as_sentence(tiles):
 if tiles.is_empty():return ""
 var phrase = " ".join(tiles).replace(" then ",", then ").replace("then Put ","then put ").replace("then Place ","then place ")
 return phrase.left(1).to_upper()+phrase.substr(1)+"."
