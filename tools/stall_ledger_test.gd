extends SceneTree

# Exercise the shop without loading the town, opening a window or touching a save.
const Life=preload("res://scripts/life.gd")
const Ledger=preload("res://scripts/features/stall_ledger.gd")
const BUY={"apple":2,"banana":2,"bread":3,"milk":3,"juice":4,"cake":4}
const SELL={"apple":5,"banana":4,"bread":7,"milk":6,"juice":8,"cake":10}
var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",label)

func amount(cart,prices):
 var due=0
 for key in cart:due+=int(cart[key])*prices[key]
 return due

func ticket(l,sim,clean):
 if not l.begin(sim):return {}
 var p=l.pending(sim)
 p.phase="cash"
 p.clean=clean
 var due=amount(l.orders[p.id].basket,SELL)
 return {"id":p.id,"serial":int(l.read(sim).sold),"change":10*(int(due/10)+1)-due}

func settle(l,sim,t):
 if t.is_empty():return {}
 return l.settle(sim,t.id,t.serial,t.change)

func catalog():
 var l=Ledger.new()
 var levels=[0,0,0]
 check(l.orders.size()>=36,"base catalog")
 check(l.GOODS.size()==6,"wholesale range")
 for id in l.orders:
  var row=l.orders[id]
  var tier=int(row.tier)
  check(tier in [1,2,3] and row.who>=1 and row.who<Life.PEOPLE.size(),"customer "+id)
  levels[tier-1]+=1
  var count=0
  for k in row.basket:
   check(k in BUY and Ledger.natural(row.basket[k]) and row.basket[k]>0,"product "+id)
   count+=int(row.basket[k])
  check(count in range(1,5),"basket capacity "+id)
  var due=amount(row.basket,SELL)
  check(l.total(row.basket)==due and l.total(row.basket,true)==amount(row.basket,BUY),"order valuation "+id)
  check(l.tender(due)>due and l.tender(due)-due<=10 and l.tender(due)%10==0,"change "+id)
 for count in levels:check(count>=12,"orders per tier")
 check(l.tender(9)==10 and l.tender(10)==20 and l.tender(20)==30,"whole tens")

func opening():
 var sim=Life.new(false)
 var l=Ledger.new()
 var before=sim.s.duplicate(true)
 var legacy=before.duplicate(true)
 legacy.erase("extensions")
 check(sim.valid(legacy) and sim.valid(before) and Ledger.valid({}),"pre-shop saves")
 check(not l.is_open(sim) and l.blocked(sim)!="" and not l.begin(sim),"closed shop")
 check(l.quote(sim,{"apple":1}).is_empty() and not l.upgrade(sim,1),"closed transactions")
 check(sim.s==before,"read-only access before first visit")
 sim.s.extensions["unrelated"]={"score":19}
 check(l.create(sim),"start")
 check(sim.s.extensions.unrelated=={"score":19},"other extensions retained")
 var s=l.read(sim)
 check(s.free.size()==6 and l.left(sim)==3 and l.queue(sim)==Ledger.START,"first customers")
 var corrupt=s.duplicate(true)
 corrupt.free.append("apple")
 check(not Ledger.valid(corrupt),"reject duplicate gift")
 corrupt.free[-1]="tea"
 check(not Ledger.valid(corrupt),"reject unknown gift")
 for k in BUY:check(int(s.stock[k])==1 and k in s.free,"one gift "+k)
 before=sim.s.duplicate(true)
 check(not l.create(sim) and sim.s==before,"gift cannot be claimed twice")
 check(l.shortage(sim,true)=={} and l.today(sim)==l.blank(1) and s.days.is_empty(),"forecast is free")
 check(not l.upgrade(sim,1) and sim.s==before,"stars required")
 for i in 3:
  var order=ticket(l,sim,i!=1)
  check(order.get("id")==Ledger.START[i],"intro sequence")
  var receipt=settle(l,sim,order)
  check(receipt.get("cost")==0 and receipt.get("tip")==int(i!=1)*2,"gift receipt")
 var d=l.today(sim)
 check(d.sold==3 and d.sales==30 and d.tips==4 and d.cost==0 and d.clean==2,"opening day")
 check(sim.s.cash==534 and s.stars==5 and s.sold==3 and s.clean==2,"opening cash")
 check(l.review_list(sim,true)==["ben_toast"] and l.review_list(sim,false).size()==3,"review errors only")
 check(l.left(sim)==0 and l.queue(sim).is_empty() and not l.begin(sim),"first daily cap")
 sim.s.cash=24
 before=sim.s.duplicate(true)
 check(not l.upgrade(sim,1) and sim.s==before,"upgrade requires enough cash")
 sim.s.cash=534
 check(l.upgrade(sim,1) and sim.s.cash==509 and l.level(sim)==2 and d.upgrade==25,"pay first upgrade")
 check(l.left(sim)==1 and l.queue(sim).size()==1 and l.orders[l.queue(sim)[0]].tier==2,"extra order after closing")
 before=sim.s.duplicate(true)
 check(not l.upgrade(sim,1) and not l.upgrade(sim,2) and sim.s==before,"stale upgrade and early upgrade")
 var missing=l.shortage(sim)
 check(not missing.is_empty() and not l.begin(sim) and l.pending(sim).is_empty(),"short stock cannot start")
 check(l.purchase(sim,l.quote(sim,missing)),"buy just enough")
 check(not settle(l,sim,ticket(l,sim,true)).is_empty() and d.sold==4 and l.left(sim)==0,"one extra sale")
 before=sim.s.duplicate(true)
 check(not l.begin(sim) and sim.s==before,"no fifth customer at level two")
 var saved_day=d.duplicate()
 check(sim.sleep_at(3) and l.left(sim)==4 and l.today(sim)==l.blank(2),"new day")
 check(s.days.size()==1 and s.days[0]==saved_day and l.review_list(sim,true)==["ben_toast"],"yesterday and retry history")
 check(sim.s.food.is_empty() and sim.s.cart.is_empty() and sim.s.bread==0,"family supplies separate")

