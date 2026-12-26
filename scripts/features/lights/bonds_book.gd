extends RefCounted

const V=preload("res://scripts/features/lights/visit_book.gd")
const Family=preload("res://scripts/features/lights/family.gd")
const Kids=preload("res://scripts/features/lights/kids.gd")
const D=V.D
const N=V.N
const Num=V.Num
const KEY="bonds"
const KINDS=["gratitude","grudge","shared","promise","romance","family"]
const CAP=16
const DATES=["Sketch the lighthouse","Plant mint","Race on the pier","Bake a lemon tart","Play by the sea"]
const SKILLS=["painting","sport","coding","cooking","music"]
const THANKS=["I kept your sketch in my favorite book.","See those leaves? Our mint made it!","Next race, you get the inside lane.","I saved you the slice with extra lemon.","I still hum our little tune."]
const LINES=["I wanted to call, but I kept losing my nerve.","The window box looks better with two pairs of hands.","A rematch? Only if we get to stay for ice cream.","The spare mug on my shelf is yours.","I wrote your name in the sand again."]
const TYPES=["Chores","Savings","Parenting"]
const AIMS=["Do the laundry","Tidy the lounge","Save $20","Share a shift","Spend time together","Take a class"]
const INSTRUCTIONS=["Do laundry yourself in Life Together.","Tidy the lounge yourself in Life Together.","Keep $20 more in the bank.","Finish a shared partner shift in Life Together.","Play together in Family Tree under Growth.","Take a class in Family Tree."]
const CLOSURES=["That fresh linen smell is my favorite.","We got our living room back.","We have a little breathing room again.","It feels good to save together.","Thanks for making time to listen.","The best part was cheering from the front row."]
const TOGETHER=["Read our first letters","Plant a wish tree","Race to the lighthouse","Picnic on the porch","Dance under the stars"]
const MILESTONES=["Your first line still makes me blush.","We tied a ribbon for each year ahead.","You let me win. I know you did.","The cookies crumbled. We ate every last bit.","For once we danced until the tide came in."]

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func initial(s):
 return {"on":false,"day":int(s.day),"crush":-1,"offer":-1,"asked":0,"pact":{},"planned":0,"house":{},"people":{}}

static func state(sim):
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():d.merge(initial(sim.s))
 return d

static func blank():
 return {"grace":0,"grudge":0,"envy":0,"ex":0,"letter":0,"recall":0,"peace":0,"celebrated":0,"friends_only":false,"log":[]}

static func person(s,id):
 return read(s).get("people",{}).get(str(int(id)),blank())

static func row(sim,id):
 return state(sim).people.get_or_add(str(int(id)),blank())

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 var sample=initial(s)
 if d.size()!=sample.size() or not d.has_all(sample.keys()) or not d.on is bool:return false
 if not Num.integer(d.day,1,s.day) or not Num.integer(d.asked,0,s.day) or not Num.integer(d.planned,0,s.day):return false
 for id in [d.crush,d.offer]:
  if id!=-1 and (not D._adult(id) or not D._unrelated(s,id)):return false
 if d.offer>0 and d.asked==0:return false
 if not d.pact is Dictionary or not d.house is Dictionary or not d.people is Dictionary:return false
 var p=d.pact
 if not p.is_empty():
  if p.size()!=3 or not D._adult(p.get("id")) or not Num.integer(p.get("goal"),0,4):return false
  if d.planned==0 or p.get("due")!=d.planned+1 or p.due<s.day:return false
 var a=d.house
 if not a.is_empty():
  if a.size()!=7 or not D._adult(a.get("id")) or not Num.integer(a.get("day"),1,s.day):return false
  if not Num.integer(a.get("since"),1,a.day) or not Num.integer(a.get("job"),-1,5):return false
  if not a.get("done") is bool or (a.done and int(a.job) not in [0,1,3]):return false
  if not Num.integer(a.get("target"),0,INF) or (a.job==2)!=(a.target>0):return false
  if not a.get("child") is String or (a.child!="" and a.child not in Kids.NAMES and a.child not in N.CHILDREN):return false
  if (a.job>=4)!=(a.child!=""):return false
 var fields=blank()
 for key in d.people:
  if not key is String or not key.is_valid_int() or key!=str(int(key)) or not D._adult(int(key)):return false
  var r=d.people[key]
  if not r is Dictionary or r.size()!=fields.size() or not r.has_all(fields.keys()):return false
  for field in ["grace","grudge","envy"]:
   if not Num.integer(r[field],0,24):return false
  for field in ["letter","ex","recall","peace","celebrated"]:
   if not Num.integer(r[field],0,s.day):return false
  if not r.friends_only is bool or not r.log is Array or r.log.size()>CAP:return false
  var prev=int(s.day)
  for m in r.log:
   if not m is Dictionary or m.size()!=4 or not Num.integer(m.get("day"),1,prev):return false
   if m.get("kind") not in KINDS or not Num.integer(m.get("weight"),-12,12):return false
   if not m.get("text") is String or m.text.strip_edges()=="" or m.text.length()>100:return false
   prev=int(m.day)
 return true

