extends SceneTree

const Book = preload("res://scripts/features/trade_phrases.gd")
const Parser = preload("res://scripts/features/trade_parser.gd")
const Catalog = preload("res://scripts/features/trade_catalog.gd")
const NPCS = [0, 2, 4, 7, 10, 11]
const REQ_STR = ["id", "say", "zh", "cue", "cue_zh", "other", "other2"]
const WALLET = 200

# Stable IDs bind each saved exercise to the original shopping request.
# Each expectation records shop, quantity, and a detail of Ruby's wish in the cue and hint.
const WISHES = {
 "cafe-small-hot-latte": [0,1,"small hot latte","small hot latte"],
 "cafe-two-iced-teas": [0,2,"two medium iced teas with less sugar","less sugar"],
 "cafe-large-iced-americano": [0,1,"large iced americano with no sugar","no sugar"],
 "cafe-three-hot-mochas": [0,3,"three hot mochas","three hot mochas"],
 "market-dinner": [2,1,"a meal kit","cook together"],
 "market-guests": [2,2,"two meal kits","two kits"],
 "market-trip": [2,3,"three meal kits","three kits"],
 "market-easy": [2,1,"one meal kit","one kit"],
 "bakery-one-bread-roll": [4,1,"a roll","roll"],
 "bakery-road-trip": [4,2,"two rolls","two rolls"],
 "bakery-three-rolls-picnic": [4,3,"three rolls","three rolls"],
 "bakery-two-bread-rolls": [4,2,"makes two","one roll each"],
 "bike-direct-buy": [7,1,"buy a bike","bike"],
 "bike-polite-request": [7,1,"a bike today","today"],
 "bike-firm-selection": [7,1,"that bike","that bike"],
 "bike-closing-decision": [7,1,"get the bike","this bike"],
 "florist-one-bouquet": [10,1,"a bouquet","teacher"],
 "florist-two-bouquets": [10,2,"two bouquets","mia and rosa"],
 "florist-three-bouquets": [10,3,"three bouquets","three friends"],
 "florist-gift-bouquet": [10,1,"get me a bouquet","for ruby"],
 "diner-one-dinner": [11,1,"one dinner","dinner"],
 "diner-dinner-special": [11,1,"dinner special","special"],
 "diner-share": [11,1,"share one dinner","share"],
 "diner-for-one": [11,1,"dinner for yourself","dad only"]
}
const DRINKS = {
 "cafe-small-hot-latte": ["small hot latte","regular sugar",4],
 "cafe-two-iced-teas": ["medium iced tea","less sugar",10],
 "cafe-large-iced-americano": ["large iced americano","no sugar",6],
 "cafe-three-hot-mochas": ["medium hot mocha","regular sugar",15]
}
const ITEMS = {2:"meal kit",4:"bread roll",7:"bicycle",10:"bouquet",11:"dinner"}
const COSTS = {2:[12,24,36],4:[5,10,12],7:[180],10:[8,16,24],11:[16]}
var _checks = 0
var _fails = 0

func _ok(cond: bool, msg: String) -> bool:
 _checks += 1
 if not cond:
  _fails += 1
  push_error(msg)
 return cond

func _s(v: Variant) -> String:
 return v.strip_edges() if v is String else ""

func _sig(q: Dictionary) -> Array:
 return [q.get("qty"), q.get("item"), q.get("sugar"), q.get("cost")]

func _quote_buy(npc: int, text: String, tag: String) -> Dictionary:
 var p = Parser.parse(npc, text)
 if not _ok(p.get("kind") == "buy" and p.get("qty") is int, "%s buy: %s -> %s" % [tag,text,p]): return {}
 var q = Catalog.quote(npc, p)
 if not _ok(not q.is_empty(), "%s missing quote" % tag): return {}
 _ok(q.get("npc") == npc and q.get("qty") == p.qty, "%s shop and quantity" % tag)
 _ok(q.get("cost") is int and q.cost > 0 and q.cost <= WALLET, "%s cost" % tag)
 _ok(not _s(q.get("summary")).is_empty() and not _s(q.get("question")).is_empty(), "%s receipt" % tag)
 return q

func _check_row(npc: int, row: Dictionary, seen: Dictionary):
 var tag = _s(row.get("id"))
 if not _ok(WISHES.has(tag) and not seen.has(tag), "%s unique permanent id" % tag): return
 seen[tag] = true
 for k in REQ_STR:
  if not _ok(not _s(row.get(k)).is_empty(), "%s %s nonempty" % [tag, k]): return
 var wish = WISHES[tag]
 if not _ok(wish[0] == npc, "%s shop" % tag): return
 _ok(wish[2] in row.cue.to_lower() and wish[3] in row.cue_zh.to_lower(), "%s spoken wish and hint" % tag)
 var wc = row.say.split(" ", false).size()
 _ok(wc >= 4 and wc <= 11, "%s say words=%d" % [tag, wc])
 if not _ok(row.get("variants") is Array and row.variants.size() == 2, "%s 2 variants" % tag): return
 var choices = []
 for text in [row.say, row.other, row.other2] + row.variants:
  var phrase = _s(text).to_lower()
  if not _ok(not phrase.is_empty() and phrase not in choices, "%s distinct choices" % tag): return
  choices.append(phrase)
 var qty = wish[1]
 var spec = DRINKS[tag] if npc == 0 else [ITEMS[npc], "", COSTS[npc][qty-1]]
 var expected = [qty] + spec
 var q0 = _quote_buy(npc, row.say, "%s say" % tag)
 var sig0 = _sig(q0)
 _ok(sig0 == expected, "%s expected %s, got %s" % [tag, expected, sig0])
 # Each trial starts with a fresh balance. Never confirm an order or read a save.
 for vt in row.variants:
  var qv = _quote_buy(npc, vt, "%s variant" % tag)
  _ok(_sig(qv) == sig0, "%s variant: %s" % [tag, vt])
  var balance = WALLET - qv.get("cost", 0)
  _ok(balance == WALLET - spec[2], "%s simulated balance" % tag)
 for d in [row.other, row.other2]:
  var dp = Parser.parse(npc, d)
  var same = dp.get("kind") == "buy" and _sig(Catalog.quote(npc, dp)) == sig0
  _ok(not same, "%s distractor: %s" % [tag, d])

func _initialize():
 if not OS.get_cmdline_user_args().has("--smoke"):
  quit(2)
  return
 var seen = {}
 _ok(Book.ROWS.size() == NPCS.size(), "Book.ROWS 6 shops")
 for npc in NPCS:
  var cards = Book.ROWS.get(npc)
  if not _ok(cards is Array and cards.size() == 4, "npc %d 4 rows" % npc): continue
  for row in cards:
   if _ok(row is Dictionary, "npc %d dict" % npc): _check_row(npc, row, seen)
 _ok(seen.size() == 24, "24 unique ids")
 print("Trade phrases: %d checks, failures=%d" % [_checks, _fails])
 quit(1 if _fails > 0 else 0)
