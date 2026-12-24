extends SceneTree
const Coach = preload("res://scripts/features/trade_coach.gd")
const Phrases = preload("res://scripts/features/trade_phrases.gd")
class Sim extends RefCounted:
 var s: Dictionary
 var dirty: bool = false
 func _init(day: int = 1) -> void:
  s = {"day": day}
 func extension_state(key: String) -> Dictionary:
  s["extensions"] = s.get("extensions", {})
  s["extensions"][key] = s["extensions"].get(key, {})
  return s["extensions"][key]
var checks: int = 0
var failures: int = 0
func ok(cond: bool, msg: String) -> void:
 checks += 1
 if not cond:
  failures += 1
  print("FAIL " + msg)
func _init() -> void:
 if not ("--smoke" in OS.get_cmdline_user_args()):
  quit(2)
  return
 var old: Dictionary = {"day": 1}
 var st0: Dictionary = Coach.stats(old)
 ok(Phrases != null and not old.has("extensions") and st0["total"] == 24 and st0["new"] == 24 and st0["due"] == 0 and st0["learned"] == 0 and st0["weak"] == 0, "old save stats")
 var all_ids: Array = Coach.plan(old, 30)
 var uniq: Dictionary = {}
 for id in all_ids:
  uniq[id] = true
 ok(not old.has("extensions") and all_ids.size() == 24 and uniq.size() == 24, "24 unique ids non-mutating")
 var shop_of: Dictionary = {}
 var by_shop: Dictionary = {}
 var shops: Array = []
 for npc in range(32):
  var sub: Array = Coach.plan(old, 30, npc)
  if sub.size() > 0:
   shops.append(npc)
   by_shop[npc] = sub
   for id in sub:
    shop_of[id] = npc
 ok(shops.size() >= 2 and shop_of.size() == 24, "shops mapped")
 var p5: Array = Coach.plan(old, 5)
 var inter: bool = p5.size() == 5
 for i in range(1, p5.size()):
  if shop_of.get(p5[i], -1) == shop_of.get(p5[i - 1], -2):
   inter = false
 ok(inter, "interleaving shops")
 var s0: int = shops[0]
 var sp: Array = Coach.plan(old, 5, s0)
 var sst: Dictionary = Coach.stats(old, s0)
 var single_ok: bool = sp.size() > 0 and sst["total"] == by_shop[s0].size() and sst["new"] == sst["total"]
 for id in sp:
  if shop_of.get(id, -1) != s0:
   single_ok = false
 ok(single_ok, "single-site")
 var d2: Array = Coach.plan({"day": 2}, 5)
 ok(p5 == Coach.plan({"day": 1}, 5) and d2 == Coach.plan({"day": 2}, 5) and p5 != d2, "deterministic rotating plan")
 var sim: Sim = Sim.new(1)
 ok(Coach.mark(sim, "__invalid__", true) == -1 and not sim.dirty, "invalid id rejected")
 var id0: String = all_ids[0]
 ok(Coach.mark(sim, id0, true) == 2 and sim.dirty, "first clean due +1")
 ok(Coach.mark(sim, id0, true) == 2 and Coach.info(sim.s, id0)["level"] == 0, "repeated recall today")
 var st1: Dictionary = Coach.stats(sim.s)
 ok(st1["learned"] == 1 and st1["new"] == 23 and st1["due"] == 0, "learned vs new")
 var due_days: Array = [5, 12, 26, 56, 86]
 var day_i: int = 2
 for idx in range(due_days.size()):
  sim.s["day"] = day_i
  ok(Coach.mark(sim, id0, true) == due_days[idx], "spaced day " + str(due_days[idx] - day_i))
  if idx == 0:
   sim.s["day"] = 3
   ok(Coach.mark(sim, id0, true) == 5 and Coach.info(sim.s, id0)["level"] == 1, "clean repeat before due")
  day_i = due_days[idx]
 sim.s["day"] = 86
 ok(Coach.mark(sim, id0, false) == 86 and Coach.info(sim.s, id0)["weak"] and Coach.info(sim.s, id0)["level"] == 3 and Coach.info(sim.s, id0)["lapses"] == 1, "miss sets weak")
 ok(Coach.mark(sim, id0, false) == 86 and Coach.info(sim.s, id0)["lapses"] == 1, "repeat miss same day")
 ok(Coach.stats(sim.s)["weak"] == 1 and Coach.stats(sim.s)["due"] >= 1, "weak subset of due")
 ok(Coach.mark(sim, id0, true) == 87 and not Coach.info(sim.s, id0)["weak"] and Coach.info(sim.s, id0)["level"] <= 3, "assisted recovery")
 var sim2: Sim = Sim.new(1)
 var c_id: String = by_shop[shops[0]][0]
 var a_id: String = by_shop[shops[1]][0]
 var b_id: String = by_shop[shops[2]][0] if shops.size() > 2 else (by_shop[shops[0]][1] if by_shop[shops[0]].size() > 1 else by_shop[shops[1]][1])
 Coach.mark(sim2, a_id, true)
 sim2.s["day"] = 8
 Coach.mark(sim2, b_id, true)
 sim2.s["day"] = 10
 Coach.mark(sim2, c_id, false)
 var prio: Array = Coach.plan(sim2.s, 5)
 ok(prio.size() == 5 and prio[0] == c_id and prio.find(a_id) == 1 and prio.find(b_id) == 2, "overdue prioritization")
 var parsed = JSON.parse_string(JSON.stringify(sim2.s))
 ok(parsed is Dictionary and Coach.stats(parsed) == Coach.stats(sim2.s) and Coach.plan(parsed, 5) == prio, "json persistence")
 var bad: Dictionary = {"day": 2.0, "extensions": {"errands_en": {id0: {"level": "x", "due": "bad", "lapses": -1.0, "last": null, "weak": false}}}}
 ok(Coach.stats(bad)["total"] == 24 and Coach.plan(bad, 5).size() == 5, "malformed json robust")
 print("Trade coach: %d checks, failures=%d" % [checks, failures])
 quit(1 if failures > 0 else 0)