func buying_and_repeats():
 var sim=Life.new(false)
 var l=Ledger.new()
 # A two-apple order lets one free apple and one purchased apple share a sale.
 l.orders={"hugo_helpers":l.orders.hugo_helpers}
 l.create(sim)
 var s=l.read(sim)
 check(l.shortage(sim)=={"apple":1} and l.shortage(sim,true)=={"apple":5},"single and whole-day shortage")
 for cart in [{},{"egg":1},{"milk":0},{"milk":-1},{"milk":.5},{"milk":"2"},{"milk":12}]:
  check(l.quote(sim,cart).is_empty(),"invalid cart "+str(cart))
 check(l.quote(sim,{"apple":11}).cost==22,"stock limit inclusive")
 var cart={"apple":2}
 var bill=l.quote(sim,cart)
 cart.apple=4
 check(bill.cart.apple==2 and bill.cost==4,"quote copied")
 var fake=bill.duplicate(true)
 fake.cost=1
 var before=sim.s.duplicate(true)
 check(not l.purchase(sim,fake) and sim.s==before,"changed price rejected")
 sim.s.cash=3
 before=sim.s.duplicate(true)
 check(not l.purchase(sim,bill) and sim.s==before,"cash checked at purchase")
 sim.s.cash=4
 check(l.purchase(sim,bill) and sim.s.cash==0 and s.stock.apple==3,"purchase exactly affordable")
 sim.s.cash=500
 before=sim.s.duplicate(true)
 check(not l.purchase(sim,bill) and sim.s==before,"double purchase")
 var stale=l.quote(sim,{"milk":1})
 var first=ticket(l,sim,false)
 s.stock.apple=1
 before=sim.s.duplicate(true)
 check(settle(l,sim,first).is_empty() and sim.s==before,"stock rechecked at checkout")
 s.stock.apple=3
 var r=settle(l,sim,first)
 check(r.get("amount")==10 and r.get("cost")==2 and r.get("tip")==0,"single free unit in mixed sale")
 check(s.stock.apple==1 and "apple" not in s.free and l.today(sim).bought==4 and l.today(sim).cost==2,"cost versus cash outlay")
 before=sim.s.duplicate(true)
 check(not l.purchase(sim,stale) and sim.s==before,"sale expires quote")
 check(settle(l,sim,first).is_empty() and sim.s==before,"cannot settle twice")
 check(l.review_list(sim,true)==["hugo_helpers"] and sim.s==before,"review query is read-only")
 check(l.purchase(sim,l.quote(sim,{"apple":1})),"replenish")
 var second=ticket(l,sim,true)
 before=sim.s.duplicate(true)
 check(settle(l,sim,first).is_empty() and sim.s==before,"same order, old serial")
 r=settle(l,sim,second)
 check(r.get("cost")==4 and r.get("tip")==2 and l.today(sim).cost==6 and l.today(sim).bought==6,"gift used once")
 check(s.record.hugo_helpers.visits==2 and l.review_list(sim,true).is_empty() and l.review_list(sim,false)==["hugo_helpers"],"successful repeat clears review")

