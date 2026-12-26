extends RefCounted

# Each sale settles once at the cash register. Goods in this ledger never use
# the shopping cart or the family's pantry. Prices are whole game dollars.
const GOODS={
 "apple":["Apple","Apple",2,5],"banana":["Banana","Banana",2,4],
 "bread":["Bread","Bread",3,7],"milk":["Milk","Milk",3,6],
 "juice":["Orange juice","Orange juice",4,8],"cake":["Cupcake","Cupcake",4,10]}
const LEVELS=[["Bay Cart",0,0,3],["Canopy Stall",5,25,4],["Beach Kiosk",18,65,5]]
const THEMES={"coral":"Coral red","mint":"Mint green","lemon":"Lemon yellow"}
const START=["mia_break","ben_toast","lily_sketch"]
const LIMIT=12
const HISTORY=7
const PLACE=14
const MINUTES=30
const LAST_ORDER=22*60+30
const ENERGY=3
var orders=JSON.parse_string(FileAccess.get_file_as_string("res://data/stall_orders.json"))

static func natural(x):return (x is float or x is int) and is_finite(x) and x>=0 and x==int(x)
static func valid(s):
 if not s is Dictionary:return false
 if s.is_empty():return true
 for key in ["level","stars","sold","clean","revision"]:
  if not natural(s.get(key)):return false
 if s.level<1 or s.level>LEVELS.size() or s.clean>s.sold or s.stars!=s.sold+s.clean:return false
 if not s.get("theme") in THEMES:return false
 if not s.get("stock") is Dictionary or not s.get("free") is Array:return false
 for id in s.free:
  if not GOODS.has(id) or s.free.count(id)!=1:return false
 for id in GOODS:
  if not natural(s.stock.get(id)) or s.stock[id]>LIMIT or (id in s.free and s.stock[id]<1):return false
 if not s.get("record") is Dictionary or not s.get("pending") is Dictionary:return false
 for row in s.record.values():
  if not row is Dictionary or not natural(row.get("visits")) or not row.get("retry") is bool:return false
 var p=s.pending
 if not p.is_empty():
  if not p.get("id") is String or p.get("phase") not in ["pack","reply","cash"] or not p.get("clean") is bool:return false
 if not s.get("days") is Array or s.days.size()>HISTORY:return false
 for day in s.days:
  if not day is Dictionary:return false
  for key in ["delivered","perfect_drops"]:
   if not natural(day.get(key,0)):return false
  if day.get("perfect_drops",0)>day.get("delivered",0):return false
  for key in ["day","sold","sales","tips","cost","bought","upgrade","clean"]:
   if not natural(day.get(key)):return false
 return true

func read(sim):return sim.s.extensions.get("stall",{})
func level(sim):return int(read(sim).get("level",1))
func capacity(sim):return LEVELS[level(sim)-1][3]
func is_open(sim):return not read(sim).is_empty()
func pending(sim):return read(sim).get("pending",{})
func blank(day):return {"day":day,"sold":0,"sales":0,"tips":0,"cost":0,"bought":0,"upgrade":0,"clean":0}
func today(sim):
 var days=read(sim).get("days",[])
 if not days.is_empty() and days.front().day==sim.s.day:return days.front()
 return blank(sim.s.day)
func journal(sim):
 var s=read(sim)
 if s.days.is_empty() or s.days.front().day!=sim.s.day:
  s.days.push_front(blank(sim.s.day))
  if s.days.size()>HISTORY:s.days.pop_back()
 return s.days.front()

func create(sim):
 if is_open(sim):return false
 var s=sim.extension_state("stall")
 s.merge({"level":1,"theme":"coral","stars":0,"sold":0,"clean":0,"revision":0,
  "free":GOODS.keys(),"stock":{},"record":{},"pending":{},"days":[]})
 for key in GOODS:s.stock[key]=1
 sim.event("Ruby and I opened our seaside snack stand.")
 return true

func left(sim):return maxi(0,capacity(sim)-int(today(sim).sold))
func slots(sim):
 var remaining=LAST_ORDER-int(sim.s.time)
 return 0 if remaining<0 else mini(left(sim),1+int(remaining/MINUTES))
func blocked(sim):
 if not is_open(sim):return "Collect stock at Seaside Station."
 if left(sim)==0:return "Closed today. Sleep and return."
 if slots(sim)==0:return "Last order at 22:30. Try tomorrow."
 if sim.s.energy<ENERGY:return "Low energy. Eat or rest."
 return ""

