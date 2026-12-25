extends RefCounted

const Menu=preload("res://scripts/features/cafe_items.gd")
const Checkout=preload("res://scripts/features/trade_checkout.gd")
const PAGE="screen/cafe_menu"
const C=PAGE+"/"
const TAN=Color("fff2d9")
const COCOA=Color("87462c")
const TABS=["全部","饮品","点心"]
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

func open(g,section=0):
 if g.room!=0:return
 origin=g.page
 tab=section
 _list(g)

func preview(g,f):
 if g.room!=0 or f.voice.pending!="" or not is_instance_valid(f.input):return
 draft=f.input.text
 f.close_input()
 open(g)

func bag(g):
 origin="bag"
 _list(g)

func _list(g):
 checkout.cancel()
 review=false
 selected=-1
 message=""
 g.display(PAGE)

func back(g):
 if review:
  checkout.cancel()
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
 if g.s.energy>=100:
  g.notice("体力已满，留着稍后再吃吧。")
  return
 var stock=g.sim.extension_state(Menu.KEY)
 if n==1:stock.erase(str(i))
 else:stock[str(i)]=n-1
 var item=Menu.ITEMS[i]
 var gained=mini(100-g.s.energy,item.energy)
 g.sim.advance(4,-gained)
 g.sim.event("I enjoyed a "+("slice of " if i==8 else "")+item.en+".")
 g.sim.save()
 g.notice(item.zh+"   ·   体力 +"+str(gained))

func _pay(g,here):
 if not review or g.room!=0 or origin=="bag":return
 var item=Menu.ITEMS[selected]
 var cost=_cost()
 if _drink():
  if here:return
  message=checkout.commit(g,0,true)
  if message!="":return
 else:
  if here and g.s.energy>=100:
   message="体力已满，可以买下带走。"
   return
  var n=Menu.count(g.s,selected)
  if n+qty>999:
   message="点心袋装不下了，先吃一些吧。"
   return
  if not g.sim.pay(cost):
   message="现金不足，换一份试试吧。"
   return
  g.sim.extension_state(Menu.KEY)[str(selected)]=n+qty
  g.sim.advance(3)
  g.sim.reward(1,1)
  g.sim.event("I picked up pastries at Maple Café.")
  g.venues.emit_event(g,"menu_purchase",{"item":item.en,"qty":qty,"paid":cost,"day":g.s.day},0)
 var id=selected
 var note="已付 $%d   ·   %s ×%d 已放入%s"%[cost,item.zh,qty,"背包" if _drink() else "点心袋"]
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
  if key=="tab" and i in range(3):tab=i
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
 g.panel(926,466,"枫叶咖啡馆","cup")
 g.txt("余额  $%d"%g.s.cash,840,34,18,g.TEAL,2,160)
 if selected>=0:_detail(g)
 else:_grid(g)

func _grid(g):
 for i in 3:g.button(262+i*103,12,94,45,TABS[i],C+"tab:"+str(i),g.GOLD if tab==i else g.PAPER,"",17)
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
   g.txt(item.zh+"   ·   $"+str(item.price),center,y+157,16,g.TEAL,1,w)
  else:
   Menu.draw(g,i,x+4,y+10,96,96)
   var words=item.en.capitalize().split(" ",true,1)
   g.txt(words[0],center,y+(21 if words.size()>1 else 31),17,COCOA,1,w)
   if words.size()>1:g.txt(words[1],center,y+41,16,COCOA,1,w)
   g.txt(item.zh,center,y+65,16,g.INK,1,w)
   g.txt("$"+str(item.price),center,y+91,20,g.TEAL,1)
  g.hit(box,C+"choose:"+str(i))
 if tab!=2:g.txt("饮品标中杯价",688,34,15,g.SLATE,2,113)

