extends RefCounted
const Phrases = preload("res://scripts/features/trade_phrases.gd")
const EXT_KEY = "errands_en"
const INTERVALS = [1, 3, 7, 14, 30]
static func plan(s, limit: int = 5, only: int = -1) -> Array:
 if limit <= 0:
  return []
 var day: int = _day(s)
 var store: Dictionary = _store(s)
 var weak_pool: Array = []
 var due_pool: Array = []
 var unseen_by_npc: Dictionary = {}
 for entry in _entries(only):
  var rec: Dictionary = _rec_for(store, entry["id"])
  var is_due: bool = (rec["due"] > 0 and rec["due"] <= day) or rec["weak"]
  if is_due:
   (weak_pool if rec["weak"] else due_pool).append({"id": entry["id"], "npc": entry["npc"], "overdue": day - rec["due"] if rec["due"] > 0 else 0, "lapses": rec["lapses"], "level": rec["level"]})
  elif rec["due"] == 0 and not rec["seen"]:
   unseen_by_npc[entry["npc"]] = unseen_by_npc.get(entry["npc"], []) + [entry]
 weak_pool.sort_custom(_cmp_review)
 due_pool.sort_custom(_cmp_review)
 var result: Array = []
 var last_npc: int = _drain(due_pool, result, limit, _drain(weak_pool, result, limit, -999999))
 _drain(_rotate_unseen(unseen_by_npc, day), result, limit, last_npc)
 return result
static func info(s, id: String) -> Dictionary:
 return _rec_for(_store(s), id)
static func stats(s, only: int = -1) -> Dictionary:
 var day: int = _day(s)
 var store: Dictionary = _store(s)
 var counts: Dictionary = {"due": 0, "new": 0, "learned": 0, "weak": 0, "total": 0}
 for entry in _entries(only):
  var rec: Dictionary = _rec_for(store, entry["id"])
  var is_due: bool = (rec["due"] > 0 and rec["due"] <= day) or rec["weak"]
  counts["total"] += 1
  counts["due"] += int(is_due)
  counts["new"] += int(not is_due and rec["due"] == 0 and not rec["seen"])
  counts["learned"] += int(rec["seen"])
  counts["weak"] += int(rec["weak"])
 return counts
static func mark(sim, id: String, clean: bool) -> int:
 if sim == null or not _has_id(id):
  return -1
 var store = sim.extension_state(EXT_KEY)
 if not (store is Dictionary):
  return -1
 var day: int = _day(sim.s)
 var rec: Dictionary = _rec_for(store, id)
 if not clean:
  if not (rec["weak"] and rec["last"] == day):
   rec["level"] = maxi(0, rec["level"] - 1)
   rec["lapses"] += 1
  rec["due"] = day
  rec["weak"] = true
 else:
  if rec["weak"]:
   rec["weak"] = false
   rec["due"] = day + 1
  elif not rec["seen"] and rec["due"] == 0:
   rec["level"] = 0
   rec["due"] = day + INTERVALS[0]
  elif rec["due"] <= day:
   rec["level"] = mini(INTERVALS.size() - 1, rec["level"] + int(rec["last"] < day))
   rec["due"] = day + INTERVALS[rec["level"]]
  rec["seen"] = true
 rec["last"] = day
 store[id] = rec
 sim.dirty = true
 return rec["due"]
static func _day(s) -> int:
 return maxi(1, _int_val(s.get("day", 1), 1)) if s is Dictionary else 1
static func _store(s) -> Dictionary:
 var exts = s.get("extensions") if s is Dictionary else null
 return exts[EXT_KEY] if (exts is Dictionary and exts.get(EXT_KEY) is Dictionary) else {}
static func _entries(only: int) -> Array:
 var out: Array = []
 var npcs: Array = [only] if only != -1 else Phrases.ROWS.keys()
 npcs.sort()
 for npc in npcs:
  for row in Phrases.ROWS.get(npc, []):
   if row is Dictionary and str(row.get("id", "")) != "":
    out.append({"npc": int(npc), "id": str(row["id"])})
 return out
static func _has_id(id: String) -> bool:
 return _entries(-1).any(func(entry): return entry["id"] == id)
static func _rec_for(store: Dictionary, id: String) -> Dictionary:
 var raw = store.get(id)
 if not (raw is Dictionary):
  return {"level": 0, "due": 0, "lapses": 0, "last": 0, "weak": false, "seen": false}
 var level: int = clampi(_int_val(raw.get("level", 0), 0), 0, INTERVALS.size() - 1)
 var due: int = maxi(0, _int_val(raw.get("due", 0), 0))
 var weak: bool = _bool_val(raw.get("weak", false))
 return {"level": level, "due": due, "lapses": maxi(0, _int_val(raw.get("lapses", 0), 0)), "last": maxi(0, _int_val(raw.get("last", 0), 0)), "weak": weak, "seen": _bool_val(raw.get("seen", false)) if raw.has("seen") else ((due > 0 and not weak) or level > 0)}
static func _rotate_unseen(by_npc: Dictionary, day: int) -> Array:
 var npcs: Array = by_npc.keys()
 npcs.sort()
 var out: Array = []
 var max_len: int = 0
 for npc in npcs:
  max_len = maxi(max_len, by_npc[npc].size())
 for round_idx in max_len:
  for i in npcs.size():
   var list: Array = by_npc[npcs[(i + day - 1) % npcs.size()]]
   if round_idx < list.size():
    out.append(list[(round_idx + day - 1) % list.size()])
 return out
static func _drain(pool: Array, out: Array, limit: int, last_npc: int) -> int:
 while out.size() < limit and not pool.is_empty():
  var pick: int = 0
  for i in pool.size():
   if pool[i]["npc"] != last_npc:
    pick = i
    break
  out.append(pool[pick]["id"])
  last_npc = pool.pop_at(pick)["npc"]
 return last_npc
static func _cmp_review(a: Dictionary, b: Dictionary) -> bool:
 if a["overdue"] != b["overdue"]:
  return a["overdue"] > b["overdue"]
 if a["lapses"] != b["lapses"]:
  return a["lapses"] > b["lapses"]
 return a["level"] < b["level"] if a["level"] != b["level"] else a["id"] < b["id"]
static func _int_val(val, fallback: int) -> int:
 if val is int or (val is float and not is_nan(val) and not is_inf(val)):
  return int(val)
 return int(val) if (val is String and val.is_valid_int()) else fallback
static func _bool_val(val) -> bool:
 return val if val is bool else ((not is_nan(float(val)) and val != 0) if (val is int or val is float) else false)
