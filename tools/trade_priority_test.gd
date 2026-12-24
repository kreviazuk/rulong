extends SceneTree
const Priority = preload("res://scripts/features/trade_priority.gd")
const Book = preload("res://scripts/features/learning_book.gd")
var failures: int = 0

func chk(ok: bool, msg: String) -> void:
 if not ok:
  failures += 1
  print("FAIL: " + msg)

func scene_of(id: String) -> int:
 return floori(float(id)/200.)

func _init() -> void:
 if not OS.get_cmdline_user_args().has("--smoke"):
  print("FAIL: --smoke required")
  print("trade_priority failures=1")
  quit(1)
  return
 var old_s: Dictionary = {"day": 5, "bad": ["0-2"], "extensions": {}}
 var old_ids: Array = ["0", "b:0-2", "1", "0"]
 var s_copy: Dictionary = old_s.duplicate(true)
 var i_copy: Array = old_ids.duplicate(true)
 var r_old: Array = Priority.arrange(old_s, old_ids)
 chk(old_s == s_copy and old_ids == i_copy, "inputs mutated on old save")
 chk(r_old.size() == 3 and r_old[0] == "b:0-2" and r_old.has("0") and r_old.has("1"), "old save dedup/mistake failed")
 var s_alt: Dictionary = {"day": 1, "bad": [], "extensions": {}}
 var r_alt: Array = Priority.arrange(s_alt, ["0", "1", "2", "200", "201"])
 var alt_ok: bool = r_alt.size() == 5
 for i in range(4):
  if alt_ok and scene_of(str(r_alt[i])) == scene_of(str(r_alt[i + 1])):
   alt_ok = false
 chk(alt_ok, "first 5 did not alternate scenes: " + str(r_alt))
 var s_pri: Dictionary = {
  "day": 10,
  "bad": ["3-9", "0-1", "0-2"],
  "extensions": {"learning": {
   "reviews": {"0": [3.0, 2.0], "200": [8.0, 2.0], "400": [8.0, 1.0], "600": [8.0, 2.0]},
   "saved": ["600"]
  }}
 }
 var snapshot=s_pri.duplicate(true)
 var r_lat: Array = Priority.arrange(s_pri, ["200", "0"])
 chk(r_lat == ["0", "200"], "overdue order failed: " + str(r_lat))
 var r_mas: Array = Priority.arrange(s_pri, ["200", "400"])
 chk(r_mas == ["400", "200"], "mastery order failed: " + str(r_mas))
 var r_fav: Array = Priority.arrange(s_pri, ["200", "600"])
 chk(r_fav == ["600", "200"], "favorite order failed: " + str(r_fav))
 var r_bad: Array = Priority.arrange(s_pri, ["0", "b:0-1", "b:0-2", "200", "b:3-9"])
 var top3: Array = r_bad.slice(0, 3)
 chk(r_bad.size() == 5 and top3.has("b:3-9") and top3.has("b:0-1") and top3.has("b:0-2"), "mistakes must beat non-mistakes: " + str(r_bad))
 var mix: Array = ["trip_9", "own-3", "b:2-1", "4999", "0", "own-3"]
 var rev: Array = ["0", "4999", "b:2-1", "own-3", "trip_9"]
 var r_m1: Array = Priority.arrange(s_pri, mix)
 var r_m2: Array = Priority.arrange(s_pri, rev)
 chk(r_m1 == r_m2 and r_m1.size() == 5 and r_m1.has("trip_9") and r_m1.has("own-3"), "determinism/prefix/dedup failed")
 chk(s_pri==snapshot, "review data must stay unchanged")
 var due={"day":9,"bad":["0-1"],"extensions":{"learning":{"reviews":{
  "b:0-1":[9,0],"400":[2,3],"401":[8,0],"200":[10,1]}}}}
 var original=due.duplicate(true)
 chk(Book.due(due)==["b:0-1","400","401"] and original==due,"due filters future reviews and merges mistakes once")
 chk(Priority.arrange(s_alt,[]).is_empty(), "empty queue")
 var bare={"day":4,"bad":["15-1"]}
 chk(Priority.arrange(bare,["b:15-1","b:15-1"])==["b:15-1"] and not bare.has("extensions"),"pre-extension save")
 var family=Priority.arrange(s_alt,["3000","3001","b:15-2","ruby-2-1"])
 chk(family==["3000","b:15-2","3001","ruby-2-1"], "legacy Ruby deck is separate from the beach")
 var cafe_ids=["0","b:0-2","shop-cafe-two-iced-teas"]
 var store_ids=cafe_ids+["400","b:2-0","shop-market-guests"]
 var mixed_ids=Priority.arrange(s_alt,store_ids)
 chk(mixed_ids.size()==6, "mixed shops preserved")
 for i in range(1,mixed_ids.size()):
  chk((mixed_ids[i-1] in cafe_ids)!=(mixed_ids[i] in cafe_ids), "same topic for shop, catalog and legacy")
 var big_ids: Array = []
 for i in range(5000):
  big_ids.append(str(i))
 var catalog={"day":8,"bad":[],"extensions":{"learning":{"reviews":{},"saved":big_ids.duplicate()}}}
 for id in big_ids:catalog.extensions.learning.reviews[id]=[6.0,2.0]
 var r_big: Array = Priority.arrange(catalog, big_ids)
 var topics={}
 for id in r_big.slice(0,10):topics[scene_of(id)]=true
 chk(topics.size()==10, "visit ten topics when all are equally urgent")
 var seen: Dictionary = {}
 for x in r_big:
  seen[x] = true
 chk(seen.has_all(big_ids), "all catalog ids retained")
 chk(r_big.size() == 5000 and seen.size() == 5000 and big_ids.size() == 5000, "5000 ids scale/integrity failed")
 big_ids.reverse()
 chk(Priority.arrange(catalog,big_ids)==r_big,"large deck deterministic in reverse order")
 print("trade_priority failures=%d" % failures)
 quit(1 if failures else 0)
