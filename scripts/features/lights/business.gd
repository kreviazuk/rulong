extends RefCounted

# These are local gigs and player-owned businesses. They never replace the
# career registry, official work shifts, or the identities of existing NPCs.
const Book=preload("res://scripts/features/daily_book.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Weather=preload("res://scripts/features/climate.gd")
const Craft=preload("res://scripts/features/lights/career_play.gd")
const Flats=preload("res://scripts/features/lights/career_flats.gd")
const UI=preload("res://scripts/features/lights/business_ui.gd")
const GROUPS=["Food & crafts","Arts & stage","Sports & travel","Ideas & service"]
const LEVEL=["Trainee","Skilled","Lead","Master"]
const STEPS=[0,2,5,9]
const JOBS=[
 ["Baker",0,"Sea salt bread","Knead","Let rise","Bake"],
 ["Pastry chef",0,"Strawberry cake","Bake layers","Spread cream","Add berries"],
 ["Tea master",0,"Early spring tea","Warm cups","Brew","Pour"],
 ["Seafood chef",0,"Shrimp rolls","Cook shrimp","Roll in nori","Plate"],
 ["Barista",0,"Peach slush","Pit peaches","Blend with ice","Seal cup"],
 ["Potter",2,"Glazed bowl","Knead clay","Shape bowl","Glaze and fire"],
 ["Illustrator",2,"Lighthouse poster","Sketch","Outline","Color"],
 ["Photographer",2,"Class photo","Line up","Shoot","Print"],
 ["Fashion designer",2,"Stage dress","Measure","Cut fabric","Sew"],
 ["Busker",1,"Pier concert","Tune up","Sing","Take a bow"],
 ["Drummer",1,"Summer rock","Set up","Count in","Play outro"],
 ["Director",1,"Puppet show","Cast","Rehearse","Perform"],
 ["Sailing coach",3,"First voyage","Life jackets","Cast off","Set sail"],
 ["Swim coach",3,"Pool training","Warm up","Swim drills","Stretch"],
 ["Cyclist",3,"Island time trial","Gear up","Start","Finish"],
 ["Gardener",3,"Plant a tree","Dig","Plant","Soak roots"],
 ["Island guide",3,"Sunrise tour","Roll call","Lead hike","Head back"],
 ["Pet groomer",3,"Puppy spa","Shampoo","Blow dry","Brush"],
 ["Game designer",4,"Puzzle game","Design levels","Playtest","Launch"],
 ["Mechanic",4,"Vintage racer","Diagnose","Swap parts","Test drive"],
 ["Robotics coach",4,"School contest","Assemble","Program","Compete"],
 ["Junior detective",4,"Lost parcel","Inspect site","Check stories","Return parcel"],
 ["Teacher",2,"Art class","Prepare","Teach","Give feedback"],
 ["Radio host",1,"Midnight requests","Make playlist","Go live","Archive"]]
# shop, product, founding cost, wholesale, base price, employee specialty
const SHOPS=[
 ["Café","Pour-over",125,5,11,1],["Corner shop","Lunch box",145,7,14,3],
 ["Dessert shop","Cream cake",150,8,16,5],["Florist","Bouquet",95,4,10,11],
 ["Pet shop","Pet treats",105,5,12,4],["Arcade","Game pass",210,3,12,14],
 ["Mini 4WD shop","Car kit",250,14,27,8],["Antiques","Figurine",230,12,24,13],
 ["Aquarium","Entry ticket",275,6,17,17],["Seaside inn","Room kit",320,15,30,15]]
# A matching career rank increases the number of customers served per shift.
const SPECIALIST=[4,0,1,15,17,18,19,5,13,16]
const STAFF=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]
const BAR=["Part-time jobs","Pick a shop","My shops","Rentals"]
const TOOLS=["Restock","Pricing","Staff","Ads","Decor","Expand"]
const FEES=[0,85,175]
const LIMIT=99999999
var mode="jobs"
var page=0
var job=0
var shop=0
var tool=-1
var progress=0
var slips=0
var order=[0,1,2]
var message=""
var shift_day=0
var craft
var flats=Flats.new()
var stage=preload("res://scripts/features/lights/career_stage.gd").new()

func mount(_h,g):
 stage.mount(g)

