extends RefCounted

# The counter owns these training orders. No part of a ticket is a purchase.
const Menu=preload("res://scripts/features/cafe_items.gd")
const TITLES=["Sam's pickup","Lena's pickup","Dev's pickup","Ava's pickup"]
const ORDERS=[
 {"name":"Sam","items":[0,7],"tray":[2,7],"minutes":[2,6,9]},
 {"name":"Lena","items":[5,8],"tray":[5,10],"minutes":[4,7,10]},
 {"name":"Dev","items":[6,9],"tray":[0,9],"minutes":[3,5,8]},
 {"name":"Ava","items":[1,11],"tray":[1,9],"minutes":[2,4,6]}
]
const CLOCK=Color("ffedc7")
const COFFEE=Color("824629")
const TRAY=Color("e8be8c")
const LINER=Color("fff2d9")

var index:int
var order
var queue=[]
var selected=-1
var goods=[]
var swap_index=-1
var tray=[]

func _init(scenario:int):
 index=scenario
 order=ORDERS[index]
 tray=order.tray.duplicate()
 for i in 3:
  var row=ORDERS[(index+i)%ORDERS.size()]
  queue.append({"name":row.name,"items":row.items,"minutes":order.minutes[i]})
 queue.shuffle()
 # Offer alternatives for both slots so the player decides what to keep.
 for slot in 2:
  var pool=range(Menu.FIRST_PASTRY) if slot==0 else range(Menu.FIRST_PASTRY,Menu.ITEMS.size())
  pool.erase(tray[slot])
  var correct=order.items[slot]
  if correct!=tray[slot]:pool.erase(correct)
  pool.shuffle()
  var options=pool.slice(0,2) if correct!=tray[slot] else pool.slice(0,3)
  if correct!=tray[slot]:options.append(correct)
  options.shuffle()
  goods.append_array(options)

func prompt(step):
 if step==0:
  return ["Which order is due for pickup first?","Who arrives first? Prepare their order first."]
 return ["Check %s's order. Replace just the wrong item on the tray."%order.name,
         "Check %s's pickup. Swap only the wrong item."%order.name]

func command(f,op)->int:
 if f.step==0:
  if op in ["order:0","order:1","order:2"]:
   selected=int(op.right(1))
   f.warning=""
  elif op=="prioritize":
   if selected<0:
    f.warning="Pick a takeout order first."
    return 0
   if queue[selected].minutes!=order.minutes[0]:
    f.warning="Someone arrives sooner. Compare the minutes left."
    return -1
   f.warning=""
   return 1
 elif f.step==2:
  if op=="reset" or op in ["swap:0","swap:1","swap:2","swap:3","swap:4","swap:5"]:
   # Each selection previews a single swap from the trainee's original tray.
   tray=order.tray.duplicate()
   swap_index=-1 if op=="reset" else int(op.right(1))
   if swap_index>=0:tray[swap_index/3]=goods[swap_index]
   f.warning=""
  elif op=="serve":
   if swap_index<0:
    f.warning="Pick a replacement from the right."
    return 0
   if tray!=order.items:
    var slot=swap_index/3
    if order.tray[slot]==order.items[slot]:
     f.warning="The drink was right. Swap the snack." if slot==0 else "The snack was right. Swap the drink."
    else:
     f.warning="Check the drink against the order." if slot==0 else "Check the snack against the order."
    return -1
   f.warning=""
   return 1
 return 0

func _name(item,cn):
 return Menu.ITEMS[item].zh if cn else Menu.ITEMS[item].en

func draw(g,f):
 var line=prompt(f.step)
 g.card(g.rect(20,68,886,63),g.NAVY,15,1)
 g.card(g.rect(33,80,112,39),g.GOLD,11,0)
 g.txt("Rush orders" if f.step==0 else "Check tray",89,99,17,g.INK,1)
 g.txt(line[0],163,86 if f.cn else 99,21,g.WHITE,0,721)
 if f.cn:g.txt(line[1],163,114,16,g.MINT,0,721)
 if f.step==0:_tickets(g,f)
 elif f.step==2:_counter(g,f)

