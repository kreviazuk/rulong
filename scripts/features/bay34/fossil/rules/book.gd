extends RefCounted

# Slot and piece indices are anatomical landmarks, independent of screen
# projection. The two leg pairs and the plates / horns are single assemblies.
const Num = preload("res://scripts/features/learning_book.gd")
const KEY = "bay34_fossil"
const FULL = 255
const HISTORY_LIMIT = 96
const CATEGORIES = [[0,1,1,1,2,2,1,1], [0,1,1,1,2,2,1,0]]
const START_TURNS = [[2,3,1,2,3,1,2,1], [1,2,3,1,2,3,1,2]]
const TOOL = ["brush","brush","tap","brush","pick"]

var commit = Callable()
var model := 0
var _cases := [_new_case(0), _new_case(1)]
var _history := [[], []]
var _writing := false

var phase: String:
 get: return _cases[model].phase
var depth: Array:
 get: return _cases[model].depth
var sorted_mask: int:
 get: return _cases[model].sorted
var slots: int:
 get: return _cases[model].slots
var turns: Array:
 get: return _cases[model].turns

static func _new_case(which: int) -> Dictionary:
 return {"phase":"kit", "depth":[0,0,0,0,0,0,0,0], "sorted":0, "slots":0,
  "turns":START_TURNS[which].duplicate()}

static func _pack(case_data: Dictionary) -> Dictionary:
 # Only collected pieces persist. Brush traces and the undo stack are local.
 var found := 0
 for i in 8:
  if case_data.depth[i] == 5:
   found |= 1 << i
 return {"kit":int(case_data.phase != "kit"), "found":found, "sorted":case_data.sorted,
  "slots":case_data.slots, "turns":case_data.turns.duplicate(), "tag":int(case_data.phase == "show")}

static func initial() -> Dictionary:
 return {"model":0, "cases":[_pack(_new_case(0)), _pack(_new_case(1))]}

static func valid(d, _s) -> bool:
 if not d is Dictionary: return false
 if d.is_empty(): return true
 if d.size() != 2 or not Num.integer(d.get("model"), 0, 1): return false
 if not d.get("cases") is Array or d.cases.size() != 2: return false
 for k in 2:
  var record = d.cases[k]
  if not record is Dictionary or record.size() != 6: return false
  for key in ["kit","tag"]:
   if not Num.integer(record.get(key), 0, 1): return false
  for key in ["found","sorted","slots"]:
   if not Num.integer(record.get(key), 0, FULL): return false
  if record.kit == 0 and record.found != 0: return false
  if record.found != FULL and record.sorted != 0: return false
  if record.sorted != FULL and record.slots != 0: return false
  if record.slots != FULL and record.tag != 0: return false
  if not record.get("turns") is Array or record.turns.size() != 8: return false
  for i in 8:
   var turn = record.turns[i]
   if not Num.integer(turn, 0, 3): return false
   if record.sorted != FULL and turn != START_TURNS[k][i]: return false
   if int(record.slots) & (1 << i) and turn != 0: return false
 return true

func restore(d) -> bool:
 if _writing or not valid(d, null): return false
 if d.is_empty(): d = initial()
 model = int(d.model)
 _history = [[], []]
 for k in 2:
  var record = d.cases[k]
  var c := _new_case(k)
  c.sorted = int(record.sorted)
  c.slots = int(record.slots)
  for i in 8:
   c.turns[i] = int(record.turns[i])
   if int(record.found) & (1 << i): c.depth[i] = 5
  if record.kit: c.phase = "dig"
  if record.found == FULL: c.phase = "sort"
  if c.sorted == FULL: c.phase = "build"
  if record.tag: c.phase = "show"
  _cases[k] = c
 return true

func snapshot() -> Dictionary:
 return {"model":model, "cases":[_pack(_cases[0]), _pack(_cases[1])]}

func category(i: int) -> int:
 return CATEGORIES[model][i] if i >= 0 and i < 8 else -1

func ready(which: int) -> bool:
 return which in [0,1] and _cases[which].phase == "show"

func can_undo() -> bool:
 return not _history[model].is_empty()

func act(action: String, i: int = -1, j: int = -1) -> String:
 if _writing: return "save"
 var active := model
 var next: Dictionary = _cases[model].duplicate(true)
 var history: Array = _history[model]
 match action:
  "switch":
   if i not in [0,1]: return "stage"
   if model == i: return "done"
   active = i
   next = _cases[active]
  "reset":
   if phase == "kit": return "done"
   next = _new_case(model)
  "undo":
   if not can_undo(): return "empty"
   next = history.back()
  _:
   var error := _step(next, action, i, j)
   if error != "": return error

 # Publish before changing the visible state or consuming an undo entry.
 # A stale callback must not silently downgrade to an unsaved preview.
 var draft := snapshot()
 draft.model = active
 draft.cases[active] = _pack(next)
 if not commit.is_null() and draft != snapshot():
  if not commit.is_valid(): return "save"
  _writing = true
  var accepted = commit.call(draft)
  _writing = false
  if not accepted is bool or not accepted: return "save"
 match action:
  "switch": model = active
  "reset": history.clear()
  "undo": history.pop_back()
  _:
   if history.size() >= HISTORY_LIMIT: history.pop_front()
   history.append(_cases[model])
 _cases[model] = next
 return ""

func _step(c: Dictionary, action: String, i: int, j: int) -> String:
 if action == "kit":
  if phase != "kit": return "done"
  c.phase = "dig"
  return ""
 if action == "tag":
  if phase == "show": return "done"
  if phase != "build" or slots != FULL: return "incomplete"
  c.phase = "show"
  return ""
 if i < 0 or i >= 8: return "stage"
 var bit := 1 << i
 match action:
  "brush","tap","pick":
   if phase != "dig": return "stage"
   if depth[i] == 5: return "done"
   if TOOL[depth[i]] != action: return TOOL[depth[i]]
   c.depth[i] += 1
   if c.depth.count(5) == 8: c.phase = "sort"
  "sort":
   if phase != "sort": return "stage"
   if sorted_mask & bit: return "done"
   if j != category(i): return "category"
   c.sorted |= bit
   if c.sorted == FULL: c.phase = "build"
  "turn","attach":
   if phase != "build": return "stage"
   if slots & bit: return "done"
   if action == "turn":
    if j not in [-1,1]: return "stage"
    c.turns[i] = posmod(turns[i] + j, 4)
   else:
    if i != j: return "slot"
    if turns[i] != 0: return "turn"
    c.slots |= bit
  "detach":
   if phase != "build" or not (slots & bit): return "stage"
   c.slots &= ~bit
  _:
   return "stage"
 return ""
