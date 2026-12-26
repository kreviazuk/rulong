extends RefCounted

# One final transcript per turn. Only the existing parser can produce an
# order. A spoken yes opens the review screen and can never commit a sale.
const World=preload("res://scripts/features/world_context.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
const Follow=preload("res://scripts/features/trade_follow.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const YES=["yes","yes please","yes that's right","yes that is right","yes that's correct","that's right","that is right","correct","that's correct","that's it","that's all","that's all thanks","sounds good","perfect","sure","yep","yeah","okay","ok"]
const AGAIN=["again","sorry","pardon","say that again","can you repeat that","could you repeat that","please repeat","one more time","repeat that","sorry what","what was that"]
const STOP=["stop listening","stop recording","stop","end conversation","switch to text","goodbye","bye"]
const CANCEL=["never mind","nevermind","cancel","cancel it","please cancel","cancel my order","cancel the order","no thanks","no thank you","forget it"]
const SIZE=["What size would you like? Small, medium or large?","Choose a size."]
const TEMP=["Would you like that hot or iced?","Hot or iced?"]
const WHERE=["Is that for here or to go?","Stay or take out?"]
const RETRY=["Sorry, could you say that again?","Please repeat."]
const OPEN=["Hi! What can I get started for you?","Place your order."]

static func greeting(g):
 return World.cafe_opening(g,OPEN)

static func service_words(service):
 return "To go" if service=="to go" else "For here"

static func review(c):
 var q=c.order
 var extra=", "+c.service if c.service!="" else ""
 c.line=[q.label+" with "+q.sugar+extra+". That's $%d. Is that right?"%q.cost,q.summary]

static func ask_again(c):
 if not c.order.is_empty():
  if c.service=="":c.line=WHERE
  else:review(c)
 elif c.field=="size":c.line=SIZE
 elif c.field=="temp":c.line=TEMP
 else:c.line=RETRY

static func _service(s):
 if Guard._has(s,"\\b(?:not|never|don't|or|instead of)\\b"):return ""
 if Guard._has(s,"(?:^| )(?:to go|take away|takeaway|take out|takeout)(?: please| thanks| thank you)?$"):return "to go"
 if Guard._has(s,"(?:^| )(?:for here|here|dine in|eat in)(?: please| thanks| thank you)?$"):return "for here"
 return ""

static func _respond(c,pair):
 c.line=pair
 return "speak"

static func _unpack(c):
 if not c.order.is_empty():
  var old=c.checkout.revise(0)
  c._remember(old)

static func turn(g,c,text):
 var s=Guard.clean(text)
 if s in STOP:return "exit"
 if s in AGAIN:return "speak"
 var previous=c.world
 c.world={}
 if text.length()>120 or s.is_empty():
  ask_again(c)
  return "speak"
 if Guard._has(text,Follow.RAW_BAD):
  c.world=World.answer(g,0,text,false,previous)
  if not c.world.is_empty():return _respond(c,c.world.pair)
  ask_again(c)
  return "speak"
 var ordered=not c.order.is_empty()
 # Restrict common recognition variants to a direct answer about service.
 if ordered and s in ["four here","four here please","for hair","for hair please"]:s="for here"
 if ordered and s in ["two go","two go please"]:s="to go"
 var service=_service(s)
 c.live=false
 c.status=""
 c.result_note=""
 if s in CANCEL:
  c.checkout.cancel()
  c._clear_order()
  c.line=["No problem. Have a good day!","Canceled. Have a lovely day!"]
  return "end"
 if ordered:
  if s in YES:
   if c.service=="":return _respond(c,WHERE)
   return "review"
  if s in ["no","nope","not quite","that's wrong","that's not right","that's not correct"]:
   _unpack(c)
   return _respond(c,["Sure. What would you like to change?","What needs changing?"])
  if service!="" and Guard._has(s,"^(?:yes |no |actually |i'll have it |i'd like it |make it |it's )?(?:for here|here|to go|take away|takeaway|take out|takeout|dine in|eat in)(?: please| thanks| thank you)?$"):
   c.service=service
   review(c)
   return "speak"
  if s in ["how much","how much is it","how much is that","how much would that be","what's the total"]:
   review(c)
   return "speak"
 c.world=World.answer(g,0,text,false,previous)
 if not c.world.is_empty():return _respond(c,c.world.pair)
 if s in ["how are you","how are you doing","how is your day","how's your day"]:
  return _respond(c,["Pretty good, thanks! What can I get you?","I'm fine! What would you like?"])
 if s in ["what sizes do you have","what sizes are there","what sizes","how much is a large","how much is a small","how much is a medium"]:
  return _respond(c,[Catalog.MENU[0][3],Catalog.MENU[0][2]])
 if s in ["hi","hello","hey","good morning","good afternoon","good evening"] and not ordered and c.field=="":
  return _respond(c,greeting(g))
 var base=c.checkout.current_intent(0) if ordered else c.context
 var edit=text
 if not base.is_empty() and (s.begins_with("no make ") or s.begins_with("no change ")):edit=s.trim_prefix("no ")
 var p=Follow.parse(0,edit,base) if not base.is_empty() else {}
 if not base.is_empty() and p.is_empty() and Guard._has(s,"^(?:small|medium|large|hot|iced|ice|cold|less sugar|no sugar|without sugar|regular sugar|one|two|three)$"):
  p=Follow.parse(0,s+" please",base)
 var draft=c.cafe.draft.duplicate(true)
 if p.is_empty():p=c.cafe.parse(text)
 if p.kind in ["ask","buy"]:
  # Invalidate the previous quote only after the replacement was parsed.
  if ordered:c.checkout.cancel()
  c._reset_context()
  if service!="":c.service=service
  c.last=text
  c.example=false
  c.respond(g,p,false)
  if not c.order.is_empty():ask_again(c)
  return "speak"
 # Side questions, misrecognitions and small talk must not lose a cup
 # already in progress, nor turn a price request into a sale.
 c.cafe.draft=draft
 if p.kind=="cancel":
  c.checkout.cancel()
  c._clear_order()
  c.line=["Of course. Nothing's been charged.","No charge."]
  return "end"
 if p.kind=="menu":
  if Guard._has(s,"\\b(sizes|prices|price|how much)\\b"):return _respond(c,[Catalog.MENU[0][3],Catalog.MENU[0][2]])
  return _respond(c,["We have coffee, tea, lattes, mochas, cappuccinos, Americanos and cold brew.","Coffee, tea, latte, mocha, cappuccino, Americano or cold brew."])
 if p.kind=="price":
  var q=Catalog.quote(0,p)
  if not q.is_empty():
   if not ordered and draft.is_empty():c._remember(p)
   return _respond(c,[q.label+" would be $%d."%q.cost,q.summary+", price check only"])
 if ordered or p.kind=="clarify" or (not draft.is_empty() and s.split(" ",false).size()<=3):
  ask_again(c)
  return "speak"
 return "chat"

static func prompt(g,c,text):
 var setting="At the counter, chat briefly then help the customer order. No prices or confirmations."
 if c.field!="":setting+=" You still need their "+("cup size" if c.field=="size" else "choice of hot or iced")+"."
 setting+=" You just said: "+c.clean(c.line[0]).left(90)
 return c.prompt(g,text,setting)