func release():
 stage.release()

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.has("rentals") and not Flats.valid(d.rentals,s.day):return false
 if d.size()!=4+int(d.has("rentals")) or not Num.integer(d.get("last"),0,s.day) or not Num.integer(d.get("career"),0,JOBS.size()-1):return false
 if not d.get("xp") is Array or d.xp.size()!=JOBS.size() or not d.get("stores") is Dictionary:return false
 var used=[]
 var experience=0
 for n in d.xp:
  if not Num.integer(n,0,STEPS[-1]):return false
  experience+=int(n)
 if experience>d.last or (experience==0)!=(d.last==0):return false
 if d.last>0 and d.xp[int(d.career)]==0:return false
 for k in d.stores:
  if not k is String or not k.is_valid_int() or str(int(k))!=k or int(k) not in range(SHOPS.size()):return false
  var a=d.stores[k]
  if not a is Dictionary or a.size()!=10+int(a.has("delegate")) or not a.get("ad") is bool:return false
  if not Num.integer(a.get("tier"),0,2) or not Num.integer(a.get("stock"),0,20+10*a.tier):return false
  if not Num.integer(a.get("sold"),0,LIMIT) or not Num.integer(a.get("profit"),-LIMIT,LIMIT):return false
  if not Num.integer(a.get("price"),-2,2) or not Num.integer(a.get("staff"),0,20):return false
  if not Num.integer(a.get("start"),1,s.day) or not Num.integer(a.get("day"),0,s.day):return false
  if not Num.integer(a.get("style"),0,3) or (a.day and a.day<a.start):return false
  if (a.day==0)!=(a.sold==0) or (a.day==0 and a.profit):return false
  if a.sold>(a.day-a.start+1)*22 and a.day>0:return false
  if a.sold<[0,10,30][a.tier]:return false
  if not a.get("delegate",false) is bool or (a.get("delegate",false) and not a.staff):return false
  if a.staff!=0:
   if int(a.staff) not in STAFF or int(a.staff) in used:return false
   used.append(int(a.staff))
 return true

func start(h):
 if h.data.is_empty():
  var skills=[]
  skills.resize(JOBS.size())
  skills.fill(0)
  h.data.merge({"xp":skills,"stores":{},"last":0,"career":0})
 job=int(h.data.career)
 page=job/6
 if not h.data.stores.is_empty():shop=int(h.data.stores.keys()[0])

func tick(_h,dt):
 if mode=="craft":craft.tick(dt)

static func rank_of(h,j):
 var n=int(h.data.xp[j])
 for i in range(3,0,-1):
  if n>=STEPS[i]:return i
 return 0

func wage(h):
 return 26+rank_of(h,job)*12+2*Book.level(h.s,Book.SKILLS[JOBS[job][1]])

func blocked(h):
 if h.data.last==h.s.day:return "You've worked a shift today. Try tomorrow."
 if h.s.time+75>1439:return "Almost midnight. Come back tomorrow."
 if h.s.energy<9:return "Low energy. Rest first."
 return ""

func begin_shift(h,field=false):
 var problem=blocked(h)
 if problem!="":
  h.toast(problem)
  return
 mode="shift"
 if field and job in Craft.JOBS:
  craft=Craft.new()
  craft.start(job)
  mode="craft"
 shift_day=h.s.day
 progress=0
 slips=0
 message=""
 order.shuffle()
 if order==[0,1,2]:order.reverse()

func task(h,choice):
 if blocked(h)!="" or shift_day!=h.s.day:
  mode="jobs"
  return
 if choice!=progress:
  if choice>progress:
   slips=mini(slips+1,3)
   message="First, "+JOBS[job][3+progress].to_lower()
  return
 progress+=1
 message="Nice! On to the next step."
 if progress<3:return
 _complete(h,-slips*3)

func _complete(h,extra):
 if blocked(h)!="" or shift_day!=h.s.day:
  mode="jobs"
  return
 var was=rank_of(h,job)
 var reward=wage(h)+extra
 h.data.xp[job]=mini(STEPS[-1],int(h.data.xp[job])+1)
 h.data.last=int(h.s.day)
 h.data.career=job
 h.sim.advance(75,9)
 h.s.cash+=reward
 h.s.pay+=reward
 Book.benefit(h.sim,{"social":6,"fun":4},Book.SKILLS[JOBS[job][1]])
 var suffix="  ·  Promoted to "+LEVEL[rank_of(h,job)] if rank_of(h,job)>was else ""
 if mode=="craft":suffix+="  ·  Bonus $%d included"%extra
 message="Finished %s. Pay +$%d%s"%[JOBS[job][2],reward,suffix]
 h.sim.event(JOBS[job][0]+"  ·  "+message)
 mode="result"
 h.save()

