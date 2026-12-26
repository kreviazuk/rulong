extends SceneTree
const Checkout = preload("res://scripts/features/trade_checkout.gd")
const Catalog = preload("res://scripts/features/trade_catalog.gd")
var checks = 0
var failures = 0
class Sim extends RefCounted:
 var s = {}
 var dirty = false
 func is_solo():return true
 var mins = 0
 var energy = 0
 var rewards = []
 var events = []
 func pay(cost):
  if cost <= 0 or s.money < cost:
   return false
  s.money -= cost
  return true
 func reward(id, amt):
  rewards.append([id, amt])
 func event(txt):
  events.append(txt)
 func advance(m, e = 0):
  mins += m
  energy += e
class Venues extends RefCounted:
 var emitted = []
 func emit_event(g, ev, data, npc):
  emitted.append({"ev": ev, "data": data.duplicate(true), "npc": npc, "room": g.room})
class Game extends RefCounted:
 const Life = preload("res://scripts/life.gd")
 var room = 0
 var s = {}
 var sim = Sim.new()
 var venues = Venues.new()
 func _init(r = 0, m = 500):
  room = r
  s = {"money": m, "day": 3, "coffee": 0, "meals": 0, "bread": 0, "bike": false, "flowers": 0}
  sim.s = s
  s.extensions = {}
func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 test_catalog()
 test_negatives()
 test_shops()
 print("Trade checkout: %d checks, failures=%d" % [checks, failures])
 quit(1 if failures else 0)
func chk(ok, msg):
 checks += 1
 if not ok:
  failures += 1
  print("FAIL " + msg)
func is_english(t):
 var letters=false
 for i in range(t.length()):
  var code=t.unicode_at(i)
  if code>=0x4E00 and code<=0x9FFF:return false
  if (code>=65 and code<=90) or (code>=97 and code<=122):letters=true
 return letters
func chk_quote(q, npc, qty, cost, item, sg):
 var keys = ["npc", "qty", "cost", "item", "sugar", "summary", "question", "thanks", "thanks_zh", "label"]
 var ok = q.size() == keys.size()
 for k in keys:
  ok = ok and q.has(k)
 ok = ok and q.get("npc") == npc and q.get("qty") == qty and q.get("cost") == cost
 ok = ok and q.get("item") == item and q.get("sugar") == sg
 ok = ok and is_english(str(q.get("summary", ""))) and str(q.get("label", "")).length() > 0 and not str(q.get("label", "")).contains("$")
 var qs = str(q.get("question", ""))
 ok = ok and qs.length() > 0 and qs.length() <= 83 and qs.contains("$" + str(cost))
 var th = str(q.get("thanks", ""))
 var tz = str(q.get("thanks_zh", ""))
 ok = ok and th.length() > 0 and th.length() <= 62 and tz.length() > 0 and tz.length() <= 27 and is_english(tz)
 chk(ok, "quote npc=%d qty=%d item=%s" % [npc, qty, item])
func test_catalog():
 chk(Catalog.SHOPS == [0, 2, 4, 7, 10, 11], "shops list")
 for n in Catalog.SHOPS:
  var m = Catalog.MENU.get(n, [])
  chk(m.size() == 4 and is_english(m[0]) and m[1].length() > 0 and is_english(m[2]) and m[2].length() < 22 and m[3].length() <= 80, "menu %d" % n)
 var sizes = {"small": 4, "medium": 5, "large": 6}
 for sz in sizes:
  for dr in ["coffee", "tea", "mocha", "latte", "cappuccino", "americano"]:
   for tp in ["hot", "iced"]:
    for sg in ["regular sugar", "less sugar", "no sugar"]:
     for qty in [1, 2, 3]:
      var q = Catalog.quote(0, {"kind": "buy", "qty": qty, "drink": dr, "size": sz, "temp": tp, "sugar": sg})
      chk_quote(q, 0, qty, sizes[sz] * qty, sz + " " + tp + " " + dr, sg)
 chk_quote(Catalog.quote(0, {"kind": "price", "qty": 1, "drink": "latte", "size": "large", "temp": "iced", "sugar": "less sugar"}), 0, 1, 6, "large iced latte", "less sugar")
 for sc in [[2, 1, 12, "meal kit"], [2, 2, 24, "meal kit"], [2, 3, 36, "meal kit"], [4, 1, 5, "bread roll"], [4, 2, 10, "bread roll"], [4, 3, 12, "bread roll"], [7, 1, 180, "bicycle"], [10, 1, 8, "bouquet"], [10, 2, 16, "bouquet"], [10, 3, 24, "bouquet"], [11, 1, 16, "dinner"]]:
  chk_quote(Catalog.quote(sc[0], {"kind": "buy", "qty": sc[1]}), sc[0], sc[1], sc[2], sc[3], "")
 for bad in [[1, {"kind": "buy", "qty": 1}], [2, {"kind": "sell", "qty": 1}], [2, {"kind": "buy", "qty": 0}], [2, {"kind": "buy", "qty": 4}], [7, {"kind": "buy", "qty": 2}], [11, {"kind": "buy", "qty": 2}], [0, {"kind": "buy", "qty": 1, "drink": "cola", "size": "small", "temp": "hot", "sugar": "no sugar"}], [0, {"kind": "buy", "qty": 1, "drink": "tea", "size": "xl", "temp": "hot", "sugar": "no sugar"}], [0, {"kind": "buy", "qty": 1, "drink": "tea", "size": "small", "temp": "warm", "sugar": "no sugar"}], [0, {"kind": "buy", "qty": 1, "drink": "tea", "size": "small", "temp": "hot", "sugar": "extra"}]]:
  chk(Catalog.quote(bad[0], bad[1]).is_empty(), "invalid quote %d" % bad[0])
