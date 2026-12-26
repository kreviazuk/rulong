extends RefCounted
const Together=preload("res://scripts/features/lights/hearth_together.gd")
const A=preload("res://scripts/features/lights/hearth_actions.gd")
const P=A.P
const Visits=preload("res://scripts/features/lights/visit_book.gd")
const N=preload("res://scripts/features/neighborhood_book.gd")
const Daily=N.Daily
const Num=Daily.Learning
const Kids=preload("res://scripts/features/lights/kids.gd")
const KEY="hearth"
const MAX_ITEMS=162
const DEFAULTS=[78,92,86,90,68,72]
const SPEED=[0,1,2,4]

static func initial(s):
 return {"day":s.day,"speed":1,"selected":"me","actors":{},"theme":0,"turns":{},"locks":{},"quality":{},
  "cat":false,"show_cat":false,"bond":0,"feed":0,"trick":0,"groom":0,"plant":0,"water":0,"crop":0,"works":0,"log":[],"sale":0,"play":0}

static func new_actor(k,day,personality,place):
 return {"cell":place,"free":k!="me","needs":DEFAULTS.duplicate(),"trait":personality,"goal":personality%6,
  "counts":[0,0,0,0,0,0],"badges":0,"queue":[],"progress":0,"mood":0,"until":0,"day":day}

static func _ints(a,n,hi):
 if not a is Array or a.size()!=n:return false
 for v in a:
  if not Num.integer(v,0,hi):return false
 return true

static func _person(k):
 if not k is String:return false
 if k=="me":return true
 if k.begins_with("p"):
  var v=k.substr(1)
  return v.is_valid_int() and str(int(v))==v and int(v) in P.FRIENDS
 return k.begins_with("c") and (k.substr(1) in Kids.NAMES or k.substr(1) in N.CHILDREN)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 var sample=initial(s)
 if d.has("together"):sample.together={}
 if d.size()!=sample.size() or not d.has_all(sample.keys()):return false
 if not Num.integer(d.day,1,s.day) or not Num.integer(d.speed,0,4) or int(d.speed) not in SPEED:return false
 if not d.cat is bool or not d.show_cat is bool or not _person(d.selected):return false
 for k in ["feed","trick","groom","plant","water","sale","play"]:
  if not Num.integer(d[k],0,s.day):return false
 if d.water>0 and (d.plant<1 or d.water<d.plant):return false
 if not Num.integer(d.bond,0,100) or not Num.integer(d.works,0,999999) or not Num.integer(d.crop,0,2) or not Num.integer(d.theme,0,3):return false
 if not d.log is Array or d.log.size()>24:return false
 for text in d.log:
  if not text is String or text.length()>128:return false
 for k in ["turns","locks","quality"]:
  var f=d[k]
  if not f is Dictionary or f.size()>MAX_ITEMS:return false
  for i in f:
   if not i is String or not i.is_valid_int() or str(int(i))!=i or int(i) not in range(MAX_ITEMS):return false
   if k=="locks":
    if not _person(f[i]):return false
   elif not Num.integer(f[i],0,3 if k=="turns" else 2):return false
 if not d.actors is Dictionary or d.actors.size()>5:return false
 var fields=new_actor("me",1,0,P.ENTRY)
 for k in d.actors:
  var r=d.actors[k]
  if not _person(k) or not r is Dictionary or r.size()!=fields.size()+int(r.has("watched")) or not r.has_all(fields.keys()):return false
  if not r.free is bool or not _ints(r.needs,6,100) or not _ints(r.counts,6,5):return false
  if not Num.integer(r.day,1,s.day) or not Num.integer(r.cell,0,161):return false
  if not Num.integer(r.trait,0,9) or not Num.integer(r.goal,0,5) or not Num.integer(r.badges,0,63):return false
  if not Num.integer(r.mood,0,A.MOODS.size()-1) or not Num.integer(r.until,0,1439):return false
  if not r.queue is Array or r.queue.size()>6 or not Num.integer(r.progress,0,70):return false
  if r.queue.is_empty() and r.progress!=0:return false
  for job in r.queue:
   if not job is Array or job.size()!=3 or not Num.integer(job[0],0,161) or not A.known(job[1]):return false
   if job[1] in A.FRIEND:
    if not _person(job[2]) or job[2]==k:return false
   elif job[2]!="":return false
  if r.has("watched"):
   if not r.watched is bool or not r.watched or r.queue.is_empty() or r.progress<=0:return false
   if r.queue[0][1] not in ["3","31","bake","party"]:return false
 return not d.has("together") or Together.valid(d)

