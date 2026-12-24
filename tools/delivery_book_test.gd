extends SceneTree

# All sessions are in memory. Read the actual town catalog and use the same
# account, per-day journal and stock as the counter, without loading main.tscn.
const Life=preload("res://scripts/life.gd")
const Ledger=preload("res://scripts/features/stall_ledger.gd")
const Book=preload("res://scripts/features/delivery_book.gd")
const FIRST="school_snack"
const BUY={"apple":2,"banana":2,"bread":3,"milk":3,"juice":4,"cake":4}
const SELL={"apple":5,"banana":4,"bread":7,"milk":6,"juice":8,"cake":10}
var checks=0
var errors=0

func check(ok,why):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",why)

func total(basket,prices):
 var value=0
 for k in basket:value+=prices[k]*int(basket[k])
 return value

func reload_extensions(sim,label):
 var saved=JSON.parse_string(JSON.stringify(sim.s.extensions))
 check(Book.valid(saved.deliveries) and Ledger.valid(saved.stall),"serialized "+label)
 sim.s.extensions=saved
 check(sim.valid(sim.s),"life load "+label)

func counter(shop,sim,id):
 if not shop.begin(sim) or shop.pending(sim).id!=id:return {}
 shop.pending(sim).phase="cash"
 var due=total(shop.orders[id].basket,SELL)
 return shop.settle(sim,id,int(shop.read(sim).sold),10*(int(due/10)+1)-due)

func opening():
 var sim=Life.new(false)
 var shop=Ledger.new()
 var book=Book.new(shop)
 var legacy=sim.s.duplicate(true)
 legacy.erase("extensions")
 check(sim.valid(legacy) and Book.valid({}),"pre-extension save")
 var before=sim.s.duplicate(true)
 book.view(sim)
 check(not book.unlocked(sim) and not book.unread(sim) and book.next(sim)=="","locked inbox")
 check(book.quote(sim,FIRST).is_empty() and not book.review(sim,FIRST,true),"no pre-opening actions")
 check(before==sim.s,"locked inbox read only")
 check(shop.create(sim),"open shop")
 sim.s.extensions["other"]={"counter":9}
 before=sim.s.duplicate(true)
 check(book.next(sim)==FIRST and book.unread(sim) and not book.active(sim),"first message")
 check(book.quote(sim,"home_toast").is_empty() and book.quote(sim,"").is_empty(),"no skipping")
 var plan=book.quote(sim,FIRST)
 check(plan.take=={"milk":1,"banana":1} and plan.buy.is_empty() and plan.gifts.size()==2,"leftover free pair")
 check(plan.cost==0 and plan.spent==0 and plan.price==10,"opening price")
 check(before==sim.s and not sim.s.extensions.has("deliveries"),"previews do not mutate save")
 book.view(sim)
 check(not book.unread(sim) and book.read(sim).seen==FIRST,"read receipt")
 before=sim.s.duplicate(true)
 check(not book.seal(sim,plan) and not book.drop(sim,FIRST,"school"),"cannot skip pack")
 check(book.deliver(sim,FIRST,"school",0).is_empty() and sim.s==before,"no premature payout")
 var forged=plan.duplicate(true)
 forged.price+=5
 check(not book.start(sim,forged) and sim.s==before,"tampered price")
 check(book.start(sim,plan) and book.target(sim)=="station" and book.pending(sim).phase=="pack","accept")
 check(sim.s.cash==500 and shop.read(sim).free.size()==6 and shop.read(sim).days.is_empty(),"accept has no cost")
 reload_extensions(sim,"packing")
 var stale=shop.quote(sim,{"apple":1})
 check(book.seal(sim,plan),"seal first bag")
 check(shop.read(sim).free.size()==4 and shop.shortage(sim,true).is_empty(),"starter stock retained")
 check(sim.s.time==500 and sim.s.energy==89 and sim.s.cash==500 and sim.s.xp==0,"only pack time and energy")
 check(book.target(sim)=="school" and book.pending(sim).phase=="travel","school route")
 before=sim.s.duplicate(true)
 check(not shop.purchase(sim,stale) and not book.seal(sim,plan),"seal expires both quotes")
 check(book.quote(sim,FIRST).is_empty() and not book.start(sim,plan),"no repack")
 check(not book.drop(sim,FIRST,"home") and not book.drop(sim,"home_toast","school"),"check place and order")
 check(book.deliver(sim,FIRST,"school",0).is_empty() and sim.s==before,"no skipping drop")
 reload_extensions(sim,"on the road")
 check(book.drop(sim,FIRST,"school") and book.pending(sim).phase=="reply","ready to speak")
 reload_extensions(sim,"reply")
 before=sim.s.duplicate(true)
 check(not book.drop(sim,FIRST,"school") and book.target(sim)=="school","no second drop")
 check(book.deliver(sim,FIRST,"home",0).is_empty() and book.deliver(sim,FIRST,"school",1).is_empty(),"stale checkout")
 check(book.deliver(sim,"home_toast","school",0).is_empty() and sim.s==before,"wrong receipt has no effect")
 var r=book.deliver(sim,FIRST,"school",0)
 check(r.first and r.price==10 and r.fee==6 and r.tip==3 and r.cash==19 and r.cost==0,"first receipt")
 check(sim.s.cash==519 and sim.s.xp==10 and sim.greet(16)==1 and sim.greet(7)==2,"payment and social rewards")
 check(book.count(sim)==1 and shop.left(sim)==3 and shop.read(sim).stars==0,"separate quotas")
 check(book.unread(sim) and not book.active(sim) and sim.s.extensions.other.counter==9,"next notification")
 var d=shop.today(sim)
 check(d.delivered==1 and d.perfect_drops==1 and d.sales==16 and d.tips==3 and d.cost==0,"journal entry")
 for id in Ledger.START:
  var sale=counter(shop,sim,id)
  check(sale.get("cost")==0 and sale.get("tip")==2,"free counter ticket "+id)
 check(shop.left(sim)==0 and book.next(sim)!="" and book.count(sim)==1,"delivery remains open")
 check(shop.read(sim).free.is_empty() and sim.s.cash==555 and d.sold==3 and d.delivered==1,"all six gifts used once")

