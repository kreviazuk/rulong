extends RefCounted
# Profiles are opt-in. Family Roots adds an inherited starting point and
# three learned preferences alongside the player's existing house trait.
const House=preload("res://scripts/features/lights/hearth_book.gd")
const Kids=House.Kids
const D=House.Daily
const Num=House.Num
const ROWS=preload("res://scripts/features/lights/roots_moments.gd").ROWS
const KEY="roots"
const LABELS=[["Careful","Bold"],["Quiet","Outgoing"],["Practical","Dreamy"]]
const PASSIONS=["Art","Fitness","Mechanics"]
const SKILLS=["painting","sport","coding"]
const PURSUITS=[
 ["13","edit","fish","12","song","novel"],
 ["20","train","10","dance","trick"],
 ["14","repair","23","25"]]
const INTERESTS=[
 [["16","rest","17"],["20","train","dance"]],
 [["16","15","novel"],["cards","tale","trick"]],
 [["repair","14","23"],["13","edit","song"]]]
const TARGET=3

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()>5 or not d.has("me"):return false
 var children=0
 var partners=0
 for key in d:
  if not House._person(key):return false
  if key.begins_with("p"):partners+=1
  if key.begins_with("c"):children+=1
  var p=d[key]
  if not p is Dictionary or p.size()!=8:return false
  if not Num.integer(p.get("source"),0,6):return false
  if (key.begins_with("p") and p.source) or (key.begins_with("c") and not p.source):return false
  for field in ["gift","focus"]:
   if not Num.integer(p.get(field),0,2):return false
  for field in ["base","now","practice"]:
   if not p.get(field) is Array or p[field].size()!=3:return false
   for score in p[field]:
    if not Num.integer(score,0 if field=="practice" else -3,3):return false
  if not Num.integer(p.get("last"),0,s.day) or not p.get("log") is Array or p.log.size()>6:return false
  var day=0
  for record in p.log:
   if not record is Array or record.size()!=3:return false
   if not Num.integer(record[0],day+1,s.day) or not Num.integer(record[1],0,ROWS.size()-1) or not Num.integer(record[2],0,1):return false
   day=int(record[0])
 return children<=3 and partners<=1

static func _fresh(base,gift,source=0):
 return {"base":base,"now":base.duplicate(),"gift":gift,"source":source,
  "practice":[0,0,0],"focus":gift,"last":0,"log":[]}

static func _adult(s,person):
 var id=int(person.id)
 var nature=int(D.read(s).get("nature",0)) if id==0 else House.Visits.personality(s,id)
 var values=[[-1,1,1],[-2,-1,-2],[1,2,1],[2,1,-1],[-1,-2,2]][nature].duplicate()
 var gift=[0,2,0,1,0][nature] if id==0 else [0,1,2,2,0][nature]
 if id==0:
  for i in 3:
   if D.points(s,SKILLS[i])>D.points(s,SKILLS[gift]):gift=i
 return _fresh(values,gift)

static func passed(p):
 return int(p.focus) if p.practice[p.focus]>=TARGET else int(p.gift)

static func _child(s,kid,index,a,b):
 # Mix both parents' current scores once. A later choice by a parent must
 # never rewrite a sibling's starting scores or preferred class.
 var seed_value=House.Visits.Residents.number(s,881+int(kid.born)*7+int(House.N.family(s).who))
 var source=1+(seed_value+index)%6
 var base=[]
 for i in 3:
  base.append(int([a,b][(source>>i)&1].now[i]))
 return _fresh(base,passed([a,b][source&1]),source)

static func sync(sim):
 var s=sim.s
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 var members=House.roster(sim,true)
 for k in d.keys():
  if k not in members:d.erase(k)
 for k in members:
  if not k.begins_with("c") and not d.has(k):d[k]=_adult(s,members[k])
 var kids=Kids.profiles(s)
 for i in kids.size():
  var name="c"+kids[i].name
  if d.has(name):continue
  d[name]=_child(s,kids[i],i,d.me,d["p"+str(int(House.N.family(s).who))])
 return members

