extends SceneTree
const Parser=preload("res://scripts/features/trade_parser.gd")
const Follow=preload("res://scripts/features/trade_follow.gd")
const Shelf=preload("res://scripts/features/trade_catalog.gd")
const Checkout=preload("res://scripts/features/trade_checkout.gd")
var checks=0
var failures=0

func check(ok:bool,detail:String):
 checks+=1
 if ok:return true
 failures+=1
 if failures<=15:print("FAIL ",detail)
 return false

func seed_order(npc:int,text:String,kind:String,quantity:int)->Dictionary:
 var base=Parser.parse(npc,text)
 check(base.get("kind")==kind and base.get("qty")==quantity,"unexpected starting context: "+text+" -> "+str(base))
 return base

# A missing patch means Follow must decline the phrase, not repeat the order.
func trial(npc:int,base:Dictionary,text:String,patch:Dictionary={})->Dictionary:
 var before=base.duplicate(true)
 var want={}
 if not patch.is_empty():
  want=before.duplicate(true)
  want.merge(patch,true)
 var got=Follow.parse(npc,text,base)
 var label=str(npc)+" "+text
 check(base==before and (got.is_empty() or not is_same(base,got)),"shared or modified context: "+label)
 check(got==want and (want.is_empty() or got.get("qty") is int),label+" expected "+str(want)+", got "+str(got))
 return got

func cafe_chain():
 var context=seed_order(0,"How much is a small hot Americano with less sugar?","price",1)
 for row in [
  ["Make it iced.",{"kind":"buy","temp":"iced"}],
  ["A large one, please.",{"kind":"buy","size":"large"}],
  ["No sugar, please.",{"kind":"buy","sugar":"no sugar"}],
  ["How much for two?",{"kind":"price","qty":2}],
  ["I'll take them.",{"kind":"buy"}],
  ["How much would that be?",{"kind":"price"}]
 ]:
  context=trial(0,context,row[0],row[1])
  if context.is_empty():return
 check(context=={"kind":"price","qty":2,"drink":"americano","size":"large","temp":"iced","sugar":"no sugar"},"full chain")

func coffee():
 var c1=seed_order(0,"How much is a small hot latte?","price",1)
 var c2=seed_order(0,"How much for two small hot lattes with regular sugar?","price",2)
 var cafe_cases= [
  ["I'll take it.", {"kind": "buy"}],
  ["I'll take them.", {"kind": "buy"}],
  ["We'll take two.", {"kind": "buy", "qty": 2}],
  ["Three, please.", {"kind": "buy", "qty": 3}],
  ["Actually, make that three.", {"kind": "buy", "qty": 3}],
  ["Actually, make that three lattes instead.", {"kind": "buy", "qty": 3}],
  ["Just one, please.", {"kind": "buy", "qty": 1}],
  ["How much for two?", {"kind": "price", "qty": 2}],
  ["How much would that be?", {"kind": "price"}],
  ["Make it iced.", {"kind": "buy", "temp": "iced"}],
  ["A large one, please.", {"kind": "buy", "qty": 1, "size": "large"}],
  ["No sugar, please.", {"kind": "buy", "sugar": "no sugar"}],
  ["Make that two large iced ones with less sugar.", {"kind": "buy", "qty": 2, "size": "large", "temp": "iced", "sugar": "less sugar"}],
 ]
 for row in cafe_cases:
  var base=c2 if row[0] in ["I'll take them.","Just one, please.","No sugar, please."] else c1
  trial(0,base,row[0],row[1])
 for text in ["One iced and one hot.","Make it a mocha.","Make that one tea and one latte.",
  "A small large one, please.","Make it hot and iced.","No sugar and less sugar, please.","I'll take them."]:
  trial(0,c1,text)
 trial(0,{},"Make it iced.")
 trial(0,{},"Make that two large iced ones with less sugar.")

