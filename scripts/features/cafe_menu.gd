extends RefCounted

const Menu=preload("res://scripts/features/cafe_items.gd")
const Checkout=preload("res://scripts/features/trade_checkout.gd")
const Special=preload("res://scripts/features/cafe_special_book.gd")
const Lab=Special.Lab
const PAGE="screen/cafe_menu"
const C=PAGE+"/"
const TAN=Color("fff2d9")
const COCOA=Color("87462c")
const TABS=["All","Drinks","Snacks"]
const SIZE=["small","medium","large"]
const TEMP=["hot","iced"]
const SUGAR=["regular sugar","less sugar","no sugar"]
var checkout=Checkout.new()
var origin=""
var tab=0
var selected=-1
var size=1
var temp=0
var sugar=0
var qty=1
var review=false
var draft=""
var message=""
var special=-1
var special_day=-1
var special_cn=true

func open(g,section=0):
 if g.room!=0:return
 origin=g.page
 tab=0
 _tab(g,section)
 _list(g)

func preview(g,f,section=0):
 if g.room!=0 or f.voice.pending!="" or not is_instance_valid(f.input):return
 draft=f.input.text
 f.close_input()
 open(g,section)

func bag(g):
 origin="bag"
 tab=0
 _list(g)

func _list(g):
 checkout.cancel()
 review=false
 selected=-1
 message=""
 g.display(PAGE)

func back(g):
 if review:
  if tab!=3:checkout.cancel()
  review=false
  message=""
  g.display(PAGE)
 elif selected>=0:_list(g)
 else:
  g.display(origin)
  var f=g.venues.learning
  if origin==f.PAGE:
   f.make_input(g)
   f.input.text=draft
   draft=""

func _choose(g,index):
 selected=index
 qty=1
 size=1
 temp=1 if selected==6 else 0
 sugar=0
 message=""
 g.display(PAGE)

# Show the suggested item, without creating a quote or a pending purchase.
func suggestion(g,reply):
 if g.page!=PAGE or reply.item not in range(Menu.ITEMS.size()):return
 _choose(g,reply.item)
 if _drink():
  size=SIZE.find(reply.size_name)
  temp=1 if reply.iced else 0
 qty=reply.qty

func _intent():
 return {"kind":"buy","qty":qty,"size":SIZE[size],"temp":TEMP[temp],"sugar":SUGAR[sugar],"drink":Menu.ITEMS[selected].en}

func _drink():return selected<Menu.FIRST_PASTRY

func _cost():
 if _drink():return Checkout.Catalog.quote(0,_intent()).cost
 return Menu.ITEMS[selected].price*qty

func _sample():
 var item=Menu.ITEMS[selected]
 var amount=["one","two","three"][qty-1]
 if _drink():
  var drink=item.en if selected==6 else TEMP[temp]+" "+item.en
  return "Can I get %s %s %s%s with %s?"%[amount,SIZE[size],drink,"" if qty==1 else "s",SUGAR[sugar]]
 if selected==8:return "Could I have %s slice%s of strawberry cake, please?"%[amount,"" if qty==1 else "s"]
 return "Could I have %s %s%s, please?"%[amount,item.en,"" if qty==1 else "s"]

func _eat(g,i):
 var n=Menu.count(g.s,i)
 if n<1:return
 if g.Life.Daily.full(g.sim):
  g.notice("Energy full. Save it for later.")
  return
 var stock=g.sim.extension_state(Menu.KEY)
 if n==1:stock.erase(str(i))
 else:stock[str(i)]=n-1
 var item=Menu.ITEMS[i]
 var gained=mini(100-g.s.energy,item.energy)
 g.sim.advance(4,-gained)
 g.Life.Daily.benefit(g.sim,{"hunger":maxi(12,item.energy)})
 g.sim.event("I enjoyed a "+("slice of " if i==8 else "")+item.en+".")
 g.sim.save()
 g.notice(item.zh+("   ·   Energy +%d"%gained if gained else "   ·   Fullness %d"%g.Life.Daily.value(g.s,"hunger")))