static func welcome(sim):
 if not read(sim.s).is_empty():sync(sim)

static func inherit_home(s,candidate,history,heir):
 var before=read(s)
 if before.is_empty():return
 var key="c"+heir
 history.get_or_add("lights",{})[KEY]=before.duplicate(true)
 var d=candidate.extensions.lights
 if before.has(key):
  d[KEY]={"me":before[key].duplicate(true)}
 else:d.erase(KEY)

static func daily_done(s,p):
 return not p.log.is_empty() and p.log.back()[0]==s.day

static func scenario(s,k,age):
 var group=0 if age>=18 else (6 if age<6 else 12)
 return group+posmod(int(s.day)-1+posmod(hash(k),6),6)

static func _award(sim,k,p,skill):
 var old=int(p.practice[skill])
 p.practice[skill]=mini(TARGET,old+1)
 var msg=PASSIONS[skill]
 if old<TARGET:msg+=" %d/%d"%[p.practice[skill],TARGET]
 if k=="me":
  var before=D.points(sim.s,SKILLS[skill])
  D.benefit(sim,{"fun":12},SKILLS[skill],2 if skill==p.gift else 1)
  var gain=D.points(sim.s,SKILLS[skill])-before
  if gain>0:msg+="  ·  +%d XP"%gain
 elif k.begins_with("c"):
  var increase=Kids.add_bond(sim.s,k.substr(1),3)
  if increase:msg+="  ·  Bond +%d"%increase
 else:
  sim.Lights.Bonds.remember(sim,int(k.substr(1)),"family","We made time for "+PASSIONS[skill].to_lower()+" together.",2)
  msg+="  ·  Family time"
 if old==TARGET-1:sim.event(House.roster(sim,true)[k].name+" mastered "+PASSIONS[skill]+" at home.")
 sim.dirty=true
 return msg

static func choose(sim,k,side):
 if not sim.is_solo() or not Num.integer(side,0,1) or not read(sim.s).has(k):return ""
 var members=House.roster(sim)
 if not members.has(k) or sim.s.time+20>1439:return ""
 var p=read(sim.s)[k]
 if daily_done(sim.s,p):return ""
 var id=scenario(sim.s,k,members[k].age)
 var axis=id%3
 p.now[axis]=clampi(int(p.now[axis])+(-1 if side==0 else 1),-3,3)
 p.log.append([int(sim.s.day),id,side])
 if p.log.size()>6:p.log.pop_front()
 sim.advance(20)
 var skill=ROWS[id][2+side][1]
 var msg=_award(sim,k,p,skill)
 if k!="me":D.benefit(sim,{"social":14,"fun":6})
 sim.save()
 return msg

# Combine learned preferences with the selected pursuit. A house's
# normal path, age, queue and supplies checks still apply to every op.
static func preference(s,k):
 var p=read(s).get(k,{})
 if p.is_empty():return []
 var actions=[]
 var top=-1
 var magnitude=0
 for i in 3:
  if absi(p.now[i])>magnitude:
   top=i
   magnitude=absi(p.now[i])
 if top>=0:
  var side=int(p.now[top]>0)
  actions.append_array(INTERESTS[top][side])
 if p.last!=s.day:actions=PURSUITS[int(p.focus)]+actions
 if actions.is_empty():return []
 var name=PASSIONS[p.focus] if p.last!=s.day else LABELS[top][int(p.now[top]>0)]
 return [50+magnitude,actions,name+"  ·  Family Roots",""]

static func home(sim,k,op):
 var p=read(sim.s).get(k,{})
 if p.is_empty() or p.last==sim.s.day or not sim.is_solo():return ""
 if op not in PURSUITS[int(p.focus)]:return ""
 if not House.roster(sim).has(k):return ""
 p.last=int(sim.s.day)
 return _award(sim,k,p,int(p.focus))

static func lesson(s,name,skill):
 var p=read(s).get("c"+name,{})
 return not p.is_empty() and (skill==p.gift or p.practice[skill]>=TARGET)