func shops():
 var s2=seed_order(2,"I'd like two meal kits.","buy",2)
 var s4=seed_order(4,"How much for two rolls?","price",2)
 var s7=seed_order(7,"I'd like a bike.","buy",1)
 var s10=seed_order(10,"I want two bouquets.","buy",2)
 var s11=seed_order(11,"I'd like dinner.","buy",1)
 var shop_cases= [
  [2, s2, "Three, please.", {"kind": "buy", "qty": 3}],
  [2, s2, "How much would that be?", {"kind": "price"}],
  [2, s2, "Just one, please.", {"kind": "buy", "qty": 1}],
  [4, s4, "I'll take them.", {"kind": "buy"}],
  [4, s4, "We'll take two.", {"kind": "buy", "qty": 2}],
  [4, s4, "Actually, make that three bread rolls.", {"kind":"buy","qty":3}],
  [4, s4, "How much for two?", {"kind": "price", "qty": 2}],
  [7, s7, "How much would that be?", {"kind": "price"}],
  [7, s7, "Just one, please.", {"kind": "buy", "qty": 1}],
  [10, s10, "Actually, make that three.", {"kind": "buy", "qty": 3}],
  [11, s11, "I'll take it.", {"kind": "buy"}],
 ]
 for row in shop_cases:
  trial(row[0],row[1],row[2],row[3])
 var bases={0:seed_order(0,"I'd like an iced tea.","buy",1),2:s2,4:s4,7:s7,10:s10,11:s11}
 for npc in bases:
  var base=bases[npc]
  for text in ["Yes.","No.","Cancel.","","No thanks.","Some of those.","Two or three, please.",
   "I don't want two.","Zero, please.","Four, please.","Make that -1.","1.5, please.","How much for five?"]:
   trial(npc,base,text)
  for text in ["I'll take it.","Three, please.","How much would that be?"]:
   trial(npc,{},text)
  if npc!=0:
   for text in ["Make it iced.","A large one, please.","No sugar, please."]:
    trial(npc,base,text)
  if npc in [7,11]:
   for text in ["We'll take two.","Three, please.","How much for two?"]:
    trial(npc,base,text)

func all_examples():
 var menu={0:"a small hot tea",2:"a meal kit",4:"a roll",7:"a bike",10:"a bouquet",11:"dinner"}
 for npc in menu:
  var base=Parser.parse(npc,"I'd like "+menu[npc]+".")
  for kind in ["buy","price"]:
   base.kind=kind
   for qty in range(1,2 if npc in [7,11] else 4):
    base.qty=qty
    var samples=Follow.examples(npc,base)
    check(samples.size()>=2 and samples.size()<=3,"sample count")
    for text in samples:
     var said=Follow.parse(npc,text,base)
     check(not said.is_empty() and said.kind==("price" if text.begins_with("How much") else "buy"),"bad suggestion "+text+" for "+str(base))
    if kind=="price":trial(npc,base,samples[0],{"kind":"buy"})
    for bad in ["What if I take two?","I was told to make it two.","two","two and one, please","I'll take ⅓.","'Three, please.'","Three or nothing, please.","two / three, please.","Make that 2.5.", "Make that +1.", "Make that one hundred."]:
     trial(npc,base,bad)

func cafe_amendment(drink,size,temp,sugar,qty):
 var q="How much for %s %s %s %s%s with %s?"%[Shelf._QTY_EN[qty].to_lower(),size,temp,drink,"s" if qty>1 else "",sugar]
 var parsed=Parser.parse(0,q)
 if not check(parsed=={"kind":"price","qty":qty,"size":size,"temp":temp,"drink":drink,"sugar":sugar},q):return
 var quote=Shelf.quote(0,parsed)
 var checkout=Checkout.new()
 var offer=Follow.parse(0,Follow.examples(0,parsed)[0],parsed)
 if not check(checkout.offer(0,offer) and checkout.pending==quote,q):return
 check(checkout.revise(2).is_empty() and checkout.pending==quote,"cross-shop revision")
 var draft=checkout.revise(0)
 if not check(draft==offer and checkout.pending.is_empty() and checkout.revise(0).is_empty(),"consume pending once"):return
 for phrase in Follow.examples(0,draft):
  var edit=Follow.parse(0,phrase,draft)
  if not check(edit!=draft and checkout.offer(0,edit),phrase):continue
  check(checkout.pending.cost==Shelf._SIZES[edit.size][0]*edit.qty and edit.drink==drink and checkout.pending.sugar==edit.sugar,phrase)
  checkout.cancel()
 for phrase in ["I'd rather not.","No, not those.","I'll take them next week.","Can I get one hot and another iced?","My daughter said make that three."]:
  check(Follow.parse(0,phrase,draft).is_empty(),phrase)

func cafe_matrix():
 for drink in Shelf._DRINKS:
  for size in Shelf._SIZES:
   for temp in Shelf._TEMPS:
    for sugar in Shelf._SUGARS:
     for qty in range(1,4):
      cafe_amendment(drink,size,temp,sugar,qty)

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 coffee()
 cafe_chain()
 shops()
 all_examples()
 cafe_matrix()
 print("Trade follow: ",checks," checks, failures=",failures)
 quit(1 if failures else 0)