# A memory belongs to the person who lived through it. Events already paid by
# Visits use record directly so a shared action never pays trust twice.
static func record(sim,id,kind,text,weight):
 if not sim.is_solo() or not D._adult(id) or not text is String or text.strip_edges()=="":return false
 if kind not in KINDS:kind="shared"
 var r=row(sim,id)
 var note=text.strip_edges().left(100)
 for m in r.log:
  if m.day<sim.s.day:break
  if m.kind==kind and m.text==note:return false
 var w=clampi(int(weight),-12,12)
 if w<0:r.grudge=mini(24,int(r.grudge)-w)
 elif w>0:r.grace=mini(24,int(r.grace)+w)
 r.log.push_front({"day":int(sim.s.day),"kind":kind,"text":note,"weight":w})
 if r.log.size()>CAP:r.log.pop_back()
 sim.dirty=true
 return true

static func remember(sim,id,kind,text,weight):
 if not record(sim,id,kind,text,weight):return false
 var change=clampi(int(weight),-12,12)
 if change:V._change(sim,int(id),0,change,roundi(change*.5))
 return true

static func affection(sim,id):
 var r=person(sim.s,id)
 var v=V.profile(sim.s,id)
 return clampi(sim.greet(id)+int(v.trust)/2+int(v.love)/2+int(r.grace)-int(r.grudge)*2-int(r.envy)*3,0,100)

static func target(s,id):
 return [25,21,24,23,19][V.personality(s,id)]

static func unresolved(s,id):
 var r=person(s,id)
 return r.grudge>=4 or r.envy>0 or V.profile(s,id).hurt

static func ready(sim,id):
 return D.phase(sim.s,id)=="ready" and sim.greet(id)>=D.MIN_BOND and affection(sim,id)>=target(sim.s,id) and not unresolved(sim.s,id)

static func change_tension(sim,amount):
 var s=sim.s
 var id=N.partner(s)
 if id<0:return
 var d=sim.extension_state("lights").get_or_add("family",{})
 var live=Family.read({"data":d,"s":s})
 if not is_same(d,live):d.merge(live,true)
 d.tension=clampi(int(d.tension)+amount,0,6)
 sim.dirty=true

static func family_state(s):
 var d=s.extensions.get("lights",{}).get("family",{})
 return Family.read({"s":s,"data":d})

# First Date owns active, booking, keepsake and photo data, including the
# same-day cooldown. Keeping that contract also protects old family saves.
static func dated(sim,id,op):
 var d=state(sim)
 var r=row(sim,id)
 d.offer=-1
 d.asked=sim.s.day
 match op:
  "ask":
   d.crush=-1
   r.friends_only=false
   record(sim,id,"romance","We agreed to meet at White Beach.",2)
  "friends":
   if d.crush==id:d.crush=-1
   r.friends_only=true
   record(sim,id,"shared","We chose to keep our friendship.",0)
  "couple":
   record(sim,id,"romance","We found our way back to each other." if r.ex else "We became a couple by the sea.",5)
   r.ex=0
   r.envy=0
   d.house={}
  "ex":
   d.house={}
   r.friends_only=true
   r.ex=sim.s.day
   r.envy=0
   record(sim,id,"romance","We broke up. I kept our photo.",-5)

