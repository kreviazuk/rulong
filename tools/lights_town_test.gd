extends SceneTree

const Desk=preload("res://scripts/features/lights/desk.gd")
const Business=preload("res://scripts/features/lights/business.gd")
const Town=preload("res://scripts/features/lights/town.gd")
var h=Desk.new()
var checks=0
var failures=0

# Exercise all draw branches headlessly, without requiring graphics.
class Surface:
 func draw_rect(_a,_b):pass
 func draw_style_box(_a,_b):pass
 func draw_circle(_a,_b,_c,_d,_e,_f):pass
 func draw_colored_polygon(_a,_b):pass
 func draw_line(_a,_b,_c,_d,_e):pass
 func draw_string(_a,_b,_c,_d,_e,_f,_g):pass
 func draw_texture_rect_region(_a,_b,_c):pass

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",label)

func press(p):
 h.event("down",p)
 h.event("up",p)

func tap(x,y):
 press(Vector2(x,y))

func show():
 h.game.draw(h)

func fresh(key,script):
 var sim=load("res://scripts/life.gd").new(false)
 sim.choose_start("solo")
 h.open(sim,key,script)
 show()
 return sim.s

func day(n):
 h.s.day=n
 h.s.time=480.
 h.s.energy=95

func copy(d):
 return JSON.parse_string(JSON.stringify(d))

func jobs():
 var s=fresh("business",Business)
 var f=h.game
 check(Business.valid({},s) and Business.valid(h.data,s),"empty")
 for n in 32:
  day(n+1)
  var i=n%24 if n<24 else 0
  tap(80,35)
  tap(86+157*(i/6),101)
  press(Business.UI.card(i%6).get_center())
  check(f.mode=="brief" and f.job==i,"select")
  show()
  tap(720,364)
  show()
  var cash=s.cash
  var pay=f.wage(h)
  tap(465+200*f.order.find(2),260)
  for j in 3:tap(465+200*f.order.find(j),260)
  show()
  check(f.mode=="result" and s.cash==cash+pay-3 and h.data.last==n+1,"job "+str(i))
  check(Business.valid(copy(h.data),s) and f.blocked(h)!="","daily cap")
 check(f.rank_of(h,0)==3 and h.data.xp[0]==9,"promotion")
 check(h.sim.valid(copy(s)),"career persisted")
 var bad=copy(h.data)
 bad.xp[0]=9.5
 check(not Business.valid(bad,s),"bad xp")

func change(tool,choice):
 press(Business.UI.action(tool).get_center())
 show()
 press(Business.UI.option(tool,choice).get_center())

func shops():
 var s=fresh("business",Business)
 var f=h.game
 tap(233,40)
 show()
 tap(104,145)
 show()
 s.cash=124
 tap(745,371)
 check(f.mode=="quote" and s.cash==124,"funding")
 s.cash=500
 tap(745,371)
 check(f.mode=="manage" and s.cash==375,"launch")
 var a=f.current(h)
 change(0,2)
 change(0,1)
 check(a.stock==18 and s.cash==325,"stock cap")
 tap(805,78)
 change(1,3)
 change(2,1)
 change(3,0)
 change(4,2)
 show()
 check(a.price==1 and a.staff==1 and a.ad and a.style==2 and s.cash==298,"decisions")
 var sale=f.forecast(h)
 check(sale.salary==12 and sale.unit==13 and sale.sold>=10,"forecast")
 tap(830,365)
 tap(830,365)
 check(s.cash==298+sale.revenue-sale.salary and a.sold==sale.sold and a.profit==sale.margin and not a.ad,"settle once")
 change(5,0)
 check(a.tier==1,"level")
 for n in [2,3,4]:
  day(n)
  change(0,2)
  change(3,0)
  tap(830,365)
 change(5,0)
 check(a.tier==2 and a.sold>=30,"branch")
 check(Business.valid(copy(h.data),s),"store json")
 s.extensions.lights.business=copy(h.data)
 h.open(h.sim,"business",Business)
 tap(240,35)
 press(Business.UI.slot(1).get_center())
 tap(425,35)
 show()
 check(h.game.current(h).tier==2,"quote to manage")
 s.cash=5000
 for i in range(1,10):
  tap(240,35)
  press(Business.UI.slot(i).get_center())
  tap(745,371)
  show()
  change(2,1)
  check(h.game.current(h).staff==0,"single assignment")
  press(Business.UI.option(2,i+1).get_center())
 check(h.data.stores.size()==10 and Business.valid(copy(h.data),s),"ten businesses")
 var bad=copy(h.data)
 bad.stores["1"].staff=1
 check(not Business.valid(bad,s),"double roster")
 bad.stores["1"].staff=16
 check(not Business.valid(bad,s),"reserved id")
 bad.stores["1"].staff=0
 bad.stores["1"].stock=21
 check(not Business.valid(bad,s),"oversized stock")
 var baseline=h.game.forecast(h).orders
 var shops_desk=h
 h=Desk.new()
 h.ui=Surface.new()
 h.open(shops_desk.sim,"town",Town)
 tap(821,367)
 press(Town.UI.plot(1).get_center())
 tap(821,305)
 tap(254,34)
 tap(822,354)
 check(h.sim.valid(copy(s)),"town business persisted")
 check(shops_desk.game.forecast(shops_desk).orders==baseline+2,"residents and pier attract customers")

