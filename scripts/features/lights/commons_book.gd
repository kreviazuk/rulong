extends RefCounted

# Stable game IDs. Each site keeps a level and the design from its last fair.
const V=preload("res://scripts/features/lights/visit_book.gd")
const R=V.Residents
const N=R.Num
const KEY="commons"
const SITES=[15,16,18]
const PLACE=["Maple Park","White Beach","Lighthouse Island"]
const FAIR=["The picnic club","Kites on the tide","Harbor garden"]
const SKILL=["cooking","sport","painting"]
const MATERIAL=[
 [["Rye rolls","Milk buns"],["Herb cheese","Berry jam"],["Hot tea","Apple juice"]],
 [["Sky cloth","Coral cloth"],["Star print","Sun print"],["Blue tail","Gold tail"]],
 [["Clay pot","Oak box"],["Daisies","Poppies"],["Mint","Basil"]]]
const HINTS=[
 [["A dark, hearty loaf","Soft, sweet bread"],["Something savory","A sweet spread"],["A warm drink","A cold drink"]],
 [["Blue like the bay","Red like a sunset"],["A night sky","Bright daylight"],["Ocean colors","A golden finish"]],
 [["Something round","A wooden planter"],["White petals","Red petals"],["A cool scent","An herb for pizza"]]]
const LABELS=[["Baker","Cook","Host"],["Sailmaker","Artist","Flyer"],["Potter","Florist","Gardener"]]
const NEXT=["Folding table","Awning","Lanterns","Fully furnished"]
const NO_CREW="Finish your walk first"
const CLOSED="Meet between 08:00 and 21:00"

static func read(s):return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=9 or not d.has_all(["day","spot","team","want","parts","carry","end","levels","design"]):return false
 if not N.integer(d.day,1,s.day) or not N.integer(d.spot,0,2) or not N.integer(d.want,0,7):return false
 if not N.integer(d.carry,-1,5) or not N.integer(d.end,0,3):return false
 for k in ["team","parts","levels","design"]:
  if not d[k] is Array or d[k].size()!=3:return false
 for i in 3:
  if not V.D._adult(d.team[i]) or d.team.count(d.team[i])!=1:return false
  if not N.integer(d.levels[i],0,3) or not N.integer(d.design[i],0,7):return false
  if not N.integer(d.parts[i],-1,1) or (d.end in [1,2] and d.parts[i]<0):return false
 if d.carry>=0 and d.parts[int(d.carry)/2]>=0:return false
 if d.end==3:return d.carry==-1 and progress(d)==0
 if d.end and (d.levels[d.spot]<1 or d.design[d.spot]!=pattern(d)):return false
 return true

static func pattern(d):
 var value=0
 for j in 3:
  if d.parts[j]==1:value|=1<<j
 return value

static func progress(d):return int(d.parts[0]>=0)+int(d.parts[1]>=0)+int(d.parts[2]>=0)

static func score(d):
 var stars=0
 for i in 3:
  if d.parts[i]==((int(d.want)>>i)&1):stars+=1
 return stars

static func pending(d):return not d.is_empty() and d.end==0

static func completed(d,s):return d.get("day",0)==s.day and d.end in [1,2]

static func cancel(sim):
 var d=read(sim.s)
 if not pending(d):return false
 d.end=3
 d.carry=-1
 d.parts=[-1,-1,-1]
 sim.dirty=true
 sim.save()
 return true

static func busy(s,id):
 return id in [V.visitor(s),V.N.guest(s),V.N.family(s).get("who",-1)] or V._out(s,id)

static func crew(s,spot):
 var ids=[]
 var offset=R.number(s,727+spot+int(s.day)*11)%V.IDS.size()
 for i in V.IDS.size():
  var id=V.IDS[(offset+i*7)%V.IDS.size()]
  if id in [1,15] or busy(s,id):continue
  ids.append(id)
  if ids.size()==3:break
 return ids

static func blocked(sim):
 var s=sim.s
 if not sim.is_solo():return "Start a solo life"
 if s.time<480 or s.time>=1260:return CLOSED
 if not sim.Lights.Walk.route(s).is_empty():return NO_CREW
 return ""

static func enroll(sim,i):
 var s=sim.s
 var old=read(s)
 if blocked(sim)!="" or not N.integer(i,0,2):return false
 if pending(old):return old.spot==i
 if completed(old,s):return false
 var team=crew(s,i)
 if team.size()!=3:return false
 R.setup(sim)
 var project={"day":int(s.day),"spot":int(i),"team":team,"want":R.number(s,331+13*int(s.day)+i)%8,
  "parts":[-1,-1,-1],"carry":-1,"end":0,"levels":old.get("levels",[0,0,0]),"design":old.get("design",[0,0,0])}
 sim.extension_state("lights").get_or_add(KEY,{}).merge(project,true)
 sim.dirty=true
 sim.save()
 return true

static func choose(sim,i,pick):
 var d=read(sim.s)
 if not pending(d) or blocked(sim)!="" or d.carry!=-1:return false
 if not N.integer(i,0,2) or not N.integer(pick,0,1) or d.parts[i]>=0:return false
 d.carry=2*int(i)+int(pick)
 sim.dirty=true
 sim.save()
 return true

static func put(sim):
 var d=read(sim.s)
 if not pending(d) or blocked(sim)!="" or d.carry<0:return false
 var i=int(d.carry)/2
 if d.parts[i]>=0:return false
 d.parts[i]=int(d.carry)%2
 d.carry=-1
 sim.advance(6)
 sim.save()
 return true

static func finish(sim,choice):
 var s=sim.s
 var d=read(s)
 if not pending(d) or blocked(sim)!="" or not N.integer(choice,0,1) or progress(d)!=3:return ""
 var i=int(d.spot)
 var stars=score(d)
 d.day=int(s.day)
 d.end=choice+1
 d.levels[i]=mini(3,int(d.levels[i])+1)
 d.design[i]=pattern(d)
 sim.advance(15)
 V.Daily.benefit(sim,{"social":22,"fun":16},SKILL[i],2+stars)
 var money=12+stars*5
 if choice:s.cash+=money
 var title=FAIR[i]+("  ·  Market day" if choice else "  ·  Open day")
 for j in 3:
  var id=int(d.team[j])
  V._change(sim,id,1 if choice else 3,1 if choice else 3)
  V._record(sim,id,title,"We brought "+MATERIAL[i][j][int(d.parts[j])].to_lower()+" to "+PLACE[i]+".")
  sim.Lights.Bonds.visited(sim,id,"shared",title)
  sim.Lights.Circles.influence(sim,id,int(d.team[(j+1)%3]),1 if choice else 4)
 if R.active(s):R.bulletin(sim,title+" at "+PLACE[i])
 sim.event(title)
 sim.save()
 return "%d / 3 wishes  ·  "%stars+("$%d earned"%money if choice else "Friendship +3 each")