static func visited(sim,id,op,label):
 var r=row(sim,id)
 if op=="sorry":r.grudge=maxi(0,int(r.grudge)-5)
 var kind={"fight":"grudge","help":"gratitude","gift":"gratitude","love":"romance"}.get(op,"shared")
 var w={"fight":-5,"help":3,"gift":2,"love":3,"sorry":0}.get(op,1)
 record(sim,id,kind,label,w)

static func offer(sim):
 var d=read(sim.s)
 var id=int(d.get("offer",-1))
 return id if id>0 and ready(sim,id) and V.Residents.attached(sim.s,id)<0 else -1

static func overnight(sim):
 var s=sim.s
 var d=read(s)
 if not d.get("on",false) or d.day>=s.day:return
 d.day=int(s.day)
 if not d.pact.is_empty():
  var p=d.pact
  var name=sim.PEOPLE[int(p.id)]
  if p.due<s.day:
   remember(sim,p.id,"promise","I waited alone. "+DATES[p.goal]+" never happened.",-6)
   if N.partner(s)==p.id:change_tension(sim,2)
   sim.event("I missed my promise to "+name+".")
   d.pact={}
  elif p.due==s.day:sim.event("I promised "+name+" a day together. See Heart to Heart.")
 settle(sim)
 var partner=N.partner(s)
 if partner>0 and milestone(s,partner):
  sim.event("Another week with "+sim.PEOPLE[partner]+"! Celebrate in Heart to Heart.")
 elif not N.family(s).is_empty() and (int(s.day)-int(N.family(s).since))%3==1:
  sim.event(sim.PEOPLE[partner]+" wants to talk about "+TYPES[issue(s)].to_lower()+" in Heart to Heart.")
 d.offer=-1
 if D.active(s).is_empty() and (d.asked==0 or s.day>=d.asked+3):
  var score=-1
  for id in V.IDS:
   if not ready(sim,id) or V.Residents.attached(s,id)>0:continue
   if person(s,id).friends_only:continue
   var value=affection(sim,id)+(50 if d.crush==id else 0)
   if value>score:
    score=value
    d.offer=id
  if d.offer>0:
   d.asked=int(s.day)
   sim.event(sim.PEOPLE[d.offer]+" left a love note in Heart to Heart.")
 sim.dirty=true

static func plan(sim,id):
 var s=sim.s
 var d=read(s)
 if not D._adult(id) or not d.get("on",false):return "Choose a neighbor first."
 if not d.pact.is_empty():return "Keep your existing promise first."
 if d.planned==s.day:return "You already made plans today."
 if V.profile(s,id).hurt:return "Visit and apologize first."
 if s.time+5>1439:return "Make plans tomorrow."
 d.planned=int(s.day)
 d.pact={"id":int(id),"goal":V.personality(s,id),"due":int(s.day)+1}
 sim.advance(5)
 record(sim,id,"promise","Tomorrow we will "+DATES[d.pact.goal].to_lower()+".",0)
 sim.save()
 return "See you tomorrow!"

static func keep(sim,id,cancel=false):
 var s=sim.s
 var d=read(s)
 var p=d.pact
 if p.get("id")!=id:return "No promise to keep."
 if not cancel and p.due!=s.day:return "See you on Day %d."%p.due
 if not cancel and V.Residents.date_guest(s)>0:return "Finish the White Beach date first."
 if s.time+(5 if cancel else 30)>1439:return "It's too late to call."
 d.pact={}
 if cancel:
  sim.advance(5)
  remember(sim,id,"promise","Thanks for letting me know you couldn't come.",-1)
 else:
  sim.advance(30,2)
  remember(sim,id,"promise",THANKS[p.goal],5)
  sim.reward(id,2)
  V.Daily.benefit(sim,{"fun":16,"social":22},SKILLS[p.goal])
  if N.partner(s)==id:change_tension(sim,-2)
  sim.event("I kept my promise to "+sim.PEOPLE[id]+".")
 sim.save()
 return "Let's try another day." if cancel else THANKS[p.goal]

static func council(s):
 var f=N.family(s)
 var a=read(s).get("house",{})
 return a if not a.is_empty() and a.id==f.get("who") and a.since==f.get("since") else {}

static func child(s):
 for k in Kids.profiles(s):
  if Kids.at_home(s,k) and Kids.Years.age(s,k.born)<18:return k
 return {}