func _row(g,y,title,values,key,current):
 g.txt(title,373,y+22,17,g.SLATE)
 for i in values.size():
  var w=438/values.size()
  var enabled=key!="temp" or selected!=6 or i==1
  var cmd=C+key+":"+str(i+1 if key=="qty" else i) if enabled else ""
  g.button(457+i*w,y,w-8,44,values[i],cmd,g.MINT if current==i else (g.PAPER if enabled else g.PALE),"",16)

func _detail(g):
 var item=Menu.ITEMS[selected]
 g.button(255,12,137,45,"修改选择" if review else "返回菜单","back",g.CREAM,"",17)
 g.card(g.rect(21,69,327,376),TAN,18,1)
 Menu.draw(g,selected,46,78,276,276)
 g.txt(item.en.capitalize(),184,376,24,COCOA,1,305)
 g.txt(item.zh,184,412,20,g.INK,1,289)
 g.card(g.rect(363,69,540,73),g.NAVY,15,1)
 g.txt(_sample(),381,105,17,g.WHITE,0,439)
 g.button(834,79,56,52,"",C+"listen",g.GOLD,"sound")
 if review:
  var summary=checkout.pending.summary if _drink() else "%s  ×%d   ·   共 $%d"%[item.zh,qty,_cost()]
  g.txt("核对订单",375,186,23,g.INK)
  g.txt(summary,375,233,19,COCOA,0,513)
  var info="放入背包，每杯可恢复 12 点体力。" if _drink() else "店内享用一份，剩余的装入点心袋。"
  g.txt(info,375,279,17,g.SLATE,0,514)
  g.txt(message if message!="" else "付款后余额   $%d"%(g.s.cash-_cost()),375,330,18,g.CORAL if message!="" or g.s.cash<_cost() else g.TEAL,0,514)
  if _drink():g.button(370,381,530,62,"确认购买   $%d"%_cost(),C+"buy",g.GOLD)
  else:
   g.button(370,381,255,62,"买下带走   $%d"%_cost(),C+"buy",g.MINT)
   g.button(636,381,264,62,"买下并享用   $%d"%_cost(),C+"here",g.GOLD)
  return
 if _drink():
  _row(g,154,"杯型",["小杯 $4","中杯 $5","大杯 $6"],"size",size)
  _row(g,209,"温度",["热饮" if selected!=6 else "仅供冷饮","冰饮"],"temp",temp)
  _row(g,264,"甜度",["正常糖","少糖","无糖"],"sugar",sugar)
 else:
  g.txt("每份 $%d   ·   体力 +%d"%[item.price,item.energy],377,194,23,COCOA)
  g.txt("可在店内享用，也可以放进背包的点心袋。",377,243,17,g.SLATE)
  g.txt("点心袋里还有 %d 份%s。"%[Menu.count(g.s,selected),item.zh],377,278,17,g.TEAL)
 _row(g,319,"数量",["1","2","3"],"qty",qty-1)
 g.button(370,381,530,62,"核对订单    ·    $%d"%_cost(),C+"review",g.GOLD)

func _bag(g):
 g.panel(800,425,"点心袋","cupcake")
 g.txt("体力  %d / 100"%g.s.energy,700,34,18,g.TEAL,2)
 for i in range(Menu.FIRST_PASTRY,Menu.ITEMS.size()):
  var y=69+68*(i-Menu.FIRST_PASTRY)
  var n=Menu.count(g.s,i)
  var item=Menu.ITEMS[i]
  g.card(g.rect(21,y,758,62),TAN,12,0)
  Menu.draw(g,i,29,y+2,58,58)
  g.txt(item.zh,105,y+31,18,g.INK)
  g.txt(item.en.capitalize(),246,y+31,16,COCOA,0,222)
  g.txt("×"+str(n),507,y+31,17,g.TEAL,1,65)
  g.button(554,y+7,213,48,"吃一份  ·  体力 +%d"%item.energy if n else "咖啡馆有售",C+"eat:"+str(i) if n else "",g.MINT if n else g.PALE,"",16)
