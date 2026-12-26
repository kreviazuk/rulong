extends RefCounted

const R=preload("res://scripts/features/lights/residents.gd")
const V=preload("res://scripts/features/lights/visit_book.gd")
const Cases=preload("res://scripts/features/lights/turning_points.gd")
const Num=R.Num
const KEY="stories"
const HOURS=[480,600,780,900,1020,1140]
const GOALS=["Fill a window box","Save for a sea view","Hold an art show","Win a club race","Start a supper club","Publish a mystery","Give a recital","Open a repair shop"]
const PLACE=[10,8,13,7,11,9,6,7]
const TASK=["Planting herbs","Planning a move","Sketching","Testing a racer","Trying recipes","Writing","Rehearsing","Fixing a radio"]
const ASK=["Help me replant the mint?","Could we tour a little house?","Will you sit for my portrait?","Time my practice lap?","Help me test a new menu?","Read the ending of my book?","Sing the chorus with me?","Help me tune an old radio?"]
const SKILL=["sport","coding","painting","sport","cooking","painting","music","coding"]
const NEED=[5,8,6,7,6,7,5,6]
const ACTIONS=["Resting","At work","Seeing a friend","Family time","Making up","Taking a side job","Pursuing a goal","Spending time with you","Helping a neighbor"]
const ROOTS=["duet","collision","storm","feud","portrait","stall","festival","crate"]
const CAP=36
const SCHEDULE_FIELDS=["energy","social","goal","progress","wins","at","action","partner","help"]
const LIMITS=[100,100,7,7,99999,14,8,20,99999]

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func person(d,id):
 return d.people[R.IDS.find(int(id))]

static func period(time):
 var n=0
 for i in HOURS.size():
  if time>=HOURS[i]:n=i
 return n

static func initial(s):
 return {"day":int(s.day),"slot":-1,"people":[],"invite":{},"asked":0,"last":0,
  "log":[],"events":[],"rolled":0,"inherited":false,"debt":0,"trustee":0,"fund":0,"aid":0,"burnt":0}

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 var model=initial(s)
 if d.size()!=model.size() or not d.has_all(model.keys()):return false
 var street=s.extensions.lights.get("residents")
 if not street is Dictionary or street.is_empty() or not Num.integer(d.day,1,s.day):return false
 if not Num.integer(d.slot,-1,5) or not d.inherited is bool:return false
 for field in ["asked","rolled","aid","burnt"]:
  if not Num.integer(d[field],0,s.day):return false
 if d.last!=0 and not R.Date._adult(d.last):return false
 if not Num.integer(d.fund,0,3) or not Num.integer(d.debt,0,96) or not Num.integer(d.trustee,0,3) or (d.debt and d.trustee):return false
 if not d.people is Array or d.people.size()!=R.IDS.size():return false
 for p in d.people:
  if not p is Dictionary or p.size()!=SCHEDULE_FIELDS.size():return false
  for i in SCHEDULE_FIELDS.size():
   if not Num.integer(p.get(SCHEDULE_FIELDS[i]),0,LIMITS[i]):return false
  if p.progress>=NEED[p.goal] or (p.partner and not R.Date._adult(p.partner)):return false
 if not d.invite is Dictionary:return false
 var a=d.invite
 if not a.is_empty():
  if a.size()!=3 or not R.Date._adult(a.get("who")) or not Num.integer(a.get("goal"),0,7):return false
  if not a.get("later") is bool or d.asked!=d.day or a.who!=d.last:return false
 if not d.events is Array or d.events.size()>6:return false
 for c in d.events:
  if not c is Dictionary or not Cases.CASES.has(c.get("key")) or not R.Date._adult(c.get("who")):return false
  if not Num.integer(c.get("due"),1,s.day+1) or c.size()!=(4 if c.key=="cuts" else 3):return false
  if c.key=="cuts" and c.get("job") not in ["cashier","hotel","developer","taxi","barista"]:return false
 if not d.log is Array or d.log.size()>CAP:return false
 for l in d.log:
  if not l is Array or l.size()!=3 or not R.Date._adult(l[0]) or not Num.integer(l[1],1,s.day):return false
  if not l[2] is String or l[2].length()>128:return false
 return true

