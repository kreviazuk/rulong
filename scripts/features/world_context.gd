extends RefCounted

# Read only. Route IDs and menu links originate in game code, never in model output.
const Phone=preload("res://scripts/features/lights/phone.gd")
const Places=preload("res://scripts/features/world_places.gd")
const Player=preload("res://scripts/features/world_player.gd")
const Market=preload("res://scripts/features/market_guide.gd")
const Shop=preload("res://scripts/features/world_shop.gd")
const Climate=preload("res://scripts/features/climate.gd")
const Hours=preload("res://scripts/features/coast_night.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Parser=preload("res://scripts/features/trade_parser.gd")
const DAYS=["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"]
const SEASONS=["spring","summer","fall","winter"]
const SKY={"Clear":"clear","Light rain":"raining lightly","Cloudy":"cloudy","Breezy":"breezy","Light snow":"snowing lightly"}
const NUMBERS=["zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen","twenty"]
const RULES=" Use only these game facts. Never invent prices, places or completed actions. Mention personal facts only if asked. "

# A bare count (two rolls) is a quantity, not a spending limit. Prices
# are whole dollars. "Under $5" and "under $4.50" both allow a $4 cup.
static func _limit(text:String)->int:
 var t=text.to_lower()
 var number="(?:[0-9]{1,7}(?:\\.[0-9]{1,2})?|"+"|".join(NUMBERS)+")"
 var qualifier="\\b(under|less than|below|no more than|at most|budget (?:is|of))\\s+"
 var pattern="(?:"+qualifier+"\\$?\\s*("+number+")|\\$\\s*("+number+")|\\b("+number+")\\s*(?:dollars?|bucks?))\\b"
 var cap=-1
 for hit in Guard._re(pattern).search_all(t):
  var raw=hit.get_string(2)+hit.get_string(3)+hit.get_string(4)
  var amount=float(raw) if raw.is_valid_float() else float(NUMBERS.find(raw))
  var strict=hit.get_string(1) in ["under","less than","below"]
  var value=maxi(0,ceili(amount)-1 if strict else floori(amount))
  cap=value if cap<0 else mini(cap,value)
 return cap

static func budget(text:String,cash:int)->int:
 var cap=_limit(text)
 return maxi(0,mini(cash,cap) if cap>=0 else cash)

static func status(s)->String:
 return "Town · %s %s · %s"%[DAYS[(int(s.day)-1)%7].left(3),Hours.clock(s.time),Climate.at_time(s.day,s.time)]

static func _clock(s,t):
 var day=(int(s.day)-1)%7
 var season=Climate.season(s.day)
 var sky=Climate.at_time(s.day,s.time)
 var clock=Hours.clock(s.time)
 if Guard._has(t,"\\b(?:(?:what|how)(?: is|'s) (?:the )?weather|weather(?: today| now)?$|is it (?:raining|snowing|rainy|snowy|cloudy|sunny|windy|clear|wet|breezy)|how(?:'s| is) it outside)\\b") and not Guard._has(t,"\\b(?:tomorrow|yesterday|forecast|later|recommend|suggest)\\b"):
  return ["It's "+SKY[sky]+" outside right now.","Weather today · "+sky+"."]
 if Guard._has(t,"\\b(?:what time is it|what's the time|what is the time|tell me the time|do you have the time|what day is (?:it|today)|what(?:'s| is) (?:the date|today's date)|what season is it|is it (?:the )?weekend)\\b"):
  return ["It's %s, %s. It's %s in Maple Bay."%[DAYS[day],clock,SEASONS[season]],"Day %d, %s %s, %s."%[s.day,DAYS[day],clock,Climate.SEASONS[season]]]
 return []

static func cafe_opening(g,default_line):
 if g.room!=0:return default_line
 if g.s.employed:
  if g.sim.careers.jobs.barista.diary in g.s.today:
   return ["Thanks for helping out today! What would you like to drink?","Thanks for your work! What can I get you?"]
  return ["Hey, teammate! What can I make for you?","Hi, partner! What would you like?"]
 if Climate.at_time(g.s.day,g.s.time) in ["Light rain","Light snow"]:
  return ["Come in and warm up! Would you like something hot?","Warm up with a hot drink?"]
 return default_line

static func _shop(g,npc,casual):
 if npc>=16:return 0
 if not casual and npc in Catalog.SHOPS:return npc
 if g.room in Catalog.SHOPS:return g.room
 return -1

# A named recipe can link to its own menu, never a normal latte/tea quote.
# The link is a preview only and doesn't replace a partially specified order.
static func _daily_drink(s,t):
 if not Player.Special.unlocked(s,0):return {}
 var index=Player.Special.current(s)
 var words=Guard.price_words(t) if Guard._has(t,"^how much|\\b(?:price|cost)\\b") else Guard.order_words(t)
 words=Guard._re("^(?:a|an|one|the) ").sub(words,"")
 if words not in ["today's special","todays special","daily special","special"]:
  var requested=-1
  for i in Player.Special.Lab.NAMES.size():
   if words==Player.Special.Lab.NAMES[i].to_lower():requested=i
  if requested<0:return {}
  if requested!=index:return {"target":-1,"pair":["That drink isn't on today's menu.","That special isn't available today."]}
 if index<0:return {"target":-1,"pair":["There's no special on the menu today.","We haven't put a special on the menu today."]}
 return Player.special_menu(s,index)

static func answer(g,npc:int,text:String,casual=false,previous={})->Dictionary:
 var t=Guard.clean(text)
 if t.is_empty():return {}
 if t in ["do you remember my news","what did i share","did you get my news","remember my news"]:
  var news=Phone.Memory.answer(g.s,npc+1)
  if news!="":return {"pair":[news,news],"target":-1}
 if t in ["what did we text about","what did we talk about on the phone","do you remember my message","how did my suggestion go"]:
  var memory=Phone.recall(g.s,npc+1)
  if memory!="":return {"pair":[memory,memory],"target":-1}
 var personal=Player.answer(g,npc,text)
 if not personal.is_empty():return personal
 if npc==0 and Guard._has(t,"\\b(?:maple|orange|peach|mint|special)\\b"):
  var drink=_daily_drink(g.s,t)
  if not drink.is_empty():return drink
 var clock=_clock(g.s,t)
 if not clock.is_empty():return {"pair":clock,"target":-1}
 var stated=_limit(text)
 var limit=mini(g.s.cash,stated if stated>=0 else previous.get("limit",g.s.cash))
 if stated>=0 and Guard._has(t,"^(?:i (?:only )?have|i've (?:only )?got|my budget is|i can (?:only )?spend) (?:only )?(?:[a-z]+|[0-9]+)(?: dollars?| bucks?)?(?: left| to spend)?$"):
  return {"pair":["Let's stay within $%d. What are you looking for?"%limit,"Budget $%d. What do you need?"%limit],"limit":limit,"target":-1}
 var shop=_shop(g,npc,casual)
 var target=previous.get("target",-1)
 if g.sim.is_solo() and (shop==2 or previous.has("product") or "supermarket" in t or "fresh market" in t):
  var info=Market.answer(g,text,limit,previous)
  if not info.is_empty():return info
 if target>=0:
  if t in ["how do i get there","how can i get there","where is it","where's that","show me the way","take me there"]:
   var route=Places.route(target,Places.locate(g))
   route.limit=limit
   return route
  if Guard._has(t,"^(?:is it (?:still )?open|when does it (?:open|close)|what time does it (?:open|close)|what are (?:its|their) hours)(?: now| today)?$"):
   var hours=Places.hours(target,g.s.time,target)
   hours.limit=limit
   return hours
  if target in Catalog.SHOPS and not Guard._has(t,"\\bhere\\b"):
   if Guard._has(t,"^(?:anything cheaper|something cheaper|what about something cheaper|how about something cheaper)"):
    text="What's the cheapest?"
    shop=target
   elif Guard._has(t,"^(?:what can i get|what do you recommend|what would you suggest)"):
    shop=target
 if stated>=0 and Guard._has(t,"\\b(?:hungry|thirsty)\\b") and not Guard._has(t,"\\b(?:where|nearby|recommend|suggest|what|can|could)\\b"):
  text="Where can I get a drink nearby?" if "thirsty" in t else "Where can I eat nearby?"
  t=Guard.clean(text)
 if Guard._has(t,"\\b(?:where|near|nearby|around|nearest|closest|directions|way|how|take me|find me|open|opens|opening|closed|closes|closing|hours|close|is there|anywhere|what (?:place|area))\\b"):
  var route=Places.answer(g,text,Places.locate(g),limit)
  if not route.is_empty():
   route.limit=limit
   return route
 if shop<0 and casual and Guard._has(t,"\\b(?:recommend|suggest|good here|what can i get)\\b"):
  shop=Places.locate(g).here
 if shop==0 and t in ["how about a drink","what about a drink","how about a snack","what about a snack"]:
  text="Can you recommend "+t.get_slice("about ",1)+"?"
 if t=="what's your favorite" and shop==0 and not casual:text="What drink do you recommend?"
 var item=Shop.answer(g,shop,text,limit)
 if not item.is_empty():
  item.limit=limit
  return item
 # Only the counter can accept orders. Visitors can still discuss its prices.
 if casual and shop in Catalog.SHOPS and Guard._has(t,"\\b(?:how much|cost|price)\\b"):
  var p=Parser.parse(shop,text)
  if p.kind=="price":
   var q=Catalog.quote(shop,p)
   if not q.is_empty():return {"pair":[q.label+" would cost $%d."%q.cost,q.summary],"target":shop}
 return {}

static func hint(g,npc:int,text:String,casual=false)->String:
 var s=g.s
 var places=Places.locate(g)
 var shop=_shop(g,npc,casual)
 if shop<0:shop=places.here
 var facts="%s %s, %s, %s. %s "%[DAYS[(int(s.day)-1)%7],Hours.clock(s.time),SEASONS[Climate.season(s.day)],SKY[Climate.at_time(s.day,s.time)],places.hint]
 facts+=Player.hint(g,npc,text)
 var reply=Phone.recall(s,npc+1)
 if reply!="" and Guard._has(Guard.clean(text),"\\b(?:text|message|phone|suggestion)\\b"):
  facts+=" Your reply to this player: "+reply
 var limit=budget(text,s.cash)
 if limit<s.cash:facts+=" Budget $%d."%limit
 if npc==0 and s.employed:facts+=" The player also works at Maple Café."
 if shop==2 and g.sim.is_solo():facts+=" "+Market.locate(g)+" "+Market.hint(g,text)
 elif shop in Catalog.SHOPS:facts+=" "+Shop.hint(g,shop)
 return facts

static func clean(text:String)->String:
 return Guard._sub(text,"[<>|\\x00-\\x1f]"," ").strip_edges()

static func _turn(role,text):
 return "<|im_start|>"+role+"\n"+clean(text)+"<|im_end|>\n"

# Native context has room for 688 input tokens. Keep the current turn and
# facts ahead of older exchanges, even with a long reply or a long menu.
static func chatml(system:String,text:String,history:Array,opening="")->String:
 var head=_turn("system",system.left(1100))
 var tail=_turn("user",text.left(120))+"<|im_start|>assistant\n"
 var remaining=1500-head.length()-tail.length()
 for i in range(history.size()-1,maxi(-1,history.size()-3),-1):
  var block=_turn("user",history[i][0])+_turn("assistant",history[i][1])
  if block.length()>remaining:break
  tail=block+tail
  remaining-=block.length()
 if opening!="" and history.size()<2:
  var opener=_turn("assistant",opening)
  if opener.length()<=remaining:tail=opener+tail
 return head+tail

static func unsafe_reply(text:String)->bool:
 return Guard._has(text.to_lower(),"[$€£¥]|\\b(?:dollars?|bucks?|paid|charged|receipt|confirmed|payment|your total|order (?:is |has been )?(?:ready|placed)|i(?:'ve| have)? (?:added|ordered|booked|reserved|bought|deducted))\\b|已(?:付|扣|下单|确认)|美元")
