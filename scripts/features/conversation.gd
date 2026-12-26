extends RefCounted
const World=preload("res://scripts/features/world_context.gd")
const Book=preload("res://scripts/features/learning_book.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const JOBS=["an upbeat barista","a welcoming landlord","a cheerful grocer","an observant innkeeper","a patient baker","a clinic receptionist","a thoughtful teacher","a practical mechanic","a helpful bank clerk","a quiet librarian","an enthusiastic florist","a friendly waiter","a precise postal clerk","an imaginative museum guide","a station guide","Alex's curious daughter"]
const HELLO=[
 ["What can I get for you today?","Today"],
 ["What would you like in your new home?","New · home"],
 ["What's on your shopping list?","What's · shopping · list"],
 ["How long are you staying with us?","Long · staying"],
 ["Fresh rolls are out of the oven! What can I get you?","Fresh · rolls · oven"],
 ["Are you here for an appointment?","Here · appointment"],
 ["How was your morning at school?","Morning · school"],
 ["Where are you planning to drive?","Planning · drive"],
 ["What are you saving up for?","Saving"],
 ["What kinds of books do you like?","Kinds · books"],
 ["We have fresh bouquets today. Would you like one?","Fresh · bouquets · today"],
 ["What are you in the mood for today?","Mood · today"],
 ["Where is this package going?","Package · going"],
 ["What do you see in this painting?","See · painting"],
 ["Where would you like to go?","Where would you like to go"],
 ["Dad, what can we do together today?","Together · today"]]
const SAMPLES=["I'd like a large iced latte with less sugar.","Does the apartment have a balcony?","Could we get two meal kits, please?","Is breakfast included?","I'd like two rolls, please.","Can I make an appointment?","We played a game in class.","I'd like to buy a bike.","I'm saving up for a bicycle.","I love stories about animals.","I'd like some flowers for my daughter.","I'll have the dinner special, please.","Is there a faster way to send it?","I see a boat in the distance.","How do I get to the beach?","Let's build a blanket fort."]
const MOODS=["I like","I love","My favorite"]
var npc=0
var history=[]
var world={}
var line=[]
var last=""
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Parser=preload("res://scripts/features/trade_parser.gd")
const Follow=preload("res://scripts/features/trade_follow.gd")
const Progress=preload("res://scripts/features/cafe_progress.gd")
var cafe=preload("res://scripts/features/cafe_dialogue.gd").new()
# The card can be collapsed or change with each turn. Keep the strongest
# support used over the entire order, including retries and amendments.
var field=""
var service=""
var help_level=0
var peak_help=0
var tip=""
var result_note=""
var context={}
var suggestions=[]
var sample_index=0
var checkout=preload("res://scripts/features/trade_checkout.gd").new()
var order:Dictionary:
 get:return checkout.pending
var status=""
var example=false
var live=false
var casual=false
var topic_index=0
var opening=""
var correction={}
var credited=false
var local_reply=false
func coached():return not casual and npc in Progress.SHOPS
func help_at(level):
 help_level=level
 peak_help=maxi(peak_help,level)

func end_visit():
 world={}
 _clear_order()
 last=""
 result_note=""

func _clear_order():
 service=""
 cafe.reset()
 field=""
 help_level=0
 peak_help=0
 tip=""
 _reset_context()

func keywords():
 if field=="size":return "small  ·  medium  ·  large"
 if field=="temp":return "hot  ·  iced  ·  less sugar  ·  no sugar"
 if not context.is_empty():
  if context.kind=="price":return "take  ·  it / them  ·  please"
  return "make it  ·  large  ·  less sugar" if npc==0 else "make that  ·  two / three"
 if npc==4:return "Could I have  ·  two  ·  bread rolls"
 if npc==10:return "Could I have  ·  a bouquet  ·  of flowers"
 return "Could I have  ·  a latte  ·  please"

func field_examples():
 if field=="size":return ["A large one, please." if cafe.draft.qty==1 else "Large, please.","Medium, please.","Small, please."]
 if field=="temp":return ["Iced, with less sugar.","Hot, please.","Iced, no sugar, please."]
 return []

func name_of(g):return g.Life.PEOPLE[npc+1]
func memory(g):return Book.read(g.s).get("people",{}).get(str(npc),{})
func sample(g):
 if not g.sim.with_ruby():
  match npc:
   2:return "Could I get two meal kits, please?"
   6:return "I'd like to join the evening class."
   10:return "I'd like a bouquet of flowers, please."
 return SAMPLES[npc]
func begin(g,id,free=false):
 world={}
 casual=free
 topic_index=0
 correction={}
 credited=false
 local_reply=false
 npc=clampi(id,0,15 if g.sim.has_child() else 14)
 last=""
 history=[]
 checkout.cancel()
 _clear_order()
 result_note=""
 status=""
 example=false
 live=false
 if casual:
  line=Social.opener(g,npc)
  opening=line[0]
  return
 var m=memory(g)
 line=HELLO[npc]
 if npc==6 and not g.sim.has_child():line=["What would you like to study?","Study"]
 if npc==0 and m.get("order","")!="":
  line=["You had a "+m.order+" last time. What would you like today?","Remember your last drink? What sounds good today?"]
 elif m.get("order","")!="":
  line=["Back for another "+m.order+"?","Same drink as last time?"]
 elif m.get("like","")!="":
  line=["You mentioned "+m.like+". Tell me more!","You mentioned that before. Tell me more!"]
 elif m.get("name","")!="":line=["Hi, "+m.name+"! "+line[0],"Welcome back!"+line[1]]
 elif npc==0:line=World.cafe_opening(g,line)
 elif npc==2 and g.room==2 and g.venues.market.active():
  line=["Hi! Looking for anything in particular? I can show you the way.","Hi · looking · way"]

func change_topic(g):
 world={}
 topic_index+=1
 var next=Social.Persona.opener(npc,int(g.s.day)+topic_index)
 if next==line:
  topic_index+=1
  next=Social.Persona.opener(npc,int(g.s.day)+topic_index)
 history.clear()
 last=""
 line=next
 opening=next[0]
 credited=false
 live=false
 local_reply=false
 correction={}
 g.speak(line[0])

func menu(g,aloud):
 if npc not in Catalog.SHOPS or not order.is_empty():return
 world={}
 # A price list clears the drink, but it must not turn a supplied example
 # still in the editor into an independent order.
 var used=peak_help
 _clear_order()
 peak_help=used
 result_note=""
 var options=Catalog.MENU[npc]
 line=[options[3],options[2]]
 status=""
 live=false
 if aloud:g.speak(line[0])

func _reset_context():
 context={}
 suggestions=[]
 sample_index=0

func _remember(p):
 context=p.duplicate()
 suggestions=Follow.examples(npc,context)
 sample_index=0

func revise(g):
 if order.is_empty():return
 var q=order
 var p=checkout.revise(npc)
 if p.is_empty():return
 _remember(p)
 help_level=0
 tip=""
 line=[q.label+(" with "+q.sugar if npc==0 else "")+". What would you like to change?",q.summary+". Try saying it again."]
 status=""
 g.speak(line[0])

func _request(g,text):
 if npc not in Catalog.SHOPS:return false
 # Only the latest quote or an explicitly reopened order can resolve "it".
 var p=Follow.parse(npc,text,context) if not context.is_empty() else {}
 _reset_context()
 if p.is_empty():p=cafe.parse(text) if npc==0 else Parser.parse(npc,text)
 return respond(g,p,true,text)

func respond(g,p,aloud,text=""):
 world={}
 field=p.get("field","")
 tip=p.get("tip","")
 if npc==4 and p.kind=="buy" and p.qty>1 and text.to_lower().contains("bread") and not text.to_lower().contains("roll"):
  tip="Count bread rolls in the plural. Try "+("two" if p.qty==2 else "three")+" bread rolls."
 help_level=0
 match p.kind:
  "ask":
   suggestions=field_examples()
   if field=="size":
    var drink=cafe.draft.drink
    var count=int(cafe.draft.qty)
    var label="A "+drink if count==1 else "%s %ss"%[["One","Two","Three"][count-1],drink]
    if count==1 and drink=="americano":label="An americano"
    line=[label+". What size would you like?","What size?"]
   else:line=["Hot or iced?","Hot or iced?"]
  "chat":
   _clear_order()
   return false
  "menu":
   menu(g,aloud)
   return true
  "price":
   var q=Catalog.quote(npc,p)
   if q.is_empty():
    menu(g,aloud)
    return true
   _remember(p)
   line=[q.label+(" with "+q.sugar if npc==0 else "")+" would cost $%d."%q.cost,q.summary+", price check only"]
   if npc==4 and p.qty==2:line=["Two rolls are $10, or you can get three for $12.","Rolls · $10 · $12"]
  "cancel":
   _clear_order()
   line=["Of course. Let me know if you need anything.","Course · let · anything"]
  "buy":
   if checkout.offer(npc,p):
    line=[order.question,order.summary]
   else:
    menu(g,aloud)
    return true
  _:
   line=["Could you order one kind at a time?","Order · kind · time"]
   if npc in [7,11]:line=["Would you like one?","Would you like one?"]
 if aloud:g.speak(line[0])
 return true

func ask_world(g,text):
 world=World.answer(g,npc,text,casual,world)
 return not world.is_empty()

func send(g,text,voice):
 text=text.strip_edges().left(120)
 if text.is_empty() or not order.is_empty() or voice.pending!="":return
 last=text
 status=""
 result_note=""
 live=false
 example=false
 correction={}
 credited=false
 local_reply=false
 # An aside must not reset a partial drink, a quote or the review flags.
 if ask_world(g,text):
  _reply(g,world.pair,false)
  return
 var m=g.sim.extension_state("learning").get_or_add("people",{}).get_or_add(str(npc),{})
 m.day=g.s.day
 var low=text.to_lower().trim_suffix(".").trim_suffix("!")
 if not casual and _request(g,text):
  g.sim.save()
  return
 if casual:correction=Social.English.recast(text)
 Social.remember(m,correction.get("sentence",text),g.s.day)
 g.sim.save()
 if "my name" in low and "?" in text and m.has("name"):
  _reply(g,["Of course! Your name is "+m.name+".","Of course I remember your name!"],false)
  return
 if "what do i like" in low and m.has("like"):
  _reply(g,["You told me you like "+m.like+".","You said you liked this last time."],false)
  return
 if casual:
  if m.has("job") and low.trim_suffix("?")=="what do i do":
   _reply(g,["You're "+m.job+". How's work?","You mentioned that job. How's it going?"],false)
   return
 voice.ask(prompt(g,text))

func clean(text):return World.clean(text)

func prompt(g,text,setting=""):
 var m=memory(g)
 var who=JOBS[npc] if npc!=15 else JOBS[npc]+", age "+str(g.Life.GrowthBook.age(g.s))
 var system="You are "+name_of(g)+", "+who+" in Maple Bay. Reply in English, in character. No labels or narration."
 if setting!="":system+=" "+setting
 system+=World.RULES+World.hint(g,npc,text,casual)
 system+=" "+Social.instructions(g,npc,correction)
 if not g.sim.has_child():system+=" The player lives independently."
 if m.has("name"):system+=" Their name is "+clean(m.name)+"."
 if m.has("like"):system+=" They like "+clean(m.like)+"."
 if m.has("job") and World.Player.job_for(g).is_empty():system+=" They said they work as "+clean(m.job)+"."
 if m.get("plan_day",-1)==g.s.day:system+=" Tomorrow they plan to "+clean(m.plan)+"."
 return World.chatml(system,text,history,opening if casual else "")

func _reply(g,pair,generated,aloud=true):
 history.append([last,pair[0]])
 if history.size()>3:history.pop_front()
 line=pair
 live=generated
 local_reply=not generated
 if casual and world.is_empty():credited=Social.complete(g,npc,last,not correction.is_empty(),opening)
 if aloud:g.speak(pair[0])

func receive(g,result,aloud=true):
 var reply=clean(result.trim_prefix("answer:")).strip_edges().trim_prefix(name_of(g)+": ").strip_edges()
 if result.begins_with("answer:") and World.unsafe_reply(reply):
  _reply(g,["Let's check the menu or the map first.","Check · menu · first"],false,aloud)
  return
 if not result.begins_with("answer:") or reply.is_empty():
  if casual:
   var pair=Social.Persona.fallback(npc,last) if correction.is_empty() else [correction.reply,""]
   _reply(g,pair,false,aloud)
  else:status="Local chat unavailable. Try again."
  return
 if reply.length()>124:
  var end=reply.left(123).rfind(" ")
  reply=reply.left(end if end>0 else 123)+"…"
 _reply(g,[reply,""],true,aloud)

func settle(g,buy):
 world={}
 if order.is_empty():return
 if buy:
  var receipt=order
  status=checkout.commit(g,npc)
  if status!="":return
  if coached():
   var transfer=Progress.due(g.s)==npc
   Progress.record(g.sim,npc,peak_help)
   result_note="Ordered solo" if peak_help==0 else "Ordered with "+["","hints","keywords","examples"][peak_help]
   if transfer:result_note+=" · Reviewed at another shop" if peak_help==0 else " · Try tomorrow"
   elif npc==0:
    var info=Progress.info(g.s)
    if info.target==4 and info.due==g.s.day+1:result_note+=" · Try the bakery tomorrow"
  if not example and peak_help==0:g.venues.learning.trade.paid(g,npc,last,receipt)
  g.sim.save()
  line=[receipt.thanks,receipt.thanks_zh]
  status="Paid $%d   ·   Balance $%d"%[receipt.cost,g.s.cash]
 else:
  checkout.cancel()
  result_note=""
  line=["No problem. What would you like instead?","No · problem · instead"]
  status=""
 _clear_order()
 g.speak(line[0])