func current(h):
 return h.data.stores.get(str(shop),{})

func select_shop(h,i):
 shop=i
 if current(h).is_empty():mode="quote"
 else:mode="manage"
 tool=-1
 message=""

func launch(h):
 var cost=SHOPS[shop][2]
 if not current(h).is_empty():return
 if h.s.energy<2:return h.toast("Rest to regain energy")
 if h.s.time+30>1439:
  h.toast("Open tomorrow")
  return
 if not h.sim.pay(cost):
  h.toast("Low on cash? Try a part-time job.")
  return
 h.data.stores[str(shop)]={"day":0,"start":int(h.s.day),"tier":0,"stock":8,"price":0,"staff":0,"ad":false,"style":0,"sold":0,"profit":0}
 h.sim.advance(30,2)
 h.sim.event("My "+SHOPS[shop][0]+" is open!")
 select_shop(h,shop)
 h.save()

func assigned(h,id):
 if not id:return false
 for k in h.data.stores:
  if int(k)!=shop and h.data.stores[k].staff==id:return true
 return false

func forecast(h):
 return estimate(h,current(h),shop)

static func estimate(h,a,idx):
 var item=SHOPS[idx]
 var staff=int(a.staff)
 var tier=int(a.tier)
 var salary=0 if staff==0 else (12 if staff==item[5] else 9)
 var unit=item[4]+2*int(a.price)
 var town=h.s.extensions.get("lights",{}).get("town",{})
 var bonus=0
 if town.has("projects"):
  bonus=int(town.projects[1])+int(town.projects[5])
  for family in town.residents.values():
   if family.until>=h.s.day:bonus+=1
 var visitors=5+posmod(int(h.s.day)*7+idx*3,5)+tier*3+bonus
 if Weather.weekend(h.s.day):visitors+=3
 if a.ad:visitors+=5
 if a.style:visitors+=1
 var orders=maxi(1,visitors-2*int(a.price))
 var capacity=6+3*tier+rank_of(h,SPECIALIST[idx])
 if staff:capacity+=7 if staff==item[5] else 4
 var sold=mini(int(a.stock),mini(capacity,orders))
 var revenue=sold*unit
 return {"salary":salary,"unit":unit,"orders":orders,"capacity":capacity,"sold":sold,
  "revenue":revenue,"margin":revenue-item[3]*sold-salary-12*int(a.ad),
  "minutes":45 if staff else 90,"drain":3 if staff else 8}

func serve(h):
 var a=current(h)
 var sale=forecast(h)
 if a.day==h.s.day:
  h.toast("Closed for today. Try tomorrow.")
  return
 if sale.sold==0:
  h.toast("Empty shelves. Restock first.")
  return
 if h.s.time+sale.minutes>1439 or h.s.energy<sale.drain:
  h.toast("Too tired. Rest before opening.")
  return
 if h.s.cash+sale.revenue<sale.salary:
  h.toast("Sales won't cover wages. Restock first.")
  return
 if sale.margin<0 and tool!=6:
  tool=6
  return
 _settle(h.sim,a,sale,shop)
 h.sim.advance(sale.minutes,sale.drain)
 Book.benefit(h.sim,{"social":11,"fun":5})
 message="Sold %d for $%d. Wages $%d. Profit $%d."%[sale.sold,sale.revenue,sale.salary,sale.margin]
 tool=-1
 h.save()

static func _settle(sim,a,sale,idx):
 var staff=int(a.staff)
 sim.s.cash+=sale.revenue-sale.salary
 sim.s.pay+=maxi(0,sale.margin)
 a.day=sim.s.day
 a.sold=mini(LIMIT,int(a.sold)+sale.sold)
 a.profit=clampi(int(a.profit)+sale.margin,-LIMIT,LIMIT)
 a.stock-=sale.sold
 a.ad=false
 if staff:sim.reward(staff,1)
 sim.event(SHOPS[idx][0]+" sold %d"%sale.sold)

