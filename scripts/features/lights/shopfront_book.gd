extends RefCounted

# Each branch shares its flagship item, working day and accounts with Jobs & Shops.
# The three extra lines belong to this counter. Prices are offsets from retail.
const B=preload("res://scripts/features/lights/business.gd")
const R=preload("res://scripts/features/lights/residents.gd")
const Num=B.Num
const KEY="shopfront"
const EXTRA=[
 [["Milk bun",2,6],["Lemon tea",4,9],["House mug",6,13]],
 [["Soda",2,5],["Jam",4,9],["Fruit pie",6,13]],
 [["Macarons",4,9],["Chai",3,8],["Cookie tin",7,15]],
 [["Daisies",3,8],["Flowerpot",5,12],["Mint plant",4,9]],
 [["Cat toy",3,8],["Food bowl",4,10],["Pet blanket",7,15]],
 [["Token pack",2,7],["Prize bear",6,14],["Cola",2,5]],
 [["Wheel set",5,12],["Paint kit",4,10],["Toolbox",8,18]],
 [["Tea set",7,15],["Gold frame",6,14],["Rose vase",9,20]],
 [["Fish food",2,6],["Seal plush",7,16],["Reef poster",4,10]],
 [["Beach towel",5,12],["Map",2,6],["Travel mug",5,11]]]
const DESIGNS=["cup","box","cake","flowers","paw","ticket","car","toy","ticket","box"]
const ICONS=[["bun","cup","cup"],["jar","jar","cake"],["bun","cup","jar"],
 ["flowers","pot","plant"],["toy","pot","cloth"],["ticket","toy","jar"],
 ["wheel","jar","box"],["cup","frame","pot"],["jar","toy","frame"],["cloth","frame","cup"]]
const COLORS=["b96f44","e8ab49","db6a64","df749a","d28a4d","6988b2","d95745","b17c4f","2d918f","557fb4"]
const LIMIT=8
const SIGNS=["","Seashell","North Pier","Pawprint","Maple","Lighthouse"]

static func business(s):return s.extensions.get("lights",{}).get("business",{})
static func read(s):return s.extensions.get("lights",{}).get(KEY,{})
static func stores(s):return business(s).get("stores",{})
static func goods(i,p):
 if p:return EXTRA[i][p-1]
 var item=B.SHOPS[i]
 return [item[1],item[3],item[4]]
static func stock(a,d,p):return int(d.stock[p-1]) if p else int(a.stock)
static func retail(a,d,i,p):
 return goods(i,p)[2]+2*int(d.price[p-1] if p else a.price)
# Shelf IDs may be floats immediately after loading JSON. Equality works
# across number types, whereas Array.find and Array.has require one type.
static func slot_for(d,product):
 for i in d.shelf.size():
  if d.shelf[i]==product:return i
 return -1

static func sold_today(d):
 var n=0
 for receipt in d.sales:
  if receipt[0]==d.day:n+=1
 return n

static func valid(d,s):
 if not d is Dictionary or d.size()>B.SHOPS.size():return false
 for k in d:
  var f=d[k]
  if not k is String or not k in stores(s) or not f is Dictionary:return false
  if not k.is_valid_int() or str(int(k))!=k or not Num.integer(int(k),0,B.SHOPS.size()-1):return false
  if not Num.integer(f.get("mark",0),0,SIGNS.size()-1):return false
  if f.size()!=7+int(f.has("mark")) or not f.has_all(["stock","price","shelf","day","limit","served","sales"]):return false
  for field in ["stock","price","shelf"]:
   if not f[field] is Array or f[field].size()!=3:return false
  for j in 3:
   if not Num.integer(f.stock[j],0,20) or not Num.integer(f.price[j],-2,2):return false
   if not Num.integer(f.shelf[j],0,3) or slot_for(f,f.shelf[j])!=j:return false
  if not Num.integer(f.day,0,s.day) or not Num.integer(f.limit,0,LIMIT) or not Num.integer(f.served,0,f.limit):return false
  if (f.day==0)!=(f.served==0) or (f.day==0)!=(f.limit==0):return false
  if not f.sales is Array or f.sales.size()>LIMIT:return false
  var day=f.day
  for r in f.sales:
   if not r is Array or r.size()!=6 or not Num.integer(r[0],1,day):return false
   if not Num.integer(r[1],1,20) or not int(r[1]) in B.STAFF or not Num.integer(r[2],0,3):return false
   if not Num.integer(r[3],1,goods(int(k),int(r[2]))[2]+7):return false
   if not Num.integer(r[4],0,24) or not r[5] is bool:return false
   day=int(r[0])
  if sold_today(f)>f.served:return false
 return true