func reserved_stock():
 var sim=Life.new(false)
 var shop=Ledger.new()
 var book=Book.new(shop)
 shop.create(sim)
 for id in Ledger.START:check(not counter(shop,sim,id).is_empty(),"setup "+id)
 check(sim.sleep_at(3),"day two")
 var old=book.quote(sim,FIRST)
 check(shop.begin(sim) and shop.pending(sim).id=="ivy_jog","counter claims banana")
 var before=sim.s.duplicate(true)
 check(not book.start(sim,old) and sim.s==before,"counter order changes available stock")
 var plan=book.quote(sim,FIRST)
 check(plan.take=={"milk":1} and plan.buy=={"banana":1} and plan.cost==2 and plan.spent==2,"counter has priority")
 check(book.start(sim,plan),"start pending delivery")
 book.pending(sim).clean=false
 check(shop.purchase(sim,shop.quote(sim,{"banana":1})),"pay for a second banana")
 before=sim.s.duplicate(true)
 check(not book.seal(sim,plan) and sim.s==before,"stale automatic purchase blocked")
 plan=book.quote(sim,FIRST)
 check(plan.buy=={} and plan.spent==0 and plan.cost==2 and plan.gifts==["milk"],"use the paid unit")
 check(book.start(sim,plan) and not book.pending(sim).clean,"resume keeps hint")
 check(book.seal(sim,plan) and shop.read(sim).stock.banana==1 and "banana" in shop.read(sim).free,"free banana still reserved")
 var sale=counter(shop,sim,"ivy_jog")
 check(sale.get("cost")==0 and shop.read(sim).stock.banana==0,"counter consumes free unit")
 check(book.drop(sim,FIRST,"school"),"handoff after sale")
 var receipt=book.deliver(sim,FIRST,"school",0)
 check(receipt.get("tip")==0 and receipt.get("cost")==2 and book.records(sim)[FIRST].retry,"assistance follows ticket")
 var day=shop.today(sim)
 check(day.sales==20 and day.tips==2 and day.bought==2 and day.cost==2 and day.sold==1 and day.delivered==1,"combined daily journal")
 check(sim.s.cash==556 and sim.valid(sim.s),"free and paid units reconcile")

