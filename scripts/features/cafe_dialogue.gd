extends RefCounted

# Transient counter conversation. No prices, inventory or recognition text
# are stored here. Only a completed request goes to the regular checkout.
const Parser=preload("res://scripts/features/trade_parser.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
const Follow=preload("res://scripts/features/trade_follow.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const SAMPLE="^(?:(?:i'd|i would) like to try|(?:could|can|may) i try) (?:a |the )?cold brew(?: please)?$"
const MODIFY="^(?:(?:(?:can|could|would) you (?:please )?)?make (?:it|that|them|those)|i(?:'d)? prefer(?: it| them)?|it|them) "
const FRAGMENT="^(?:a |an |one |two |three |[123] |small |medium |large |iced |hot |cold |latte$|coffee$|mocha$|cappuccino$|americano$|tea$)"
const UNCLEAR="^(?:(?:a|an|one|small|medium|large|hot|cold|iced|or|and|please|maybe|not|sure|um|uh|with|no|sugar|less|extra|both|either|size|regular|instead)(?: |$))+$"
var draft:Dictionary={}

func reset():
 draft={}

func _reply(t:String)->Dictionary:
 # A modifier is meaningful only while Mia has a specific drink in hand.
 # Consume the entire utterance, including pronouns and courtesy phrases.
 var body=Guard.order_words(t)
 body=Guard._re(MODIFY).sub(body,"")
 if draft.qty==2:body=body.trim_prefix("both ")
 var mods=Parser._parse_cafe(body,true)
 if mods.size()<=1:return {}
 if Catalog._ICED_DRINKS.has(draft.drink) and mods.get("temp","iced")!="iced":return {}
 if mods.rem=="and" and mods.size()<3:return {}
 if mods.rem not in ["","a","an","one","a one","an one","the one","ones","the ones","and"]:return {}
 mods.erase("rem")
 return mods

func _advance(tip="")->Dictionary:
 var result:Dictionary
 if draft.has("size") and draft.has("temp"):
  result=draft
  result.get_or_add("sugar","regular sugar")
  reset()
 else:
  result={"kind":"ask","field":"size" if not draft.has("size") else "temp"}
 if tip!="":result.tip=tip
 return result

# Compare café lesson answers without creating a draft or touching checkout.
# An unspecified cup size is not interchangeable with an explicit one.
static func same_request(expected:String,answer:String)->bool:
 var ref=_request(expected)
 if ref.kind!="buy":return false
 return ref==_request(answer)

static func _request(text:String)->Dictionary:
 if text.length()>120 or Guard._has(text,Follow.RAW_BAD):return {"kind":"clarify","qty":1}
 return _parse_words(Guard.clean(text))

static func _parse_words(t:String)->Dictionary:
 if Guard._has(t,SAMPLE):t="i'd like a cold brew"
 var p=Parser.parse(0,t,true)
 if p.kind=="chat" and Guard._has(t,FRAGMENT):
  var short_order=Parser.parse(0,t+" please",true)
  if short_order.kind=="buy":return short_order
 return p

func parse(text:String)->Dictionary:
 if text.length()>120 or Guard._has(text,Follow.RAW_BAD):
  reset()
  return {"kind":"clarify","qty":1}
 var t=Guard.clean(text)
 if not draft.is_empty():
  t=Guard._re(Follow.LEAD).sub(t,"")
  t=Guard._re(" instead(?= (?:please|thanks|thank you)$|$)").sub(t,"")
  t=Guard._re(Follow.AMEND).sub(t,"i'd like ")
 # Accept the first café lesson verbatim, without treating arbitrary "try"
 # questions, comments or quoted practice sentences as purchase requests.
 var p=_parse_words(t)
 if p.kind=="chat" and not draft.is_empty():
  var mods=_reply(t)
  if not mods.is_empty():
   draft.merge(mods,true)
   return _advance()
  if Guard._has(t,UNCLEAR):return _advance()
 # Repeating the name while answering ("an iced latte") should not
 # make Mia ask for the same size again. Other drinks start from scratch.
 if p.kind=="buy" and p.drink==draft.get("drink") and p.qty==draft.qty:
  p.merge(draft)
 reset()
 if p.kind!="buy":return p
 var tip=""
 var noun=Parser._count_items(t,Parser.SHOPS[0]).first
 if p.qty==1 and noun.ends_with("s") and not Guard._has(t,"\\b(?:one|1|a|an)\\b"):
  return {"kind":"clarify","qty":1}
 if p.qty>1 and noun==p.drink and not "cups of" in t:
  var n="two" if p.qty==2 else "three"
  tip="Use a plural. Try %s %ss."%[n,p.drink]
 draft=p
 return _advance(tip)
