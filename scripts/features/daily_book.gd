extends RefCounted

const Years=preload("res://scripts/features/lights/years.gd")
const Pace=preload("res://scripts/features/lights/pace.gd")
const Body=preload("res://scripts/features/lights/vitality_body.gd")
const Path=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const KEY="daily"
const NEEDS=["hunger","energy","hygiene","bladder","social","fun"]
const LABELS=["Hunger","Energy","Hygiene","Bladder","Social","Fun"]
const DEFAULT={"hunger":78,"hygiene":86,"bladder":90,"social":68,"fun":72}
const INTERVAL={"hunger":9,"hygiene":19,"bladder":12,"social":26,"fun":22}
const SKILLS=["cooking","music","painting","sport","coding"]
const TITLES=["Cooking","Music","Painting","Fitness","Coding"]
const RANK=[0,3,7,12,18,25]
const TRAITS=["Easygoing","Curious","Outgoing","Active","Sensitive"]
const EFFECT=["Wake up happier each morning.","Learn cooking and coding faster.","Socialize to fill your social meter faster.","Learn music and fitness faster.","Improve art faster and have more fun."]
const DREAMS=["All-Rounder","Social Butterfly","Settle Down","Master a Skill"]
const TARGETS=[3,5,1,5]
const MISSIONS=["Reach level 2 in three skills","Reach bond 8 with five neighbors","Buy the bayview apartment","Reach level 5 in any skill"]
const NAMES=["Alex","Sam","Robin","Taylor","Jamie","River","Morgan","Casey"]

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

static func initial(s):
 return {"needs":DEFAULT.duplicate(),"skills":{},"start":int(s.day),"name":"Alex","nature":0,"wish":0,
  "earned":[],"response":0,"choice":0,"metres":0.,"parents":[],"archive":[],"gig":0}

static func state(sim):
 if not sim.s.extensions.has(KEY):sim.s.extensions[KEY]=initial(sim.s)
 return sim.s.extensions[KEY]

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var a=read(s)
 if not a is Dictionary or not Path.is_solo(s) or not Learning.integer(s.get("day"),1,INF):return false
 for k in ["needs","skills"]:
  if not a.get(k) is Dictionary:return false
 for k in DEFAULT:
  if not Learning.integer(a.needs.get(k),0,100):return false
 for k in a.skills:
  if k not in SKILLS or not Learning.integer(a.skills[k],0,RANK[-1]):return false
 for k in ["parents","archive","earned"]:
  if not a.get(k) is Array:return false
 if not Learning.integer(a.get("start"),1,s.day) or not _name(a.get("name")):return false
 if not Learning.integer(a.get("nature"),0,TRAITS.size()-1) or not Learning.integer(a.get("wish"),0,DREAMS.size()-1):return false
 for k in ["response","gig"]:
  if not Learning.integer(a.get(k),0,s.day):return false
 if not Learning.integer(a.get("choice"),0,2) or (a.response==0)!=(a.choice==0):return false
 if a.has("letter") and (a.response==0 or not Learning.integer(a.letter,0,8)):return false
 var metres=a.get("metres")
 if not (metres is int or metres is float) or not is_finite(metres) or metres<0. or metres>=180.:return false
 var unique=[]
 for id in a.earned:
  if not Learning.integer(id,0,DREAMS.size()-1) or int(id) in unique:return false
  unique.append(int(id))
 unique.clear()
 for id in a.parents:
  if not Learning.integer(id,1,20) or int(id)==16 or int(id) in unique:return false
  unique.append(int(id))
 var last=0
 for entry in a.archive:
  if not entry is Dictionary or not _name(entry.get("name")) or not _name(entry.get("heir")):return false
  if not Learning.integer(entry.get("age"),70,100) or not Learning.integer(entry.get("day"),last+1,a.start):return false
  if not Learning.integer(entry.get("stars"),0,25) or not Learning.integer(entry.get("partner"),0,20):return false
  if not entry.get("memories") is Dictionary:return false
  last=int(entry.day)
 return true

static func _name(n):
 return n is String and not n.strip_edges().is_empty() and n.length()<=24

