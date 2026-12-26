extends RefCounted
const Ledger=preload("res://scripts/features/stall_ledger.gd")
const LIMIT=3
const MINUTES=20
const ENERGY=3
const FEE=6
const TIP=3
const XP=10
const PHASES=["pack","travel","reply"]
static var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/deliveries.json"))
var rows=catalog
var ledger
func _init(shop):
 ledger=shop

static func valid(d):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if not d.get("record") is Dictionary or not d.get("pending") is Dictionary:return false
 if not d.get("seen","") is String:return false
 for k in ["day","count","total"]:
  if not Ledger.natural(d.get(k)):return false
 if d.count>LIMIT or d.count>d.total:return false
 var visits=0
 for r in d.record.values():
  if not r is Dictionary or not r.get("retry") is bool or not r.get("clean") is bool:return false
  for key in ["day","visits","reviews"]:
   if not Ledger.natural(r.get(key)):return false
  if r.visits==0:return false
  visits+=r.visits
 if d.total!=visits:return false
 var p=d.pending
 if p.is_empty():return true
 if p.get("language","cn") not in ["en","cn","audio"]:return false
 if not p.get("id") is String or not catalog.has(p.id) or p.get("phase") not in PHASES or not p.get("clean") is bool:return false
 if p.phase!="pack":
  for k in ["cost","spent","price"]:
   if not Ledger.natural(p.get(k)):return false
  if p.cost<p.spent or p.price<=p.cost:return false
 return true

func read(sim):return sim.s.extensions.get("deliveries",{})
func state(sim):
 var d=sim.extension_state("deliveries")
 if d.is_empty():d.merge({"record":{},"pending":{},"day":0,"count":0,"total":0,"seen":""})
 return d
func pending(sim):return read(sim).get("pending",{})
func records(sim):return read(sim).get("record",{})
func count(sim):
 var d=read(sim)
 return int(d.count) if d.get("day",0)==sim.s.day else 0
func unlocked(sim):return ledger.is_open(sim)
func active(sim):return not pending(sim).is_empty()
func next(sim):
 if not unlocked(sim):return ""
 if active(sim):return pending(sim).id
 if count(sim)>=LIMIT:return ""
 var best=""
 var least=INF
 var completed=records(sim)
 for id in rows:
  var n=completed.get(id,{}).get("visits",0)
  if n<least:
   best=id
   least=n
   if n==0:break
 return best
func unread(sim):
 var id=next(sim)
 return id!="" and not active(sim) and id!=read(sim).get("seen","")
func view(sim):
 var id=next(sim)
 if id!="" and unread(sim):
  state(sim).seen=id
  sim.save()
func target(sim):
 if not active(sim) or pending(sim).phase=="pack":return "station"
 return rows[pending(sim).id].place

# Reserve the remaining starter set and any goods on a current counter ticket.
# A wholesale top-up goes straight into this bag, never into the family pantry.
func quote(sim,id):
 if id=="" or id!=next(sim) or (active(sim) and pending(sim).phase!="pack"):return {}
 var s=ledger.read(sim)
 var hold={}
 for first in Ledger.START:
  if not s.record.has(first):
   for k in ledger.orders[first].basket:
    if k in s.free:hold[k]=1
 var current=ledger.pending(sim).get("id","")
 if ledger.orders.has(current):
  for k in ledger.orders[current].basket:
   hold[k]=maxi(hold.get(k,0),int(ledger.orders[current].basket[k]))
 var basket=rows[id].basket
 var take={}
 var gifts=[]
 var buy={}
 for k in basket:
  var stock=maxi(0,int(s.stock[k])-hold.get(k,0))
  var n=mini(int(basket[k]),stock)
  if n>0:
   take[k]=n
   if k in s.free and hold.get(k,0)==0:gifts.append(k)
  if n<basket[k]:buy[k]=int(basket[k])-n
 var cost=ledger.total(basket,true)
 for key in gifts:cost-=Ledger.GOODS[key][2]
 return {"id":id,"take":take,"buy":buy,"gifts":gifts,"spent":ledger.total(buy,true),
  "cost":cost,"price":ledger.total(basket),"revision":int(s.revision)}
func reason(sim,plan):
 if plan.is_empty():return "Check the order again."
 if plan.spent>sim.s.cash:return "Short $%d. Visit the bank."%(plan.spent-sim.s.cash)
 if int(sim.s.time)+MINUTES>1439:return "Too late. Come back tomorrow."
 if sim.s.energy<ENERGY:return "Low energy. Eat or rest first."
 return ""
func start(sim,plan):
 if plan.is_empty() or plan!=quote(sim,plan.id) or reason(sim,plan)!="":return false
 var d=state(sim)
 if d.pending.is_empty():d.pending={"id":plan.id,"phase":"pack","clean":true}
 return true
func seal(sim,plan):
 var p=pending(sim)
 if plan.is_empty() or p.get("phase")!="pack" or p.id!=plan.id:return false
 if plan!=quote(sim,p.id) or reason(sim,plan)!="" or not sim.pay(plan.spent):return false
 var s=ledger.read(sim)
 for key in plan.take:s.stock[key]-=plan.take[key]
 for key in plan.gifts:s.free.erase(key)
 s.revision+=1
 ledger.journal(sim).bought+=plan.spent
 for k in ["cost","price","spent"]:p[k]=plan[k]
 p.phase="travel"
 sim.advance(MINUTES,ENERGY)
 return true
func drop(sim,id,place):
 var p=pending(sim)
 if p.get("phase")!="travel" or p.id!=id or rows[id].place!=place:return false
 p.phase="reply"
 return true
func deliver(sim,id,place,serial):
 var p=pending(sim)
 if p.get("phase")!="reply" or p.id!=id or rows[id].place!=place:return {}
 var d=read(sim)
 if d.total!=serial or count(sim)>=LIMIT:return {}
 var row=rows[id]
 var person=int(row.who)
 var previous=d.record.get(id,{})
 var tip=TIP if p.clean else 0
 var cash=p.price+FEE+tip
 var today=ledger.journal(sim)
 today.sales+=p.price+FEE
 today.cost+=p.cost
 today.tips+=tip
 today.delivered=today.get("delivered",0)+1
 today.perfect_drops=today.get("perfect_drops",0)+int(p.clean)
 d.record[id]={"visits":previous.get("visits",0)+1,"reviews":previous.get("reviews",0),
  "day":sim.s.day,"clean":p.clean,"retry":not p.clean}
 d.count=count(sim)+1
 d.day=sim.s.day
 d.total+=1
 d.seen=""
 d.pending={}
 sim.s.cash+=cash
 sim.s.xp+=XP
 sim.reward(16,1)
 sim.reward(person,2)
 sim.event("Ruby and I delivered a snack bag to "+sim.PEOPLE[person]+" at "+sim.EN[sim.KEY.find(place)]+".")
 return {"id":id,"clean":p.clean,"first":previous.is_empty(),"price":p.price,"cost":p.cost,
  "fee":FEE,"tip":tip,"cash":cash,"total":d.total}
func review(sim,id,clean):
 if not records(sim).has(id):return false
 var record=records(sim)[id]
 record.reviews+=1
 record.retry=not clean
 return true