func _tickets(g,f):
 for i in 3:
  var x=20+300*i
  var row=queue[i]
  var chosen=i==selected
  var box=g.rect(x,144,286,225)
  g.card(box,g.MINT if chosen else g.PAPER,17,2,g.TEAL if chosen else null,2)
  var point=g.origin+Vector2(x+25,173)
  g.ui.draw_circle(point,12,g.TEAL if chosen else g.PALE,true,-1.,true)
  if chosen:g.txt("✓",x+25,173,15,g.WHITE,1)
  g.txt(row.name,x+46,173,21,g.INK,0,91)
  g.card(g.rect(x+143,155,130,36),CLOCK,11,0)
  g.txt(("%d min left" if f.cn else "In %d min")%row.minutes,x+208,173,17,COFFEE,1,122)
  g.ui.draw_dashed_line(g.origin+Vector2(x+13,202),g.origin+Vector2(x+273,202),g.SLATE,1.,5.)
  for j in 2:
   var id=row.items[j]
   var center=x+73+j*140
   Menu.draw(g,id,center-54,215,108,108)
   g.txt(_name(id,f.cn),center,342,16,g.INK,1,132)
  g.hit(box,f.CMD+"task:order:"+str(i))
 var message="Choose an order and assign it to the trainee."
 if selected>=0:message="First up · "+queue[selected].name+"    ·    Pickup in %d min"%queue[selected].minutes
 g.txt(f.warning if f.warning!="" else message,28,416,17,g.CORAL if f.warning!="" else g.SLATE,0,554)
 g.button(598,385,308,60,"Assign order",f.CMD+"task:prioritize",g.TEAL)

func _counter(g,f):
 g.card(g.rect(20,144,352,228),g.PAPER,16,2)
 g.txt(TITLES[index],38,167,20,g.INK)
 g.txt("Pickup in %d min"%order.minutes[0],354,167,15,g.TEAL,2,143)
 g.txt(_name(order.items[0],f.cn)+"   +   "+_name(order.items[1],f.cn),38,197,17,COFFEE,0,315)
 g.card(g.rect(30,217,332,145),TRAY,16,0)
 for j in 2:
  var x=37+j*162
  var swapped=swap_index>=0 and swap_index/3==j
  g.card(g.rect(x,224,156,131),g.MINT if swapped else LINER,11,0,g.TEAL if swapped else null,2)
  Menu.draw(g,tray[j],x+31,228,94,94)
  g.txt(_name(tray[j],f.cn),x+78,336,16,g.INK,1,145)
 g.txt("Tap to swap",388,157,18,g.INK)
 g.txt("Drinks above, snacks below",904,157,15,g.SLATE,2)
 for i in 6:
  var x=386+(i%3)*176
  var y=178+(i/3)*101
  var box=g.rect(x,y,168,93)
  var active=i==swap_index
  g.card(box,g.MINT if active else g.PAPER,13,1,g.TEAL if active else null,2)
  Menu.draw(g,goods[i],x+51,y+2,66,66)
  g.txt(_name(goods[i],f.cn),x+84,y+77,15,g.INK,1,157)
  if active:
   g.ui.draw_circle(g.origin+Vector2(x+147,y+20),12,g.TEAL,true,-1.,true)
   g.txt("✓",x+147,y+20,15,g.WHITE,1)
  g.hit(box,f.CMD+"task:swap:"+str(i))
 var message="Check the trainee's tray on the left against the order above."
 if swap_index>=0:message="Swapped in "+_name(goods[swap_index],f.cn)+". Kept the other item."
 g.txt(f.warning if f.warning!="" else message,28,416,17,g.CORAL if f.warning!="" else g.SLATE,0,475)
 g.button(515,385,133,60,"Reset tray",f.CMD+"task:reset",g.PAPER,"",17)
 g.button(660,385,246,60,"Serve "+order.name,f.CMD+"task:serve",g.TEAL)
