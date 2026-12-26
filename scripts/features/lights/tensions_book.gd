extends RefCounted

const H=preload("res://scripts/features/lights/hearth_book.gd")
const Num=H.Num
const KEY="tensions"
const TITLES=["Whose turn?","Quiet hours","Uneven chores","Time together","A joke too far"]
const NEED=[0,2,1,0,2]
const PLANS=["Play together","Share housework","Quiet time"]
const JOBS=[["cards","party"],["26","tidy","3","31","bake","party"],["rest","1","29","21"]]
const JOURNAL=["Left unresolved","Called a truce","Made peace","Played together","Shared the chores","Found space"]
const LIMIT=9

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=5 or not H.N.Date._adult(d.get("id")) or not Num.integer(d.get("since"),1,s.day):return false
 if not Num.integer(d.get("last"),d.since,s.day) or not d.get("log") is Array or d.log.size()>LIMIT:return false
 var prev=int(d.last)+1
 for row in d.log:
  if not row is Array or row.size()!=5 or not Num.integer(row[0],d.since,prev-1):return false
  if not Num.integer(row[1],0,TITLES.size()-1) or not Num.integer(row[4],0,JOURNAL.size()-1):return false
  if not H._person(row[2]) or not H._person(row[3]) or row[2]==row[3]:return false
  prev=int(row[0])
 var q=d.get("talk")
 if not q is Dictionary:return false
 if q.is_empty():return not d.log.is_empty() and d.log[0][0]==d.last
 if q.size()!=11 or (not d.log.is_empty() and d.log[0][0]>=d.last):return false
 if not H._person(q.get("a")) or not H._person(q.get("b")) or q.a==q.b:return false
 if not Num.integer(q.get("topic"),0,TITLES.size()-1) or not Num.integer(q.get("item"),0,H.P.STUFF.size()-1):return false
 if (q.topic==0)!=(q.item>0):return false
 if not Num.integer(q.get("heat"),0,6) or not Num.integer(q.get("heard"),0,3):return false
 if not q.get("pause") is bool or not q.get("drift") is bool:return false
 if not Num.integer(q.get("plan"),-1,PLANS.size()-1) or not Num.integer(q.get("agreed"),0,s.day):return false
 if not q.get("by") is String:return false
 if q.plan<0:return q.agreed==0 and q.get("by")==""
 return q.agreed>=d.last and q.heard==3 and q.heat<=2 and q.get("by") in [q.a,q.b]

# The saved pair and move-in day identify a household. A change of partner
# cannot carry a quarrel or a promise into the new household.
static func read(s):
 var d=s.get("extensions",{}).get("lights",{}).get(KEY,{})
 var f=H.N.family(s)
 if f.is_empty() or d.get("id",-1)!=f.who or d.get("since",0)!=f.since:return {}
 return d

static func notice(s):
 var q=read(s).get("talk",{})
 if q.is_empty():return ""
 return "Follow up" if q.plan>=0 else "Family talk"

static func members(sim):
 var list=H.roster(sim)
 for k in list.keys():
  if list[k].age<3:list.erase(k)
 return list

static func actors(s):
 return s.extensions.get("lights",{}).get("hearth",{}).get("actors",{})

static func trait_of(s,k):
 var r=actors(s).get(k,{})
 if r.has("trait"):return int(r.trait)
 if k=="me":return int(H.Daily.read(s).get("nature",3))
 if k.begins_with("p"):return H.Visits.personality(s,int(k.substr(1)))
 return 5

# Family Roots is optional. Learned traits influence new arguments,
# but a later lesson cannot change the starting heat of an old one.
static func sensitive(sim,k,topic):
 var values=sim.Lights.Roots.read(sim.s).get(k,{}).get("now",[])
 if not values.is_empty():
  var axis=[0,1,2,1,0][topic]
  var side=[1,-1,-1,1,-1][topic]
  if int(values[axis])*side>=2:return sim.Lights.Roots.LABELS[axis][int(side>0)]
 var nature=trait_of(sim.s,k)
 if (nature==6 and topic==2) or (nature==9 and topic in [1,4]) or (nature==3 and topic==3):
  return H.A.NATURE[nature]
 return ""

static func name(sim,k):
 if k=="me":return H.Daily.name_of(sim.s)
 if k.begins_with("c"):return k.substr(1)
 return sim.PEOPLE[int(k.substr(1))]

static func ready(s):
 var d=read(s)
 return d.get("last",0)<s.day and d.get("talk",{}).is_empty()

static func begin(sim,a,b,topic,item=0):
 var s=sim.s
 if not sim.is_solo() or not ready(s) or a==b or not Num.integer(topic,0,TITLES.size()-1):return false
 var f=H.N.family(s)
 if f.is_empty() or not Num.integer(item,0,H.P.STUFF.size()-1) or (topic==0)!=(item>0):return false
 var list=members(sim)
 if not list.has(a) or not list.has(b):return false
 var extra=0
 for k in [a,b]:
  if sensitive(sim,k,topic)!="":extra+=1
 var heat=mini(6,3+extra+int(topic in [0,4])+int(sim.Lights.Bonds.family_state(s).tension>=3))
 var q={"a":a,"b":b,"topic":topic,"item":item,"heat":heat,"heard":0,"pause":false,"drift":false,
  "plan":-1,"by":"","agreed":0}
 var old=read(s)
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 d.merge({"id":int(f.who),"since":int(f.since),"last":int(s.day),"log":old.get("log",[]),"talk":q},true)
 sim.event("Family Matters  ·  "+TITLES[topic])
 return true

