extends "res://tools/lights_visits_test.gd"

const F=preload("res://scripts/features/lights/shopfront.gd")

func open_front(sim):
 h=Desk.new()
 h.ui=NullCanvas.new()
 h.open(sim,"shopfront",F)
 h.game.draw(h)
 return h.game

func hit(op,v=null):
 var f=h.game
 f.draw(h)
 for b in f.hot:
  if b[1]!=op or b[2]!=v:continue
  check(Rect2(0,0,1000,450).encloses(b[0]),"button in view "+op)
  var p=b[0].get_center()
  click(p.x,p.y)
  return true
 check(false,"button missing "+str([op,v,f.mode]))
 return false

func play_all():
 for i in 10:
  var sim=fresh()
  var s=sim.s
  var f=open_front(sim)
  check(f.mode==0 and sim.valid(s),"empty shop directory")
  var cash=s.cash
  hit("shop",i)
  check(f.mode==-1 and s.cash==cash,"quote only")
  hit("open")
  var a=f.store
  var d=f.branch
  check(f.mode==1 and s.cash==cash-F.SHOPS[i][2] and a.stock==8,"shop starts with stock")
  for p in 4:
   hit("choose",p)
   cash=s.cash
   hit("order",3)
   check(s.cash==cash-3*F.goods(i,p)[1] and F.stock(a,d,p)==(11 if not p else 3),"buy")
   hit("slot",1)
   check(d.shelf[1]==p and F.valid(h.data,s),"swap or place")
   hit("price",2)
   check(F.retail(a,d,i,p)==F.goods(i,p)[2]+4,"price")
  valid(sim,"before first customer")
  hit("tab",2)
  var before=s.duplicate(true)
  hit("pay",0)
  check(s==before,"no sale or pass without an item")
  var c=f.visitor
  var start=s.time
  var n=c.limit
  var margin=0
  var elapsed=0
  for j in n:
   c=f.visitor
   var p=c.item
   var count=F.stock(a,d,p)
   var gift=c.gift
   var total=mini(c.budget,F.retail(a,d,i,p))+3*int(gift)
   var prev=s.duplicate(true)
   check(F.resolve(sim,i,c,(p+1)%4,gift)!="" and prev==s,"wrong item")
   if not p in d.shelf:
    check(F.resolve(sim,i,c,p,gift)!="" and prev==s,"not displayed")
    hit("tab",1)
    hit("choose",p)
    hit("slot",0)
    hit("tab",2)
   cash=s.cash
   if j==0:
    var pt=Vector2(117+160*d.shelf.find(p),240)
    h.event("down",pt)
    h.event("cancel",Vector2.ZERO)
    check(not f.moving and s==prev,"interrupted drag")
    h.event("down",pt)
    h.event("move",Vector2(460,210))
    f.draw(h)
    h.event("up",Vector2(650+205*int(gift),319))
    f.draw(h)
   else:
    hit("pick",p)
    hit("pay",int(gift))
   elapsed+=15 if gift else 10
   margin+=total-F.goods(i,p)[1]
   check(F.stock(a,d,p)==count-1 and s.cash==cash+total and s.time==start+elapsed,"sell at agreed price")
   check(a.profit==margin and a.sold==j+1 and a.day==s.day and s.met.has(str(c.who)),"profit, totals, friendship")
   valid(sim,"after order")
   prev=s.duplicate(true)
   check(F.resolve(sim,i,c,p,gift)!="" and prev==s,"no replay")
   var next=f.visitor
   f=open_front(sim)
   hit("tab",2)
   check(f.visitor==next and f.shop==i,"same visitor after reopen")
  check(f.visitor.is_empty() and d.sales.size()==n and s.pay==margin,"all orders")
  hit("tab",3)
  var desk=Desk.new()
  desk.open(sim,"business",F.B)
  cash=s.cash
  desk.game.serve(desk)
  check(s.cash==cash and desk.game.current(desk).sold==n,"same day sales locked")
  sim.sleep_at(3)
  check(s.day>a.day and F.customer(s,i).index==0,"new customers tomorrow")
  desk.game.serve(desk)
  check(a.day==s.day and F.customer(s,i).is_empty(),"ordinary sales lock counter")
  valid(sim,"joined books")

