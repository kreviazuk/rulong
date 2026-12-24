extends RefCounted

const Data = preload("res://scripts/features/coast_stories.gd")
const EXT_KEY = "streetlife"

static func _ext(s) -> Dictionary:
 var exts = s.get("extensions") if s != null else null
 var st = exts.get(EXT_KEY) if exts is Dictionary else null
 return st if st is Dictionary else {}

static func _day(s) -> int:
 var d = s.get("day") if s != null else null
 if (d is int or d is float) and is_finite(float(d)):
  return int(d)
 return 0

static func _weight(cond: String, hour: int, raining: bool) -> int:
 if cond == "rain":
  return 4 if raining else 0
 if cond == "morning":
  return 2 if hour == 0 else 0
 if cond == "evening":
  return 2 if (hour == 1 or hour == 2) else 0
 return 1 if cond == "any" else 0

static func found(s, index: int) -> bool:
 if index < 0 or index >= Data.EVENTS.size():
  return false
 var max_day: int = _day(s)
 if max_day < 1:
  return false
 var ev_id = Data.EVENTS[index]["id"]
 var v = _ext(s).get(ev_id)
 if not (v is int or v is float):
  return false
 var f: float = float(v)
 return is_finite(f) and f >= 1.0 and f <= float(max_day)

static func count(s, who: int = -1) -> int:
 var total: int = 0
 var seen: Dictionary = {}
 for i in range(Data.EVENTS.size()):
  var ev = Data.EVENTS[i]
  if who != -1 and int(ev["who"]) != who:
   continue
  var ev_id = ev["id"]
  if not seen.has(ev_id) and found(s, i):
   seen[ev_id] = true
   total += 1
 return total

static func choose(s, who: int, hour: int, raining: bool, last: int, rng: RandomNumberGenerator) -> int:
 var unseen: Array = []
 var all_cands: Array = []
 for i in range(Data.EVENTS.size()):
  var ev = Data.EVENTS[i]
  if int(ev["who"]) == who and _weight(str(ev["when"]), hour, raining) > 0:
   all_cands.append(i)
   if not found(s, i):
    unseen.append(i)
 var pool: Array = unseen if unseen.size() > 0 else all_cands
 if pool.is_empty():
  return -1
 if pool.size() > 1:
  pool.erase(last)
 if pool.size() == 1:
  return int(pool[0])
 var total_w: int = 0
 var best: int = int(pool[0])
 var best_w: int = -1
 for idx in pool:
  var w: int = _weight(str(Data.EVENTS[idx]["when"]), hour, raining)
  total_w += w
  if w > best_w:
   best_w = w
   best = int(idx)
 if rng == null:
  return best
 var roll: int = rng.randi_range(0, total_w - 1)
 var acc: int = 0
 for idx in pool:
  acc += _weight(str(Data.EVENTS[idx]["when"]), hour, raining)
  if roll < acc:
   return int(idx)
 return int(pool[pool.size() - 1])

static func complete(g, index: int) -> bool:
 if g == null or index < 0 or index >= Data.EVENTS.size():
  return false
 var s = g.s
 if s == null or found(s, index):
  return false
 var ev = Data.dialogue(index, g.sim.with_ruby())
 var ev_id: String = str(ev["id"])
 var st = g.sim.extension_state(EXT_KEY)
 st[ev_id] = _day(s)
 g.sim.dirty = true
 if not g.venues.learning.earn(g, "coast-" + ev_id, str(ev["answer"]), str(ev["meaning"])):
  g.sim.save()
 return true

static func best_new(s, who: int) -> int:
 for i in range(Data.EVENTS.size()):
  if int(Data.EVENTS[i]["who"]) == who and not found(s, i):
   return i
 return -1