# No queue edits here. A conflict only becomes a request after mediation.
static func minute(h):
 if h.data.actors.size()<2 or not ready(h.s) or int(h.s.time)%5!=0:return
 var group=members(h.sim)
 var line={}
 for k in group:
  var r=h.data.actors.get(k,{})
  if r.get("queue",[]).is_empty():continue
  var job=r.queue[0]
  if job[2]!="" or job[1]=="0":continue
  var i=int(job[0])
  if line.has(i):
   var item=int(h.s.extensions.lights.build.cells[i][1])
   if begin(h.sim,k,line[i],0,item):
    h.toast("Two people want the "+H.P.STUFF[item].to_lower()+". Open Family Matters.")
    return
  line[i]=k
 for k in group:
  if k=="me" or not h.data.actors.has(k):continue
  var r=h.data.actors[k]
  if r.queue.size()>=2 and r.needs[1]<26:
   if begin(h.sim,k,"me",1):
    h.toast(name(h.sim,k)+" needs a break. Open Family Matters.")
    return
  if r.needs[4]<24 and h.data.actors.me.queue.size()>=2:
   if begin(h.sim,k,"me",3):
    h.toast(name(h.sim,k)+" misses you. Open Family Matters.")
    return
 var f=h.sim.Lights.Bonds.family_state(h.s)
 if f.since and f.tension>=3 and f.chores.has(h.s.day) and begin(h.sim,"p"+str(int(f.pair)),"me",2):
  h.toast("The chores feel uneven. Open Family Matters.")

static func request(s,k):
 var q=read(s).get("talk",{})
 if q.get("plan",-1)<0 or q.by!=k:return []
 return JOBS[q.plan].duplicate()

static func finished(h,k,op,to):
 var q=read(h.s).get("talk",{})
 if q.is_empty():
  if op=="tease" and h.data.actors.get(to,{}).get("mood")==3 and begin(h.sim,to,k,4):
   h.toast("A prank went too far. Open Family Matters.")
  return
 if not k in [q.a,q.b]:return
 var list=members(h.sim)
 if not list.has(q.a) or not list.has(q.b):return
 if q.plan>=0:
  if k==q.by and op in JOBS[q.plan]:
   close(h.sim,int(q.plan)+3)
   h.toast("Promise kept! See Family Matters.")
 elif op=="makeup" and to in [q.a,q.b]:
  close(h.sim,2)
  h.toast("An apology cleared the air.")

static func close(sim,result):
 var d=read(sim.s)
 var q=d.get("talk",{})
 if q.is_empty():return
 var s=sim.s
 d.last=int(s.day)
 d.log.push_front([d.last,int(q.topic),q.a,q.b,result])
 if d.log.size()>LIMIT:d.log.pop_back()
 d.talk={}
 var text=TITLES[q.topic]+"  ·  "+JOURNAL[result]
 var list=members(sim)
 var gain=[-2,1,2,3,3,3][result]+int(result>=3 and NEED[q.topic]==q.plan)
 if list.has(q.a) and list.has(q.b):
  for k in [q.a,q.b]:
   if result!=2 and actors(s).has(k):H.feel(s,actors(s)[k],5 if result==0 else 9)
   if k.begins_with("p"):
    sim.Lights.Bonds.remember(sim,list[k].id,"family",text,gain)
    sim.Lights.Bonds.change_tension(sim,1 if result==0 else (-2 if result>=3 and gain==4 else -1))
   elif k.begins_with("c") and gain>0:H.Kids.add_bond(s,list[k].name,gain)
  H.Daily.benefit(sim,{"social":gain*4,"fun":gain*2})
 sim.event(text)

static func overnight(sim):
 var d=read(sim.s)
 var q=d.get("talk",{})
 if q.is_empty():return
 var list=members(sim)
 var day=int(sim.s.day)
 if not list.has(q.a) or not list.has(q.b):
  close(sim,0)
 elif day>int(maxi(d.last,q.agreed))+1:
  close(sim,0)
 elif q.plan<0 and not q.drift and day>d.last:
  q.drift=true
  q.heat=mini(6,int(q.heat)+1)
  sim.event("Family Matters  ·  We still need to talk.")

static func take_time(h,minutes):
 if h.s.time+minutes>1439:
  h.toast("Too late. Try again tomorrow.")
  return false
 h.sim.advance(minutes,0,false)
 return true

static func act(h,op,n=0):
 var d=read(h.s)
 var q=d.get("talk",{})
 if q.is_empty():return false
 var list=members(h.sim)
 if not list.has(q.a) or not list.has(q.b):return false
 if q.plan>=0:
  if op!="join" or not take_time(h,[30,35,30][q.plan]):return false
  close(h.sim,int(q.plan)+3)
 else:
  match op:
   "hear":
    if n not in [0,1] or int(q.heard)&(1<<n) or not take_time(h,8):return false
    q.heard=int(q.heard)|(1<<n)
    q.heat=maxi(0,int(q.heat)-1)
   "space":
    if q.pause or not take_time(h,20):return false
    q.pause=true
    q.heat=maxi(0,int(q.heat)-3)
   "truce":
    if not take_time(h,10):return false
    close(h.sim,1)
   "plan":
    if n not in [0,1,2] or q.heard!=3 or q.heat>2 or not take_time(h,10):return false
    q.by=q.a if n==2 else q.b
    if n==1 and list[q.by].age<12:q.by=q.a
    q.agreed=int(h.s.day)
    q.plan=n
   _:return false
 h.save()
 return true
