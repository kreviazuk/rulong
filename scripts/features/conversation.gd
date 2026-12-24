extends RefCounted
const Book=preload("res://scripts/features/learning_book.gd")
const JOBS=["an upbeat barista","a welcoming landlord","a cheerful grocer","an observant innkeeper","a patient baker","a clinic receptionist","a thoughtful teacher","a practical mechanic","a helpful bank clerk","a quiet librarian","an enthusiastic florist","a friendly waiter","a precise postal clerk","an imaginative museum guide","a station guide","Alex's curious daughter"]
const HELLO=[
 ["What can I get for you today?","今天想喝点什么？"],
 ["What would you like in your new home?","你希望新家里有什么？"],
 ["What's on your shopping list?","购物清单上写了什么？"],
 ["How long are you staying with us?","你打算住多久？"],
 ["Would you like a pastry or some bread?","想要点心还是面包？"],
 ["Are you here for an appointment?","你是来赴约的吗？"],
 ["How was your morning at school?","在学校的早晨过得怎么样？"],
 ["Where are you planning to drive?","你打算开车去哪儿？"],
 ["What are you saving up for?","你在攒钱买什么？"],
 ["What kinds of books do you like?","你喜欢哪类书？"],
 ["Who are the flowers for?","花是送给谁的？"],
 ["What are you in the mood for today?","今天想吃点什么？"],
 ["Where is this package going?","包裹要寄到哪里？"],
 ["What do you see in this painting?","画里你看到了什么？"],
 ["Where would you like to go?","你想去哪里？"],
 ["Dad, what can we do together today?","爸爸，今天我们可以一起做什么？"]]
const SAMPLES=["I'd like a large iced latte with less sugar.","Does the apartment have a balcony?","Could we get two meal kits, please?","Is breakfast included?","I'd like two rolls, please.","Can I make an appointment?","We played a game in class.","I'd like to buy a bike.","I'm saving up for a bicycle.","I love stories about animals.","I'd like some flowers for my daughter.","I'll have the dinner special, please.","Is there a faster way to send it?","I see a boat in the distance.","How do I get to the beach?","Let's build a blanket fort."]
const MOODS=["I like","I love","My favorite"]
var npc=0
var history=[]
var line=[]
var last=""
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Parser=preload("res://scripts/features/trade_parser.gd")
const Follow=preload("res://scripts/features/trade_follow.gd")
var context={}
var suggestions=[]
var sample_index=0
var checkout=preload("res://scripts/features/trade_checkout.gd").new()
var order:Dictionary:
 get:return checkout.pending
var status=""
var example=false
var live=false
func name_of(g):return g.Life.PEOPLE[npc+1]
func memory(g):return Book.read(g.s).get("people",{}).get(str(npc),{})
func sample(g):
 if not g.sim.with_ruby():
  match npc:
   2:return "Could I get two meal kits, please?"
   6:return "I'd like to join the evening class."
   10:return "I'd like a bouquet of flowers, please."
 return SAMPLES[npc]
func begin(g,id):
 npc=clampi(id,0,15 if g.sim.has_child() else 14)
 last=""
 history=[]
 checkout.cancel()
 _reset_context()
 status=""
 example=false
 live=false
 var m=memory(g)
 line=HELLO[npc]
 if npc==6 and not g.sim.has_child():line=["What would you like to study?","你想学点什么？"]
 if m.get("order","")!="":
  line=["Back for another "+m.order+"?","还想来一杯上次点的饮料吗？"]
 elif m.get("like","")!="":
  line=["You mentioned "+m.like+". Tell me more!","记得你上次提到这个，再聊聊吧！"]
 elif m.get("name","")!="":line=["Hi, "+m.name+"! "+line[0],"又见面了！"+line[1]]
func menu(g,aloud):
 if npc not in Catalog.SHOPS or not order.is_empty():return
 _reset_context()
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
 line=[q.label+(" with "+q.sugar if npc==0 else "")+". What would you like to change?",q.summary+"，可以重新说。"]
 status=""
 g.speak(line[0])