static func issue(s):
 var d=family_state(s)
 if not child(s).is_empty() and int(s.day)%3==0:return 2
 if d.tension>=3 or d.assigned.count(1) in [0,3]:return 0
 if s.bank+s.cash<100 or debt(s)>0:return 1
 return int(s.day)%2

static func debt(s):
 return int(s.extensions.get("lights",{}).get("stories",{}).get("debt",0))

# Completing a 3D chore and doing it in Life Together share today's credit.
# An autonomous partner can take their turn but cannot keep the player's word.
static func chore(sim,k,job):
 var s=sim.s
 var id=N.family(s).get("who",-1)
 if id<=0 or k not in ["me","p"+str(int(id))]:return
 var family=family_state(s)
 if family.chores[job]==s.day:return
 var actor=int(k!="me")
 var pledge=council(s)
 if actor and pledge.get("job",-1)==job and pledge.day==s.day:return
 family.chores[job]=s.day
 if not actor:worked(s,job)
 var same=actor==family.assigned[job]
 family.tension=clampi(int(family.tension)+(-1 if same else 1),0,6)
 sim.extension_state("lights").get_or_add("family",{}).merge(family,true)
 record(sim,id,"family",Family.JOBS[job]+(" · We kept to our plan." if same else " · One of us covered for the other."),1 if same else -1)

# Count the person who actually did the work, even if the chore list or
# shared-pay switch is changed again by the time everyone goes to sleep.
static func worked(s,job):
 var a=council(s)
 if a.get("job")==job and a.day==s.day:a.done=true

static func complete(s,a):
 match int(a.job):
  0,1,3:return a.done
  2:return s.bank>=a.target
  4,5:
   var f=N.family(s)
   for k in Kids.profiles(s):
    if k.name==a.child:
     if a.job==4:return (f.name==k.name and f.care>=a.day) or k.get("diary",{}).get("day",0)>=a.day
     return k.last>=a.day
 return false

static func settle(sim):
 var s=sim.s
 var a=council(s)
 if a.is_empty() or a.day>=s.day:return
 read(s).house={}
 if a.job<0:return
 var kept=complete(s,a)
 var outcome=CLOSURES[a.job] if kept else "We missed our plan · "+AIMS[a.job]
 if kept and a.child!="":Kids.add_bond(s,a.child,4)
 remember(sim,a.id,"family",outcome,4 if kept else -3)
 change_tension(sim,-2 if kept else 2)
 sim.event(sim.PEOPLE[int(a.id)]+" · "+outcome)

static func discuss(sim,id,topic,pick):
 var s=sim.s
 var f=N.family(s)
 if f.get("who")!=id:return "Move in together first."
 if not council(s).is_empty():return "Check back tomorrow."
 if pick not in [0,1,2] or topic not in [0,1,2]:return "Choose how to respond."
 if s.time+15>1439:return "Save this conversation for tomorrow."
 var k=child(s)
 if topic==2 and k.is_empty():return "No children at home today."
 var job=topic*2+pick if pick!=2 else -1
 var d=family_state(s)
 if job in [0,1] and d.chores[job]==s.day:return "That's done. Choose another chore."
 if job==3 and d.shift==s.day:return "Your partner already finished a shift."
 var a={"id":int(id),"day":int(s.day),"since":int(f.since),"job":job,"target":0,"child":"","done":false}
 match job:
  0,1:
   for i in 2:
    if d.chores[i]<s.day:d.assigned[i]=int(job!=i)
  2:a.target=int(s.bank)+20
  3:d.shared=true
  4,5:a.child=k.name
 sim.extension_state("lights").get_or_add("family",{}).merge(d,true)
 read(s).house=a
 sim.advance(15)
 if job<0:
  remember(sim,id,"family","You brushed aside my worries about "+TYPES[topic].to_lower()+".",-3)
  change_tension(sim,2)
  V.Daily.benefit(sim,{"social":-8})
 else:
  record(sim,id,"family","Today's plan · "+AIMS[job],0)
  V.Daily.benefit(sim,{"social":8})
 sim.save()
 return "I needed you to hear me." if job<0 else INSTRUCTIONS[job]