static func note(sim,d,id,text):
 d.log.push_front([int(id),int(sim.s.day),text.left(128)])
 if d.log.size()>CAP:d.log.pop_back()
 sim.dirty=true

static func open(sim):
 var s=sim.s
 R.setup(sim)
 R.Daily.state(sim)
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():
  d.merge(initial(s))
  for id in R.IDS:
   var n=R.number(s,id)
   d.people.append({"energy":56+n%43,"social":28+n%60,"goal":n%5,"progress":0,"wins":0,
    "at":1,"action":0,"partner":0,"help":0})
  d.slot=period(s.time)-1
  sim.dirty=true
 advance(sim,s.time)
 return d

static func notice(s):
 var d=read(s)
 if d.is_empty():return ""
 if not d.events.is_empty() and d.events[0].key=="smoke":return "Kitchen fire"
 var n=Cases.ready(d,s.day).size()
 if n>0:return "%d new "%n+("story" if n==1 else "stories")
 if not d.invite.is_empty() and R.active(s):return "Meet tonight" if d.invite.later else "New invite"
 return ""

static func reach(sim,d,id,steps):
 var p=person(d,id)
 p.progress+=steps
 var goal=int(p.goal)
 if p.progress<NEED[goal]:return
 var s=sim.s
 var r=R.world(s).people[R.IDS.find(int(id))]
 p.progress=0
 p.wins=mini(99999,int(p.wins)+1)
 p.goal=(goal+1+R.number(s,int(id)*87+int(p.wins))%7)%8
 if p.action==6:p.at=PLACE[p.goal]
 r.money=mini(999999,int(r.money)+28)
 # Once Moving Day opens, only the moving crew may change an address.
 if goal==1 and r.home<3 and sim.Lights.Moving.read(s).is_empty():r.home+=1
 elif goal in [0,2,5]:r.items=mini(9999,int(r.items)+1)
 elif goal in [4,7]:r.worked=mini(99999,int(r.worked)+2)
 var news=sim.PEOPLE[id]+" fulfilled a wish  ·  "+GOALS[goal]
 R.bulletin(sim,news)
 note(sim,d,id,news)

static func engaged(s,id):
 return id in [V.visitor(s),V.N.guest(s)] or V._out(s,id)

# Decide in two passes. Both members of a pair see the same start-of-slot
# needs. A work shift, visit or booked date cannot be displaced by a friend.
static func round_at(sim,d,index):
 # Time jumps must see each appointment at its own hour. Keep the live
 # clock and reservations intact while sharing the actual resident records.
 var s=sim.s.duplicate()
 s.time=HOURS[index]
 var w=R.world(s)
 var weekday=(int(s.day)-1)%7<5
 var locked=[]
 for i in R.IDS.size():
  var id=R.IDS[i]
  var p=d.people[i]
  var r=w.people[i]
  var nature=R.number(s,id)%5
  p.partner=0
  p.action=6
  p.at=PLACE[p.goal]
  if engaged(s,id):
   p.action=7
   p.at=1
   locked.append(id)
  elif index==2 and weekday:
   p.action=1
   p.at=r.job
   locked.append(id)
  elif p.energy<=24 or (index==5 and nature==3):
   p.action=0
   p.at=1
   locked.append(id)
  elif r.money<38 and index in [1,4]:
   p.action=5
   p.at=12
  elif index==5 and nature==1:
   p.action=8
   p.at=5
 sim.Lights.Street.round_at(sim,d,s,index,locked)
 for n in 9:
  var a=int(w.order[n*2])
  var b=int(w.order[n*2+1])
  if a in locked or b in locked:continue
  var l=w.links[n]
  var left=person(d,a)
  var right=person(d,b)
  var roll=R.number(s,a*53+int(s.day)*19+index)
  var home=index==5 and l.phase>=2 and not R.protected(s,a) and not R.protected(s,b)
  var lonely=mini(left.social,right.social)<33
  if not home and index!=3 and not lonely:continue
  var plan=3 if home else 2
  if l.fight:
   if l.fight==s.day or roll%3==0:continue
   plan=4
   l.fight=0
   R.bulletin(sim,sim.PEOPLE[a]+" and "+sim.PEOPLE[b]+" talked things out")
  elif index==3 and roll%31==0 and l.trust<65:
   l.fight=s.day
   l.trust=maxi(0,int(l.trust)-6)
   note(sim,d,a,sim.PEOPLE[a]+" fell out with "+sim.PEOPLE[b]+" over a broken promise.")
   continue
  for id in [a,b]:
   var p=person(d,id)
   p.partner=b if id==a else a
   p.action=plan
   p.at=1 if home else R.SPOTS[roll%10]
  l.trust=mini(100,int(l.trust)+(3 if home else 1))
  if home:
   var ra=w.people[R.IDS.find(a)]
   var rb=w.people[R.IDS.find(b)]
   var share=clampi((int(ra.money)-int(rb.money))/3,-15,15)
   ra.money=clampi(ra.money-share-int(l.phase==3)*4,0,999999)
   rb.money=clampi(rb.money+share-int(l.phase==3)*4,0,999999)
 sim.Lights.Circles.round_at(sim,d,index)
 for i in R.IDS.size():
  var p=d.people[i]
  var r=w.people[i]
  var id=R.IDS[i]
  var nature=R.number(s,id)%5
  p.energy=clampi(int(p.energy)+[42,-23,-8,10,-6,-17,-12,-5,-9][p.action],0,100)
  p.social=clampi(int(p.social)+[-7,-9,32,28,20,-8,-10,18,14][p.action]+(3 if nature==0 else -2),0,100)
  if p.action==5:r.money=mini(999999,int(r.money)+14)
  if p.action==8:p.help=mini(99999,int(p.help)+1)
  if p.action==6:reach(sim,d,id,2 if nature==2 and index==1 else 1)
 d.slot=index
 sim.dirty=true

