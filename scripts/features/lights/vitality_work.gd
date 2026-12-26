extends RefCounted

const Body=preload("res://scripts/features/lights/vitality_body.gd")
const Num=Body.Num
const KEYS=["barista","cashier","taxi","hotel","developer"]
const PEOPLE={"barista":[1,5,19],"cashier":[3,9,11],"taxi":[15,8,17],"hotel":[4,12,6],"developer":[10,7,18]}
const PROJECTS={
 "barista":["Design a house blend","Run a courtyard pop-up","Open the dawn counter"],
 "cashier":["Set up express checkout","Launch a produce box","Lead market week"],
 "taxi":["Map the island shuttle","Test a night route","Plan the festival fleet"],
 "hotel":["Host a small wedding","Create a coastal retreat","Open the garden wing"],
 "developer":["Build a tide widget","Test an accessible map","Launch the town app"]}
# Once the first real shift is complete, there's time to react before the next.
# Each job presents its own decision. Skipping it never blocks ordinary payroll.
const DILEMMAS={
 "barista":[
  ["The tasting batch tastes bitter.","Blind taste test","Roast a new batch"],
  ["The courtyard is filling up too fast.","Split the line","Trim the menu"],
  ["The opening barista missed the bus.","Share the early shift","Open on my own"]],
 "cashier":[
  ["A coupon jams the express lane.","Call for backup","Sort it by hand"],
  ["The farm sent twice as many pears.","Share with the bakery","Launch a flash sale"],
  ["A stall has lost its price list.","Rebuild it together","Run one fixed price"]],
 "taxi":[
  ["The last boat is two minutes late.","Arrange a shared ride","Wait at the pier"],
  ["A shortcut is closed for repairs.","Swap routes","Take the long way"],
  ["Everyone wants a pickup at once.","Pool the cars","Add a private shuttle"]],
 "hotel":[
  ["The wedding cake won't fit in the lift.","Ask the kitchen","Take the stairs"],
  ["Guests want a local walking tour.","Hire a local guide","Lead the walk"],
  ["Two guests booked the same suite.","Trade rooms with staff","Offer an upgrade"]],
 "developer":[
  ["The tide table is an hour off.","Pair up to debug","Patch it myself"],
  ["A reader can't tell the icons apart.","Test with volunteers","Redraw the icons"],
  ["A demo fails before launch.","Rehearse a fallback","Build a new demo"]]}
const TITLES=["Team member","Coordinator","Project lead","Partner"]
const OFF=["On staff","Resigned","Laid off"]
const REWARD=[0,6,14,24]

static func fresh():
 return {"status":0,"boss":40,"team":35,"rival":30,"rank":0,"due":0,"style":0,"shifts":0,
  "score":0,"other":0,"choice":0,"warning":0,"meeting":0,"last":0,"wins":0,"lost":0,"exit":0}

static func read(s,k):
 return Body.read(s).get("offices",{}).get(k,{})

static func state(sim,k):
 var offices=Body.read(sim.s).offices
 if not offices.has(k):
  var o=fresh()
  for j in 3:Body.bump(o,["boss","team","rival"][j],mini(20,sim.greet(PEOPLE[k][j])))
  offices[k]=o
 return offices[k]

# Contract status is separate from qualifications. In particular, an ex-barista
# keeps every coaching ticket, branch recipe and promotion on the next interview.
static func former(s,k):
 var v=s.get("extensions",{}).get("lights",{})
 if not v is Dictionary or not v.get("vitality") is Dictionary:return false
 var offices=v.vitality.get("offices")
 if not offices is Dictionary or not offices.get(k) is Dictionary:return false
 return Num.integer(offices[k].get("status"),1,2)

static func hired(s,k):
 if k=="barista":return s.get("employed",false)
 return k in KEYS and s.get("extensions",{}).get("careers",{}).get(k) is Dictionary and not former(s,k)

static func job(s):
 var current=s.get("extensions",{}).get("careers",{}).get("current","barista")
 if hired(s,current):return current
 for k in KEYS:
  if hired(s,k):return k
 return ""

static func extra(s,k):return REWARD[int(read(s,k).get("rank",0))]