# Settle each delegated shop on the new morning. Use the same stock,
# ad, payroll, rank, and profit calculation as an attended shift.
static func overnight(sim):
 var d=sim.s.extensions.get("lights",{}).get("business",{})
 if d.is_empty():return
 Flats.collect(sim,d)
 var desk={"s":sim.s,"data":d}
 for key in d.stores:
  var store=d.stores[key]
  if not store.get("delegate",false) or store.day==sim.s.day:continue
  var idx=int(key)
  var sale=estimate(desk,store,idx)
  if sale.margin<4 or not sale.sold:
   sim.event(SHOPS[idx][0]+" paused sales. Check stock and prices.")
   continue
  sale.salary+=4
  sale.margin-=4
  _settle(sim,store,sale,idx)
  sim.event(SHOPS[idx][0]+" staff earned $%d after wages and fees."%sale.margin)

func change(h,i):
 var a=current(h)
 var cost=0
 match tool:
  0:
   var amount=[1,5,10][i]
   if a.stock+amount>20+10*a.tier:
    h.toast("Not enough space. Order less.")
    return
   cost=amount*SHOPS[shop][3]
   if not h.sim.pay(cost):return h.toast("Can't afford supplies")
   a.stock+=amount
  1:a.price=i-2
  2:
   var staff=0 if i==0 else STAFF[i-1]
   if assigned(h,staff):return h.toast("Already working at another shop")
   if a.staff!=staff:a.erase("delegate")
   a.staff=staff
  3:
   if a.ad:return h.toast("Ad already running")
   if not h.sim.pay(12):return h.toast("Can't afford an ad")
   a.ad=true
  4:
   if a.style==i:return
   if not h.sim.pay(15):return h.toast("Can't afford decor")
   a.style=i
  5:
   var tier=int(a.tier)
   if tier>=2 or a.sold<[10,30][tier]:return h.toast("Sell more first")
   if not h.sim.pay(FEES[tier+1]):return h.toast("Can't afford to expand")
   a.tier+=1
  6:
   serve(h)
   return
  _:return
 tool=-1
 message=""
 h.save()

func input(h,kind,p):
 if mode=="craft" and (kind!="down" or p.y>70):
  craft.input(kind,p)
  if craft.done:
   stage.clear()
   _complete(h,craft.bonus())
  return
 if kind!="down":return
 if tool>=0:
  if Rect2(757,58,105,47).has_point(p):
   tool=-1
   return
  for i in [3,5,20,1,4,1,1][tool]:
   if UI.option(tool,i).has_point(p):
    change(h,i)
    return
  return
 for i in BAR.size():
  if Rect2(15+i*162,12,151,48).has_point(p):
   if i==2 and h.data.stores.is_empty():return h.toast("Choose a shop first")
   if i==2 and current(h).is_empty():shop=int(h.data.stores.keys()[0])
   if mode=="craft":stage.clear()
   flats.ask=""
   mode=["jobs","shops","manage","rentals"][i]
   message=""
   return
 match mode:
  "rentals":flats.input(h,p)
  "jobs":
   for i in 4:
    if Rect2(16+i*157,78,148,46).has_point(p):page=i
   for i in 6:
    if UI.card(i).has_point(p):
     job=page*6+i
     mode="brief"
  "brief","result":
   if Rect2(391,337,203,68).has_point(p):mode="jobs"
   elif mode=="brief" and Rect2(614,337,329,68).has_point(p):begin_shift(h)
   elif mode=="brief" and job in Craft.JOBS and Rect2(392,253,554,63).has_point(p):begin_shift(h,true)
  "shift":
   for i in 3:
    if Rect2(380+i*200,242,186,112).has_point(p):
     task(h,order[i])
     return
  "shops":
   for i in SHOPS.size():
    if UI.slot(i).has_point(p):
     select_shop(h,i)
     return
  "quote":
   if Rect2(390,337,205,68).has_point(p):mode="shops"
   elif Rect2(610,337,333,68).has_point(p):launch(h)
  "manage":
   if Rect2(28,349,332,42).has_point(p) and h.action.is_valid():
    h.action.call("shopfront",shop)
    return
   for i in 6:
    if UI.action(i).has_point(p):
     tool=i
     return
   if Rect2(402,333,280,65).has_point(p):
    var a=current(h)
    if not a.staff:return h.toast("Hire someone to run the shop first")
    a.delegate=not a.get("delegate",false)
    message="Staff open tomorrow for $4 extra. No stock or losses? They pause." if a.delegate else "You run the shop again"
    h.save()
   if Rect2(702,333,275,72).has_point(p):serve(h)

func draw(h):UI.draw(h,self)
