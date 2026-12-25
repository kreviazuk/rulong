extends RefCounted
const Guard = preload("res://scripts/features/trade_guards.gd")
const Catalog = preload("res://scripts/features/trade_catalog.gd")
const SHOPS = {
 0: ["cold brews", "cold brew", "cappuccinos", "cappuccino", "americanos", "americano", "lattes", "latte", "mochas", "mocha", "coffees", "coffee", "teas", "tea"],
 2: ["meal kits", "meal kit", "ingredient packs", "ingredient pack", "grocery bags", "grocery bag", "grocery packs", "grocery pack", "food packs", "food pack", "groceries", "ingredients"],
 4: ["bread rolls", "bread roll", "rolls", "roll", "buns", "bun", "bread"],
 7: ["bicycles", "bicycle", "bikes", "bike"],
 10: ["bouquets of flowers", "bouquet of flowers", "bunches of flowers", "bunch of flowers", "bouquets", "bouquet", "flowers", "flower"],
 11: ["dinner specials", "dinner special", "house dinners", "house dinner", "set meals", "set meal", "dinners", "dinner", "meals", "meal"]
}
const QTY_WORDS={"one":1,"two":2,"three":3,"single":1,"1":1,"2":2,"3":3,"couple of":2,"a couple of":2,"a pair of":2}
const MODIFIERS=[
 ["sugar","regular sugar","regular sugar|normal sugar"],
 ["sugar","less sugar","less sugar|less sweet|light sugar|half sugar"],
 ["sugar","no sugar","no sugar|without (?:any )?sugar|unsweetened|zero sugar|sugar free"],
 ["size","small","small"],["size","medium","medium|regular"],["size","large","large|big"],
 ["temp","hot","hot"],["temp","iced","iced|on ice|ice|cold"]
]

# Longer names come first, so a bread roll is one product. Preserve position
# with a marker: stray words before or after it must not cause a purchase.
static func _count_items(p:String,phrases:Array)->Dictionary:
 var rem=" "+p+" "
 var cnt=0
 var first=""
 for ph in phrases:
  var tok=" "+ph+" "
  var idx=rem.find(tok)
  while idx!=-1:
   cnt+=1
   first=ph
   rem=rem.substr(0,idx)+" @ "+rem.substr(idx+tok.length())
   idx=rem.find(tok)
 return {"count":cnt,"first":first,"rem":rem.strip_edges()}

static func _parse_qty(p:String,npc:int)->int:
 if npc==2:
  p=Guard._sub(p," for (?:two|2)(?: people)?$","")
  p=Guard._sub(p,"\\b(?:(?:bags?|packs?|kits?) of|(?:two|2) person|family) @","@")
 if npc==11:p=Guard._sub(p," for (?:one|1)$","")
 if npc==0:p=Guard._sub(p,"\\bcups? of @","@")
 if not p.ends_with("@"):return -1
 var amount=p.trim_suffix("@").strip_edges()
 if amount in ["","a","an","the","this","that","some","a single"]:return 1
 if amount.length()==2:amount=amount.trim_prefix("x").trim_suffix("x")
 return QTY_WORDS.get(amount,-1)

static func _parse_cafe(p:String,partial=false,drink="")->Dictionary:
 var cafe={} if partial else {"size":"medium","temp":"hot","sugar":"regular sugar"}
 var iced_only=Catalog._ICED_DRINKS.has(drink)
 if iced_only:cafe.temp="iced"
 var seen={}
 for mod in MODIFIERS:
  var rx=Guard._re("\\b(?:"+mod[2]+")\\b")
  var hits=rx.search_all(p)
  if hits.is_empty():continue
  if seen.has(mod[0]) or hits.size()!=1:return {}
  seen[mod[0]]=true
  cafe[mod[0]]=mod[1]
  p=rx.sub(p,"")
 if iced_only and cafe.temp!="iced":return {}
 if seen.has("sugar"):p=Guard._re("\\bwith\\b").sub(p,"")
 cafe.rem=" ".join(p.split(" ",false))
 return cafe

# Only Mia's guided orders ask about omitted choices. Price queries, drills
# and the other shops always use a complete quote.
static func parse(npc:int,text:String,ask_cafe=false)->Dictionary:
 if not SHOPS.has(npc) or text.length()>256:return {"kind":"chat","qty":1}
 var t=Guard.clean(text)
 var item=_count_items(t,SHOPS[npc])
 var kind=Guard.intent(t,item.count>0)
 if kind not in ["buy","price"]:return {"kind":kind,"qty":1}
 var unclear={"kind":"clarify","qty":1}
 if item.count!=1 or Guard._has(text,"[/&+−]|\\.\\d|(?:^|\\s)-\\s*\\w"):return unclear
 # Do not discard a quoted example, a second language or command punctuation
 # and then mistake the remaining English fragment for an order.
 if kind=="buy" and Guard._has(text,"[^A-Za-z0-9\\s.,!?'’‘ʼ—–−+½¼¾-]|^\\s*['‘]|['’]\\s*$"):
  return {"kind":"chat","qty":1}
 var chk=Guard.order_words(item.rem) if kind=="buy" else Guard.price_words(item.rem)
 var cafe={}
 if npc==0:
  cafe=_parse_cafe(chk,ask_cafe and kind=="buy",item.first.trim_suffix("s"))
  if cafe.is_empty():return unclear
  chk=cafe.rem
  cafe.erase("rem")
 var qty=_parse_qty(chk,npc)
 var max_q=1 if npc in [7,11] else 3
 if qty<1 or qty>max_q:return unclear
 var res={"kind":kind,"qty":qty}
 if npc==0:
  res.drink=item.first.trim_suffix("s")
  res.merge(cafe)
 return res
