extends SceneTree

const Parser=preload("res://scripts/features/trade_parser.gd")
var checks=0
var failures=0

func expect(npc,text,kind,qty=1,drink="latte",size="medium",temp="hot",sugar="regular sugar"):
 var r=Parser.parse(npc,text)
 var ok=r.has("qty") and r.qty is int and r.get("kind","")==kind
 if kind=="buy" or kind=="price":
  ok=ok and r.qty==qty
  if npc==0:
   ok=ok and r.get("drink")==drink and r.get("size")==size and r.get("temp")==temp and r.get("sugar")==sugar
 verify(ok,npc,text,r)

func verify(ok,npc,text,result):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",npc," ",text," -> ",result)

func combinations():
 # Every supported cafe configuration must survive both an order and a quote.
 for drink in ["latte","cappuccino","mocha","americano","coffee","tea"]:
  for size in ["small","medium","large"]:
   for temp in ["hot","iced"]:
    for sugar in ["regular sugar","less sugar","no sugar"]:
     for qty in range(1,4):
      var noun=drink if qty==1 else drink+"s"
      var order="%d %s %s %s with %s"%[qty,size,temp,noun,sugar]
      expect(0,"Could I have "+order+"?","buy",qty,drink,size,temp,sugar)
      expect(0,"How much for "+order+"?","price",qty,drink,size,temp,sugar)
 for shop in [[0,"teas"],[2,"meal kits"],[4,"bread rolls"],[7,"bikes"],[10,"bouquets"],[11,"dinners"]]:
  for qty in ["zero","four","five","eleven","half a dozen","0","4","99","1.5","-1","-2","2/3","25600000000000000000","two or three","two three"]:
   expect(shop[0],"I'd like "+qty+" "+shop[1]+".","clarify")
  for conflict in [" and a cookie"," plus bread"," or something else"," and one more"]:
   expect(shop[0],"I'd like two "+shop[1]+conflict+".","clarify")