static func valid(offices,s):
 if not offices is Dictionary:return false
 for key in offices:
  var o=offices[key]
  if key not in KEYS or not o is Dictionary or o.size()!=fresh().size():return false
  for k in ["boss","team","rival","score","other"]:
   if not Num.integer(o.get(k),0,100):return false
  for k in ["status","style","shifts","choice"]:
   if not Num.integer(o.get(k),0,2):return false
  for k in ["meeting","last","exit","wins","lost"]:
   if not Num.integer(o.get(k),0,s.day):return false
  if not Num.integer(o.get("rank"),0,3) or o.rank!=minf(3,o.wins):return false
  if not Num.integer(o.get("warning"),0,s.day+2) or not Num.integer(o.get("due"),0,s.day+2):return false
  if (o.status!=0)!=(o.exit!=0):return false
  if o.status and (key=="barista" and s.get("employed",false) or not s.extensions.get("careers",{}).has(key)):return false
  if not hired(s,key) and (o.warning or o.due):return false
  if (o.style==0)!=(o.due==0) or (not o.due and (o.shifts or o.score or o.other)):return false
  if o.due and (o.last+2!=o.due or o.other==0):return false
  if o.choice and not o.shifts:return false
 return true

static func joined(sim,k):
 if Body.read(sim.s).is_empty():return
 var o=state(sim,k)
 if o.status:
  o.boss=35
  o.status=0
  o.exit=0
 Body.log_entry(sim,"Joined "+sim.careers.jobs[k].title+" team. "+sim.PEOPLE[PEOPLE[k][0]]+" is my lead.")

static func reset(o):
 o.due=0
 o.style=0
 o.shifts=0
 o.score=0
 o.other=0
 o.choice=0

static func leave(sim,k,forced):
 if not hired(sim.s,k):return false
 var o=state(sim,k)
 var jobs=sim.careers.data()
 if not jobs.has(k):jobs[k]=sim.careers.record(k)
 if k=="barista":sim.s.employed=false
 o.status=2 if forced else 1
 o.exit=sim.s.day
 o.warning=0
 reset(o)
 jobs.current=job(sim.s)
 var where=sim.EN[sim.KEY.find(sim.careers.jobs[k].place)]
 Body.stress(sim.s,22 if forced else -10)
 var text=("I was laid off at " if forced else "I left my job at ")+where+"."
 Body.log_entry(sim,text+" My qualifications still count.")
 sim.event(text)
 return true

static func warn(sim,k):
 var o=state(sim,k)
 if not hired(sim.s,k) or o.warning:return false
 o.warning=sim.s.day+2
 var msg="Warning at "+sim.careers.jobs[k].title+". Work a good shift by day %d."%o.warning
 Body.log_entry(sim,msg)
 sim.event(msg)
 return true

static func support(sim,k):
 var o=state(sim,k)
 if o.warning:
  o.warning=0
  Body.log_entry(sim,"The warning was lifted. My job is safe again.")

# Called just before the normal pay slip is saved, after the coach has graded it.
static func shift(sim,k,receipt):
 var s=sim.s
 if Body.read(s).is_empty():return
 var o=state(sim,k)
 var accuracy=float(receipt.correct)/receipt.total
 var late=s.time-180>780 and o.due!=0
 var strained=Body.illness(s)>0
 var good=accuracy>=.6666
 var boss=int(accuracy*20)-10-(7 if late else 0)
 Body.bump(o,"boss",boss)
 Body.bump(o,"team",3 if good else -4)
 Body.stress(s,(11 if good else 21)+(7 if late else 0)+(10 if strained else 0))
 if strained:s.energy=maxi(0,int(s.energy)-6)
 if o.due and o.shifts<2:
  o.shifts+=1
  var pts=7+roundi(accuracy*15)+(4 if o.style==2 else int(o.team)/14)
  if late:pts-=6
  if strained:pts-=4
  Body.bump(o,"score",maxi(0,pts))
  Body.bump(o,"other",13+int(o.rank)*2)
  Body.log_entry(sim,"Project shift %d of 2. Score %d to %d. "%[o.shifts,o.score,o.other]+("Late start." if late else "On time."))
 if good:support(sim,k)
 elif o.boss<=20:warn(sim,k)
 if receipt.promoted:Body.log_entry(sim,"Promoted to "+sim.careers.promoted(k)+" at work.")

static func title(k,o):
 return PROJECTS[k][mini(2,int(o.rank))]

static func dilemma(k,o):
 return DILEMMAS[k][mini(2,int(o.rank))]