# A deterministic forecast. New dishes of the unlocked tier are offered
# before repeats. Changing days or opening a menu cannot reroll a customer.
func queue(sim,tomorrow=false):
 var s=read(sim)
 var seen={}
 for id in s.get("record",{}):seen[id]=int(s.record[id].visits)
 var level_now=level(sim)
 var list=[]
 var count=capacity(sim) if tomorrow else slots(sim)
 for j in count:
  var chosen=""
  if j==0 and orders.has(pending(sim).get("id","")):
   chosen=s.pending.id
  else:
   for key in START:
    if orders.has(key) and not seen.has(key):
     chosen=key
     break
  if chosen=="":
   for key in orders:
    if orders[key].tier>level_now:continue
    if chosen=="" or seen.get(key,0)<seen.get(chosen,0) or (seen.get(key,0)==seen.get(chosen,0) and orders[key].tier>orders[chosen].tier):
     chosen=key
  if chosen=="":break
  list.append(chosen)
  seen[chosen]=seen.get(chosen,0)+1
 return list

func shortage(sim,all=false,tomorrow=false):
 var wanted={}
 for key in queue(sim,tomorrow):
  var basket=orders[key].basket
  for id in basket:wanted[id]=wanted.get(id,0)+int(basket[id])
  if not all:break
 var result={}
 var stock=read(sim).get("stock",{})
 for id in wanted:
  var n=wanted[id]-int(stock.get(id,0))
  if n>0:result[id]=n
 return result

func total(basket,wholesale=false):
 var amount=0
 for key in basket:amount+=int(basket[key])*GOODS[key][2 if wholesale else 3]
 return amount
func tender(amount):
 if amount<10:return 10
 if amount<20:return 20
 return (int(amount/10)+1)*10

func quote(sim,cart):
 var s=read(sim)
 if s.is_empty() or cart.is_empty():return {}
 for key in cart:
  if not GOODS.has(key) or not natural(cart[key]) or cart[key]<1 or cart[key]+s.stock[key]>LIMIT:return {}
 return {"cart":cart.duplicate(),"cost":total(cart,true),"revision":int(s.revision)}
func purchase(sim,bill):
 if bill.is_empty() or not bill.get("cart") is Dictionary or bill!=quote(sim,bill.cart) or not sim.pay(bill.cost):return false
 var s=read(sim)
 for key in bill.cart:s.stock[key]=int(s.stock[key])+int(bill.cart[key])
 s.revision+=1
 journal(sim).bought+=bill.cost
 return true

func upgrade(sim,expected):
 var s=read(sim)
 if s.is_empty() or level(sim)!=expected or expected>=LEVELS.size():return false
 var next=LEVELS[expected]
 if s.stars<next[1] or not sim.pay(next[2]):return false
 s.level=expected+1
 journal(sim).upgrade+=next[2]
 sim.event("We expanded our snack stand by the sea.")
 return true

func begin(sim):
 if blocked(sim)!="" or not shortage(sim).is_empty():return false
 var s=read(sim)
 if not orders.has(s.pending.get("id","")):
  s.pending={"id":queue(sim).front(),"phase":"pack","clean":true}
 return true

func settle(sim,order_id,serial,change):
 var s=read(sim)
 var p=pending(sim)
 if blocked(sim)!="" or p.get("phase")!="cash" or p.id!=order_id or s.sold!=serial:return {}
 if not orders.has(order_id) or not shortage(sim).is_empty():return {}
 var order=orders[order_id]
 var amount=total(order.basket)
 if change!=tender(amount)-amount:return {}
 var paid=0
 var tips=2 if p.clean else 0
 for id in order.basket:
  var n=int(order.basket[id])
  s.stock[id]=int(s.stock[id])-n
  if id in s.free:
   s.free.erase(id)
   n-=1
  paid+=n*GOODS[id][2]
 var d=journal(sim)
 d.sold+=1
 d.sales+=amount
 d.tips+=tips
 d.cost+=paid
 d.clean+=int(p.clean)
 s.revision+=1
 s.sold+=1
 s.clean+=int(p.clean)
 s.stars+=1+int(p.clean)
 var visits=int(s.record.get(order_id,{}).get("visits",0))
 s.record[order_id]={"visits":visits+1,"retry":not p.clean}
 s.last=order_id
 s.pending={}
 sim.s.cash+=amount+tips
 sim.s.xp+=5
 sim.reward(16,1)
 sim.reward(int(order.who),1)
 sim.advance(MINUTES,ENERGY)
 sim.event("Ruby and I served "+sim.PEOPLE[int(order.who)]+" at our stand.")
 return {"id":order_id,"amount":amount,"cost":paid,"tip":tips,"clean":p.clean,"sold":int(s.sold)}

func review_list(sim,only_errors):
 var list=[]
 var record=read(sim).get("record",{})
 for id in record:
  if orders.has(id) and (not only_errors or record[id].retry):list.append(id)
 return list