static func new_counter():
 return {"stock":[0,0,0],"price":[0,0,0],"shelf":[0,1,2],"day":0,"limit":0,"served":0,"sales":[]}

static func order(sim,i,p,count):
 var a=stores(sim.s).get(str(i),{})
 var d=read(sim.s).get(str(i),{})
 if a.is_empty() or d.is_empty() or not Num.integer(p,0,3) or count not in [1,3]:return "Choose an item"
 var cap=20 if p else 20+10*a.tier
 if stock(a,d,p)+count>cap:return "No more space for this item"
 var cost=goods(i,p)[1]*count
 if not sim.pay(cost):return "Not enough cash"
 if p:d.stock[p-1]+=count
 else:a.stock+=count
 sim.save()
 return ""

# Lock the size of the queue at the first interaction. Visitors and budgets
# are reproducible after load. A skipped order never rolls a fresh queue.
static func discounted(a,d):
 # Advertise a deal when at least one stocked display line is below retail.
 for p in d.shelf:
  if stock(a,d,p)>0 and (d.price[p-1] if p else a.price)<0:return true
 return false

static func customer(s,i):
 var a=stores(s).get(str(i),{})
 var d=read(s).get(str(i),{})
 if a.is_empty() or d.is_empty():return {}
 var now=d.day==s.day
 if a.day==s.day and (not now or not sold_today(d)):return {}
 var n=int(d.served) if now else 0
 var limit=int(d.limit) if now else mini(LIMIT,4+int(a.tier)+int(a.staff!=0)+int(a.ad)+int(a.style>0)+int(discounted(a,d)))
 if n>=limit:return {}
 var seed_value=R.number(s,6371+int(s.day)*31+i)
 var who=B.STAFF[(seed_value+n*5)%B.STAFF.size()]
 if who==a.staff:who=B.STAFF[(seed_value+n*5+1)%B.STAFF.size()]
 var p=0 if n==0 else (int(s.day)+i+n-2)%4
 if n==1:p=1+posmod(int(s.day)+i,3)
 var budget=goods(i,p)[2]+2*((seed_value+n*3)%4-1)
 if s.friends.get(str(who),0)>=8:budget+=2
 var gift=(seed_value+n)%2==0
 return {"index":n,"limit":limit,"item":p,"who":int(who),"budget":budget,"gift":gift,"day":int(s.day)}

static func overhead(s,i):
 var a=stores(s)[str(i)]
 if a.day==s.day:return 0
 return (0 if not a.staff else (12 if a.staff==B.SHOPS[i][5] else 9))+12*int(a.ad)

# Take payment once, only after a successful handover. Ads were prepaid,
# while staff wages are deducted from cash on the day's first sale.
static func resolve(sim,i,ticket,p,wrap):
 var s=sim.s
 var c=customer(s,i)
 if c.is_empty() or c!=ticket or not Num.integer(p,-1,3) or not wrap is bool:return "This visitor has left"
 var a=stores(s)[str(i)]
 var d=read(s)[str(i)]
 var skip=p<0
 var minutes=5 if skip else (15 if wrap else 10)
 if s.time+minutes>1439:return "Come back tomorrow"
 if not skip:
  if s.energy<1:return "Rest before opening"
  if p!=c.item or slot_for(d,p)<0:return "Pick the requested item from the shelf"
  if not stock(a,d,p):return "Restock this item first"
  var amount=mini(retail(a,d,i,p),c.budget)+3*int(wrap and c.gift)
  var overheads=overhead(s,i)
  var wages=overheads-12*int(a.ad and a.day!=s.day)
  if s.cash+amount<wages:return "Not enough cash to pay staff"
  var margin=amount-goods(i,p)[1]-overheads
  var staff=a.day!=s.day and a.staff>0
  s.cash+=amount-wages
  s.pay+=maxi(0,margin)
  if p:d.stock[p-1]-=1
  else:a.stock-=1
  a.ad=false
  a.day=int(s.day)
  a.sold=mini(B.LIMIT,int(a.sold)+1)
  a.profit=clampi(int(a.profit)+margin,-B.LIMIT,B.LIMIT)
  if staff:sim.reward(int(a.staff))
  sim.reward(c.who,1+int(wrap and c.gift)+int(retail(a,d,i,p)<c.budget))
  B.Book.benefit(sim,{"social":3,"fun":2})
  d.sales.push_front([int(s.day),c.who,p,amount,overheads,wrap])
  if d.sales.size()>LIMIT:d.sales.pop_back()
  sim.event(B.SHOPS[i][0]+"  ·  "+goods(i,p)[0]+" sold for $%d"%amount)
 d.day=int(s.day)
 d.limit=c.limit
 d.served=c.index+1
 sim.advance(minutes,int(not skip))
 sim.save()
 return ""
