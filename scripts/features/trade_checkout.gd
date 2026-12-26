extends RefCounted
const Catalog = preload("res://scripts/features/trade_catalog.gd")
const StoreHours=preload("res://scripts/features/coast_night.gd")
const SHOPS = Catalog.SHOPS

var pending: Dictionary = {}
var _intent: Dictionary = {}
var _npc: int = -1
var _busy: bool = false

func offer(npc: int, parsed: Dictionary) -> bool:
 if _busy or not pending.is_empty(): return false
 if not (npc in SHOPS) or typeof(parsed.get("kind")) != TYPE_STRING or parsed["kind"] != "buy": return false
 var q: Dictionary = Catalog.quote(npc, parsed)
 if not _valid_quote(q, npc): return false
 pending = q.duplicate(true)
 _intent = parsed.duplicate(true)
 _npc = npc
 return true

# Voice edits are parsed against a copy. An unclear utterance must not
# invalidate the quote or mutate the snapshot checked by commit().
func current_intent(npc:int)->Dictionary:
 return _intent.duplicate(true) if _npc==npc and not pending.is_empty() else {}

func cancel() -> void:
 pending = {}
 _intent = {}
 _npc = -1

# Invalidate the confirmation before the editor becomes interactive again.
func revise(npc: int) -> Dictionary:
 if _busy or npc != _npc or pending.is_empty(): return {}
 var draft = _intent.duplicate(true)
 cancel()
 return draft

func commit(g, npc: int, from_menu: bool = false) -> String:
 if _busy: return "Checking out…"
 if pending.is_empty() or _intent.is_empty() or _npc < 0: return "No pending order."
 if g == null or typeof(g.s) != TYPE_DICTIONARY or g.sim == null or g.venues == null: return "Store unavailable."
 if not (npc in SHOPS) or npc != _npc or typeof(g.room) != TYPE_INT or g.room != npc: return "Wrong store or owner."
 var closed=StoreHours.closed(g,npc)
 if closed!="":return closed
 var fresh: Dictionary = Catalog.quote(_npc, _intent)
 if not _valid_quote(fresh, _npc) or not _same_quote(pending, fresh): return "Quote expired or changed. Cancel and retry."
 var qty: int = fresh["qty"]
 var cost: int = fresh["cost"]
 if npc == 7 and bool(g.s.get("bike", false)): return "Bicycle already owned."
 _busy = true
 if not g.sim.pay(cost):
  _busy = false
  return "Not enough cash."
 var q: Dictionary = fresh.duplicate(true)
 cancel()
 _apply_purchase(g, npc, q, qty)
 if npc != 0: g.sim.advance(6)
 g.sim.reward(npc + 1, 1)
 g.venues.emit_event(g, "menu_purchase" if from_menu else "english_purchase", {"item": q["item"], "qty": qty, "paid": cost, "day": g.s.get("day", 0)}, npc)
 _busy = false
 return ""

func _valid_quote(q: Dictionary, npc: int) -> bool:
 if q.is_empty() or typeof(q.get("npc")) != TYPE_INT or q["npc"] != npc: return false
 if typeof(q.get("qty")) != TYPE_INT or q["qty"] <= 0: return false
 if typeof(q.get("cost")) != TYPE_INT or q["cost"] <= 0: return false
 return typeof(q.get("item")) == TYPE_STRING and q["item"] != ""

func _same_quote(a: Dictionary, b: Dictionary) -> bool:
 if a.size() != b.size(): return false
 for k in b:
  if not a.has(k) or typeof(a[k]) != typeof(b[k]) or a[k] != b[k]: return false
 return true

func _apply_purchase(g, npc: int, q: Dictionary, qty: int) -> void:
 match npc:
  0:
   g.s["coffee"] = int(g.s.get("coffee", 0)) + qty
   g.sim.advance(3)
   var sug: String = str(q.get("sugar", ""))
   g.sim.event("I ordered %s with %s." % [q.label.to_lower(), sug])
  2:
   g.s["meals"] = int(g.s.get("meals", 0)) + 2 * qty
   g.sim.event("I picked up groceries at the market.")
  4: g.s["bread"] = int(g.s.get("bread", 0)) + qty
  7:
   g.s["bike"] = true
   g.sim.event("I bought my first bike in Maple Bay.")
  10: g.s["flowers"] = int(g.s.get("flowers", 0)) + qty
  11:
   g.sim.advance(28, -45)
   g.Life.Daily.benefit(g.sim,{"hunger":60,"fun":8})
   g.sim.event("I had dinner at Sunset Diner.")