static func choose(sim,k,partner):
 var o=state(sim,k)
 if not hired(sim.s,k) or not o.due or o.shifts!=1 or o.choice:return ""
 if sim.s.time+15>1439 or sim.s.energy<4:return "Allow 15 minutes and 4 energy."
 sim.advance(15,4)
 o.choice=1 if partner else 2
 var points=4+int(o.team)/10 if partner else 9
 Body.bump(o,"score",points)
 Body.bump(o,"team",10 if partner else -5)
 Body.bump(o,"boss",2 if partner else 8)
 Body.stress(sim.s,-5 if partner else 10)
 sim.reward(PEOPLE[k][1 if partner else 0],2)
 var text=dilemma(k,o)[o.choice]+"  ·  Project +%d"%points
 Body.log_entry(sim,text)
 return text

static func overnight(sim):
 var s=sim.s
 for k in Body.read(s).offices:
  var o=read(s,k)
  if o.warning and s.day>o.warning:
   leave(sim,k,true)
   continue
  if not o.due:continue
  if s.day<=o.due:
   Body.bump(o,"other",4)
   continue
  Body.log_entry(sim,"Missed the deadline for "+title(k,o)+".")
  Body.bump(o,"boss",-15)
  Body.stress(s,12)
  o.lost+=1
  reset(o)
  warn(sim,k)

static func begin(sim,k,style):
 var o=state(sim,k)
 var s=sim.s
 if not hired(s,k) or o.due or o.last==s.day or style not in [1,2]:return false
 if s.time+20>1439 or s.energy<4:return false
 o.style=style
 o.due=s.day+2
 o.last=s.day
 o.other=12+int(o.rank)*3
 if style==1:
  Body.bump(o,"team",10)
  Body.bump(o,"rival",6)
  sim.reward(PEOPLE[k][1],2)
 else:
  o.score=6
  Body.bump(o,"team",-6)
  Body.stress(s,10)
 sim.careers.data().current=k
 sim.advance(20,4)
 Body.log_entry(sim,title(k,o)+". Two shifts and a pitch by day %d."%o.due)
 return true

static func pitch(sim,k,share):
 var s=sim.s
 var o=state(sim,k)
 if not hired(s,k) or not o.due or o.shifts!=2 or o.due<s.day:return ""
 if s.time+20>1439 or s.energy<3:return ""
 var mine=projected(o,share)
 var text=""
 sim.advance(20,3)
 o.last=s.day
 if share:
  Body.bump(o,"team",15)
  Body.bump(o,"rival",9)
  Body.stress(s,-10)
  sim.reward(PEOPLE[k][1],3)
 else:
  Body.bump(o,"team",-10)
  Body.bump(o,"rival",-10)
  Body.stress(s,10)
 if mine>o.other:
  o.wins+=1
  o.rank=mini(3,int(o.rank)+1)
  var prize=30+int(o.rank)*15+(0 if share else 15)
  s.cash+=prize
  s.pay+=prize
  Body.bump(o,"boss",15)
  support(sim,k)
  text="Won %d to %d! %s  +$%d  ·  Base +$%d"%[mine,o.other,TITLES[o.rank],prize,REWARD[o.rank]]
 else:
  o.lost+=1
  Body.bump(o,"boss",-8)
  text="%s won the bid, %d to %d. Try a new pitch tomorrow."%[sim.PEOPLE[PEOPLE[k][2]],o.other,mine]
 reset(o)
 Body.log_entry(sim,text)
 sim.event(text)
 return text

static func projected(o,share):
 return int(o.score)+(int(o.team)/5 if share else int(o.boss)/6)-maxi(0,(30-int(o.rival))/3)

static func meet(sim,k,i):
 var o=state(sim,k)
 var s=sim.s
 if o.meeting==s.day:return "One meeting per team each day"
 if s.time+25>1439:return "Meet tomorrow. It is nearly midnight."
 var who=PEOPLE[k][i]
 var name=sim.PEOPLE[who]
 var text=""
 match i:
  0:
   Body.bump(o,"boss",10)
   Body.stress(s,-4)
   text=name+" helped me plan my next shift."
   if o.warning and o.boss>=40:
    support(sim,k)
    text=name+" accepted my appeal. Warning lifted."
  1:
   Body.bump(o,"team",15)
   Body.stress(s,-10)
   text=name+" shared a few tricks over lunch."
   if o.due:Body.bump(o,"score",3)
  2:
   Body.bump(o,"rival",16)
   text=name+" shared notes. We called a truce."
   if o.due:Body.bump(o,"other",-mini(5,int(o.other)-1))
 sim.advance(25)
 sim.reward(who,2)
 sim.Daily.benefit(sim,{"social":20,"fun":5})
 o.meeting=s.day
 Body.log_entry(sim,text)
 return text
