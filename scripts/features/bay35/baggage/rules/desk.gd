extends RefCounted

# Each manifest has two lookalikes (a/b), an offloaded bag at belt 2 (c)
# and an unarrived stub (d). Names and all claim checks are fictional.
const FLIGHTS := ["MB204", "MB517", "MB802"]
const CASES := [
 [["Ivy","a"], ["Mia","d"], ["Leo","c"], ["Theo","b"]],
 [["Jo","c"], ["Ada","b"], ["Max","a"], ["Ben","d"]],
 [["Eva","b"], ["Oli","c"], ["Lia","d"], ["Kai","a"]]
]
# Keep the entire tag as text. Neither a suffix nor a tag without its
# issuing flight is sufficient proof of ownership.
const TAGS := [
 ["641004","641040","300018","009021"],
 ["158013","158030","020007","803033"],
 ["440080","440008","781061","994016"]
]
const STYLES := [
 [["blue","green","stripe","medium","hard"], ["teal","yellow","dots","small","soft"], ["red","blue","star","large","hard"]],
 [["orange","purple","star","small","soft"], ["red","green","stripe","large","hard"], ["purple","orange","dots","medium","soft"]],
 [["purple","yellow","dots","large","hard"], ["blue","red","star","medium","soft"], ["green","blue","stripe","small","hard"]]
]

var _index := 0
var _case_index := 0
var _bags := []
var _checks := {}
var _request := {}
var _item := {}
var _belt := 1
var _asked := false
var _detail := false
var _flipped := false
var _verified := false
var _cleared := false
var _done := false
var _report := ""
var _delivered := ""
var _returned := 0
var _reports := 0
var _errors := 0
var _event := "intro"
var _elapsed := 0.0

func _init():
 reset()

func _bag(key: String, flight: String, tag: String, style: Array, belt: int) -> Dictionary:
 return {
  "id": ["","j","k"][_index] + key, "flight": flight, "tag": tag,
  "color": style[0], "strap": style[1], "pattern": style[2],
  "size": style[3], "material": style[4], "belt": belt
 }

func reset(index: int = 0) -> void:
 if index < 0 or index >= FLIGHTS.size(): return
 _index = index
 _reports = 0
 _returned = 0
 _errors = 0
 _elapsed = 0.0
 var style = STYLES[index]
 var tags = TAGS[index]
 var flight = FLIGHTS[index]
 var other = FLIGHTS[(index + 1) % FLIGHTS.size()]
 _checks = {
  "a": _bag("a",flight,tags[0],style[0],1),
  "b": _bag("b",flight,tags[1],style[0],1),
  "c": _bag("c",flight,tags[2],style[1],2),
  "d": _bag("d",flight,tags[3],style[2],0)
 }
 # Belt 1 also has a similarly coloured case, and a bag from another
 # flight carrying the *same* six digits as the unarrived bag.
 var near = style[0].duplicate()
 near[0] = ["teal","yellow","blue"][index]
 var offset := str(71 + index)
 _bags = [
  _checks.b,
  _bag("e",flight,offset+"5842",near,1),
  _bag("f",other,tags[3],style[2],1),
  _checks.a,
  _bag("g",flight,offset+"1724",["yellow","red","dots","large","soft"],1),
  _bag("h",other,offset+"3792",style[1],1),
  _bag("i",other,tags[0],style[0],2),
  _bag("l",flight,offset+"2238",["red","blue","stripe","medium","soft"],2),
  _checks.c,
  _bag("m",other,offset+"3191",["green","orange","star","small","hard"],2),
  _bag("n",flight,offset+"8825",["orange","blue","dots","large","soft"],2)
 ]
 _open(0)

func _open(number: int) -> void:
 _case_index = number
 _request = _checks[CASES[_index][number][1]]
 _belt = 1
 _put_down()
 _asked = false
 _detail = false
 _cleared = false
 _done = false
 _report = ""
 _delivered = ""
 _event = "intro"

func _put_down() -> void:
 _item = {}
 _flipped = false
 _verified = false