func resumption():
 var sim=Life.new(false)
 var l=Ledger.new()
 l.create(sim)
 sim.s.energy=2
 check(not l.begin(sim) and l.blocked(sim)!="","energy required")
 sim.s.energy=3
 sim.s.time=1351.
 check(not l.begin(sim) and l.blocked(sim)!="","late customer")
 check(l.queue(sim).is_empty() and l.queue(sim,true)==Ledger.START,"tomorrow after hours")
 sim.s.time=1320.5
 check(l.slots(sim)==2 and l.queue(sim)==Ledger.START.slice(0,2),"two remaining time slots")
 sim.s.time=1350.9
 check(l.slots(sim)==1 and l.begin(sim),"last displayed minute")
 sim.s.time=1350.
 check(l.begin(sim),"last order boundary")
 var p=l.pending(sim)
 for phase in ["pack","reply"]:
  p.phase=phase
  var before=sim.s.duplicate(true)
  check(l.settle(sim,p.id,0,5).is_empty() and sim.s==before,"cannot skip "+phase)
 p.phase="cash"
 p.clean=false
 var before=sim.s.duplicate(true)
 check(l.settle(sim,p.id,0,4).is_empty() and l.settle(sim,p.id,0,6).is_empty() and sim.s==before,"incorrect change")
 check(l.settle(sim,"ben_toast",0,3).is_empty() and sim.s==before,"wrong order")
 var raw=JSON.parse_string(JSON.stringify(l.read(sim)))
 check(Ledger.valid(raw),"pending cash load")
 sim.s.extensions.stall=raw
 check(l.begin(sim) and l.pending(sim).phase=="cash" and not l.pending(sim).clean,"resume without resetting assistance")
 var first=l.settle(sim,p.id,0,5)
 check(first.get("tip")==0 and sim.s.energy==0 and sim.s.time==1380.,"last energy and time")
 check(sim.sleep_at(3) and l.begin(sim),"another day")
 var id=l.pending(sim).id
 l.pending(sim).phase="reply"
 l.pending(sim).clean=false
 var prior=l.orders
 var keys=prior.keys()
 keys.reverse()
 l.orders={}
 for key in keys:l.orders[key]=prior[key]
 check(sim.sleep_at(3) and l.queue(sim)[0]==id and l.begin(sim) and l.pending(sim).phase=="reply","pinned active order after sleep and catalog reorder")
 check(not l.pending(sim).clean and l.review_list(sim,true)==["mia_break"],"progress keyed by order ID")
 l.pending(sim).phase="cash"
 check(l.settle(sim,id,1,3).get("tip")==0 and l.today(sim).day==3 and l.today(sim).sold==1,"resumed sale recorded today")
 l.orders.erase("mia_break")
 check(l.review_list(sim,true)==["ben_toast"],"removed orders hidden in review")

