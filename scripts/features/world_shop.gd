extends RefCounted

# Recommendations are read-only. Use the counter's real quotes, never a model
# estimate, and never convert a suggestion into an order or a checkout draft.
const Menu=preload("res://scripts/features/cafe_items.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Hours=preload("res://scripts/features/coast_night.gd")
const Climate=preload("res://scripts/features/climate.gd")
const Parser=preload("res://scripts/features/trade_parser.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
const DRINK="(?:drink|coffee|tea|latte|cappuccino|mocha|americano|cold brew|macchiato|espresso|frappe|frappuccino|smoothie|juice|water|soda|matcha|chai|chocolate|lemonade)s?"
const FOOD="eat|food|hungry|snacks?|sweets?|desserts?|pastr(?:y|ies)|cakes?|muffins?|croissants?|cookies?|cinnamon rolls?|sandwich(?:es)?|donuts?|doughnuts?|bagels?|pie|brownies?|cheesecake|ice cream|biscuits?"
const RECOMMEND="recommend(?:ation)?s?|suggest(?:ion)?s?|what(?:'s| is) good here|what (?:should|would) (?:i|we|you) (?:get|try|buy|order)|what goes (?:well )?with|what pairs (?:well )?with"
const OPTIONS="what (?:can|could) (?:i|we) (?:get|afford|have|order|buy|eat|drink|try)|what(?:'s| is) (?:the )?cheapest|anything (?:under|for|cheap)|something (?:under|for|cheap)"
const CHECK="(?:do you (?:have|sell|serve|offer|carry)|have you got|is there|are there) (.+)|(?:is|are) (.+) (?:available|on (?:your|the) menu|in stock)"
const ALIASES={"cake":8,"cookie":10,"muffin":7}
const AFFORD="(?:can|could) (?:i|we) afford|(?:is|are|have i got) .+ enough for|do i have enough (?:money )?for"

static func _has(t,pattern):
 return Guard._has(t,"\\b(?:"+pattern+")\\b")

static func _drink(i,size,iced,qty=1):
 return Catalog.quote(0,{"kind":"price","qty":qty,"size":size,"temp":"iced" if iced else "hot","drink":Menu.ITEMS[i].en,"sugar":"regular sugar"})

static func hint(g,shop:int)->String:
 if shop not in Catalog.SHOPS:return ""
 if shop!=0:
  var title=Catalog.MENU[shop][1]
  if not Hours.is_open(shop,g.s.time):return "%s closed. Opens at %s."%[title,Hours.clock(Hours.HOURS[shop][0])]
  return title+": "+Catalog.MENU[shop][3]
 var drinks=[]
 var food=[]
 for i in Menu.ITEMS.size():
  var item=Menu.ITEMS[i]
  if i<Menu.FIRST_PASTRY:drinks.append(item.en+(" (iced only)" if Catalog._ICED_DRINKS.has(item.en) else ""))
  else:food.append(item.en+" $"+str(item.price))
 return "Maple Café S/M/L $%d/$%d/$%d: %s. %s."%[_drink(0,"small",false).cost,_drink(0,"medium",false).cost,_drink(0,"large",false).cost,", ".join(drinks),", ".join(food)]

static func _reply(shop,en,zh,item=-1):
 var result={"pair":[en,zh],"target":shop}
 if item>=0:result.item=item
 return result

static func _named(t,first,last):
 for i in range(first,last):
  if _has(t,Menu.ITEMS[i].en+"s?"):return i
 for key in ALIASES:
  if ALIASES[key] in range(first,last) and _has(t,key+"s?"):return ALIASES[key]
 return -1

static func _stock(shop,t):
 var match_item=Guard._re("^(?:"+CHECK+")$").search(t)
 if match_item==null:return {}
 var item=(match_item.get_string(1)+match_item.get_string(2)).strip_edges()
 item=Guard._sub(item,"^(?:a |an |the |any |some )| (?:today|here|please)$","")
 if shop!=0:
  if item in Parser.SHOPS[shop]:return {"known":true}
  if not _has(item,FOOD+"|"+DRINK+"|bread|roses?|tulips?|cars?|bikes?|flowers?"):return {}
  return {"known":false}
 if not _has(item,FOOD+"|"+DRINK+"|bread|rolls?|milk|syrup|baguette|pizza|decaf"):return {}
 if _has(item,"time|plans|friends|family|favorite|story|recipe|tips|advice|idea|allergies"):return {}
 var named=Guard._sub(item,"^(?:small |medium |large )?(?:hot |iced |cold )?(?:cup of |slice of )?","").trim_suffix("s")
 for i in Menu.ITEMS.size():
  if named==Menu.ITEMS[i].en or ALIASES.get(named,-1)==i:
   return {"known":not (i==6 and _has(item,"hot")),"item":i}
 if _has(item,"^(?:desserts?|pastr(?:y|ies)|drinks?|snacks?|food|sweets?)$"):return {"known":true}
 return {"known":false}

static func _qty(t):
 # Only count a number immediately before the item. A $3 limit isn't three cookies.
 var hit=Guard._re("\\b(two|three|2|3) (?:"+DRINK+"|"+FOOD+"|medium|small|large|hot|iced|cups?|slices?|chocolate|blueberry|strawberry|bread|rolls?|buns?|meal|bouquets?|flowers?)\\b").search(t)
 if hit==null:return 1
 return 3 if hit.get_string(1) in ["3","three"] else 2

static func _other(g,shop,t,budget,stock):
 var names=Catalog.MENU[shop]
 if not Hours.is_open(shop,g.s.time):
  var opens=Hours.clock(Hours.HOURS[shop][0])
  return _reply(shop,"%s is closed now. It opens at %s."%[names[1],opens],"%s is closed until %s."%[names[0],opens])
 if shop==7 and g.s.get("bike",false):return _reply(-1,"You already have a bike. How about a ride?","You have a bike. Want a ride?")
 var qty=_qty(t) if _has(t,AFFORD) and shop not in [7,11] else 1
 if _has(t,AFFORD) and not _has(t,OPTIONS) and Parser._count_items(t,Parser.SHOPS[shop]).count==0:return {}
 if shop==4 and _has(t,OPTIONS) and budget>=Catalog.quote(4,{"kind":"price","qty":3}).cost and not _has(t,"cheapest"):qty=3
 var q=Catalog.quote(shop,{"kind":"price","qty":qty})
 if not stock.get("known",true):
  return _reply(shop,"That's not listed at "+names[1]+". "+names[3],names[0]+" doesn't stock this. "+names[2])
 if q.cost>budget:
  return _reply(-1,"%s for $%d is $%d over budget."%[q.label,q.cost,q.cost-budget],"%s is $%d over budget."%[q.summary,q.cost-budget])
 return _reply(shop,"%s at %s for $%d."%[q.label,names[1],q.cost],names[0]+" has "+q.summary+".")

# Pastries have their own picture menu. Their prices must not be parsed as
# a cup count or replace a pending counter quote.
static func _pastry_price(t):
 var id=_named(t,Menu.FIRST_PASTRY,Menu.ITEMS.size())
 if id<0 or _named(t,0,Menu.FIRST_PASTRY)>=0:return {}
 if _has(t,"four|five|six|seven|eight|nine|ten|[4-9]|[0-9]{2,}"):
  return _reply(0,"The menu shows prices for up to three at a time.","Up to three items at a time.")
 var qty=_qty(t)
 var item=Menu.ITEMS[id]
 var cost=item.price*qty
 var label=Catalog._label(qty,item.en) if id!=8 else Catalog._label(qty,"slice")+" of "+item.en
 var reply=_reply(0,label+(" is" if qty==1 else " are")+" $%d."%cost,"%d × %s for $%d."%[qty,item.zh,cost],id)
 reply.qty=qty
 return reply

static func _cafe(g,t,budget,stock):
 var drink=_named(t,0,Menu.FIRST_PASTRY)
 var snack=_named(t,Menu.FIRST_PASTRY,Menu.ITEMS.size())
 if not stock.get("known",true) or _has(t,"macchiato|espresso|frappuccino|smoothie|juice|lemonade|caramel|matcha|vanilla"):
  return _reply(0,"That's not on the menu. Want to see what Maple Café offers?","Not available. Check the Maple Café menu?")
 var pairing=_has(t,"with (?:my|this|a|an|the)|goes with|pairs with")
 var want_food=snack>=0 or _has(t,FOOD)
 var want_drink=drink>=0 or _has(t,"drinks?|hot|iced|cold|warm")
 var dessert=(want_food and not want_drink) or (pairing and drink>=0)
 var combo=not pairing and want_food and want_drink
 var afford=_has(t,AFFORD)
 if afford and not _has(t,OPTIONS) and not want_food and not want_drink:return {}
 var wet=Climate.at_time(g.s.day,g.s.time) in ["Light rain","Light snow"]
 var last=g.s.get("extensions",{}).get("learning",{}).get("people",{}).get("0",{}).get("order","")
 var previous=_named(last,0,Menu.FIRST_PASTRY)
 if drink<0:drink=previous if previous>=0 and not (previous==6 and (wet or _has(t,"hot|warm"))) else 0
 var iced=_has(t,"iced|cold|ice") or (not _has(t,"hot|warm") and not wet and ("iced" in last or Climate.season(g.s.day)==1))
 if drink==6:
  if _has(t,"hot|warm"):return _reply(0,"Cold brew is iced only. How about a hot latte?","Cold brew is iced only. Try a hot latte?")
  iced=true
 var small=_drink(drink,"small",iced).cost
 var medium=_drink(drink,"medium",iced).cost
 var cheap=_has(t,"cheapest|cheap")
 var qty=_qty(t) if afford and not combo else 1
 var size="small" if cheap or budget<medium*qty or _has(t,"small") else "medium"
 if _has(t,"large|big"):size="large"
 if _has(t,"medium"):size="medium"
 var open_choice=stock.is_empty() and not want_food and not want_drink
 var has_cup=open_choice and g.s.get("coffee",0)>0
 if has_cup:dessert=true
 if open_choice and (budget<small or cheap):dessert=true
 if not dessert and not pairing and open_choice and budget>=small+Menu.ITEMS[10].price:combo=true
 if pairing and snack>=0:dessert=false
 if snack<0:
  var left=budget-(_drink(drink,size,iced).cost if combo else 0)
  snack=9 if not cheap and left>=Menu.ITEMS[9].price else 10
 var pastry=Menu.ITEMS[snack]
 if combo and medium+pastry.price>budget and not _has(t,"medium|large|big"):size="small"
 var cup=_drink(drink,size,iced,qty)
 var price=(0 if dessert else cup.cost)+(pastry.price*qty if dessert or combo else 0)
 var food=("slice of " if snack==8 else "")+pastry.en
 var en=""
 var zh=""
 if not dessert:
  en=cup.label.replace("iced cold brew","cold brew")
  zh=("%d × "%qty)+Catalog._SIZES[size][1]+((" " if drink==6 else " iced ") if iced else " hot ")+Menu.ITEMS[drink].zh
 if dessert or combo:
  if combo:
   en+=" and a "+food
   zh+=" and one "+pastry.zh
  else:
   en=Catalog._label(qty,food) if snack!=8 else Catalog._label(qty,"slice")+" of strawberry cake"
   zh="%d × %s"%[qty,pastry.zh]
 if price>budget:
  if dessert and Menu.count(g.s,snack)>0:return _reply(-1,"There's already a "+food+" in your bag.","Your bag still has "+pastry.zh+".")
  if has_cup:return _reply(-1,"You have a drink in your bag already.","You already have a drink.")
  return _reply(0,"%s for $%d is $%d over budget."%[en,price,price-budget],"%s costs $%d, which is $%d over your budget."%[zh,price,price-budget])
 var advice="I'd go for " if not afford else "Yes, you can get "
 var lead="I suggest " if not afford else "You can afford "
 if wet and not iced and not dessert and not afford:
  advice="In this weather, I'd go for "
  lead="In this weather, I'd pick "
 if has_cup:
  advice="You already have a drink. How about "
  lead="You have a drink. Try "
 if not stock.is_empty():
  advice="Yes! "
  lead="Yes, "
 var result=_reply(0,"%s%s for $%d%s"%[advice,en.to_lower(),price,"?" if has_cup else "."],"%s%s for $%d."%[lead,zh,price],snack if dessert else drink)
 result.size_name=size
 result.iced=iced
 result.qty=qty
 return result

static func answer(g,shop:int,text:String,budget:int)->Dictionary:
 var t=Guard.clean(text.to_lower().replace("é","e"))
 if t.is_empty() or _has(t,"where|nearby|which shop|what time|open|closed|how do you say|in english|pronounce"):return {}
 if _has(t,"how much|cost|price"):
  if shop==0 or _has(t,"cafe|coffee shop"):return _pastry_price(t)
  return {}
 if _has(t,"cafe|coffee shop"):shop=0
 elif _has(t,"bakery"):shop=4
 elif _has(t,"market|supermarket"):shop=2
 elif _has(t,"flower shop|florist"):shop=10
 elif _has(t,"diner"):shop=11
 elif _has(t,"auto garage|bike shop"):shop=7
 elif shop not in Catalog.SHOPS and _named(t,Menu.FIRST_PASTRY,Menu.ITEMS.size())>=0:shop=0
 elif shop not in Catalog.SHOPS:
  for id in Catalog.SHOPS:
   if Parser._count_items(t,Parser.SHOPS[id]).count>0:
    shop=id
    break
  if shop not in Catalog.SHOPS:
   var limit=_has(t,"dollars?|bucks?|budget|under [0-9]+|for [0-9]+") or "$" in text
   if _has(t,FOOD+"|"+DRINK) or (limit and _has(t,OPTIONS)):shop=0
   else:return {}
 var stock=_stock(shop,t)
 if stock.is_empty():
  if not _has(t,RECOMMEND+"|"+OPTIONS+"|"+AFFORD):return {}
  if _has(t,"what can i get (?:you|him|her)|book|movie|film|music|game|song|travel|trip|friend|park|beach|place|hotel|restaurant|job|school|language|route|city"):return {}
 if shop==0:return _cafe(g,t,budget,stock)
 return _other(g,shop,t,budget,stock)