static func inherit_house(candidate,history):
 var ext=candidate.extensions.get("lights",{})
 var d=ext.get(KEY,{})
 if not d.is_empty():
  history.get_or_add("lights",{}).home={"log":d.log.duplicate(),"badges":d.actors.get("me",{}).get("badges",0),"works":d.works}
  d.erase("together")
  d.actors={}
  d.locks={}
  d.selected="me"
  d.log=[]
 if ext.has("calls"):ext.calls={"album":ext.calls.get("album",0)}
 Visits.inherit_house(candidate,history)

static func roster(sim,include_away=false):
 var s=sim.s
 var members={"me":{"id":0,"name":Daily.name_of(s),"age":Daily.age(s)}}
 var id=int(N.family(s).get("who",-1))
 var family=s.extensions.get("lights",{}).get("family",{})
 if id>0 and (include_away or not (family.get("pair")==id and family.get("apart",false))):
  members["p"+str(id)]={"id":id,"name":sim.PEOPLE[id],"age":Daily.age(s)}
 var idx=-1
 for kid in Kids.profiles(s):
  idx+=1
  if not include_away and not Kids.at_home(s,kid):continue
  members["c"+kid.name]={"id":16,"portrait":(id+int(kid.born)+idx)%19+1,"name":kid.name,"age":Kids.Years.age(s,kid.born)}
 return members

static func note(h,text):
 h.data.log.push_front("Day %d  "%h.s.day+h.sim.time_label()+"   "+text.left(88))
 if h.data.log.size()>24:h.data.log.pop_back()
 h.toast(text)

static func pet(s,d):
 if d.cat and d.show_cat:return 1
 if not s.extensions.get("pastimes",{}).get("dog",{}).is_empty():return 2
 return 1 if d.cat else 0

static func dog(s):
 return s.extensions.get("pastimes",{}).get("dog",{})

static func plants(s,d):
 if not d.plant:return 0
 if not d.water:return 1
 return 3 if s.day>int(d.water)+int(d.crop) else 2

static func needs(s,r,k):
 if k!="me":return r.needs
 var a=[]
 for n in Daily.NEEDS:a.append(Daily.value(s,n))
 return a

static func mood(s,r,k):
 var a=needs(s,r,k)
 if a[1]<20:return 10
 if a[4]<20:return 11
 if a.min()<22:return 5
 if s.day==r.day and s.time<r.until:return int(r.mood)
 return 1 if a.min()>=58 else 0

static func feel(s,r,v):
 r.mood=v
 r.day=s.day
 r.until=mini(1439,int(s.time)+95)

static func benefit(sim,k,r,changes,energy,skill=""):
 if k=="me":
  sim.s.energy=clampi(sim.s.energy-energy,0,100)
  Daily.benefit(sim,changes,skill)
 else:
  for effect in changes:
   var idx=Daily.NEEDS.find(effect)
   if idx>=0:r.needs[idx]=clampi(r.needs[idx]+changes[effect],0,100)
  r.needs[1]=clampi(r.needs[1]-energy,0,100)

static func gain(h,k,m,amount):
 if k=="me":return
 if k.begins_with("c"):Kids.add_bond(h.s,m.name,amount)
 else:h.sim.reward(m.id,amount)

static func overnight(sim):
 var d=sim.s.extensions.get("lights",{}).get(KEY,{})
 if d.is_empty():return
 d.day=sim.s.day
 d.erase("together")
 for r in d.actors.values():
  r.queue.clear()
  r.erase("watched")
  r.progress=0
  r.needs[1]=100
  r.needs[0]=maxi(30,int(r.needs[0])-10)
  r.needs[3]=90
  r.until=0
 if not sim.s.extensions.lights.get("build",{}).get("owned",false):return
 note_day(d,sim.s.day)

static func note_day(d,day):
 if d.plant and d.water and day==int(d.water)+int(d.crop)+1:
  d.log.push_front("Day %d  08:00   Your garden is ready to harvest!"%day)
  if d.log.size()>24:d.log.pop_back()
