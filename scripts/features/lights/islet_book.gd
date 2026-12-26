extends "res://scripts/features/lights/destination.gd"
# Each site is a compact kind/level code. A receipt captures the offers
# accepted at check-in so later landscaping cannot change past earnings.
const Weather=preload("res://scripts/features/lights/forecast.gd")
const KEY="islet"
const SITES=12
const KEEP=16
const START=[0,11,13,0,0,14,0,0,0,0,0,0]
const NAMES=["Sand","Palm hut","Reef villa","Tea house","Palm grove","Kayak dock","Lily pool","Orchid beds","Lookout"]
const COSTS=[0,70,125,60,35,55,65,42,75]
const SLOGANS=["Choose a building or a garden.","A simple room by the sea.","A suite with a private deck.","Fresh tea and warm buns.","A shady spot for a book.","Paddle out at sunrise.","A quiet place to cool off.","Fragrant flowers by the path.","An open view of the bay."]
const VISITORS=["Ivy","Theo","Noor","Mark","Rei","Drew","June","Finnley","Jade","Harper","Kit","Ari"]
const WISHES=["","","","Could I have tea near my room?","I love reading in the shade.","I'd like to go kayaking.","I want to swim near my room.","I'd love a garden of orchids.","Can I watch the sunset from here?"]
const PRAISE=["","","","The buns were still warm!","I read a whole book in the shade.","We spotted a sea turtle!","The pool was so peaceful.","I could smell orchids at dawn.","The sky turned pink and gold."]
const RATES=["Saver","Classic","Peak"]
const DELTA=[-8,0,12]
const SKY_BONUS=[5,3,-4,0,-6]

static func initial(day):
 return {"lots":START.duplicate(),"rate":1,"opened":int(day),"sales":[],"past":[0,0,0],"spent":0}

static func style_bonus(s):
 var build=s.extensions.get("lights",{}).get("build",{})
 return build.get("owned",false) and build.get("style",-1)==7

static func fee(s):
 return 120 if style_bonus(s) else 160

static func kind(code):return int(code)%10
static func level(code):return int(code)/10
static func room(code):return kind(code) in [1,2]
static func label(pos):return ["A","B","C"][int(pos)/4]+str(int(pos)%4+1)
static func near(a,b):return abs(int(a)%4-int(b)%4)+abs(int(a)/4-int(b)/4)==1
static func visitor(day,guest):return VISITORS[(int(day)*5+int(guest)*3)%VISITORS.size()]
static func want(day,guest):return 3+(int(day)+int(guest)*5-1)%6
static func budget(day,guest):return 47+int(guest)*13+5*((int(day)-1)%3)
static func upgrade(code):return (COSTS[kind(code)]*level(code)+1)/2

static func prices(receipt):
 var day=int(receipt[0])
 var minute=int(receipt[1])
 var guest=int(receipt[2])
 var code=int(receipt[4])
 var rate=int(receipt[5])
 var star=int(receipt[6])
 var close=int(receipt[7])
 var sky=Weather.SKY.find(Weather.C.at_time(day,minute))
 var cost=(26 if kind(code)==1 else 40)+(level(code)-1)*6+DELTA[rate]+SKY_BONUS[sky]
 var tip=star*4+close*6
 var happy=clampi(2+int(star>0)+close+int(rate==0 or level(code)==3),1,5)
 return {"cost":cost,"tip":tip,"sum":cost+tip,"score":happy,"sky":sky,"accept":cost<=budget(day,guest)}

static func receipt(s,d,guest,lot):
 var desired=want(s.day,guest)
 var best=0
 var adjacent=0
 for i in SITES:
  if kind(d.lots[i])!=desired:continue
  var next=int(near(i,lot))
  var rank=level(d.lots[i])
  if rank*4+next*6>best*4+adjacent*6:
   best=rank
   adjacent=next
 return [int(s.day),int(s.time),guest,lot,int(d.lots[lot]),int(d.rate),best,adjacent]

static func occupied(d,day,lot):
 for r in d.sales:
  if r[0]==day and r[3]==lot:return int(r[2])
 return -1

static func booked(d,day,guest):
 for r in d.sales:
  if r[0]==day and r[2]==guest:return int(r[3])
 return -1

static func add_total(totals,r):
 var quote=prices(r)
 totals[0]+=1
 totals[1]+=quote.sum
 totals[2]+=quote.score

