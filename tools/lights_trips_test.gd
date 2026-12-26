extends "res://tools/lights_family_test.gd"
const Realty=preload("res://scripts/features/lights/parcels.gd")
const Trips=preload("res://scripts/features/lights/trips.gd")

func press(key,n=null):
 for b in h.game.hot:
  if b[1]==key and b[2]==n:
   var p=b[0].get_center()
   check(Rect2(0,0,1000,450).encloses(b[0]),"hit inside frame "+key)
   tap(p.x,p.y)
   check(h.game.valid(h.data,sim.s),"module valid after "+key)
   check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"save valid after "+key)
   return true
 return check(false,"missing "+str([key,n,h.data]))

func enter(key):
 h.open(sim,key,Realty if key=="parcels" else Trips)
 h.game.draw(h)
 check(sim.valid(sim.s),"entry "+key)

func fresh(key):
 sim=Life.new(false)
 h.ui=NullCanvas.new()
 check(sim.choose_start("solo"),"solo")
 enter(key)

func restart():
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 if not check(sim.valid(copy),"cold restart"):return
 sim.s=copy
 sim.careers.s=copy
 enter(h.key)

func no_effect(op,v):
 var snapshot=JSON.stringify(sim.s)
 h.game.act(h,op,v)
 check(JSON.stringify(sim.s)==snapshot,"must not settle "+str([op,v]))

func parcels():
 fresh("parcels")
 press("open",0)
 sim.s.cash=0
 no_effect("buy",0)
 sim.s.cash=10000
 sim.s.time=1420
 no_effect("buy",0)
 sim.s.time=480
 var quote=h.game.quote(1,0)
 press("buy",0)
 check(sim.s.cash==10000-quote,"asking price")
 no_effect("buy",0)
 no_effect("sell",0)
 press("ask_sell",0)
 press("cancel_sell")
 no_effect("sell",0)
 press("ask_sell",0)
 press("sell",0)
 check(sim.s.cash<10000 and h.data.sales==1,"same day loss")
 no_effect("sell",0)
 for i in 3:
  press("open",i)
  press("buy",i)
  press("preview",i)
  press("cancel")
  no_effect("reno",i)
  var p=h.game.tenant
  press("tenant",i)
  press("lease",i)
  check(h.data.homes[i].tenant==1-p,"tenant chosen")
  no_effect("collect",i)
  no_effect("lease",i)
  press("close")
 var before=sim.s.cash
 day()
 restart()
 var total=0
 for i in 3:
  press("open",i)
  no_effect("preview",i)
  press("collect",i)
  no_effect("collect",i)
  total+=Realty.HOMES[i].rent
  for j in 2:
   press("preview",i)
   press("reno",i)
   check(h.data.homes[i].tier==j+1,"tier and renovation cost")
   before-=Realty.HOMES[i].reno
  no_effect("reno",i)
  press("close")
 check(h.data.earned==total and sim.s.cash==before+total,"base rent")
 check(not sim.housed() and not sim.s.extensions.lights.has("build"),"main residence unchanged")
 sim.s.day+=10
 sim.s.time=480
 restart()
 var city=sim.s.extensions.lights.parcels
 before=sim.s.cash
 var revenue=0
 for i in 3:
  press("open",i)
  press("collect",i)
  no_effect("collect",i)
  revenue+=7*(Realty.HOMES[i].rent+2*Realty.HOMES[i].step)
  press("close")
 check(sim.s.cash==before+revenue and sim.s.pay>=revenue and city.earned==total+revenue,"seven-day cap")
 restart()
 press("open",1)
 press("ask_sell",1)
 no_effect("sell",2)
 var amount=h.game.resale_offer(h.data.homes[1],sim.s.day,1)
 before=sim.s.cash
 press("sell",1)
 check(sim.s.cash==before+amount and not h.data.homes[1].own,"resale")
 for k in ["tier","bought","paid","own","tenant","rent"]:
  var bad=h.data.duplicate(true)
  bad.homes[1][k]=1
  check(not Realty.valid(bad,sim.s),"vacant "+k)
 for day_id in range(1,60):
  for i in 3:
   var offer=h.game.resale_offer({"bought":day_id,"tier":0},day_id,i)
   check(offer<h.game.quote(day_id,i) and absi(h.game.market_pct(day_id,i))<=12,"market bounds")
 check(Realty.valid({},sim.s),"old save")