static func name_of(s):return read(s).get("name","Alex")
# Godot parses JSON numbers as floats. Array.has differentiates numeric types.
static func earned(s,id):
 for reward in read(s).get("earned",[]):
  if reward==id:return true
 return false
static func value(s,key):
 if key=="energy":return clampi(s.energy,0,100)
 return int(read(s).get("needs",DEFAULT).get(key,0))
static func full(sim,key="hunger"):
 return sim.s.energy>=100 and (not sim.is_solo() or value(sim.s,key)>=100)
static func points(s,skill):return int(read(s).get("skills",{}).get(skill,0))
static func level(s,skill):
 var p=points(s,skill)
 for i in range(RANK.size()-1,0,-1):
  if p>=RANK[i]:return i
 return 0
static func age(s):
 var a=read(s)
 var base=22 if a.get("archive",[]).is_empty() else 18
 return clampi(base+Years.age(s,a.get("start",s.day)),base,100)
static func mood(s):
 var lowest=101
 var index=0
 var total=0
 for i in NEEDS.size():
  var n=value(s,NEEDS[i])
  if n<lowest:
   lowest=n
   index=i
  total+=n
 if lowest<24:return ["Hungry","Tired","Needs a shower","Needs a toilet","Lonely","Bored"][index]
 if lowest>=60 and total>=450:return "Happy"
 if total>=360:return "Relaxed"
 return "Calm"

# Cross whole-minute boundaries instead of rounding down every small walking frame.
static func elapse(sim,before,after):
 if before>=after or not sim.is_solo():return
 var decay=Pace.decay(sim.s)
 if not decay:return
 var a=state(sim)
 for k in INTERVAL:
  var rate=INTERVAL[k]*decay
  var loss=int(after/rate)-int(before/rate)
  a.needs[k]=maxi(0,int(a.needs[k])-loss)

static func benefit(sim,changes={},skill="",points_added=1):
 if not sim.is_solo():return
 var a=state(sim)
 Body.benefit(sim,changes,skill,points_added)
 for k in changes:
  if k not in DEFAULT:continue
  var n=int(changes[k])
  if n>0 and ((a.nature==2 and k=="social") or (a.nature==4 and k=="fun")):n+=5
  a.needs[k]=clampi(a.needs[k]+n,0,100)
 if skill in SKILLS and points_added>0:
  var gain=int(points_added)
  if (a.nature==1 and skill in ["cooking","coding"]) or (a.nature==3 and skill in ["music","sport"]) or (a.nature==4 and skill=="painting"):gain+=1
  if mood(sim.s)=="Happy":gain+=1
  a.skills[skill]=mini(RANK[-1],points(sim.s,skill)+gain)
 sim.dirty=true

static func rested(sim):
 if not sim.is_solo():return
 var a=state(sim)
 a.needs.bladder=90
 var decay=Pace.decay(sim.s)
 if decay:
  a.needs.hunger=clampi(int(a.needs.hunger)-12/decay,32,100-14/decay)
  a.needs.hygiene=maxi(0,int(a.needs.hygiene)-6/decay)
 benefit(sim,{"fun":18 if a.nature==0 else 10})

static func exercise(sim,metres):
 if not sim.is_solo() or metres<=0. or metres>2.:return
 var a=state(sim)
 a.metres+=metres
 if a.metres>=180.:
  a.metres-=180.
  benefit(sim,{"fun":6,"hygiene":-6},"sport")
 sim.dirty=true

static func progress(sim,id):
 var n=0
 match id:
  0:
   for skill in SKILLS:
    if level(sim.s,skill)>=2:n+=1
  1:
   for who in range(1,sim.PEOPLE.size()):
    if who!=16 and sim.greet(who)>=8:n+=1
  2:n=int(sim.owns_home())
  3:
   for skill in SKILLS:n=maxi(n,level(sim.s,skill))
 return mini(n,TARGETS[id])

static func claim(sim):
 if not sim.is_solo():return false
 var id=int(read(sim.s).get("wish",0))
 if earned(sim.s,id) or progress(sim,id)<TARGETS[id]:return false
 state(sim).earned.append(id)
 sim.s.xp+=30
 sim.event("Wish granted · "+DREAMS[id])
 sim.save()
 return true