static func place(g,id):
 var s=g.s
 var d=read(s)
 if d.is_empty() or not R.active(s) or d.day!=s.day or d.slot!=period(s.time) or s.time>=1200:return []
 var p=person(d,id)
 if p.action==7 or engaged(s,id):return []
 var label=TASK[p.goal] if p.action==6 else ACTIONS[p.action]
 if p.partner and not engaged(s,p.partner):label+=" with "+g.Life.PEOPLE[p.partner]
 return [g.Life.KEY[p.at],label]

static func choose(sim,d):
 var s=sim.s
 var best=-999
 var who=-1
 for id in R.IDS:
  if engaged(s,id):continue
  var p=person(d,id)
  var prior=s.extensions.lights.get("bonds",{}).get("people",{}).get(str(id),{})
  var rank=R.number(s,123+id+int(s.day)*47)%50+mini(22,sim.greet(id))+p.progress*3
  rank+=int(prior.get("grace",0))-int(prior.get("grudge",0))
  rank+=17 if p.social<40 else 0
  if id==d.last:rank-=100
  if rank>best:
   best=rank
   who=id
 return who

static func daily_story(sim,d,id):
 var s=sim.s
 if d.rolled==s.day or d.events.size()>=3:return
 d.rolled=s.day
 var elapsed=int(s.day)-int(R.Daily.read(s).get("start",1))
 var roll=R.number(s,701+int(s.day))
 var key=ROOTS[roll%ROOTS.size()]
 if d.fund>=3:key="backer"
 elif not d.debt and not d.trustee and s.cash+s.bank<25:key="bills"
 elif sim.Lights.Vitality.illness(s)>0:key="sick"
 elif not d.inherited and elapsed>=5 and (elapsed%7==5 or roll%14==0):key="inherit"
 elif sim.Lights.Vitality.job(s)!="" and elapsed%4==2:key="cuts"
 elif elapsed%2 and not d.events.is_empty():return
 if d.events.any(func(c):return c.key==key):return
 if Cases.schedule(sim,d,key,id) and key=="backer":d.fund=0

static func advance(sim,time,away=true):
 var s=sim.s
 var d=read(s)
 if d.is_empty() or not R.active(s) or d.day!=s.day:return
 var last=period(time)
 if d.slot>=last:return
 for index in range(int(d.slot)+1,last+1):
  round_at(sim,d,index)
  if away and index>0:household(sim,d,index)
  if d.asked!=s.day and time<1380:
   var who=choose(sim,d)
   if who>0:
    d.asked=s.day
    d.last=who
    d.invite={"who":who,"goal":int(person(d,who).goal),"later":false}
    daily_story(sim,d,who)