func journey(dst,i,j,restore):
 var cash=sim.s.cash
 var time=sim.s.time
 var n=h.data.tr
 press("go",dst)
 no_effect("go",dst)
 press("bag",3)
 press("bag",0)
 no_effect("sec",0)
 if restore:restart()
 press("bag",0)
 check(h.data.b.is_empty(),"unpack after restart")
 var favorite=Trips.DEST[dst].fav
 press("bag",favorite)
 press("bag",(favorite+1)%3)
 no_effect("bag",(favorite+2)%3)
 press("sec",0)
 no_effect("fly",0)
 press("seat",0)
 press("back_sec",0)
 check(h.data.st==-1,"return clears seat")
 press("sec",0)
 press("seat",j)
 if restore:restart()
 press("fly",0)
 no_effect("fly",0)
 press("s1",i)
 no_effect("s2",j)
 press("stop",2)
 check(h.data.step==0,"out of order")
 press("stop",0)
 if restore:restart()
 check(h.data.step==1,"continue at checkpoint")
 press("stop",1)
 press("stop",2)
 if restore:
  var remaining=sim.s.cash
  sim.s.cash=0
  no_effect("s2",0)
  sim.s.cash=remaining
 press("s2",j)
 no_effect("s2",j)
 check(h.data.tr==n+1 and h.data.sp[dst]==1 and h.data.m.size()==mini(6,n+1),"stamp and album")
 check(sim.s.cash==cash-Trips.DEST[dst].fee-Trips.S2[dst][j][2] and sim.s.time==time+50,"flight and two stops")
 if restore:restart()
 press("book",0)
 if n:
  press("page",1)
  press("page",-1)
 press("home",0)
 check(h.data.p==0 and h.data.b.is_empty() and h.data.d==-1,"home")

func flying():
 enter("trips")
 var time=sim.s.time
 sim.s.time=1390
 no_effect("go",0)
 sim.s.time=time
 for destination in 3:
  for first in 3:
   for second in 3:
    journey(destination,first,second,first==0 and second==0)
    if failures:return
    check(h.data.rc==mini(2,second+1),"daily reward cap")
   day()
   restart()
 check(h.data.tr==27 and h.data.m.size()==6 and h.data.sp==[1,1,1],"all stamps and itinerary choices")
 for key in h.data:
  var bad=h.data.duplicate(true)
  bad[key]=null
  check(not Trips.valid(bad,sim.s),"malformed "+key)
 var bad=h.data.duplicate(true)
 bad.m[0][4]=bad.m[0][3]
 check(not Trips.valid(bad,sim.s),"duplicate bag")
 bad=h.data.duplicate(true)
 bad.step=1
 check(not Trips.valid(bad,sim.s),"checkpoint outside activity")
 bad=h.data.duplicate(true)
 bad.rd=sim.s.day+1
 check(not Trips.valid(bad,sim.s),"future reward")
 press("go",2)
 press("bag",2)
 sim.s.day+=120
 check(Legacy.inherit_home(sim),"handover")
 restart()
 check(h.data.p==1 and h.data.b==[2] and h.data.tr==27,"ticket and travel memories inherited")
 enter("parcels")
 check(h.data.homes[0].own and h.data.homes[2].own and h.data.homes[0].tier==2,"cottages inherited")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 parcels()
 if not failures:flying()
 print("Bay Realty and Sky Tickets: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