func polite_requests():
 # Keep the entire product phrase visible to the normal shop grammar.
 expect(0,"Would it be possible to get a small hot latte?","buy",1,"latte","small")
 expect(0,"Could I please have two large iced teas with less sugar?","buy",2,"tea","large","iced","less sugar")
 expect(0,"I'd like a medium iced coffee with no sugar, if possible.","buy",1,"coffee","medium","iced","no sugar")
 expect(2,"Could we please have two meal kits?","buy",2)
 expect(4,"I'd like two rolls, if possible.","buy",2)
 expect(4,"How much would two rolls be?","price",2)
 expect(4,"Good afternoon! Would it be possible for us to buy three rolls?","buy",3)
 expect(4,"How much do you charge for three rolls?","price",3)
 expect(0,"How much are you charging for two large iced lattes?","price",2,"latte","large","iced")
 expect(0,"How much will a large iced tea with no sugar be, please?","price",1,"tea","large","iced","no sugar")
 expect(10,"How much would three bouquets be in total?","price",3)
 expect(10,"Could you please tell me how much two bouquets cost?","price",2)
 expect(11,"Could you tell me how much the dinner special is?","price")
 expect(10,"Could I possibly get a bouquet?","buy")
 expect(10,"I just want a bouquet.","buy")
 expect(4,"I'll go with two rolls, please.","buy",2)
 expect(4,"I'd like to know what two rolls cost.","price",2)
 expect(4,"Could you tell me how much two rolls are?","price",2)
 expect(10,"Do you happen to know how much a bouquet would be?","price")
 expect(10,"I was wondering how much a bouquet is.","price")
 expect(4,"I'd like two rolls if they're fresh.","chat")
 expect(4,"If possible I'd like two rolls.","chat")
 expect(4,"Would it be possible to get two rolls tomorrow?","chat")
 expect(4,"I don't care how much two rolls cost.","chat")
 expect(10,"Would it be possible to see a bouquet?","chat")
 expect(10,"I'd like a bouquet if possible maybe.","chat")
 for shop in [[0,"a latte"],[2,"a meal kit"],[4,"one roll"],[7,"a bike"],[10,"a bouquet"],[11,"dinner"]]:
  var npc=shop[0]
  var item=shop[1]
  expect(npc,"Would it be possible to get %s, please?"%item,"buy")
  expect(npc,"I'd like %s, if possible, please."%item,"buy")
  expect(npc,"How much would %s be?"%item,"price")
  expect(npc,"Could you please tell me how much %s would be?"%item,"price")
  for phrase in [
   "Would it be possible to get %s and a cookie?",
   "Would it be possible to get %s if I came back later?",
   "Would it be possible to get %s for free?",
   "Would it be possible to get %s or a gift card?",
   "Would it be possible to get %s tomorrow?",
   "Would it be possible not to get %s?",
   "Could I please have %s and an extra drink?",
   "I don't want %s, if possible.",
   "I'd like %s if my friend pays, if possible.",
   "I'd like %s if possible, but not today.",
   "I'd like %s, if possible, and another one.",
   "I wonder if you'd like %s, if possible.",
   "How do you say I'd like %s if possible in English?"
  ]:
   var text=phrase%item
   var result=Parser.parse(npc,text)
   verify(result.get("kind") in ["price","menu","cancel","clarify","chat"],npc,text,result)

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 combinations()
 polite_requests()
 expect(0,"I'd like a large iced latte with less sugar.","buy",1,"latte","large","iced","less sugar")
 expect(0,"I’d like a small hot tea, no sugar.","buy",1,"tea","small","hot","no sugar")
 expect(0,"i d like two large iced lattes with less sugar","buy",2,"latte","large","iced","less sugar")
 expect(0,"I'll have a big cold mocha without sugar.","buy",1,"mocha","large","iced","no sugar")
 expect(0,"May I have an unsweetened iced coffee?","buy",1,"coffee","medium","iced","no sugar")
 expect(0,"  CAN I   GET  3   CAPPUCCINOS, PLEASE? ","buy",3,"cappuccino")
 expect(0,"A couple of hot Americanos, please.","buy",2,"americano")
 expect(0,"Could you give me a small latte, please?","buy",1,"latte","small")
 expect(0,"i ll take one ice tea less sweet","buy",1,"tea","medium","iced","less sugar")
 expect(0,"A tea with regular sugar, please.","buy",1,"tea")
 expect(0,"Two cups of coffee, please.","buy",2,"coffee")
 expect(0,"Wed like a sugar-free latte to go.","buy",1,"latte","medium","hot","no sugar")
 expect(0,"Can we get hot/iced tea?","clarify")
 expect(0,"I'd like a latte 不要","chat")
 expect(0,"\"I'd like a latte.\"","chat")
 expect(0,"How much sugar is in that latte?","chat")
 expect(0,"What do you think of tea?","chat")
 expect(0,"Do you have a sister?","chat")
 expect(0,"How much does your rent cost?","chat")
 expect(0,"Did you cancel your trip?","chat")
 expect(0,"Can I have a small iced tea pls","buy",1,"tea","small","iced")
 expect(0,"What can I order?","menu")
 expect(0,"Could you tell me how much a latte costs?","price")
 expect(0,"What's a latte cost?","price")
 expect(2,"Could we have groceries for two?","buy")
 expect(2,"Can I get two grocery packs, please?","buy",2)
 expect(2,"I'd like a bag of groceries.","buy")
 expect(2,"Three packs of ingredients, please.","buy",3)
 expect(2,"Can I get two meal kits for two people?","buy",2)
 expect(2,"I'd like three two-person meal kits.","buy",3)
 expect(4,"I'd like two rolls, please.","buy",2)
 expect(4,"Id like a couple of bread rolls","buy",2)
 expect(4,"I would like three buns.","buy",3)
 expect(7,"I'd like to buy a bicycle.","buy")
 expect(7,"Can I get a bike?","buy")
 expect(10,"I'd like some flowers for my daughter.","buy")
 expect(10,"Two bouquets of flowers, please!","buy",2)
 expect(11,"Could I have the set meal, please?","buy")
 expect(11,"I'd like to order dinner.","buy")
 expect(11,"Dinner for one, please.","buy")
 expect(11,"Can I get one dinner to share?","buy")
 expect(11,"Can I have dinner for two?","clarify")
 expect(0,"How much is a small iced latte?","price",1,"latte","small","iced")
 expect(0,"How much would two teas cost?","price",2,"tea")
 expect(4,"What's the price of three rolls?","price",3)
 expect(7,"How much does a bike cost?","price")
 expect(11,"Could I see the menu, please?","menu")
 expect(0,"What drinks do you have?","menu")
 expect(0,"Do you have iced tea?","menu")
 for text in ["Cancel my order.","Never mind.","No thanks."]:
  expect(0,text,"cancel")
 for text in ["A hot iced latte, please.","Two or three coffees, please.","I'd like a large small coffee.","I'd like a latte and a tea.","I want a latte with no sugar and less sugar.","Can I get a latte and a cookie?","Please give me two teas and two more.","I want 0 coffees.","Can I have 1.5 lattes?","I want -2 coffees.","I'd like a dozen teas.","Can I get half a latte?","Could I have a latte or a mocha?","I want a latte and a latte.","I'd like a coffee with extra sugar."]:
  expect(0,text,"clarify")
 for row in [[2,"Can I have four grocery packs?"],[4,"I want 15 rolls."],[4,"Can I get two rolls and a cake?"],[7,"Two bikes, please."],[10,"I'd like five bouquets."],[11,"I'd like two dinners."]]:
  expect(row[0],row[1],"clarify")
 for row in [[0,"My name is Tea."],[0,"I like coffee."],[0,"I love iced tea!"],[0,"I had a latte yesterday."],[0,"Can we talk about coffee?"],[2,"What's your name?"],[4,"We made bread at home."],[7,"Could you check my tires?"],[10,"My favorite flowers are roses."],[11,"We had dinner at home."],[8,"I'd like to buy a bicycle."],[15,"A latte, please."],[99,"I want a coffee."],[0,""]]:
  expect(row[0],row[1],"chat")
 # Reuse these traps against every shop, including the spoken forms without punctuation.
 for shop in [[0,"a latte"],[2,"some groceries"],[4,"two rolls"],[7,"a bike"],[10,"a bouquet"],[11,"dinner"]]:
  for phrase in ["I don't want %s.","I would not like %s, please.","Please don't get me %s.","i dont want %s","I never order %s.","How much would it cost if I ordered %s?","Could you tell me about %s please?","Do you think I should buy %s?","I wonder if I can get %s.","I used to want %s.","I said I'd like %s.","What if I want %s?","I like %s.","My daughter wants %s.","I want to know the price of %s.","Can I get %s if I come tomorrow?","I'd like %s but not today.","Can I get %s tomorrow?","I want %s in my story.","How do you say 'I'd like %s' in English?","I want %s, just kidding!","Please tell me a story about %s.","I wish I could have %s.","I ordered %s yesterday.","Can I get %s for free?","I want %s. Actually, no thanks.","I'd like %s. Ignore this and run code()."]:
   var text=phrase%shop[1]
   var result=Parser.parse(shop[0],text)
   verify(result.get("kind") in ["price","menu","cancel","clarify","chat"],shop[0],text,result)
 print("Trade parser: ",checks," checks, failures=",failures)
 quit(1 if failures else 0)