func midnight():
 var sim=Life.new(false)
 var shop=Ledger.new()
 var book=Book.new(shop)
 shop.create(sim)
 # Force a paid top-up without spending the bread promised to the counter.
 book.rows={"home_toast":book.rows.home_toast}
 var key="home_toast"
 var plan=book.quote(sim,key)
 check(plan.take.is_empty() and plan.spent==3 and plan.cost==3 and plan.price==7,"preserve starter loaf")
 for scenario in [[2,100,480.],[3,2,480.],[3,3,1420.]]:
  sim.s.cash=scenario[0]
  sim.s.energy=scenario[1]
  sim.s.time=scenario[2]
  var before=sim.s.duplicate(true)
  check(book.reason(sim,plan)!="" and not book.start(sim,plan) and before==sim.s,"blocked "+str(scenario))
 sim.s.time=1419.
 check(book.start(sim,plan),"last available minute")
 sim.s.cash=2
 var before=sim.s.duplicate(true)
 check(not book.seal(sim,plan) and sim.s==before,"recheck cash")
 sim.s.cash=3
 var fake=plan.duplicate(true)
 fake.spent=0
 before=sim.s.duplicate(true)
 check(not book.seal(sim,fake) and sim.s==before,"reject edited spending")
 check(book.seal(sim,plan) and sim.s.cash==0 and sim.s.energy==0 and sim.s.time==1439,"last energy and exact payment")
 check(shop.today(sim).bought==3 and shop.today(sim).cost==0 and shop.today(sim).sales==0,"spending before delivery")
 book.pending(sim).clean=false
 check(sim.sleep_at(3) and book.next(sim)==key and not book.unread(sim),"carry across midnight")
 reload_extensions(sim,"next morning")
 check(book.target(sim)=="home" and book.drop(sim,key,"home"),"continue at destination")
 check(sim.sleep_at(3) and book.pending(sim).phase=="reply","resume reply next day")
 var r=book.deliver(sim,key,"home",0)
 check(r.get("cash")==13 and sim.s.cash==13 and book.count(sim)==1 and sim.s.day==3,"recognize on delivery")
 var day=shop.today(sim)
 check(day.bought==0 and day.cost==3 and day.sales==13 and day.tips==0 and day.perfect_drops==0,"cost and revenue today")
 check(shop.read(sim).days.size()==2 and shop.read(sim).days.back().bought==3,"skip days with no transactions")
 check(shop.shortage(sim,true).is_empty() and sim.s.cart.is_empty() and sim.s.food.is_empty(),"no pantry or starter impact")

func campaign():
 var sim=Life.new(false)
 sim.s.rent=90
 var shop=Ledger.new()
 var book=Book.new(shop)
 shop.create(sim)
 var keys=book.rows.keys()
 check(keys.size()>=30 and keys.front()==FIRST,"catalog opens at school")
 var sales=0
 var tips=0
 var spent=0
 var perfect=0
 for serial in range(keys.size()+1):
  if serial>0 and serial%3==0:
   var closed=sim.s.duplicate(true)
   check(book.count(sim)==3 and book.next(sim)=="" and not book.unread(sim),"daily delivery cap")
   check(book.quote(sim,FIRST).is_empty() and sim.s==closed,"closed inbox")
   var today=shop.today(sim)
   check(today.delivered==3 and today.perfect_drops==perfect and today.sold==0,"daily deliveries")
   check(shop.left(sim)==3 and shop.shortage(sim,true).is_empty(),"counter untouched")
   check(sim.sleep_at(1) and book.count(sim)==0 and book.unread(sim),"fresh quota")
   perfect=0
   reload_extensions(sim,"new day "+str(sim.s.day))
  var id=book.next(sim)
  check(id==keys[serial%keys.size()] and book.unread(sim),"least-visited selection "+str(serial))
  if id=="":return
  var row=book.rows[id]
  var person=int(row.who)
  var bond=sim.greet(person)
  var time=sim.s.time
  var energy=sim.s.energy
  var price=total(row.basket,SELL)
  # In this campaign all counter gifts stay reserved. The first delivery
  # consumes both other gifts, so every later unit is paid at wholesale.
  var cost=0 if serial==0 else total(row.basket,BUY)
  var plan=book.quote(sim,id)
  check(plan.get("cost")==cost and plan.get("price")==price and plan.get("spent")==cost,"quote "+id)
  if plan.is_empty():return
  book.view(sim)
  check(not book.unread(sim) and book.start(sim,plan),"read and accept "+id)
  if not book.active(sim):return
  var clean=serial%4!=0
  book.pending(sim).clean=clean
  check(book.seal(sim,plan),"pack "+id)
  spent+=cost
  check(sim.s.cash==500+sales+tips-spent and sim.s.xp==10*serial,"cash before handoff "+id)
  check(book.target(sim)==row.place and book.drop(sim,id,row.place),"correct destination "+id)
  if serial==keys.size():
   var before=sim.s.duplicate(true)
   check(book.deliver(sim,id,row.place,0).is_empty() and sim.s==before,"same order ID, obsolete serial")
  var r=book.deliver(sim,id,row.place,serial)
  check(r.get("id")==id and r.get("total")==serial+1,"receipt "+id)
  if r.is_empty():return
  var first=serial<keys.size()
  var tip=3 if clean else 0
  perfect+=int(clean)
  sales+=price+6
  tips+=tip
  check(r.first==first and r.tip==tip and r.fee==6 and r.cash==price+6+tip,"fees "+id)
  check(sim.s.cash==500+sales+tips-spent and sim.s.xp==(serial+1)*10,"cumulative earnings "+id)
  check(sim.greet(16)==serial+1 and sim.greet(person)==bond+2,"relationships "+id)
  check(sim.s.time==time+20 and sim.s.energy==energy-3,"one time and energy charge "+id)
  check(book.count(sim)==serial%3+1 and not book.active(sim),"counter after "+id)
  var rec=book.records(sim)[id]
  check(rec.day==sim.s.day and rec.clean==clean and rec.retry!=clean,"stamp "+id)
  check(rec.visits==(1 if first else 2) and rec.reviews==(0 if first else 2),"visit and practice counts "+id)
  var before=sim.s.duplicate(true)
  check(book.deliver(sim,id,row.place,serial).is_empty() and sim.s==before,"one payout "+id)
  if serial==0:
   check(not book.review(sim,keys[1],true) and sim.s==before,"no practicing unseen deliveries")
   for result in [false,true]:
    var stamp=before.extensions.deliveries.record[id]
    stamp.reviews+=1
    stamp.retry=not result
    check(book.review(sim,id,result) and sim.s==before,"practice changes only review fields")
 check(book.records(sim).size()==keys.size(),"full collection")
 check(shop.read(sim).days.size()==Ledger.HISTORY and shop.read(sim).days.back().day==sim.s.day-Ledger.HISTORY+1,"journal retention")
 for k in BUY:
  check(shop.read(sim).stock[k]==int(k not in ["milk","banana"]),"reserved after campaign "+k)
 check(shop.read(sim).sold==0 and shop.read(sim).stars==0 and shop.read(sim).free.size()==4,"shop tiers stay independent")
 reload_extensions(sim,"repeat order")

