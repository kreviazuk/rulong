extends RefCounted

# Independent training rig. Indices always follow the driver (FL, FR, RL, RR).
# "claim" checks the spoken location. Only the instruments determine the repair.
const JOBS = [
 {"spec":"A", "claim":2, "defects":{2:{"tread":1}}},
 {"spec":"A", "claim":-1, "defects":{}},
 {"spec":"B", "claim":1, "defects":{1:{"reading":58}}},
 {"spec":"C", "claim":3, "defects":{3:{"spec":"B"}}},
 {"spec":"B", "claim":0, "defects":{0:{"tread":2}}},
 {"spec":"A", "claim":2, "defects":{2:{"reading":118}}},
 {"spec":"C", "claim":1, "defects":{1:{"tread":1}, 3:{"reading":62}}},
 {"spec":"B", "claim":0, "defects":{0:{"spec":"A"}, 2:{"tread":2}}},
 {"spec":"C", "claim":3, "defects":{}},
 {"spec":"A", "claim":2, "defects":{1:{"spec":"C"}}},
]
const STOCK = {"A":2,"B":2,"C":2}
const WHEEL_COMMANDS = ["wheel:0","wheel:1","wheel:2","wheel:3"]

var _v: Dictionary
var _history: Array
var _original: Array

func _init():
 reset(0)

func reset(index: int):
 var order := index if index >= 0 and index < JOBS.size() else 0
 var job: Dictionary = JOBS[order]
 _history = [[], [], [], []]
 _v = {
  "order":order, "phase":"intake", "selected":-1, "marked":-2, "count":0,
  "wheels":[], "target":job.spec, "stock":STOCK.duplicate(),
  "reason":"", "issue":-1, "can_undo":false,
  "passed":false, "score":0, "faults":[],
 }
 for i in 4:
  var wheel := {
   "spec":job.spec, "reading":86 + (order * 7 + i * 3) % 11,
   "tread":5 + (order + i) % 3, "checked":false, "state":"on", "new_part":false,
  }
  wheel.merge(job.defects.get(i, {}), true)
  wheel.fault = _fault(wheel)
  _v.wheels.append(wheel)
 _original = _v.wheels.duplicate(true)

func snapshot() -> Dictionary:
 var view := _v.duplicate(true)
 view.extra = -1
 for i in 4:
  if view.wheels[i].state != "on" and _original[i].fault.is_empty():
   view.extra = i
   break
 return view

func _fault(w: Dictionary) -> String:
 if w.spec != _v.target: return "spec"
 if w.reading < 80 or w.reading > 100: return "reading"
 if w.tread < 4: return "tread"
 return ""

func _feedback(code: String, wheel := -1, success := false) -> bool:
 _v.reason = code
 _v.issue = wheel
 return success

func _select(i: int):
 _v.selected = i
 _v.can_undo = _v.phase == "service" and not _history[i].is_empty()

func _raise() -> bool:
 if _v.phase == "inspect":
  if _v.count != 4: return _feedback("inspect")
  if _v.marked == -2: return _feedback("mark")
  if _v.marked != JOBS[_v.order].claim: return _feedback("remark", _v.marked)
  if _v.marked >= 0: _v.selected = _v.marked
 _v.phase = "service"
 _select(_v.selected)
 return true

func apply(cmd: String) -> bool:
 # The roller result is stable even if the player taps again during playback.
 if _v.phase == "run": return false
 if _v.phase == "result":
  if cmd != "retry": return false
  if _v.issue >= 0: _v.selected = _v.issue
  _v.faults.clear()
  _v.score = 0
  _v.passed = false
  _feedback("")
  return _raise()
 _feedback("")
 if _v.phase == "intake" and cmd == "accept":
  _v.phase = "inspect"
  return true
 if _v.phase in ["inspect", "service"]:
  var pick := WHEEL_COMMANDS.find(cmd)
  if pick >= 0:
   _select(pick)
   if not _v.wheels[pick].checked:
    _v.wheels[pick].checked = true
    _v.count += 1
   return true
 if _v.phase == "inspect" and cmd in ["mark", "clear"]:
  if cmd == "mark" and _v.selected < 0: return _feedback("select")
  _v.marked = _v.selected if cmd == "mark" else -1
  if _v.marked != JOBS[_v.order].claim: return _feedback("remark", _v.marked, true)
  return true
 if cmd == "raise" and _v.phase in ["inspect", "down"]: return _raise()
 if _v.phase == "service":
  if cmd == "lower":
   for i in 4:
    var state: String = _v.wheels[i].state
    if state == "off": return _feedback("missing", i)
    if state != "on" and state != "tight": return _feedback("loose", i)
   _v.phase = "down"
   _v.can_undo = false
   return true
  return _work(cmd, _v.selected)
 if _v.phase == "down" and cmd == "run":
  _v.phase = "run"
  return true
 return _feedback("step")

func _work(cmd: String, i: int) -> bool:
 if i < 0: return _feedback("select")
 var history: Array = _history[i]
 var w: Dictionary = _v.wheels[i]
 var next: Dictionary = w.duplicate()
 if cmd == "undo":
  if history.is_empty(): return _feedback("undo", i)
  next = history.back()
 elif cmd == "loosen" and w.state in ["on", "tight"]:
  next.state = "loose"
 elif cmd == "remove" and w.state == "loose":
  next = _original[i].duplicate()
  next.checked = true
  next.state = "off"
 elif cmd in ["fit:A", "fit:B", "fit:C"] and w.state == "off":
  next = {"spec":cmd.right(1), "reading":90, "tread":8,
   "checked":true, "state":"fitted", "new_part":true}
  next.fault = _fault(next)
 elif cmd == "tighten" and w.state == "fitted":
  next.state = "tight"
 else:
  return _feedback("step", i)
 # A removed spare may now be on another wheel. Validate before consuming
 # history so undo never duplicates a part or leaves negative inventory.
 if next.new_part and not w.new_part:
  if _v.stock[next.spec] == 0: return _feedback("stock", i)
  _v.stock[next.spec] -= 1
 elif w.new_part and not next.new_part:
  _v.stock[w.spec] += 1
 if cmd == "undo":
  history.pop_back()
 else:
  # Drop a whole off -> fitted -> tight -> loose cycle when history is
  # long. Keep the two original states so the old wheel can always return.
  if history.size() == 34:
   history = history.slice(0, 2) + history.slice(6)
   _history[i] = history
  history.append(w)
 _v.wheels[i] = next
 _v.can_undo = not history.is_empty()
 if next.state == "fitted" and next.fault == "spec":
  return _feedback("spec", i, true)
 return true

func finish_run() -> bool:
 if _v.phase != "run": return false
 _v.phase = "result"
 _v.score = 100
 for i in 4:
  var w: Dictionary = _v.wheels[i]
  var reason := _fault(w)
  if reason.is_empty() and w.new_part and _original[i].fault.is_empty():
   reason = "extra"
  if not reason.is_empty():
   _v.faults.append({"wheel":i, "reason":reason})
   _v.score -= 10 if reason == "extra" else 25
 _v.passed = _v.faults.is_empty()
 if _v.passed: return _feedback("pass", -1, true)
 var first: Dictionary = _v.faults.front()
 return _feedback(first.reason, first.wheel, true)