func test_negatives():
 var c = Checkout.new()
 var g = Game.new(0, 500)
 var cafe_p = {"kind": "buy", "qty": 2, "drink": "latte", "size": "large", "temp": "iced", "sugar": "less sugar"}
 chk(not c.offer(0, {"kind": "price", "qty": 1, "drink": "tea", "size": "small", "temp": "hot", "sugar": "no sugar"}), "reject price kind")
 chk(c.offer(0, cafe_p) and not c.pending.is_empty(), "offer cafe")
 chk(not c.offer(2, {"kind": "buy", "qty": 1}) and c.pending.get("npc") == 0, "cannot replace open offer")
 g.room = 2
 chk(c.commit(g, 0) != "" and g.s.money == 500 and not c.pending.is_empty(), "wrong room")
 g.room = 0
 chk(c.commit(g, 2) != "" and g.s.money == 500 and not c.pending.is_empty(), "wrong npc")
 var orig_cost = c.pending["cost"]
 c.pending["cost"] = 1
 chk(c.commit(g, 0) != "" and g.s.money == 500, "forged cost")
 c.pending["cost"] = orig_cost
 c.pending["qty"] = 3
 chk(c.commit(g, 0) != "" and g.s.money == 500, "forged qty")
 c.cancel()
 chk(c.pending.is_empty() and c.commit(g, 0) != "" and g.s.money == 500, "cancel and replay")
 var gb = Game.new(7, 100)
 chk(c.offer(7, {"kind": "buy", "qty": 1}) and c.commit(gb, 7) != "" and gb.s.money == 100 and not gb.s.bike and not c.pending.is_empty(), "insufficient funds")
 c.cancel()
 var gb2 = Game.new(7, 400)
 chk(c.offer(7, {"kind": "buy", "qty": 1}) and c.commit(gb2, 7) == "" and gb2.s.bike and gb2.s.money == 220, "first bike")
 chk(c.commit(gb2, 7) != "" and gb2.s.money == 220, "replay after commit")
 chk(c.offer(7, {"kind": "buy", "qty": 1}) and c.commit(gb2, 7) != "" and gb2.s.money == 220, "repeated bike")
func test_shops():
 var cases = [[0, {"kind": "buy", "qty": 2, "drink": "latte", "size": "large", "temp": "iced", "sugar": "less sugar"}, 12, 3, 0, "coffee", 2], [2, {"kind": "buy", "qty": 2}, 24, 6, 0, "meals", 4], [4, {"kind": "buy", "qty": 3}, 12, 6, 0, "bread", 3], [7, {"kind": "buy", "qty": 1}, 180, 6, 0, "bike", true], [10, {"kind": "buy", "qty": 3}, 24, 6, 0, "flowers", 3], [11, {"kind": "buy", "qty": 1}, 16, 34, -45, "", 0]]
 for tc in cases:
  var c = Checkout.new()
  var g = Game.new(tc[0], 500)
  chk(c.offer(tc[0], tc[1]), "offer shop %d" % tc[0])
  var q = c.pending.duplicate(true)
  chk(c.commit(g, tc[0]) == "" and c.pending.is_empty(), "commit shop %d" % tc[0])
  chk(g.s.money == 500 - tc[2] and g.sim.mins == tc[3] and g.sim.energy == tc[4] and g.sim.rewards == [[tc[0] + 1, 1]], "state shop %d" % tc[0])
  chk(tc[5] == "" or g.s[tc[5]] == tc[6], "inv shop %d" % tc[0])
  chk(tc[0] != 0 or (g.sim.events.size() == 1 and g.sim.events[0].to_lower().contains(q.label.to_lower()) and g.sim.events[0].contains(q.sugar)), "cafe event")
  chk(tc[0] not in [2, 7, 11] or g.sim.events.size() == 1, "shop event %d" % tc[0])
  if tc[0] == 11:
   var needs = Game.Life.Daily.read(g.s).needs
   chk(g.sim.dirty and needs.hunger == 100 and needs.fun == 80, "dinner fills hunger and improves fun")
  chk(g.venues.emitted.size() == 1 and g.venues.emitted[0].ev == "english_purchase" and g.venues.emitted[0].npc == tc[0] and g.venues.emitted[0].data == {"item": q.item, "qty": q.qty, "paid": q.cost, "day": 3}, "venue event %d" % tc[0])