func _pay(g,here):
 if not review or g.room!=0 or origin=="bag":return
 var item=Menu.ITEMS[selected]
 var cost=_cost()
 if _drink():
  if here:return
  message=checkout.commit(g,0,true)
  if message!="":return
 else:
  if here and g.Life.Daily.full(g.sim):
   message="Energy full. Buy it to go."
   return
  var n=Menu.count(g.s,selected)
  if n+qty>999:
   message="Snack bag full. Eat something first."
   return
  if not g.sim.pay(cost):
   message="Not enough cash. Try another item."
   return
  g.sim.extension_state(Menu.KEY)[str(selected)]=n+qty
  g.sim.advance(3)
  g.sim.reward(1,1)
  g.sim.event("I picked up pastries at Maple Café.")
  g.venues.emit_event(g,"menu_purchase",{"item":item.en,"qty":qty,"paid":cost,"day":g.s.day},0)
 var id=selected
 var note="Paid $%d   ·   %s ×%d added to %s"%[cost,item.zh,qty,"Backpack" if _drink() else "Snack bag"]
 _list(g)
 if here:_eat(g,id)
 else:
  g.sim.save()
  g.notice(note)

func command(g,op):
 if g.page!=PAGE:return
 var key=op.get_slice(":",0)
 var arg=op.get_slice(":",1)
 var i=int(arg) if arg.is_valid_int() else -1
 if origin=="bag":
  if key=="eat" and i in range(Menu.FIRST_PASTRY,Menu.ITEMS.size()):_eat(g,i)
  return
 if g.room!=0:return
 if selected<0:
  if key=="tab" and not review and i in range(4):_tab(g,i)
  elif tab==3:_special_command(g,op)
  elif key=="choose" and i in range(Menu.ITEMS.size()):_choose(g,i)
  return
 if op=="listen":
  g.speak(_sample())
  return
 if review:
  if op=="buy":_pay(g,false)
  elif op=="here" and not _drink():_pay(g,true)
  return
 match key:
  "size":
   if i in range(3):size=i
  "temp":
   if selected!=6 and i in [0,1]:temp=i
  "sugar":
   if i in range(3):sugar=i
  "qty":
   if i in [1,2,3]:qty=i
  "review":
   if _drink() and not checkout.offer(0,_intent()):return
   review=true
   g.display(PAGE)

func draw(g):
 if origin=="bag":
  _bag(g)
  return
 g.panel(926,466,"Maple Café","cup")
 g.txt("Balance  $%d"%g.s.cash,840,34,18,g.TEAL,2,160)
 if selected>=0:_detail(g)
 else:
  if not review:_tabs(g)
  if tab==3:_special(g)
  else:_grid(g)

func _tab(g,i):
 if i==3:
  var current=Special.current(g.s)
  if current<0:return
  special=current
  special_day=g.s.day
  special_cn=g.s.get("cn",true)
 else:
  special=-1
  special_day=-1
 tab=i
 message=""

func _tabs(g):
 var live=Special.current(g.s)>=0
 var left=222 if live else 262
 var width=82 if live else 103
 for i in 3:
  g.button(left+i*width,12,width-9,45,TABS[i],C+"tab:"+str(i),g.GOLD if tab==i else g.PAPER,"",17)
 if live:g.button(468,12,103,45,"Today's special",C+"tab:3",g.GOLD if tab==3 else g.MINT,"",16)

func _special_valid(g):
 return special>=0 and special_day==g.s.day and special==Special.current(g.s)

func _special_sample():
 return "Could I get one %s, please?"%Lab.NAMES[special].to_lower()

# A fixed recipe has no ordinary menu ID, cup options or voice quote. Keep
# its day and recipe together until payment, including across a re-listing.
func _special_command(g,op):
 if not _special_valid(g):
  review=false
  _tab(g,0)
  g.display(PAGE)
  g.notice("The special changed. Please choose again.")
  return
 if op=="listen":g.speak(_special_sample())
 elif op=="special_cn":special_cn=not special_cn
 elif op=="special_review" and not review:
  review=true
  message=""
  g.display(PAGE)
 elif op=="special_buy" and review:
  message=Checkout.StoreHours.closed(g,0)
  if message!="":return
  if not g.sim.pay(Special.PRICE):
   message="Not enough cash."
   return
  # Consume the confirmation before any purchase observers can run.
  var drink=special
  review=false
  _tab(g,0)
  g.s.coffee=int(g.s.get("coffee",0))+1
  g.sim.advance(3)
  g.sim.reward(1,1)
  var name=Lab.NAMES[drink].to_lower()
  g.sim.event("I ordered one "+name+" at Maple Café.")
  g.venues.emit_event(g,"menu_purchase",{"item":name,"qty":1,"paid":Special.PRICE,"day":g.s.day},0)
  g.sim.save()
  g.display(PAGE)
  g.notice("Paid $%d   ·   %s ×1 added to backpack"%[Special.PRICE,Lab.TITLES[drink]])