static func paused(sim):
 var s=sim.s
 var d=read(s)
 if d.is_empty():return
 # No backlog of missed appointments when a player resumes the town.
 if not R.active(s):
  d.invite={}
  return
 if s.day>d.day:
  d.day=s.day
  d.slot=period(s.time)-1
 else:
  d.slot=maxi(int(d.slot),period(s.time)-1)
 advance(sim,s.time,false)

static func overnight(sim):
 var s=sim.s
 var d=read(s)
 if d.is_empty() or d.day>=s.day or not R.active(s):return
 var a=d.invite
 if not a.is_empty() and a.later:
  var id=int(a.who)
  note(sim,d,id,"Missed a promise to "+sim.PEOPLE[id]+". A call would help.")
  sim.Lights.Bonds.remember(sim,id,"grudge","Waited for you all evening",-4)
 d.invite={}
 d.day=s.day
 d.slot=-1
 for p in d.people:
  p.energy=mini(100,int(p.energy)+52)
  p.social=maxi(5,int(p.social)-12)
 advance(sim,s.time)

static func reply(sim,option):
 var s=sim.s
 var d=read(s)
 if d.is_empty() or d.invite.is_empty() or not R.active(s):return "No invitation today"
 var a=d.invite
 var id=int(a.who)
 var name=sim.PEOPLE[id]
 if option=="later":
  if a.later or s.time>=1020:return "It's already evening"
  a.later=true
  sim.Lights.Bonds.remember(sim,id,"promise","Meet after 17:00",1)
  note(sim,d,id,name+" is expecting you after 17:00.")
  return "Come back after 17:00 or take a walk together."
 if option=="pass":
  if a.later:sim.Lights.Bonds.remember(sim,id,"grudge","Our plans fell through",-1)
  d.invite={}
  note(sim,d,id,"Called "+name+" to cancel. Another day, perhaps.")
  return "Maybe another day."
 if option!="join":return "Pick an answer"
 if a.later and s.time<1020:return "Meet after 17:00, or take a walk together"
 if s.time+30>1439:return "Too late today"
 if engaged(s,id):return "Finish your visit, date or walk first."
 var p=person(d,id)
 d.invite={}
 if a.goal==p.goal:reach(sim,d,id,2)
 else:p.help=mini(99999,int(p.help)+1)
 p.social=100
 sim.Daily.benefit(sim,{"fun":20,"social":26},SKILL[a.goal])
 sim.reward(id,3)
 sim.Lights.Bonds.remember(sim,id,"gratitude",GOALS[a.goal],6 if a.later else 4)
 var msg="Helped "+name+"  ·  "+GOALS[a.goal]
 note(sim,d,id,msg)
 sim.event(msg)
 sim.advance(30,3)
 return msg

static func walked(sim,id):
 var d=read(sim.s)
 if d.get("invite",{}).get("who",-1)!=id:return
 d.invite={}
 sim.Lights.Bonds.remember(sim,id,"shared","Met for a walk instead",4)
 note(sim,d,id,"Kept our plans on a walk with "+sim.PEOPLE[id]+".")

static func help(sim,id):
 var d=read(sim.s)
 if d.is_empty() or not R.active(sim.s):return "Turn schedules on first"
 if d.aid==sim.s.day:return "You've helped someone today"
 if sim.s.time+20>1439:return "It's too late today"
 if engaged(sim.s,id):return "Finish your visit, date or walk first."
 d.aid=sim.s.day
 var p=person(d,id)
 var title=GOALS[p.goal]
 sim.Daily.benefit(sim,{"social":12},SKILL[p.goal])
 reach(sim,d,id,2)
 sim.reward(id,1)
 sim.Lights.Bonds.remember(sim,id,"gratitude",title,3)
 note(sim,d,id,"Helped "+sim.PEOPLE[id]+"  ·  "+title)
 sim.advance(20,2)
 return "Made progress together  ·  "+title

static func smoke(sim):
 var s=sim.s
 var d=read(s)
 if d.is_empty() or not R.active(s) or d.burnt==s.day:return false
 if d.events.any(func(c):return c.key=="smoke"):return false
 var id=choose(sim,d)
 if id<0 or not Cases.schedule(sim,d,"smoke",id):return false
 d.burnt=s.day
 d.events.push_front(d.events.pop_back())
 note(sim,d,id,"A kitchen fire! "+sim.PEOPLE[id]+" stayed to help.")
 return true