static func totals(d,day=0):
 var result=d.past.duplicate() if not day else [0,0,0]
 for r in d.sales:
  if not day or r[0]==day:add_total(result,r)
 return result

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=6+int(d.has("use")) or not Num.integer(d.get("opened"),1,s.day) or not Num.integer(d.get("rate"),0,2):return false
 if d.has("use"):
  if not d.use is Array or d.use.size()!=6:return false
  for n in d.use:
   if not Num.integer(n,0,s.day) or (n and n<d.opened):return false
 if not Num.integer(d.get("spent"),120,999999999):return false
 if not d.get("lots") is Array or d.lots.size()!=SITES:return false
 var beds=0
 for code in d.lots:
  if not Num.integer(code,0,38):return false
  if not code:continue
  if level(code)<1 or kind(code)<1 or kind(code)>=NAMES.size():return false
  if room(code):beds+=1
 if not beds:return false
 if not d.get("sales") is Array or d.sales.size()>KEEP:return false
 if not d.get("past") is Array or d.past.size()!=3:return false
 var max_visits=(int(s.day)-int(d.opened)+1)*3
 if not Num.integer(d.past[0],0,max_visits-d.sales.size()):return false
 if d.past[0] and d.sales.size()!=KEEP:return false
 if not Num.integer(d.past[1],d.past[0]*12,d.past[0]*87) or not Num.integer(d.past[2],d.past[0]*2,d.past[0]*5):return false
 var day=int(d.opened)
 var minute=0
 var guests={}
 var rooms={}
 for r in d.sales:
  if not r is Array or r.size()!=8 or not Num.integer(r[0],day,s.day):return false
  if day!=r[0]:
   guests.clear()
   rooms.clear()
   minute=0
   day=int(r[0])
  if not Num.integer(r[1],minute,1424) or not Num.integer(r[2],0,2) or not Num.integer(r[3],0,SITES-1):return false
  if not Num.integer(r[4],11,32) or not room(r[4]) or not Num.integer(r[5],0,2):return false
  if not Num.integer(r[6],0,3) or not Num.integer(r[7],0,1) or (not r[6] and r[7]):return false
  if guests.has(int(r[2])) or rooms.has(int(r[3])):return false
  if day==s.day and d.lots[int(r[3])]!=r[4]:return false
  if not prices(r).accept:return false
  guests[int(r[2])]=true
  rooms[int(r[3])]=true
  minute=int(r[1])+15
 return true

func buy(h):
 if not h.data.is_empty() or not ready(h,30,fee(h.s)):return false
 var amount=fee(h.s)
 if not h.sim.pay(amount):return false
 h.data.merge(initial(h.s.day))
 h.data.spent=amount
 h.sim.advance(30)
 h.sim.event("I opened Pearl Island.")
 h.save()
 return true

func construct(h,pos,building):
 var d=h.data
 if d.is_empty() or not Num.integer(pos,0,SITES-1) or not Num.integer(building,0,NAMES.size()-1):return false
 if occupied(d,h.s.day,pos)>=0:
  h.toast("A guest is staying here until tomorrow.")
  return false
 var code=int(d.lots[pos])
 var charge=0
 var next=0
 if not code:
  if not building:return false
  next=10+building
  charge=COSTS[building]
 elif building==kind(code):
  if level(code)>=3:return false
  next=code+10
  charge=upgrade(code)
 elif not building:
  if room(code) and d.lots.filter(room).size()==1:
   h.toast("Keep one room open for guests.")
   return false
 else:return false
 if not ready(h,20,charge) or not h.sim.pay(charge):return false
 d.spent+=charge
 d.lots[pos]=next
 h.sim.advance(20)
 h.save()
 h.toast(label(pos)+"   ·   "+("Plot cleared" if not next else NAMES[building]+"   ·   Level %d"%level(next)))
 return true

func swap(h,a,b):
 var d=h.data
 if d.is_empty() or not Num.integer(a,0,SITES-1) or not Num.integer(b,0,SITES-1) or a==b:return false
 if not d.lots[a] or d.lots[a]==d.lots[b]:return false
 if occupied(d,h.s.day,a)>=0 or occupied(d,h.s.day,b)>=0:
  h.toast("Occupied rooms can move tomorrow.")
  return false
 if not ready(h,10):return false
 var old=d.lots[a]
 d.lots[a]=d.lots[b]
 d.lots[b]=old
 h.sim.advance(10)
 h.save()
 h.toast(label(a)+"   →   "+label(b)+"   ·   Layout saved")
 return true

func welcome(h,guest,lot):
 var d=h.data
 if d.is_empty() or not Num.integer(guest,0,2) or not Num.integer(lot,0,SITES-1) or not room(d.lots[lot]):return false
 if occupied(d,h.s.day,lot)>=0 or booked(d,h.s.day,guest)>=0:
  h.toast("Already checked in today.")
  return false
 var r=receipt(h.s,d,guest,lot)
 var q=prices(r)
 if not q.accept:
  h.toast("Over budget. Try a lower rate or a hut.")
  return false
 if not ready(h,15):return false
 d.sales.append(r)
 if d.sales.size()>KEEP:add_total(d.past,d.sales.pop_front())
 h.s.cash+=q.sum
 h.sim.advance(15,1)
 Daily.benefit(h.sim,{"social":12,"fun":5})
 h.sim.event("Pearl Island   ·   "+visitor(h.s.day,guest)+"   ·   "+label(lot)+"   +$%d"%q.sum)
 h.save()
 h.toast("Checked in   ·   +$%d   ·   %d / 5 stars"%[q.sum,q.score])
 return true