func projects():
 var s=fresh("town",Town)
 var d=h.data
 check(Town.valid({},s) and Town.valid(copy(d),s),"new town")
 tap(821,305)
 check(d.projects[0]==0,"insufficient shells")
 tap(821,367)
 tap(821,367)
 check(d.shells==3,"work cap")
 var cash=s.cash
 tap(821,305)
 check(d.projects[0]==1 and s.cash==cash-28 and not d.shells,"build")
 tap(254,34)
 show()
 tap(822,354)
 tap(822,354)
 tap(822,354)
 check(d.residents["0"].bond==1 and d.shells==1,"visit cap")
 press(Town.UI.room(1).get_center())
 tap(822,354)
 check(Town.population(d,s.day)==1,"capacity")
 press(Town.UI.room(0).get_center())
 for j in [2,3]:
  day(j)
  tap(822,354)
 check(d.shells==6 and d.friends==1 and d.residents["0"].until==7,"friendship")
 tap(80,32)
 tap(821,367)
 check(d.shells==10,"garden effect")
 s.cash=5000
 d.shells=100
 for i in 6:
  press(Town.UI.plot(i).get_center())
  for level in 2:
   tap(821,305)
   show()
  check(d.projects[i]==2,"upgrade")
 tap(254,34)
 for n in range(1,5):
  press(Town.UI.room(n).get_center())
  tap(822,354)
 show()
 check(Town.occupied(d,3).size()==5 and Town.valid(copy(d),s),"full homes")
 check(Town.population(d,20)==0,"leases expire")
 day(20)
 tap(254,34)
 tap(822,354)
 check(d.residents.size()==1 and Town.valid(copy(d),s),"replace")
 check(h.sim.valid(copy(s)),"town persisted")
 var bad=copy(d)
 bad.projects[1]=2.5
 check(not Town.valid(bad,s),"bad tier")
 bad=copy(d)
 bad.residents.values()[0].until=31
 check(not Town.valid(bad,s),"bad lease")

func fairs():
 var s=fresh("town",Town)
 for i in 4:
  day(6+i*7)
  tap(414,38)
  show()
  tap(811,371)
  var f=h.game.fair
  check(f.season==i,"season")
  f.rng.seed=8000
  show()
  for n in 450:
   if f.finished:break
   h.step(.05)
   if f.finished:break
   match i:
    0:
     for obj in f.objects:
      if obj[1]>=320 and obj[3]!=2:tap(obj[0],350)
    1:
     if n==42:
      for k in 6:
       for j in 12:
        if f.deck[j]==k:press(Town.Fair.card(j).get_center())
    2:
     for j in 8:
      if f.crops[j]>=1.8:press(Town.Fair.crop(j))
    3:
     if f.drop<=0 and absf(f.x-f.target)<13:tap(500,222)
   if n%30==0:show()
  show()
  check(f.finished and h.game.mode=="result" and h.data.best[i]>0,"play "+str(i))
  check(h.game.gift==2*(1+f.score/25),"weekend bonus")
  var count=h.data.shells
  tap(811,371)
  for n in 430:h.step(.05)
  check(h.game.gift==0 and count==h.data.shells and s.time==510,"practice")
  check(Town.valid(copy(h.data),s),"record")
  check(h.sim.valid(copy(s)),"festival persisted")

func boundaries():
 var s=fresh("business",Business)
 s.time=1420.
 tap(233,40)
 tap(104,145)
 tap(745,371)
 check(s.cash==500 and h.data.stores.is_empty(),"late opening blocked")
 s.time=480.
 s.energy=1
 tap(745,371)
 check(s.cash==500 and h.data.stores.is_empty(),"energy required")
 s.energy=92
 tap(745,371)
 change(2,1)
 change(1,4)
 var a=h.game.current(h)
 var cash=s.cash
 var empty=copy(h.data)
 a.stock=1
 check(h.game.forecast(h).margin<0,"loss forecast")
 tap(840,356)
 show()
 check(a.day==0 and s.cash==cash and h.game.tool==6,"loss warning")
 tap(806,80)
 check(s.cash==cash and h.game.tool==-1,"cancel loss")
 tap(840,356)
 press(Business.UI.option(6,0).get_center())
 check(a.day==1 and a.profit<0 and a.stock==0 and h.sim.valid(copy(s)),"loss confirmed")
 day(2)
 tap(840,356)
 check(a.day==1,"out of stock")
 var cap=h.game.forecast(h).capacity
 h.data.xp[Business.SPECIALIST[0]]=2
 h.data.career=Business.SPECIALIST[0]
 h.data.last=2
 check(h.game.forecast(h).capacity==cap+1 and Business.valid(copy(h.data),s),"specialist capacity")
 empty.stores["0"].day=1
 check(not Business.valid(empty,s),"empty shift")
 h.open(h.sim,"town",Town)
 tap(414,38)
 s.time=1420.
 tap(811,371)
 check(h.game.mode=="fair","too late for first round")
 s.time=480.
 tap(811,371)
 h.event("down",Vector2(120,350))
 h.event("cancel",Vector2(120,350))
 h.event("move",Vector2(780,350))
 check(h.game.fair.basket==120,"drag cancelled")
 day(3)
 h.step(.05)
 check(h.game.mode=="fair" and h.data.fairday==0 and not h.data.shells,"stale round dropped")
 s.extensions.lights.town=copy(h.data)
 h.open(h.sim,"town",Town)
 tap(821,367)
 tap(821,305)
 check(h.data.projects[0]==1 and h.sim.valid(copy(s)),"post-json building")
 var broken=copy(s)
 broken.extensions.lights.business.stores["0"].staff=16
 check(not h.sim.valid(broken),"reject invalid staff in full save")
 broken=copy(s)
 broken.extensions.lights.town.best[0]=102
 check(not h.sim.valid(broken),"reject invalid best in full save")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 h.ui=Surface.new()
 jobs()
 shops()
 projects()
 fairs()
 boundaries()
 print("Lights town: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