static func pay_debt(sim):
 var d=read(sim.s)
 var due=mini(24,int(d.debt))
 if due<=0:return "Nothing left to pay"
 if not sim.pay(due):return "You need $%d to pay this installment"%due
 d.debt-=due
 if not d.debt:
  for c in d.events.duplicate():
   if c.key=="terms":d.events.erase(c)
 return "Paid $%d  ·  Balance $%d"%[due,d.debt]

static func inherit(candidate,history):
 var d=read(candidate)
 if d.is_empty():return
 history.get_or_add("lights",{}).stories={"log":d.log,"events":d.events,"invitation":d.invite}
 d.events=[]
 d.log=[]
 d.invite={}
 d.last=0
 d.inherited=false
 # The town, community fund, household loans and daily caps survive.

# Outside of the 3D home, one small independent decision per time block.
# Manual control, reserved queues and household funds are never consumed.
static func household(sim,d,index):
 var s=sim.s
 var h=s.extensions.lights.get("hearth",{})
 if h.is_empty() or not s.extensions.lights.get("build",{}).get("owned",false):return
 var roster=sim.Lights.Hearth.roster(sim)
 var a=sim.Lights.Hearth.A
 var plan=s.extensions.lights.build
 for key in h.actors:
  var r=h.actors[key]
  if key=="me" or not roster.has(key) or not r.free or not r.queue.is_empty():continue
  if sim.Lights.Hearth.Together.busy(h,key):continue
  var activity=""
  var effects={}
  var cost=3
  var goal=-1
  var partner=key.begins_with("p")
  var roles=sim.Lights.Bonds.family_state(s)
  var school_day=(int(s.day)-1)%7<5 and index in [1,2]
  var schedule=sim.Lights.Routines
  var focus=0
  var planned=schedule.due(s,key,index)
  var row=schedule.row_for(s,key)
  if not row.is_empty() and row.stamp>=schedule.stamp(s,index):continue
  if partner and person(d,roster[key].id).action==1:
   activity="went to work"
   cost=8
  elif school_day and key.begins_with("c") and roster[key].age>=6 and roster[key].age<22:
   activity="studied with classmates"
   effects.social=12
  elif r.needs[1]<32 or roster[key].age<3:
   activity="took a nap"
   cost=-36
  elif r.needs[0]<42:
   activity="made a snack"
   effects.hunger=38
  elif partner and index==4 and roles.assigned[0]==1 and roles.chores[0]!=s.day:
   sim.Lights.Bonds.chore(sim,key,0)
   activity="did the laundry"
   effects.hygiene=10
  elif plan.clean!=s.day and (r.trait==6 or (partner and roles.assigned[1]==1 and roles.chores[1]!=s.day)):
   if partner:sim.Lights.Bonds.chore(sim,key,1)
   plan.clean=s.day
   activity="cleaned the house"
   effects.hygiene=12
  elif planned>0:
   focus=planned
   var item=schedule.away(sim,key,roster[key],r,focus)
   if item.is_empty():continue
   activity=item[0]
   effects=item[1]
   cost=item[2]
   goal=item[3]
  elif r.needs[4]<42 or index==5:
   activity="called a friend"
   effects.social=26
  elif r.goal==4 and h.plant and not h.water:
   h.water=s.day
   activity="watered the garden"
  elif r.goal==5 and roster[key].age>=12 and plan.wear.has(4):
   plan.wear[plan.wear.find(4)]=0
   activity="fixed an appliance"
   goal=5
  else:
   var target=int(r.goal)
   activity=["tried a recipe","drew the bay","went jogging","wrote a letter","tended the garden","studied a blueprint"][target]
   effects.fun=16
   goal=target
  sim.Lights.Hearth.benefit(sim,key,r,effects,cost)
  if goal>=0 and r.counts[goal]<4:r.counts[goal]+=1
  schedule.save_note(sim,key,index,activity,true,focus)
  var text=roster[key].name+" "+activity
  if goal>=0:text+="  ·  "+a.GOALS[goal]
  h.log.push_front("Day %d  %02d:00   "%[s.day,HOURS[index]/60]+text)
  if h.log.size()>24:h.log.pop_back()
  if index==5 and key.begins_with("p"):note(sim,d,roster[key].id,text)