func payroll():
 var sim=fresh()
 var s=sim.s
 var old=Desk.new()
 old.open(sim,"business",F.B)
 old.game.launch(old)
 var a=old.game.current(old)
 old.game.tool=2
 old.game.change(old,1)
 old.game.tool=3
 old.game.change(old,0)
 check(a.staff==1 and a.ad and F.read(s).is_empty(),"old shop and no new state")
 var f=open_front(sim)
 check(f.mode==1 and f.store==a,"existing store")
 var d=f.branch
 var cash=s.cash
 var c=F.customer(s,0)
 check(c.limit==6 and F.overhead(s,0)==24,"ads and expert")
 check(F.resolve(sim,0,c,0,false)=="" and not a.ad and F.overhead(s,0)==0,"fees once")
 check(d.sales[0][4]==24 and s.cash==cash+d.sales[0][3]-12 and a.profit==d.sales[0][3]-29,"wages and prepaid ad")
 c=F.customer(s,0)
 check(c.limit==6 and c.index==1,"queue survives advertising")
 var amount=s.cash
 check(F.resolve(sim,0,c,-1,false)=="" and s.cash==amount and d.served==2 and a.sold==1,"pass")
 a.delegate=true
 sim.sleep_at(3)
 check(a.day==s.day and F.customer(s,0).is_empty(),"delegate")
 valid(sim,"delegate")
 a.delegate=false
 sim.sleep_at(3)
 for j in 6:
  c=F.customer(s,0)
  if c.is_empty():break
  F.resolve(sim,0,c,-1,false)
 check(F.customer(s,0).is_empty(),"out of visitors")
 valid(sim,"skipped day")

func guards():
 var sim=fresh()
 var s=sim.s
 var f=open_front(sim)
 s.cash=0
 hit("shop",0)
 hit("open")
 check(f.mode==-1 and F.stores(s).is_empty(),"founding cost")
 s.cash=125
 hit("open")
 var prev=s.duplicate(true)
 check(F.order(sim,0,1,1)!="" and prev==s,"cannot buy")
 var c=F.customer(s,0)
 for k in [-2,4,8.2,"x"]:
  check(F.order(sim,0,k,3)!="" and F.resolve(sim,0,c,k,false)!="" and s==prev,"invalid product id")
 s.cash=500
 check(F.order(sim,0,0,2)!="" and F.order(sim,0,3,-1)!="","invalid quantity")
 for i in 4:check(F.order(sim,0,0,3)=="","fill shelf")
 check(F.order(sim,0,0,1)!="" and f.store.stock==20,"capacity")
 s.energy=0
 check(F.resolve(sim,0,c,0,true)!="","energy")
 s.energy=90
 sim.advance(1435-s.time)
 check(F.resolve(sim,0,c,0,true)!="" and F.resolve(sim,0,c,-1,false)!="","almost midnight")
 valid(sim,"night")
 var d=h.data
 check(not F.valid({"10":d["0"]},s),"no unowned brands")
 for key in d["0"]:
  var v=d.duplicate(true)
  v["0"].erase(key)
  check(not F.valid(v,s),"missing "+key)
  for bad in [null,"unknown",{},-3,99.1]:
   v["0"][key]=bad
   check(not F.valid(v,s),"invalid "+key)
 for pair in [["stock",[1,2,31]],["price",[0,0,3]],["shelf",[0,1,1]],["sales",[[1,0,2,0,0,false]]]]:
  var v=d.duplicate(true)
  v["0"][pair[0]]=pair[1]
  check(not F.valid(v,s),"malformed "+pair[0])

func signboard():
 var sim=fresh()
 var f=open_front(sim)
 hit("shop",3)
 hit("open")
 var cash=sim.s.cash
 for i in F.SIGNS.size():
  hit("tab",4)
  hit("mark",i)
  hit("color",i%4)
  check(sim.s.cash==cash,"free preview")
  hit("sign")
  if i>0:cash-=15
  check(f.branch.mark==i and f.store.style==i%4 and sim.s.cash==cash,"apply sign")
  valid(sim,"new brand")
 f=open_front(sim)
 check(f.branch.mark==5 and f.shop==3 and f.store.style==1,"keep shop name")
 hit("tab",4)
 hit("color",3)
 hit("tab",1)
 check(f.store.style==1 and sim.s.cash==cash,"discard preview")
 var n=F.customer(sim.s,3).limit
 hit("choose",1)
 hit("price",-1)
 check(F.customer(sim.s,3).limit==n,"out of stock discount")
 hit("order",1)
 check(F.customer(sim.s,3).limit==n+1,"deal attracts a visitor")
 hit("choose",3)
 hit("slot",1)
 check(F.customer(sim.s,3).limit==n,"hidden offer")
 hit("tab",4)
 hit("color",2)
 sim.s.cash=0
 hit("sign")
 check(f.mode==4 and f.store.style==1,"new style needs funds")

func resume_sales():
 var sim=fresh()
 open_front(sim)
 hit("shop",0)
 hit("open")
 sim.s=JSON.parse_string(JSON.stringify(sim.s))
 var f=open_front(sim)
 hit("choose",0)
 hit("slot",1)
 check(f.branch.shelf[0]==1 and f.branch.shelf[1]==0 and sim.valid(sim.s),"swap existing display after reload")
 sim.s=JSON.parse_string(JSON.stringify(sim.s))
 var c=F.customer(sim.s,0)
 check(F.resolve(sim,0,c,0,c.gift)=="" and sim.valid(sim.s),"sell an item from a saved shelf")
 f=open_front(sim)
 f.branch.shelf=[0.0,0,2]
 check(not F.valid(h.data,sim.s),"duplicate display ID even with mixed JSON numbers")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 play_all()
 resume_sales()
 payroll()
 guards()
 signboard()
 print("Shop Counter: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)