func _special(g):
 if not _special_valid(g):
  g.txt("The special changed. Please choose again.",463,214,23,g.TEAL,1)
  g.button(333,286,260,58,"Full menu",C+"tab:0",g.PAPER)
  return
 var title=Lab.TITLES[special]
 g.card(g.rect(21,69,327,376),Lab.PAPER[special],18,1)
 Lab.sample(g,184,214,1.64,special)
 g.txt(Lab.NAMES[special],184,370,24,COCOA,1,304)
 g.txt("$%d   ·   Energy +12"%Special.PRICE,184,411,20,g.INK,1,304)
 g.card(g.rect(363,69,540,102),g.NAVY,15,1)
 g.txt(_special_sample(),382,101 if special_cn else 120,19,g.WHITE,0,438)
 if special_cn:g.txt("I'd like one %s, please."%title,382,141,16,g.MINT,0,438)
 g.button(834,94,56,52,"",C+"listen",g.GOLD,"sound")
 g.txt("Check order" if review else "Today's recipe",376,207,22,g.INK)
 g.button(760,184,139,46,"Hide hints" if special_cn else "Hints",C+"special_cn",g.MINT,"",16)
 var base=Menu.ITEMS[Lab.BASES[special]]
 var flavor=Lab.FLAVORS[special]
 var ice=Lab.ICE[Lab.CUBES[special]]
 var n=Lab.PUMPS[special]
 var recipe="%s   ·   %d %s of %s syrup   ·   %s"%[base.en.capitalize(),n,"pump" if n==1 else "pumps",flavor[0].to_lower(),ice[0]]
 g.txt(recipe,376,257,18,COCOA,0,518)
 if special_cn:g.txt("One pump is one press of the syrup dispenser.",376,290,17,g.SLATE,0,518)
 if review:
  g.txt("%s  ×1    ·    Total $%d"%[title,Special.PRICE],245,34,18,COCOA,0,420)
  var enough=g.s.cash>=Special.PRICE
  var balance="After purchase   $%d"%(g.s.cash-Special.PRICE) if enough else "Not enough cash."
  g.txt(message if message!="" else balance,376,342,18,g.CORAL if not enough or message!="" else g.TEAL,0,518)
  g.button(370,381,266,62,"Confirm   $%d"%Special.PRICE,C+"special_buy",g.GOLD)
  g.button(648,381,252,62,"Go back","back",g.PAPER)
 else:
  g.txt("Made to today's recipe. Drink from backpack for +12 energy.",376,342,17,g.SLATE,0,518)
  g.button(648,381,252,62,"Buy one    ·    $%d"%Special.PRICE,C+"special_review",g.TEAL,"cup")

func _grid(g):
 var first=Menu.FIRST_PASTRY if tab==2 else 0
 var end=Menu.FIRST_PASTRY if tab==1 else Menu.ITEMS.size()
 var h=116 if tab==0 else 178
 for i in range(first,end):
  var item=Menu.ITEMS[i]
  var x=19+(i-first)%4*224
  var y=73+(i-first)/4*(h+10)
  var box=g.rect(x,y,215,h)
  g.card(box,TAN,15,1,Color("f1dfbe"))
  var big=tab!=0
  var center=x+107 if big else x+156
  var w=191 if big else 108
  if big:
   Menu.draw(g,i,x+51,y+4,112,112)
   g.txt(item.en.capitalize(),center,y+131,17,COCOA,1,w)
   g.txt("$"+str(item.price),center,y+157,16,g.TEAL,1,w)
  else:
   Menu.draw(g,i,x+4,y+10,96,96)
   var words=item.en.capitalize().split(" ",true,1)
   g.txt(words[0],center,y+(21 if words.size()>1 else 31),17,COCOA,1,w)
   if words.size()>1:g.txt(words[1],center,y+41,16,COCOA,1,w)
   g.txt("Energy +%d"%(item.energy if i>=Menu.FIRST_PASTRY else 12),center,y+65,14,g.SLATE,1,w)
   g.txt("$"+str(item.price),center,y+91,20,g.TEAL,1)
  g.hit(box,C+"choose:"+str(i))
 if tab!=2:g.txt("Medium prices",688,34,15,g.SLATE,2,113)

