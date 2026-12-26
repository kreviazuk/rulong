extends RefCounted

# The grocer can describe stock and give directions, never mutate a cart.
# Cache names only. Stock, today's offers and cart totals change during a visit.
const Catalog=preload("res://scripts/features/market_catalog.gd")
const Recipes=preload("res://scripts/features/market_recipes.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
const Hours=preload("res://scripts/features/coast_night.gd")
const SALE="on sale|sales?|offers?|deals?|discount(?:ed|s)?|specials?|promotions?"
const PRICE="how much|price|prices|costs?|afford|enough|expensive|compare|cheaper|cheap|cheapest|less|budget|under|below|dollars?|bucks?"
const WHERE="where|where's|aisles?|shelves|shelf|find|looking for|look for|show me|take me|lead me|guide me|which way|how (?:can|do) i get to"
const REQUEST="have you got|do you (?:have|sell|carry|stock)|are there|is there|in stock|available|left|how many|need|want|i'd like|can i (?:buy|get|have)|could i (?:buy|get|have)"
const SUGGEST="recommend(?:ation)?s?|suggest(?:ion)?s?|what (?:can|could|should) (?:i|we) (?:buy|get|try|eat|drink|afford)|what(?:'s| is) good here"
const ALIASES={
 "aubergine":"eggplant","doughnut":"donut","capsicum":"pepper","cold brew":"coffee",
 "yoghurt":"yogurt","prawn":"shrimp","hamburger meat":"beef","minced beef":"beef",
 "crisps":"chips","biscuit":"cookies","bin bag":"trash_bags","soda":"cola",
 "french fries":"fries","ice pop":"popsicle","bottled water":"water",
 "produce":0,"veggie":1,"beverage":3,"seafood":5,"frozen food":6,"staple":8,
 "condiment":9,"seasoning":9,"cleaning supplies":10,"household":10,"cleaning":10,
 "home goods":10,"home aisle":10,"personal care":11,"care aisle":11,"toiletries":11}
const NUMBERS=["zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"]
static var terms={}
static var longest=1

static func _has(t,pattern):
 return Guard._has(t,"\\b(?:"+pattern+")\\b")

static func _register(label,key):
 var name=Guard.clean(label)
 if name=="":return
 terms[name]=key
 longest=maxi(longest,name.get_slice_count(" "))
 if name=="fries":return
 if name=="cookies":terms["cookie"]=key
 elif name.ends_with("ies"):terms[name.trim_suffix("ies")+"y"]=key
 elif name.ends_with("s"):terms[name.trim_suffix("s")]=key
 elif name.ends_with("y") and not name.ends_with("ey"):terms[name.trim_suffix("y")+"ies"]=key
 elif name.ends_with("o") or name.ends_with("ch") or name.ends_with("x"):terms[name+"es"]=key
 else:terms[name+"s"]=key

static func _index():
 if not terms.is_empty():return
 var sections=Catalog.departments()
 for i in sections.size():
  var dept=sections[i]
  if dept.id in ["home","care"]:continue
  _register(dept.en,i)
  _register(dept.id.replace("_"," "),i)
 for alias in ALIASES:_register(alias,ALIASES[alias])
 for dept in sections:
  for row in dept.items:
   _register(row.en,row.id)
   _register(row.id.replace("_"," "),row.id)

# Longest match first, so "almond milk" is one product even with "milk"
# and "almond" entries on other shelves. Retain mention order for comparisons.
static func _lookup(t):
 _index()
 var words=t.split(" ",false)
 var aisle=-1
 var ids=[]
 var i=0
 while i<words.size():
  if words[i]=="aisle" and i+1<words.size():
   var number=words[i+1]
   var n=int(number) if number.is_valid_int() else NUMBERS.find(number)
   if n>=1 and n<=Catalog.departments().size():aisle=n-1
  var stop=mini(words.size(),i+longest)
  while stop>i:
   var key=terms.get(" ".join(words.slice(i,stop)))
   if key!=null:
    if key is int:aisle=key
    elif key not in ids:ids.append(key)
    break
   stop-=1
  i=maxi(i+1,stop)
 return {"ids":ids,"aisle":aisle}

static func _reply(en,zh,row={},aisle=-1):
 var out={"pair":[en,zh],"target":2}
 if not row.is_empty():
  out.product=row.id
  aisle=row.aisle
 if aisle>=0:out.aisle=aisle
 return out

static func _current_cart(g):
 var store=g.venues.market
 # A new day clears the physical cart on entry, even if we are still outside.
 return store.cart if store.day==g.s.day else {}

static func _left(g,id,cart):
 return maxi(0,Catalog.available(g.s,id)-int(cart.get(id,0)))

static func _cart(g,t,cart,ids,budget):
 var total=Catalog.total(g.s,cart)
 if cart.is_empty():return _reply("Your cart is empty.","Cart empty.")
 if not ids.is_empty():
  var row=Catalog.item(ids[0])
  var n=cart.get(row.id,0)
  if n==0:return _reply("There's no %s in your cart."%row.en.to_lower(),"No %s in your cart."%row.zh,row)
  var cost=Catalog.price(g.s,row.id)*n
  return _reply("%s × %d comes to $%d. Your cart total is $%d."%[row.en,n,cost,total],"%s × %d, $%d. Cart $%d."%[row.zh,n,cost,total],row)
 var count=Catalog.count(cart)
 if _has(t,"what's in|what is in|what do i have|what have i got|what items"):
  var en=[]
  var zh=[]
  for id in cart.keys().slice(0,2):
   en.append("%d × %s"%[cart[id],Catalog.item(id).en.to_lower()])
   zh.append("%s × %d"%[Catalog.item(id).zh,cart[id]])
  if cart.size()>2:
   en.append("%d more kinds"%(cart.size()-2))
   zh.append("%d more types"%(cart.size()-2))
  return _reply("You've got "+", ".join(en)+". Total $%d."%total,", ".join(zh)+", total $%d."%total,{},12)
 if total>budget:return _reply("Your cart comes to $%d. That's $%d over budget."%[total,total-budget],"Cart $%d, over by $%d."%[total,total-budget])
 return _reply("You have %d %s in your cart for $%d."%[count,"item" if count==1 else "items",total],"%d items, $%d."%[count,total],{},12)

static func _pair(g,t,ids,cart,budget):
 var a=Catalog.item(ids[0])
 var b=Catalog.item(ids[1])
 var x=Catalog.price(g.s,a.id)
 var y=Catalog.price(g.s,b.id)
 var low=a if x<=y else b
 var result
 if _left(g,a.id,cart)==0 or _left(g,b.id,cart)==0:
  var out=a if _left(g,a.id,cart)==0 else b
  return _item(g,t,out,budget,cart)
 if _has(t,WHERE) and not _has(t,"compare|cheaper|less expensive"):
  result=_reply("Look for %s in aisle %d and %s in aisle %d."%[a.en.to_lower(),a.aisle+1,b.en.to_lower(),b.aisle+1],"%s aisle %d, %s aisle %d."%[a.zh,a.aisle+1,b.zh,b.aisle+1],a)
 elif _has(t,"total|altogether|together|both|how much|afford") and _has(t,"and|both|plus"):
  var more=x+y>budget
  result=_reply("One of each would be $%d."%(x+y)+(" That's $%d over budget."%(x+y-budget) if more else ""),"%s and %s total $%d."%[a.zh,b.zh,x+y]+("Over by $%d."%(x+y-budget) if more else ""),a)
 elif x==y:
  result=_reply("%s and %s are both $%d."%[a.en,b.en.to_lower(),x],"%s and %s both cost $%d."%[a.zh,b.zh,x],a)
 else:
  result=_reply("%s would save you $%d. That's $%d instead of $%d for %s."%[low.en,absi(x-y),mini(x,y),maxi(x,y),b.en.to_lower() if low==a else a.en.to_lower()],"%s costs less. %s $%d, %s $%d."%[low.zh,a.zh,x,b.zh,y],low)
 result.compared=ids.slice(0,2)
 return result

static func _find(g,aisle,cart,budget,offers,cheaper):
 var best={}
 var least=0
 var sections=Catalog.departments()
 for i in sections.size():
  if aisle>=0 and i!=aisle:continue
  for row in sections[i].items:
   var cost=Catalog.price(g.s,row.id)
   if (not best.is_empty() and cost>=least) or (offers and cost>=row.price):continue
   if _left(g,row.id,cart)<=0:continue
   best=row
   least=cost
 if best.is_empty():
  if offers:return _reply("I can't find a matching offer in stock right now.","No matching deals.",{},aisle)
  return _reply("I can't find any more on the shelves right now.","Shelf empty.",{},aisle)
 if not cheaper.is_empty() and least>=Catalog.price(g.s,cheaper.id):
  return _reply("There's nothing cheaper in aisle %d."%(aisle+1),"No cheaper items in aisle %d."%(aisle+1),cheaper)
 if least>budget:return _reply("The cheapest match is $%d. That's $%d over budget."%[least,least-budget],"Lowest $%d, over by $%d."%[least,least-budget])
 if offers:return _offer(best,least)
 return _reply("Try %s for $%d in aisle %d."%[best.en.to_lower(),least,best.aisle+1],"Try %s, $%d in aisle %d."%[best.zh,least,best.aisle+1],best)

static func _offer(row,price):
 return _reply("Save on %s in aisle %d. Pay $%d instead of $%d."%[row.en.to_lower(),row.aisle+1,price,row.price],"Aisle %d · %s was $%d, now $%d."%[row.aisle+1,row.zh,row.price,price],row)

# Prefer a named home dish. For a generic dinner request the shared
# kitchen's current menu remains the default. Respect reserved ingredients.
static func _ingredient(g,t,cart,ids,previous):
 var index=-1
 for i in Recipes.RECIPES.size():
  if (" "+Recipes.RECIPES[i].en.to_lower()+" ") in (" "+t+" "):
   index=i
   break
 if index<0 and not ids.is_empty() and _has(t,"make|cook|recipe|prepare"):
  var choices=Recipes.choices(g,ids[0])
  if choices.is_empty():return {}
  index=choices[0]
 if index<0 and _has(t,"else|other ingredients|that dish|this recipe|it"):index=previous.get("recipe",-1)
 if index<0 and not _has(t,"dinner|meal|kitchen|shopping list|ingredients?|recipe|cook|what else do i need"):return {}
 var meal=g.sim.tasks.menu()
 var title=meal[0].to_lower()
 var zh=meal[1]
 var missing=g.sim.tasks.missing()
 if index in range(Recipes.RECIPES.size()):
  var dish=Recipes.RECIPES[index]
  title=dish.en.to_lower()
  zh=dish.zh
  missing=Recipes.missing(g,index)
  if _has(t,"how (?:can|do|should) (?:i|we) (?:cook|make|prepare)|how to"):
   var tip=_reply(dish.line,dish.cn)
   tip.recipe=index
   return tip
 elif g.s.prep>=3:return _reply("You've already prepped the ingredients for %s."%title,"Ready to make %s."%zh)
 var names=[]
 var cn=[]
 var first={}
 for id in missing:
  if cart.get(id,0)>0:continue
  var row=Catalog.item(id)
  if row.is_empty():return {}
  if _left(g,id,cart)<=0:return _reply("We're out of %s for the %s."%[row.en.to_lower(),title],"%s needs %s, sold out today."%[zh,row.zh])
  if first.is_empty():first=row
  names.append(row.en.to_lower())
  cn.append(row.zh)
 if first.is_empty():
  if cart.is_empty():return _reply("You have everything for %s."%title,"Ready for %s."%zh)
  return _reply("You have everything for %s. Check out before you go!"%title,"%s ready. Check out before leaving."%zh,{},12)
 var last=names.pop_back()
 var list=last if names.is_empty() else ", ".join(names)+" and "+last
 var result=_reply("For %s, get %s. Start in aisle %d."%[title,list,first.aisle+1],"%s needs %s. Try aisle %d."%[zh,", ".join(cn),first.aisle+1],first)
 if index>=0:result.recipe=index
 return result

static func _item(g,t,row,budget,cart):
 var price=Catalog.price(g.s,row.id)
 var aisle=row.aisle+1
 var name=row.en.to_lower()
 var left=_left(g,row.id,cart)
 if left<=0:
  if cart.get(row.id,0)>0:return _reply("You have the last of the %s in your cart."%name,"Last %s in your cart."%row.zh,row)
  return _reply("We're out of %s today."%name,"%s sold out today."%row.zh,row)
 if _has(t,"how many|left|in stock"):
  return _reply("We have %d left in aisle %d at $%d each."%[left,aisle,price],"Aisle %d · %d × %s left, $%d each."%[aisle,left,row.zh,price],row)
 var count=Guard._re("\\b([1-9][0-9]?|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?!dollars?|bucks?)[a-z]").search(t)
 if count!=null and _has(t,PRICE) and not _has(t,"aisle|under|below|budget|less than"):
  var word=count.get_string(1)
  var n=int(word) if word.is_valid_int() else NUMBERS.find(word)
  if n>left:return _reply("Only %d left in aisle %d at $%d each."%[left,aisle,price],"Aisle %d · %s, only %d left at $%d."%[aisle,row.zh,left,price],row)
  if n>1:
   var total=price*n
   if total>budget:return _reply("That would be $%d, or $%d over budget."%[total,total-budget],"%d × %s costs $%d, over by $%d."%[n,row.zh,total,total-budget],row)
   return _reply("At $%d each, %s would cost $%d."%[price,NUMBERS[n] if n<NUMBERS.size() else str(n),total],"%s $%d each. %d for $%d."%[row.zh,price,n,total],row)
 if price>budget and _has(t,PRICE):return _reply("At $%d, that's $%d over budget."%[price,price-budget],"%s $%d, over by $%d."%[row.zh,price,price-budget],row)
 if _has(t,SALE) and price==row.price:return _reply("No discount today. Look for %s in aisle %d for $%d."%[name,aisle,price],"%s full price, aisle %d, $%d."%[row.zh,aisle,price],row)
 if price<row.price:return _offer(row,price)
 var unit="each" if row.unit=="each" else "per "+row.unit
 return _reply("You'll find %s in aisle %d for $%d %s."%[name,aisle,price,unit],"%s in aisle %d, $%d each."%[row.zh,aisle,price],row)

static func _aisle(i):
 if i==12:return _reply("Head to the checkout by the entrance.","Checkout near entrance.",{},12)
 if i==13:return _reply("Try the customer service desk near the entrance.","Service desk near entrance.",{},13)
 if i<0 or i>=Catalog.departments().size():return {}
 var dept=Catalog.departments()[i]
 return _reply("Look for the %s sign in aisle %d."%[dept.en,i+1],"%s in aisle %d."%[dept.zh,i+1],{},i)

static func _answer(g,t,budget,previous):
 if _has(t,"meal kits?|ingredient packs?|grocery (?:bags?|packs?)|food packs?|groceries|opening|open|closed|hours|honey bakery|in english|how do you say|pronounce"):return {}
 if _has(t,"(?:soy|goat|skim|coconut|lactose free|low fat) milk|(?:peach|mango|grape|pineapple) juice|decaf coffee") and _has(t,WHERE+"|"+REQUEST+"|"+PRICE):
  return _reply("I can't find that kind in our catalog. Would you like to try another?","Not in stock. Try another?")
 var cart=_current_cart(g)
 if _has(t,"what(?:'s| is) (?:in )?this aisle|(?:what|which) aisle am i (?:in|near)") and g.room==2:
  var here=g.venues.market.floor.nearest(g.pos)
  if here<0:return _reply("You're between aisles. What do you need?","Between aisles. What do you need?")
  return _aisle(here)
 if _has(t,"where|find|show me|take me|how do i|directions"):
  if _has(t,"check out|checkout|cashier|register|pay"):return _aisle(12)
  if _has(t,"customer service|service desk|returns?|refunds?|help desk"):return _aisle(13)
 var names=_lookup(t)
 var ids=names.ids
 if _has(t,"what (?:else )?do (?:i|we) (?:still )?need|what(?:'s| is) missing|what(?:'s| is) on my shopping list|what (?:other )?ingredients|(?:cook|make|prepare) (?:for|with)|recipe|how (?:can|do|should) (?:i|we) (?:cook|make|prepare)"):
  var meal=_ingredient(g,t,cart,ids,previous)
  if not meal.is_empty():return meal
 var aisle=names.aisle
 var old=Catalog.item(previous.get("product",""))
 var follow=_has(t,"it|that|those|them|there|the other one|they|this one|^how much$|^how much more$")
 if _has(t,"my (?:shopping )?(?:cart|basket)|in the cart|trolley|cart total"):
  if ids.is_empty() and follow and not old.is_empty():ids.append(old.id)
  return _cart(g,t,cart,ids,budget)
 if not terms.has(t) and not _has(t,WHERE+"|"+PRICE+"|"+SALE+"|"+REQUEST+"|"+SUGGEST+"|what about|how about|what's in"):return {}
 if ids.is_empty() and aisle<0 and _has(t,"which (?:one )?(?:is |was )?cheaper|which costs less") and previous.has("compared"):
  ids=previous.compared
 if ids.size()>2:return _reply("Could we check two items at a time?","Two items at a time, please.")
 if ids.size()==2:return _pair(g,t,ids,cart,budget)
 var cheaper=_has(t,"cheaper|less expensive|costs less")
 if cheaper and not old.is_empty() and ids.size()==1 and ids[0]!=old.id:return _pair(g,t,[old.id,ids[0]],cart,budget)
 if ids.is_empty() and aisle<0 and follow and not old.is_empty() and not cheaper:ids.append(old.id)
 if not ids.is_empty():return _item(g,t,Catalog.item(ids[0]),budget,cart)
 if aisle<0 and (follow or cheaper or _has(t,"what (?:can|do) you recommend|what(?:'s| is) cheapest")):aisle=previous.get("aisle",-1)
 if aisle>=12:return _aisle(aisle)
 var offers=_has(t,SALE)
 if cheaper or offers or _has(t,"cheapest|budget|cheap|under|below|"+SUGGEST):
  if _has(t,"books?|games?|movies?|music|places?|trips?|jobs?|schools?|restaurant|nearby|travel|beach|other shops?"):return {}
  return _find(g,aisle,cart,budget,offers,old if cheaper else {})
 if aisle>=0:return _aisle(aisle)
 return {}

static func answer(g,text:String,budget:int,previous={})->Dictionary:
 var t=Guard.clean(Guard._sub(text,"\\$\\s*\\d+(?:\\.\\d+)?","dollars"))
 var reply=_answer(g,t,budget,previous)
 if reply.is_empty():return {}
 if not Hours.is_open(2,g.s.time):
  var start=Hours.clock(Hours.HOURS[2][0])
  return _reply("Fresh Market is closed. It opens at %s."%start,"Fresh Market opens at %s."%start)
 reply.limit=budget
 return reply

static func locate(g)->String:
 if g.room!=2:return ""
 var i=g.venues.market.floor.nearest(g.pos)
 if i==12:return "By the checkout."
 if i==13:return "By customer service."
 if i<0 or i>=Catalog.departments().size():return "Inside Fresh Market."
 return "Near aisle %d (%s)."%[i+1,Catalog.departments()[i].en]

static func hint(g,text:String)->String:
 if not Hours.is_open(2,g.s.time):return "Fresh Market closed until %s."%Hours.clock(Hours.HOURS[2][0])
 var names=_lookup(Guard.clean(text))
 var facts="Fresh Market. Guide shoppers. They pick items and pay themselves."
 if names.ids.is_empty() and names.aisle>=0:facts+=" "+_aisle(names.aisle).pair[0]
 for id in names.ids.slice(0,2):
  var row=Catalog.item(id)
  facts+=" %s, aisle %d, $%d, %d left."%[row.en,row.aisle+1,Catalog.price(g.s,id),_left(g,id,_current_cart(g))]
 return facts