func campaign():
 var sim=Life.new(false)
 sim.s.rent=90 # Free sleep to keep commercial cash flow independent of accommodation.
 var l=Ledger.new()
 l.create(sim)
 var seen={}
 var sales=0
 var wholesale=0
 var cost=0
 var tips=0
 var upgrades=0
 var cum_clean=0
 var sold=0
 var expected_gifts=BUY.keys()
 while sold<l.orders.size() and sim.s.day<30:
  var start_cash=sim.s.cash
  var today=l.blank(sim.s.day)
  while l.left(sim)>0 and sold<l.orders.size():
   var future=l.queue(sim)
   check(future.size()==l.left(sim) and future==l.queue(sim),"stable forecast")
   if future.is_empty():return
   var id=future[0]
   var o=l.orders[id]
   check(o.tier<=l.level(sim) and not seen.has(id),"unlocked and unique "+id)
   var missing=l.shortage(sim,true)
   if not missing.is_empty():
    var spend=amount(missing,BUY)
    var quote=l.quote(sim,missing)
    var success=l.purchase(sim,quote)
    check(success and quote.get("cost")==spend and l.shortage(sim,true).is_empty(),"complete forecast "+id)
    if not success:return
    wholesale+=spend
    today.bought+=spend
   var clean=sold%4!=1
   var t=ticket(l,sim,clean)
   var money=sim.s.cash
   var energy=sim.s.energy
   var time=sim.s.time
   var previous=l.read(sim).stock.duplicate()
   var before_guest=sim.greet(int(o.who))
   var r=settle(l,sim,t)
   check(r.get("id")==id and r.get("sold")==sold+1,"settle "+id)
   if r.is_empty():return
   seen[id]=true
   sold+=1
   var tip=2 if clean else 0
   var retail=amount(o.basket,SELL)
   var this_cost=amount(o.basket,BUY)
   for key in BUY:
    var qty=int(o.basket.get(key,0))
    if qty>0 and key in expected_gifts:
     expected_gifts.erase(key)
     this_cost-=BUY[key]
    check(l.read(sim).stock[key]==previous[key]-qty,"stock "+key+" after "+id)
   sales+=retail
   tips+=tip
   cost+=this_cost
   cum_clean+=int(clean)
   today.sales+=retail
   today.sold+=1
   today.tips+=tip
   today.clean+=int(clean)
   today.cost+=this_cost
   check(r.amount==retail and r.cost==this_cost and r.tip==tip and sim.s.cash==money+retail+tip,"money "+id)
   check(sim.s.energy==energy-3 and sim.s.time==time+30 and sim.s.xp==sold*5,"one service interval "+id)
   check(sim.greet(16)==sold and sim.greet(int(o.who))==before_guest+1,"customer and Ruby "+id)
   check(l.read(sim).stars==sold+cum_clean and Ledger.valid(l.read(sim)),"progress "+id)
   var before=sim.s.duplicate(true)
   check(settle(l,sim,t).is_empty() and sim.s==before,"no repeat payout "+id)
   var level=l.level(sim)
   if level<3 and sold+cum_clean>=[5,18][level-1]:
    var charge=[25,65][level-1]
    var slots=l.left(sim)
    var ok=l.upgrade(sim,level)
    check(ok and l.left(sim)==slots+1 and not l.upgrade(sim,level),"once per upgrade "+str(level))
    if not ok:return
    upgrades+=charge
    today.upgrade+=charge
  check(l.today(sim)==today,"journal day "+str(sim.s.day))
  check(sim.s.cash==start_cash+today.sales+today.tips-today.bought-today.upgrade,"day cash reconciliation")
  check(sim.s.cash==500+sales+tips-wholesale-upgrades,"running cash reconciliation")
  check(Ledger.valid(l.read(sim)) and sim.valid(sim.s),"valid daily save")
  sim.s.extensions=JSON.parse_string(JSON.stringify(sim.s.extensions))
  if sold<l.orders.size():
   check(l.left(sim)==0 and l.blocked(sim)!="" and not l.begin(sim),"daily cap "+str(sim.s.day))
   check(sim.sleep_at(1) and l.left(sim)==l.capacity(sim),"open tomorrow")
 var state=l.read(sim)
 check(state.sold==l.orders.size() and seen.size()==l.orders.size(),"all orders reached before repeat")
 check(l.review_list(sim,false).size()==sold and l.review_list(sim,true).size()==sold-cum_clean,"complete review queue")
 check(upgrades==90 and state.level==3 and l.capacity(sim)==5 and not l.upgrade(sim,3),"top level")
 check(expected_gifts.is_empty() and state.free.is_empty(),"all six gifts consumed")
 check(cost+amount(state.stock,BUY)==wholesale,"sold cost plus remaining stock equals cash purchases")
 check(state.days.size()==Ledger.HISTORY and state.days.back().day==sim.s.day-Ledger.HISTORY+1,"rolling seven days")
 check(sim.sleep_at(1) and l.queue(sim)[0] in seen,"repeat catalog after completion")

func validation():
 var sim=Life.new(false)
 var l=Ledger.new()
 l.create(sim)
 var state=l.read(sim)
 check(Ledger.valid(state),"valid initial record")
 var old=sim.s.duplicate(true)
 old.extensions.stall.stock.juice=-1
 check(not sim.valid(old),"base save rejects malformed shop")
 var retired=state.duplicate(true)
 retired.pending={"id":"retired_ticket","phase":"cash","clean":true}
 sim.s.extensions.stall=retired
 check(l.begin(sim) and retired.pending.id=="mia_break" and retired.pending.phase=="pack","replace retired order")
 check(l.settle(sim,"retired_ticket",0,5).is_empty(),"retired receipt cannot settle")
 for pair in [["level",4],["stars",1],["clean",1],["sold",-1],["theme","missing"],["revision",.5],["pending",{"id":"mia_break","phase":"payout","clean":true}]]:
  var invalid=state.duplicate(true)
  invalid[pair[0]]=pair[1]
  check(not Ledger.valid(invalid),"reject "+pair[0])
 for qty in [-1,0,13,1.5,"4"]:
  var invalid=state.duplicate(true)
  invalid.stock.apple=qty
  check(not Ledger.valid(invalid),"invalid free stock "+str(qty))

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 catalog()
 opening()
 buying_and_repeats()
 resumption()
 campaign()
 validation()
 print("Stall ledger tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)
