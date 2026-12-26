extends RefCounted

const Legacy=preload("res://scripts/features/legacy_english.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const N=Residents.Neighborhood
const D=Residents.Date
const Num=Residents.Num
const Daily=Residents.Daily
const SCENES=preload("res://scripts/features/lights/visit_stories.gd").SCENES
const IDS=Residents.IDS
const KEY="visits"
const MAX_LOG=48
const GIFTS=["Mystery novel","Potted mint","Mini racer","Maple cookies","Shell chimes"]
const TASTES=["Bookworm","Plant lover","Racing fan","Sweet tooth","Sea lover"]
const PRICES=[6,4,9,5,7]
const PLACES=["desk by the window","balcony shelf","little garage","dining table","bedroom window"]
const TOPICS=["Tell sea stories","Plant mint","Talk racing","Swap recipes","Count stars"]
const OPS=["chat","joke","secret","gift","visit","invite","help","love","walk","game","fight","sorry"]
const LABELS=["Chat","Joke","Open up","Give gift","Visit","Invite","Help out","Hold hands","Walk together","Play together","Snap","Apologize"]
const TIMES=[10,5,20,5,30,15,25,15,0,0,5,15]

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func state(sim):
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():d.merge({"people":{},"log":[],"stamp":0,"mail":[]})
 return d

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=4 or not d.get("people") is Dictionary or not d.get("log") is Array or not d.get("mail") is Array:return false
 if not Num.integer(d.get("stamp"),0,3*s.day) or d.log.size()>MAX_LOG or d.mail.size()>3:return false
 for key in d.people:
  if not key is String or not key.is_valid_int() or key!=str(int(key)) or int(key) not in IDS:return false
  var a=d.people[key]
  if not a is Dictionary or a.size()!=6 or not a.get("hurt") is bool:return false
  for field in ["trust","love"]:
   if not Num.integer(a.get(field),0,100):return false
  for field in ["since","day"]:
   if not Num.integer(a.get(field),0,s.day):return false
  if a.since==0 and a.love>0:return false
  if not Num.integer(a.get("mask"),0,(1<<OPS.size())-1) or (a.day==0 and a.mask!=0):return false
 var latest=int(s.day)
 for entry in d.log:
  if not entry is Dictionary or entry.size()!=5 or not D._adult(entry.get("id")):return false
  if not Num.integer(entry.get("day"),1,latest):return false
  latest=int(entry.day)
  for field in ["name","label","text"]:
   var limit={"name":24,"label":56,"text":110}[field]
   if not entry.get(field) is String or entry[field].strip_edges()=="" or entry[field].length()>limit:return false
 var stamp=0
 for m in d.mail:
  if not m is Dictionary or m.size()!=4 or not D._adult(m.get("id")):return false
  if not Num.integer(m.get("stamp"),stamp+1,d.stamp) or not Num.integer(m.get("scene"),0,SCENES.size()-1):return false
  if not Num.integer(m.get("choice"),0,1) or (int(m.stamp)-1)%3!=int(m.scene)%3:return false
  stamp=int(m.stamp)
 return true

static func inherit_house(candidate,history):
 var home=candidate.extensions.get("lights",{}).get("build",{})
 if home.get("invite",0)==candidate.day:home.until=maxi(1,floori(candidate.time))
 var d=read(candidate)
 if d.is_empty():return
 # The family keeps the album, but a successor has a fresh relationship
 # with every neighbour. Do not re-offer a resolved event on the same day.
 history.get_or_add("lights",{}).visits={"people":d.people,"log":d.log.duplicate(true)}
 d.people={}
 d.mail=[]

static func visitor(s):
 var id=N.villa_visitor(s)
 return id if id>0 else N.visitor(s)

static func slot(s):
 return 3*(int(s.day)-1)+(1 if s.time<720 else (2 if s.time<1080 else 3))

static func _due(d,day):
 return not d.get("mail",[]).is_empty() and d.mail[0].stamp<=(day-1)*3

static func notice(s):
 var d=read(s)
 if _due(d,s.day):return "Neighbor mail"
 if s.time<480 or s.time>=1380 or d.get("stamp",0)>=slot(s):return ""
 if s.time<720:return "At the door"
 return "Afternoon call" if s.time<1080 else "Evening call"

static func _out(s,id):
 var plan=s.extensions.get("lights",{}).get("walk",{}).get("route",{})
 if plan.get("day",0)==s.day and plan.get("who",-1)==id:return true
 var a=D.active(s)
 return a.get("who")==id and a.get("step")=="booked" and a.day==s.day and s.time<=D.LAST

static func scene(s):
 var d=read(s)
 if _due(d,s.day):return d.mail[0]
 if notice(s)=="":return {}
 var n=slot(s)
 var period=(n-1)%3
 # A shuffled four-day run per time of day. Reloading cannot reroll it.
 var block=(int(s.day)-1)/4
 var seed_value=Residents.number(s,303+period+block*31)
 var index=(int(s.day)-1+(seed_value%4 if block or period else 0))%4
 var start=0 if n==1 else Residents.number(s,719+n)%IDS.size()
 for k in IDS.size():
  var id=IDS[(start+k)%IDS.size()]
  if id==visitor(s) or id==N.family(s).get("who") or _out(s,id):continue
  return {"stamp":n,"scene":3*index+period,"id":id,"choice":-1}
 return {}

static func personality(s,id):return Residents.number(s,id)%5

static func profile(s,id):
 var a=read(s).get("people",{}).get(str(int(id)),{})
 var row=a.duplicate()
 if row.is_empty():row={"day":0,"mask":0,"trust":0,"love":0,"hurt":false,"since":0}
 var since=int(D.active(s).asked) if N.partner(s)==id else 0
 if since!=row.since:
  row.since=since
  row.love=0
 return row

static func _record(sim,id,label,note):
 var logbook=state(sim).log
 logbook.push_front({"day":int(sim.s.day),"id":int(id),"name":Daily.name_of(sim.s),"label":label.left(56),"text":note.left(110)})
 if logbook.size()>MAX_LOG:logbook.pop_back()
 sim.dirty=true

static func _change(sim,id,friendship,trust,love=0):
 var row=profile(sim.s,id)
 if friendship>0:sim.reward(int(id),friendship)
 row.trust=clampi(row.trust+trust,0,100)
 if row.since>0:row.love=clampi(row.love+love,0,100)
 state(sim).people[str(int(id))]=row
 sim.dirty=true

# Callers own the surrounding transaction. Record once per shared activity.
static func remember(sim,who,label):
 if not sim.is_solo() or not D._adult(who) or not label is String or label.strip_edges()=="":return
 var id=int(who)
 var title=label.strip_edges().left(56)
 for entry in read(sim.s).get("log",[]):
  if entry.day!=sim.s.day:break
  if entry.id==id and (entry.label==title or Legacy.display(entry.label)==Legacy.display(title)):return
 _change(sim,id,0,1)
 _record(sim,id,title,"Even the sea breeze remembers that day together.")
 sim.Lights.Bonds.visited(sim,id,"shared",title)

static func home_reason(sim,id):
 var s=sim.s
 var build=s.extensions.get("lights",{}).get("build",{})
 if not build.get("owned",false) and not sim.housed():return "Rent an apartment or build a house to host."
 if N.family(s).get("who")==id:return "Already living together"
 if visitor(s)>0:return "Spend time with your guest first"
 var unfinished=sim.Lights.Calls.pending(s)
 if unfinished!="":return unfinished
 if _out(s,id):return "Keep your plans first"
 if s.time<480 or s.time>=1260:return "Invite between 08:00 and 21:00"
 if build.get("invite",0)==s.day or N.data(s).get("invited",0)==s.day:return "You've already hosted today"
 return ""

static func _welcome(sim,id):
 var s=sim.s
 var end=mini(1439,ceili(s.time)+180)
 var build=s.extensions.get("lights",{}).get("build",{})
 if build.get("owned",false):
  build.invite=s.day
  build.host=id
  build.bond=false
  build.until=end
 else:
  var n=sim.extension_state(N.KEY)
  n.invited=s.day
  n.guest=id
  n.until=end
 sim.Lights.Calls.begin(sim,id,true)

static func leave(sim,id):
 if visitor(sim.s)!=id or id<=0:return false
 var s=sim.s
 if N.villa_visitor(s)==id:s.extensions.lights.build.until=maxi(1,floori(s.time))
 else:N.data(s).until=maxi(1,floori(s.time))
 _record(sim,id,"Say goodbye","See you for tea next time.")
 sim.save()
 return true

static func gift_label(gift):
 if gift=="food":return "Food +1"
 if gift=="cash":return "Cash +$8"
 return Daily.TITLES[Daily.SKILLS.find(gift)]+" XP"

static func respond(sim,event,pick):
 var s=sim.s
 var current=scene(s)
 if current.is_empty() or event!=current or not sim.is_solo():return "That chapter has closed"
 var row=SCENES[int(current.scene)]
 var id=int(current.id)
 var d=state(sim)
 if current.choice>=0:
  if pick!=0:return "Tap to open your reply"
  var choice=row[2+int(current.choice)]
  var gift=choice[6]
  if gift=="food":s.meals+=1
  elif gift=="cash":s.cash+=8
  else:Daily.benefit(sim,{},gift)
  _change(sim,id,0,1)
  d.mail.pop_front()
  _record(sim,id,row[0]+" · Reply",choice[5])
  sim.Lights.Bonds.visited(sim,id,"shared",choice[5])
  sim.save()
  return "Gift from "+sim.PEOPLE[id]+" · "+gift_label(gift)
 if pick==2:
  d.stamp=current.stamp
  _record(sim,id,row[0],"Busy now. Let's talk later.")
  sim.save()
  return "Declined. Today's plans stay the same."
 if pick not in [0,1]:return "Pick a response"
 var option=row[2+pick]
 if s.time+option[1]>1439:return "It's late. Get some rest."
 if option.size()>7 and option[7]:
  var reason=home_reason(sim,id)
  if reason!="":return reason
 if not sim.pay(option[2]):return "Short on cash. Try something else."
 sim.advance(option[1])
 if option.size()>7 and option[7]:_welcome(sim,id)
 _change(sim,id,2,4)
 Daily.benefit(sim,{"fun":10,"social":20},option[3])
 d.stamp=current.stamp
 d.mail.append({"stamp":current.stamp,"scene":current.scene,"id":id,"choice":pick})
 _record(sim,id,row[0]+" · "+option[0],option[4])
 sim.Lights.Bonds.visited(sim,id,"help",option[4])
 var message=sim.PEOPLE[id]+" · "+option[0]
 sim.event(message)
 if Residents.active(s):Residents.bulletin(sim,message)
 sim.save()
 return option[4]+" Expect a letter tomorrow."

static func latest(s,id):
 for entry in read(s).get("log",[]):
  if entry.id==id:return entry
 return {}

static func used(s,id,i):
 var row=read(s).get("people",{}).get(str(int(id)),{})
 return row.get("day",0)==s.day and int(row.mask)&(1<<i)!=0

static func check_action(sim,id,op):
 var s=sim.s
 if not sim.is_solo() or not D._adult(id) or op not in OPS:return "Pick an adult neighbor"
 var row=profile(s,id)
 if op=="invite" and visitor(s)==id:return ""
 if op=="sorry":
  if not row.hurt:return "No hard feelings here"
 elif row.hurt:return "Things are tense. Apologize first."
 if op in ["walk","game"]:
  if _out(s,id):return "Keep your plans first"
  if visitor(s)==id:return "Say goodbye before going out"
  return ""
 if used(s,id,OPS.find(op)):return "Tried today. Come back tomorrow."
 if s.time+TIMES[OPS.find(op)]>1439:return "Too late. Talk tomorrow."
 if Residents.date_guest(s)==id:return "Your date is waiting at White Beach"
 if op=="invite":return home_reason(sim,id)
 if op=="visit":
  if _out(s,id):return "Meet outside as planned first"
  return N.blocked(sim,id,"visit")
 if op=="love":
  if N.partner(s)!=id or not D._unrelated(s,id):return "Only partners hold hands. Check Life Together."
  var pair=s.extensions.get("lights",{}).get("family",{})
  if pair.get("pair")==id and pair.get("apart",false):return "Make up in Life Together first"
 return ""

static func interact(sim,id,op,gift=-1):
 var why=check_action(sim,id,op)
 if why!="":return why
 var s=sim.s
 if op in ["walk","game"]:return ""
 if op=="invite" and visitor(s)==id:
  leave(sim,id)
  return "Said goodbye until next time"
 if op=="gift":
  if not Num.integer(gift,0,4):return "Pick a gift"
  if not sim.pay(PRICES[gift]):return "Short on cash. Try another gift."
 var i=OPS.find(op)
 var t=personality(s,id)
 var row=profile(s,id)
 var title=LABELS[i]
 var reply=""
 var trust=2
 var love=0
 var bond=1
 var skill=""
 var fun=6
 var minutes=TIMES[i]
 match op:
  "chat":
   var past=latest(s,id)
   title=TOPICS[t]
   reply="Remember “"+past.label+"”?" if not past.is_empty() else "You love it too? We lost track of time."
   trust=3 if t==0 else 2
  "joke":
   if t==0 and row.trust<5:
    reply="Wait, let me get the joke."
    trust=0
    bond=0
   else:
    reply="I'm saving that one for our next party!"
    trust=4 if t==2 else 2
    fun=14
  "secret":
   if row.trust<(8 if t==0 else 5):return "Not ready. Chat or give gifts to reach %d trust."%(8 if t==0 else 5)
   reply="Here's a secret. "+Residents.SECRETS[t]+"."
   trust=5
   bond=3
  "gift":
   title="Gave "+GIFTS[gift]
   var favorite=t==gift
   reply="Just what I wanted! I'll put it by the "+PLACES[t]+"." if favorite else "Thanks! Next time, can we talk about "+GIFTS[t]+"?"
   trust=5 if favorite else 1
   bond=4 if favorite else 1
   love=2 if favorite else 0
  "visit","invite":
   var goal=[6,2,4,3,3][t]
   if row.trust<goal and sim.greet(id)<goal:
    return "Let's get closer. Reach %d friendship or trust."%goal
   if op=="visit":
    sim.extension_state(N.KEY).visited=s.day
    reply="Step inside! We have two hours together."
   else:reply="I brought snacks! I can stay three hours."
   trust=4 if t==3 else 3
   bond=2
  "help":
   title=["Sort books","Repot plants","Tune a racer","Make dinner","Fix the chime"][t]
   skill=["painting","sport","coding","cooking","music"][t]
   reply=["Borrow the adventure novel on the top shelf.","One empty pot, just right for the seedlings.","Hear that motor purr!","Here's your share. Warm it up at home.","Every breeze will remind me of you."][t]
   if t==3:s.meals+=1
   trust=5 if t==1 else 3
   bond=2
  "love":
   title="Hold hands by the sea"
   reply="Look! Even our reflections are holding hands."
   love=8 if t==4 else 5
   trust=3
  "fight":
   title="Harsh words"
   reply="I need some time alone. Let's talk later."
   row.hurt=true
   trust=-6
   love=-5
   bond=0
   fun=-8
  "sorry":
   title="Clear the air"
   reply="Thanks for listening. Let's make up."
   row.hurt=false
   trust=2
   love=1
   bond=0
 if row.day!=s.day:
  row.day=int(s.day)
  row.mask=0
 row.mask=int(row.mask)|(1<<i)
 var d=state(sim)
 d.people[str(int(id))]=row
 sim.advance(minutes)
 if op=="invite":_welcome(sim,id)
 if op=="visit":sim.Lights.Calls.begin(sim,id)
 _change(sim,id,bond,trust,love)
 Daily.benefit(sim,{"social":-4 if op=="fight" else 12,"fun":fun},skill)
 _record(sim,id,title,reply)
 sim.Lights.Bonds.visited(sim,id,op,title+" · "+reply)
 if op in ["invite","visit","help","love","sorry"]:sim.event(sim.PEOPLE[id]+" · "+title)
 sim.save()
 return reply