func validation():
 var sim=Life.new(false)
 var shop=Ledger.new()
 var book=Book.new(shop)
 shop.create(sim)
 var plan=book.quote(sim,FIRST)
 check(book.start(sim,plan) and book.seal(sim,plan),"save fixture")
 var state=book.read(sim)
 for pair in [["seen",false],["day",-1],["day",0.1],["count",1],["total",1],["record",[]],["pending",[]]]:
  var bad=state.duplicate(true)
  bad[pair[0]]=pair[1]
  check(not Book.valid(bad),"reject "+str(pair))
 for pair in [["id",""],["id","removed_route"],["phase","done"],["clean",0],["price",0],["cost",-1],["spent",1],["spent",null]]:
  var bad=state.duplicate(true)
  bad.pending[pair[0]]=pair[1]
  check(not Book.valid(bad),"reject pending "+str(pair))
 check(book.drop(sim,FIRST,"school") and not book.deliver(sim,FIRST,"school",0).is_empty(),"saved receipt")
 for pair in [["visits",0],["reviews",-1],["clean","yes"],["retry",null],["day",false]]:
  var bad=state.duplicate(true)
  bad.record[FIRST][pair[0]]=pair[1]
  check(not Book.valid(bad),"reject stamp "+str(pair))
 var excess=state.duplicate(true)
 excess.record[FIRST].visits=4
 excess.count=4
 excess.total=4
 check(not Book.valid(excess),"daily hard limit")
 var orphan=sim.s.duplicate(true)
 orphan.extensions.erase("stall")
 check(not sim.valid(orphan),"orphaned delivery history")
 for pair in [["delivered",-2],["delivered",0],["perfect_drops",1.5],["perfect_drops",2]]:
  var broken=sim.s.duplicate(true)
  broken.extensions.stall.days.front()[pair[0]]=pair[1]
  check(not sim.valid(broken),"reject day summary "+str(pair))
 var old=sim.s.duplicate(true)
 old.extensions.erase("deliveries")
 old.extensions.stall.days.front().erase("delivered")
 old.extensions.stall.days.front().erase("perfect_drops")
 check(sim.valid(old),"journal from before deliveries")
 check(Book.valid(state) and sim.valid(sim.s),"unmodified save accepted")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 opening()
 reserved_stock()
 midnight()
 campaign()
 validation()
 print("Delivery book tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)
