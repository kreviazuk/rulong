extends SceneTree

const Cafe=preload("res://scripts/features/cafe_dialogue.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Follow=preload("res://scripts/features/trade_follow.gd")
const Parser=preload("res://scripts/features/trade_parser.gd")
var c=Cafe.new()
var checks=0
var failures=0

func check(ok:bool,msg:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<20:print("FAIL ",msg)

func ask(t:String,field:String)->Dictionary:
 var p=c.parse(t)
 check(p.get("field")==field and p.kind=="ask" and not c.draft.has(field),t+" → "+str(p))
 check(Catalog.quote(0,c.draft).is_empty() and Catalog.quote(0,p).is_empty(),"no quote before all choices")
 return p

func order(t:String,expected:String):
 var p=c.parse(t)
 var q=Parser.parse(0,expected)
 check(p==q and p.kind=="buy" and not Catalog.quote(0,p).is_empty(),t+" → "+str(p)+" expected "+str(q))
 check(c.draft.is_empty(),"draft consumed")

func turns():
 ask("I'd like a latte.","size")
 check(c.draft=={"kind":"buy","drink":"latte","qty":1},"no invented preferences")
 ask("A large one, please.","temp")
 order("Iced, with less sugar.","I'd like a large iced latte with less sugar.")
 check(c.parse("Make it hot.").kind=="chat","a late fragment cannot open an order")
 ask("Could I get a small coffee, please?","temp")
 order("Hot.","A small hot coffee, please.")
 ask("An iced tea without sugar, please.","size")
 order("Medium, thanks.","I'd like a medium iced tea with no sugar.")
 ask("A mocha.","size")
 ask("I'd prefer it iced.","size")
 order("I'll take a big one, please.","A large iced mocha, please.")
 ask("I want a latte, please.","size")
 ask("A medium one, please.","temp")
 ask("Hot or iced?","temp")
 order("Iced, please.","A medium iced latte, please.")
 ask("I would like a tea.","size")
 ask("Medium, please.","temp")
 ask("Iced with extra sugar.","temp")
 order("Hot, no sugar, please.","A medium hot tea with no sugar, please.")
 ask("A small latte with less sugar, please.","temp")
 order("An iced latte, please.","A small iced latte with less sugar, please.")
 ask("Latte","size")
 order("Large and hot.","A large hot latte, please.")
 ask("I’d like to try the cold brew, please.","size")
 ask("Hot, please.","size")
 var cold=c.parse("A small one.")
 check(cold=={"kind":"buy","qty":1,"drink":"cold brew","size":"small","temp":"iced","sugar":"regular sugar"},"cold brew defaults to iced")
 check(Catalog.quote(0,cold).get("cost")==4,"cold brew price")
 var price=c.parse("How much for two large cold brews?")
 check(price.kind=="price" and price.get("temp")=="iced" and Catalog.quote(0,price).get("cost")==12,"cold brew quote")
 var amend=Follow.parse(0,"No sugar, please.",price)
 check(amend.get("drink")=="cold brew" and amend.get("sugar")=="no sugar","cold brew amendment")

 check(c.parse("I want a hot cold brew.").kind=="clarify","hot cold brew rejected")
 check(Follow.parse(0,"Make it hot.",cold).is_empty(),"no hot cold brew from revision")
 for qty in range(1,4):
  for size in ["small","medium","large"]:
   for sugar in ["no sugar","less sugar","regular sugar"]:
    for kind in ["buy","price"]:
     var base={"drink":"cold brew","temp":"iced","size":size,"sugar":sugar,"qty":qty,"kind":kind}
     for text in Follow.examples(0,base):
      var edit=Follow.parse(0,text,base)
      check(edit.get("drink")=="cold brew" and edit.get("temp")=="iced" and base!=edit and not Catalog.quote(0,edit).is_empty(),"cold brew "+text+" from "+str(base))

func accuracy():
 var cold="I'd like to try the cold brew, please."
 check(Cafe.same_request(cold,"Could I get a cold brew?"),"the first lesson accepts a natural alternative")
 for different in ["Two cold brews, please.","Can I have a tea?","I don't want a cold brew.","Hot cold brew, please.","How much is a cold brew?"]:
  check(not Cafe.same_request(cold,different),"retain request details "+different)
 var tip=ask("I want two latte.","size").get("tip","")
 check("two lattes" in tip and tip.length()<=45,"one plural recast")
 ask("Small, please.","temp")
 order("Both hot, please.","Two small hot lattes, please.")
 check(not c.parse("Two small hot teas, please.").has("tip"),"natural request")
 check(not c.parse("Two small cups of hot tea, please.").has("tip"),"cups of tea")
 check(c.parse("I want two large iced mocha.").has("tip"),"full order recast")
 for drink in Catalog._DRINKS:
  for qty in range(1,4):
   var noun=drink if qty==1 else drink+"s"
   var request="Can I get %d small iced %s, please?"%[qty,noun]
   order(request,request)

func uncertainty():
 ask("Could I get two iced lattes?","size")
 var before=c.draft.duplicate()
 ask("Small or large?","size")
 check(c.draft==before,"ambiguous answer did not change preferences")
 ask("No sugar, please.","size")
 check(c.draft.get("temp")=="iced" and c.draft.get("sugar")=="no sugar","answering out of order")
 ask("Actually, make that a large tea instead, please.","temp")
 check(c.draft.get("qty")==1 and c.draft.get("drink")=="tea" and not c.draft.has("sugar"),"discard old drink preferences")
 c.reset()
 check(c.draft.is_empty() and c.parse("Hot, please.").kind=="chat","explicit reset")
 for pair in [["Cancel my order.","cancel"],["Never mind.","cancel"],["What drinks do you have?","menu"],["How much is a latte?","price"],["I love tea.","chat"],["How is your day?","chat"]]:
  ask("A latte, please.","size")
  var p=c.parse(pair[0])
  check(p.kind==pair[1] and c.draft.is_empty(),"reset on "+pair[0])
 for t in ["I don't want a large hot mocha.","I'd like a small hot tea if I had time.","I like a large hot coffee.","Can I have a large hot coffee and a tea?","I want 4 hot coffees.","I'd like lattes.","A small hot coffee or a tea.","'A small hot coffee, please.'","I want to try the cold brew tomorrow.","How do you say I'd like a latte?","Small, with sugar and a sandwich.","I prefer not to have a hot one.","Hot/iced.","Half of it hot.","Hot! 不要","Make it hot tomorrow.","Hot with extra sugar.","Iced and hot, please."]:
  c.reset()
  ask("A large latte, please.","temp")
  var p=c.parse(t)
  check(p.kind!="buy" and Catalog.quote(0,p).is_empty(),"no unsafe confirmation "+t+" → "+str(p))

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 turns()
 accuracy()
 uncertainty()
 print("Café dialogue: ",checks," checks, failures=",failures)
 quit(1 if failures else 0)