func tick(dt: float) -> void:
 if not _done and is_finite(dt) and dt > 0.0: _elapsed += dt

func _waiting() -> String:
 if _done: return ""
 var key = CASES[_index][_case_index][1]
 if key != "a" and key != "b": return ""
 for i in range(_case_index + 1, CASES[_index].size()):
  if CASES[_index][i][1] in ["a","b"]: return CASES[_index][i][0]
 return ""

func view() -> Dictionary:
 var queue = CASES[_index]
 return {
  "flight": FLIGHTS[_index], "flights": FLIGHTS.duplicate(), "index": _index,
  "case_index": _case_index, "total": queue.size(), "name": queue[_case_index][0],
  "request": _request.duplicate(), "waiting": _waiting(), "bags": _bags.duplicate(true),
  "belt": _belt, "held": _item.get("id",""), "item": _item.duplicate(),
  "asked": _asked, "detail": _detail, "flipped": _flipped, "verified": _verified,
  "cleared": _cleared, "done": _done, "complete": _done and _case_index == queue.size()-1,
  "delayed": not _report.is_empty(), "report": _report, "delivered": _delivered,
  "score": _returned + _reports, "returned": _returned, "reports": _reports,
  "errors": _errors, "event": _event, "elapsed": _elapsed
 }

func act(action: String) -> void:
 if action in ["flight:0","flight:1","flight:2"]:
  var target := action.right(1).to_int()
  if target != _index: reset(target)
  return
 if action == "replay":
  reset(_index)
  return
 if _done:
  if action == "next" and _case_index + 1 < CASES[_index].size():
   _open(_case_index + 1)
  return
 if action.begins_with("take:"):
  if not _item.is_empty():
   _event = "need_return"
   return
  for bag in _bags:
   if bag.id == action.trim_prefix("take:") and bag.belt == _belt:
    _item = bag
    _event = "take"
    return
  return
 match action:
  "ask":
   _asked = true
   _event = "ask"
  "detail":
   _detail = true
   _event = "detail"
  "belt:1","belt:2":
   if not _item.is_empty():
    _event = "need_return"
    return
   _belt = action.right(1).to_int()
   _event = "belt"
  "return":
   if not _item.is_empty():
    _put_down()
    _event = "return"
  "flip":
   if _item.is_empty():
    _event = "need_bag"
    return
   _flipped = true
   _event = "flip"
  "verify","give":
   _inspect(action == "give")
  "scan","delay":
   _trace(action == "delay")

func _matches(bag: Dictionary) -> bool:
 return bag.flight == _request.flight and bag.tag == _request.tag

func _inspect(hand_over: bool) -> void:
 if _item.is_empty():
  _event = "need_bag"
 elif not _asked:
  _event = "need_ask"
 elif not _flipped:
  _event = "need_flip"
 elif not _matches(_item):
  _errors += 1
  if _item.flight != _request.flight:
   _event = "wrong_flight"
  elif not _waiting().is_empty() and _item in [_checks.a,_checks.b]:
   _event = "other_owner"
  else:
   _event = "wrong_tag"
 elif not hand_over:
  _verified = true
  _event = "verified"
 elif not _verified:
  _event = "need_verify"
 else:
  _delivered = _item.id
  _bags.erase(_item)
  _put_down()
  _returned += 1
  _done = true
  _event = "given"

func _trace(file_report: bool) -> void:
 if not _item.is_empty():
  _event = "need_return"
  return
 if not _asked:
  _event = "need_ask"
  return
 if file_report and not _cleared:
  _event = "need_scan"
  return
 # The final unloading manifest spans both belts, even when the player
 # happens to be looking at a different carousel or the bag is out of view.
 for bag in _bags:
  if _matches(bag):
   _event = "found" if bag.belt == _belt else "wrong_belt"
   return
 if not file_report:
  _cleared = true
  _event = "cleared"
  return
 _report = "%s-%02d" % [_request.flight,_case_index + 1]
 _reports += 1
 _done = true
 _event = "delayed"
