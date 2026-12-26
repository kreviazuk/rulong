extends RefCounted
const H=preload("res://scripts/features/lights/hearth_book.gd")
const V=H.Visits
const N=H.Num
const KEY="pets"
const FEE=24
const MATES=[["Mist","Marble","Fig"],["Scout","Maple","Pip"]]
const TRAITS=["Gentle","Playful","Curious"]
const COATS=["a8b5bf","d29868","686580"]
const NAMES=["Bean","Honey","Cloud","Poppy","Coco","Basil","Miso","Peach"]
const CARE=["feed","groom","trick"]
const TOYS=["Ball","Star","Fish"]
const LESSONS=["High five","Turn around","Fetch"]
const FRIENDS=[2,3,4,5,6,7]
const RECORDS=6

static func read(s):return s.extensions.get("lights",{}).get(KEY,{})
static func home(s):return s.extensions.get("lights",{}).get("hearth",{})
static func current(s):return H.pet(s,home(s)) if not home(s).is_empty() else (0 if H.dog(s).is_empty() else 2)
static func parent(s,k):return "Froth" if k==1 else ["Chestnut","Cream"][int(H.dog(s).get("id",0))]
static func litter(s):return read(s).get("nest",{})
static func age(s,p):return int(s.day)-int(p.start)-2
static func name_of(p):return NAMES[int(p.id)] if p.id>=0 else ("Kitten" if p.kind==1 else "Puppy")
static func ready(s,p):return not p.is_empty() and p.id>=0 and age(s,p)>=3 and p.bond>=12 and p.tricks>0
static func coat(p):return COATS[int(p.mate)]

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=2 or not d.get("nest") is Dictionary or not d.get("album") is Array or d.album.size()>RECORDS:return false
 var prev=int(s.day)
 var p=d.nest
 if not p.is_empty():
  if p.size()!=10 or not N.integer(p.get("kind"),1,2) or not N.integer(p.get("mate"),0,2):return false
  if not N.integer(p.get("start"),1,s.day) or not N.integer(p.get("id"),-1,NAMES.size()-1):return false
  if not N.integer(p.get("bond"),0,100) or not N.integer(p.get("tricks"),0,3) or not p.get("bed") is bool:return false
  prev=int(p.start)
  var newborn=p.id<0
  if newborn and (p.bond!=0 or p.tricks!=0):return false
  if not newborn and age(s,p)<0:return false
  for op in CARE:
   if not N.integer(p.get(op),0,s.day):return false
   if p[op]>0 and (newborn or p[op]<p.start+2):return false
  if (p.trick>0)!=(p.tricks>0):return false
  if p.tricks>0 and p.trick<p.start+1+p.tricks:return false
 for row in d.album:
  if not row is Array or row.size()!=6 or not N.integer(row[0],1,prev):return false
  if not N.integer(row[1],1,2) or not N.integer(row[2],0,2) or not N.integer(row[3],0,NAMES.size()-1):return false
  if not N.integer(row[4],2,7) or not N.integer(row[5],1,3):return false
  prev=int(row[0])-5
 return not p.is_empty() or not d.album.is_empty()

static func adopt(sim,kind):
 if not sim.is_solo() or not N.integer(kind,1,2) or current(sim.s)>0:return false
 var d=sim.extension_state("lights").get_or_add("hearth",{})
 if d.is_empty():d.merge(H.initial(sim.s))
 if kind==1:
  d.cat=true
  d.bond=1
 else:
  sim.extension_state("pastimes").dog={"id":0,"day":sim.s.day,"follow":true,"feed":0,"pat":0,"walk":0,"log":0,"meters":0.,"bond":1}
 sim.dirty=true
 return true

static func describe(s):
 var p=litter(s)
 if p.is_empty() or age(s,p)<0:return {}
 return {"kind":int(p.kind),"coat":coat(p),"stage":mini(3,age(s,p)),"trait":int(p.mate)}

static func homes(s):
 var ids=[]
 for id in FRIENDS:
  if H.N.family(s).get("who")==id:continue
  if read(s).get("album",[]).any(func(a):return a[4]==id):continue
  ids.append(id)
 for id in FRIENDS:
  if H.N.family(s).get("who")!=id and id not in ids:ids.append(id)
 ids.resize(3)
 return ids

static func care(s,op):
 var p=litter(s)
 if p.is_empty() or p.id<0 or op not in CARE or p[op]==s.day:return false
 p[op]=int(s.day)
 if op=="trick":p.tricks=mini(3,int(p.tricks)+1)
 var favorite=["groom","feed","trick"][int(p.mate)]
 p.bond=mini(100,int(p.bond)+3+(2 if op==favorite else 0))
 return true

# Real pet-corner actions and the nursery share the same daily progress.
static func together(s,kind,op):
 var p=litter(s)
 if p.get("kind")!=kind or not care(s,op):return ""
 return name_of(p)+"  +bond"

static func act(sim,op,v=null):
 var s=sim.s
 var p=litter(s)
 if not sim.is_solo():return ""
 var kind=current(s)
 var msg=""
 var cost=0
 match op:
  "adopt":
   if not adopt(sim,v):return ""
   msg=parent(s,v)+" joined the family"
  "pair":
   if not p.is_empty() or not kind or not N.integer(v,0,2) or s.time>1419 or not sim.pay(FEE):return ""
   var d=sim.extension_state("lights").get_or_add(KEY,{})
   d.get_or_add("album",[])
   d.nest={"kind":kind,"start":int(s.day),"mate":int(v),"id":-1,"bed":false,"bond":0,"feed":0,"groom":0,"trick":0,"tricks":0}
   cost=20
   msg="A new arrival on Day %d"%(s.day+2)
  "bed":
   if p.is_empty() or p.bed or age(s,p)>=0 or s.time>1424:return ""
   p.bed=true
   cost=15
   msg="The blanket is ready"
  "name":
   if p.is_empty() or p.id>=0 or age(s,p)<0 or not N.integer(v,0,NAMES.size()-1):return ""
   p.id=int(v)
   p.bond=4 if p.bed else 1
   msg="Welcome home, "+name_of(p)+"!"
  "feed","groom","trick":
   cost=[10,15,20][CARE.find(op)]
   if s.time+cost>1439 or not care(s,op):return ""
   H.Daily.benefit(sim,{"fun":12,"social":6},"sport" if op=="trick" else "")
   msg=name_of(p)+"   Bond %d / 100"%p.bond
  "place":
   if not ready(s,p) or v not in homes(s) or s.time>1409:return ""
   var d=read(s)
   d.album.push_front([int(s.day),p.kind,p.mate,p.id,int(v),p.tricks])
   if d.album.size()>RECORDS:d.album.pop_back()
   msg=name_of(p)+" moved in with "+sim.PEOPLE[v]+"."
   V._change(sim,v,4,3)
   V._record(sim,v,"A new pet",msg)
   d.nest={}
   cost=30
  _:return ""
 if cost>0:sim.advance(cost)
 sim.event(msg)
 sim.dirty=true
 sim.save()
 return msg