func _request(g,text):
 if npc not in Catalog.SHOPS:return false
 # Only the latest quote or an explicitly reopened order can resolve "it".
 var p=Follow.parse(npc,text,context) if not context.is_empty() else {}
 _reset_context()
 if p.is_empty():p=Parser.parse(npc,text)
 match p.kind:
  "chat":return false
  "menu":
   menu(g,true)
   return true
  "price":
   var q=Catalog.quote(npc,p)
   if q.is_empty():
    menu(g,true)
    return true
   _remember(p)
   line=[q.label+(" with "+q.sugar if npc==0 else "")+" would cost $%d."%q.cost,q.summary+"，仅询价"]
  "cancel":line=["Of course. Let me know if you need anything.","好，想买的时候再告诉我。"]
  "buy":
   if checkout.offer(npc,p):
    line=[order.question,order.summary]
   else:
    menu(g,true)
    return true
  _:
   line=["Could you order one kind at a time?","一次说一种商品和数量。可以点下方的例句试试。"]
   if npc in [7,11]:line=["Would you like one?","一次可以买一份。可以点例句看看怎么说。"]
 g.speak(line[0])
 return true

func send(g,text,voice):
 text=text.strip_edges().left(120)
 if text.is_empty() or not order.is_empty() or voice.pending!="":return
 last=text
 status=""
 live=false
 example=false
 var m=g.sim.extension_state("learning").get_or_add("people",{}).get_or_add(str(npc),{})
 m.day=g.s.day
 var low=text.to_lower().trim_suffix(".").trim_suffix("!")
 for prefix in ["my name is ","i like ","i love "]:
  if not low.begins_with(prefix):continue
  var end=low.substr(prefix.length()).left(32).strip_edges()
  var re=RegEx.new()
  re.compile("^[a-zA-Z][a-zA-Z '’\\-]{0,31}$")
  if re.search(end)!=null:
   if prefix=="my name is ":m.name=end.capitalize()
   else:m.like=end
 g.sim.dirty=true
 g.sim.save()
 if _request(g,text):return
 if "my name" in low and "?" in text and m.has("name"):
  line=["Of course! Your name is "+m.name+".","当然记得你的名字！"]
  g.speak(line[0])
  return
 if "what do i like" in low and m.has("like"):
  line=["You told me you like "+m.like+".","你上次说过喜欢这个。"]
  g.speak(line[0])
  return
 voice.ask(prompt(g,text))
func clean(text):return text.replace("<","").replace(">","").replace("|","").replace("\n"," ").replace("\r"," ").replace(String.chr(30),"")
func prompt(g,text):
 var m=memory(g)
 var who=JOBS[npc] if npc!=15 else JOBS[npc]+", age "+str(g.Life.GrowthBook.age(g.s))
 var system="You are "+name_of(g)+", "+who+" in Maple Bay. Speak in character. Respond to the last line of dialogue in easy, friendly English. One short sentence under 18 words. No role labels or narration. Never claim a transaction has happened."
 if not g.sim.has_child():system+=" You are talking to an adult living independently in town. Keep the focus on their own plans."
 if m.has("name"):system+=" Your friend is called "+clean(m.name)+"."
 if m.has("like"):system+=" Your friend likes "+clean(m.like)+"."
 var prompt_text="<|im_start|>system\n"+system+"<|im_end|>\n"
 for turn in history.slice(maxi(0,history.size()-2)):
  prompt_text+="<|im_start|>user\n"+clean(turn[0])+"<|im_end|>\n<|im_start|>assistant\n"+clean(turn[1])+"<|im_end|>\n"
 return prompt_text+"<|im_start|>user\n"+clean(text)+"<|im_end|>\n<|im_start|>assistant\n"
func receive(g,result):
 var reply=clean(result.trim_prefix("answer:")).strip_edges().trim_prefix(name_of(g)+": ").strip_edges()
 if not result.begins_with("answer:") or reply.is_empty():
  status="本机模型暂时无法回应，可以重试。"
  return
 if reply.length()>124:
  var end=reply.left(123).rfind(" ")
  reply=reply.left(end if end>0 else 123)+"…"
 history.append([last,reply])
 if history.size()>3:history.pop_front()
 line=[reply,""]
 live=true
 g.speak(reply)
func settle(g,buy):
 if order.is_empty():return
 if buy:
  var receipt=order
  status=checkout.commit(g,npc)
  if status!="":return
  if npc==0:memory(g).order=receipt.item
  if not example:g.venues.learning.trade.paid(g,npc,last)
  g.sim.save()
  line=[receipt.thanks,receipt.thanks_zh]
  status="已付款 $%d   ·   余额 $%d"%[receipt.cost,g.s.cash]
 else:
  checkout.cancel()
  line=["No problem. What would you like instead?","没问题，想换成什么？"]
  status=""
 g.speak(line[0])