static func milestone(s,id):
 if id<=0 or N.partner(s)!=id or person(s,id).celebrated==s.day:return 0
 var wedding=int(N.family(s).get("wedding",0))
 var days=int(s.day)-(wedding if wedding else int(D.active(s).day))
 return days/7 if days>0 and days%7==0 else 0

static func celebrate(sim,id):
 var s=sim.s
 var weeks=milestone(s,id)
 if not weeks:return "Another day."
 var d=family_state(s)
 if d.apart:return "Make up in Life Together first."
 if unresolved(s,id) or d.tension>=4:return "Let's talk things through first."
 if s.time+40>1439:return "It's too late for an outing."
 var t=V.personality(s,id)
 row(sim,id).celebrated=int(s.day)
 sim.advance(40)
 remember(sim,id,"romance",MILESTONES[t],8)
 sim.reward(id,2)
 change_tension(sim,-2)
 V.Daily.benefit(sim,{"fun":24,"social":26},SKILLS[t])
 sim.event("Another week with "+sim.PEOPLE[id]+" · "+TOGETHER[t])
 sim.save()
 return MILESTONES[t]

static func write_letter(sim,id):
 var s=sim.s
 if not D._adult(id) or not read(s).get("on",false):return "Choose a neighbor first."
 var r=person(s,id)
 var other=N.partner(s)
 var flirt=other>0 and other!=id
 if not D._unrelated(s,id):return "Family only."
 if r.letter==s.day:return "You wrote today already."
 if unresolved(s,id):return "Clear the air first."
 if s.time+10>1439:return "Write tomorrow."
 if V.Residents.attached(s,id)>0:return "They're seeing someone."
 if other<0 and D.active(s).get("who",id)!=id:return "Finish your date first."
 if other==id and family_state(s).apart:return "Make up in Life Together first."
 var writer=row(sim,id)
 writer.letter=int(s.day)
 if other<0:writer.friends_only=false
 sim.advance(10)
 remember(sim,id,"romance",LINES[V.personality(s,id)],3)
 sim.reward(id,1)
 if flirt:
  var partner=row(sim,other)
  partner.envy=mini(24,int(partner.envy)+5)
  remember(sim,other,"grudge","I saw the love note you wrote to "+sim.PEOPLE[id]+".",-4)
  change_tension(sim,3)
  sim.event(sim.PEOPLE[other]+" saw my letter and felt jealous.")
 elif other<0 and D.active(s).is_empty():read(s).crush=id
 sim.save()
 return "Talk to "+sim.PEOPLE[other]+" about the letter." if flirt else LINES[V.personality(s,id)]

static func repair(sim,id):
 var s=sim.s
 if not D._adult(id):return "Choose a neighbor first."
 var r=person(s,id)
 if r.peace==s.day:return "Let's think it over tonight."
 if V.profile(s,id).hurt:return "Apologize in Visits first."
 if r.envy==0 and r.grudge==0:return "Nothing to mend today."
 if s.time+20>1439:return "Talk tomorrow."
 var jealous=r.envy>0
 r.peace=int(s.day)
 r.envy=maxi(0,int(r.envy)-5)
 r.grudge=maxi(0,int(r.grudge)-6)
 sim.advance(20)
 remember(sim,id,"gratitude","We talked about boundaries." if jealous else "You listened. We can start over.",2)
 if N.partner(s)==id:change_tension(sim,-2)
 sim.save()
 return "Let's take our time." if unresolved(s,id) else "Thank you for hearing me."

static func recall(sim,id,index):
 var r=person(sim.s,id)
 if not Num.integer(index,0,r.log.size()-1):return "Make a memory together first."
 var m=r.log[index]
 if m.weight<0:return repair(sim,id)
 if r.recall==sim.s.day:return "Save another memory for tomorrow."
 if sim.s.time+10>1439:return "Talk tomorrow."
 if unresolved(sim.s,id):return "Clear the air first."
 if m.day>=sim.s.day:return "Let's look back on this tomorrow."
 r.recall=int(sim.s.day)
 sim.advance(10)
 var gain=3 if m.weight>=4 else 1
 V._change(sim,id,1,gain,gain)
 V.Daily.benefit(sim,{"fun":5*gain,"social":9})
 if N.partner(sim.s)==id:change_tension(sim,-1)
 sim.save()
 return "I remember every detail.  +%d trust"%gain