func _row(g,y,title,values,key,current):
 g.txt(title,373,y+22,17,g.SLATE)
 for i in values.size():
  var w=438/values.size()
  var enabled=key!="temp" or selected!=6 or i==1
  var cmd=C+key+":"+str(i+1 if key=="qty" else i) if enabled else ""
  g.button(457+i*w,y,w-8,44,values[i],cmd,g.MINT if current==i else (g.PAPER if enabled else g.PALE),"",16)

func _detail(g):
 var item=Menu.ITEMS[selected]
 g.button(255,12,137,45,"Edit order" if review else "Menu","back",g.CREAM,"",17)
 g.card(g.rect(21,69,327,376),TAN,18,1)
 Menu.draw(g,selected,46,78,276,276)
 g.txt(item.en.capitalize(),184,376,24,COCOA,1,305)
 g.txt("Energy +%d"%(12 if _drink() else item.energy),184,412,20,g.INK,1,289)
 g.card(g.rect(363,69,540,73),g.NAVY,15,1)
 g.txt(_sample(),381,105,17,g.WHITE,0,439)
 g.button(834,79,56,52,"",C+"listen",g.GOLD,"sound")
 if review:
  var summary=checkout.pending.summary if _drink() else "%s  ×%d   ·   Total $%d"%[item.zh,qty,_cost()]
  g.txt("Check order",375,186,23,g.INK)
  g.txt(summary,375,233,19,COCOA,0,513)
  var info="Store in backpack. Each drink restores 12 energy." if _drink() else "Eat one here. Save the rest in your snack bag."
  g.txt(info,375,279,17,g.SLATE,0,514)
  g.txt(message if message!="" else "After purchase   $%d"%(g.s.cash-_cost()),375,330,18,g.CORAL if message!="" or g.s.cash<_cost() else g.TEAL,0,514)
  if _drink():g.button(370,381,530,62,"Confirm   $%d"%_cost(),C+"buy",g.GOLD)
  else:
   g.button(370,381,255,62,"Take out   $%d"%_cost(),C+"buy",g.MINT)
   g.button(636,381,264,62,"Dine in   $%d"%_cost(),C+"here",g.GOLD)
  return
 if _drink():
  _row(g,154,"Size",["Small $4","Medium $5","Large $6"],"size",size)
  _row(g,209,"Temp",["Hot" if selected!=6 else "Iced only","Iced"],"temp",temp)
  _row(g,264,"Sugar",["Regular","Less","None"],"sugar",sugar)
 else:
  g.txt("$%d each   ·   Energy +%d"%[item.price,item.energy],377,194,23,COCOA)
  g.txt("Enjoy here or pack in your snack bag.",377,243,17,g.SLATE)
  g.txt("Snack bag · %d × %s"%[Menu.count(g.s,selected),item.zh],377,278,17,g.TEAL)
 _row(g,319,"Qty",["1","2","3"],"qty",qty-1)
 g.button(370,381,530,62,"Review order    ·    $%d"%_cost(),C+"review",g.GOLD)

func _bag(g):
 g.panel(800,425,"Snack bag","cupcake")
 g.txt("Energy  %d / 100"%g.s.energy,700,34,18,g.TEAL,2)
 for i in range(Menu.FIRST_PASTRY,Menu.ITEMS.size()):
  var y=69+68*(i-Menu.FIRST_PASTRY)
  var n=Menu.count(g.s,i)
  var item=Menu.ITEMS[i]
  g.card(g.rect(21,y,758,62),TAN,12,0)
  Menu.draw(g,i,29,y+2,58,58)
  g.txt(item.en.capitalize(),105,y+31,18,g.INK,0,345)
  g.txt("×"+str(n),507,y+31,17,g.TEAL,1,65)
  g.button(554,y+7,213,48,"Eat one  ·  Energy +%d"%item.energy if n else "At the café",C+"eat:"+str(i) if n else "",g.MINT if n else g.PALE,"",16)
