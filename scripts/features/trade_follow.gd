extends RefCounted

const Guard = preload("res://scripts/features/trade_guards.gd")
const Parser = preload("res://scripts/features/trade_parser.gd")
const Catalog = preload("res://scripts/features/trade_catalog.gd")

const RAW_BAD = "[^A-Za-z0-9\\s.,!?'’‘ʼ-]|(?:^|[^A-Za-z])['’‘ʼ]|['’‘ʼ](?:$|[^A-Za-z])|[.,]\\d|(?:^|\\s)-\\s*\\w"
const LEAD = "^(?:(?:actually|wait|oh|um|uh|okay|ok|well|sorry|excuse me) )+"
const CUE_HEAD = "^(?:(?:please|just|only) )+"
const TAIL = "(?: (?:please|thanks|thank you|instead|actually|to go|for here|for me|for us|altogether|in total|total))+$"
const CUE_TAIL = "(?:^| )(?:please|thanks|thank you|instead)(?: |$)"
const AMEND = "^(?:make (?:it|that|them|those)|change (?:it|that|them|those) to) "
const PRICE_HOW = "^how much(?: (?:for|is|are|would|will|does|do)|'s) (.+?)(?: (?:be|cost))?$"
const PRICE_ABOUT = "^(?:what|how) about (.+)$"
const PRICE_WHAT = "^(?:(?:what's|what is) (?:the )?(?:price|cost|total)(?: (?:for|of) (.+))?|what (?:does|do|would|will) (.+?) cost)$"

const PRON = ["it", "them", "that", "those", "they"]
const QTY = {
 "one": 1, "1": 1, "single": 1, "a single": 1, "a single one": 1, "one of them": 1, "one of those": 1,
 "two": 2, "2": 2, "two ones": 2, "2 ones": 2, "a couple": 2, "couple": 2, "a pair": 2, "pair": 2,
 "two of them": 2, "two of those": 2,
 "three": 3, "3": 3, "three ones": 3, "3 ones": 3, "three of them": 3, "three of those": 3
}
const MOD_ONE = ["a", "an", "a one", "an one", "the one"]
const MOD_SAME = ["ones", "the ones"]

static func _extract(t: String, cue: bool) -> Dictionary:
 var m = Guard._re(PRICE_HOW).search(t)
 if m != null: return {"kind": "price", "body": m.get_string(1), "pron": true, "empty": false}
 m = Guard._re(PRICE_ABOUT).search(t)
 if m != null: return {"kind": "price", "body": m.get_string(1), "pron": false, "empty": false}
 m = Guard._re(PRICE_WHAT).search(t)
 if m != null:
  var b = m.get_string(1) if not m.get_string(1).is_empty() else m.get_string(2)
  return {"kind": "price", "body": b, "pron": true, "empty": b.is_empty()}
 var body = Guard._re(AMEND).sub(t, "")
 if body != t: return {"kind": "buy", "body": body, "pron": false, "empty": false}
 body = Guard._re(Guard.REQUEST).sub(t, "")
 if body != t: return {"kind": "buy", "body": body, "pron": true, "empty": false}
 return {"kind": "buy", "body": t, "pron": false, "empty": false} if cue else {}

static func parse(npc: int, text: String, base: Dictionary) -> Dictionary:
 if not Parser.SHOPS.has(npc) or Catalog.quote(npc, base).is_empty(): return {}
 if text.length() > 120 or Guard._has(text, RAW_BAD): return {}
 var t = Guard.clean(text)
 if t.is_empty(): return {}
 var cue = false
 var tail = Guard._re(TAIL).search(t)
 if tail != null:
  cue = Guard._has(tail.get_string(0), CUE_TAIL)
  t = t.substr(0, tail.get_start()).strip_edges()
 t = Guard._re(LEAD).sub(t, "")
 var head = Guard._re(CUE_HEAD).sub(t, "")
 if head != t:
  cue = true
  t = head
 if t.is_empty(): return {}
 var ex = _extract(t, cue)
 if ex.is_empty(): return {}
 var body: String = Guard._re(CUE_HEAD).sub(ex.body, "")
 # Repeating the same product in an amendment is optional. Never use the
 # old drink modifiers for a different drink or a mixed order.
 if Guard._has(t,AMEND):
  var product=Parser._count_items(body,Parser.SHOPS[npc])
  if product.count>1:return {}
  if product.count==1:
   if npc==0 and product.first.trim_suffix("s")!=base.drink:return {}
   body=product.rem.replace("@","").strip_edges()
   if body.is_empty():return {}
 var mods: Dictionary = Parser._parse_cafe(body,true) if npc == 0 else {"rem": body}
 if mods.is_empty(): return {}
 var rem: String = mods.rem
 var has_mod: bool = mods.size() > 1
 var qty: int = -1
 if rem.is_empty():
  if has_mod or ex["empty"]: qty = base.qty
 elif rem in PRON:
  if ex.pron and (ex.kind=="price" or rem!="they"):
   if rem in ["them","those","they"] and base.qty==1:return {}
   qty = base.qty
 elif QTY.has(rem) and (has_mod or not rem.ends_with(" ones")):
  qty = QTY[rem]
 elif has_mod and rem in MOD_ONE:
  qty = 1
 elif has_mod and rem in MOD_SAME:
  qty = base.qty
 if qty < 1: return {}
 var res: Dictionary = {"kind": ex.kind, "qty": qty}
 if npc == 0:
  res.drink = base.drink
  res.size = mods.get("size", base.size)
  res.temp = mods.get("temp", base.temp)
  res.sugar = mods.get("sugar", base.sugar)
 return {} if Catalog.quote(npc, res).is_empty() else res

# Examples only populate the editor. Send and confirm remain separate actions.
static func examples(npc:int,p:Dictionary)->Array:
 var qty:int=p.qty
 var quote=p.kind=="price"
 var take="I'll take it." if qty==1 else "I'll take them."
 if npc in [7,11]:return [take,"How much would that be?"]
 if npc==0:
  var temp="iced" if p.temp=="hot" else "hot"
  var change="Make it "+temp+"." if qty==1 else "Make them "+temp+"."
  var sugar="No sugar, please." if p.sugar!="no sugar" else "Less sugar, please."
  var size="A large one, please." if p.size!="large" else "A medium one, please."
  if Catalog._ICED_DRINKS.has(p.drink):
   size="Make it large." if p.size!="large" else "Make it medium."
   var count="Actually, make that two." if qty!=2 else "Just one, please."
   return [take,size,sugar] if quote else [size,sugar,count]
  return [take,change,sugar] if quote else [change,sugar,size]
 var amount="Actually, make that three." if qty!=3 else "Just one, please."
 var price="How much for two?" if qty!=2 else "How much for one?"
 return [take,amount,price] if quote else [amount,price,"Two, please." if qty!=2 else "Just one, please."]
