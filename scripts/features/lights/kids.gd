extends RefCounted

const N=preload("res://scripts/features/neighborhood_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const Years=preload("res://scripts/features/lights/years.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Days=preload("res://scripts/features/lights/grow_days.gd")
const TABS=["Growth","Class","Baby","Tree"]
# Stable save IDs for children, heirs, queues and bedroom assignments.
const NAMES=["小禾","星星","小满","安安","小岛","夏天"]
const STAGES=["Baby","Toddler","Preschool","Grade school","Middle school","High school","College","Work"]
const SKILLS=["Art","Fitness","Mechanics"]
const STUDY=[
 ["Cloth book","Roll over","Shake a rattle"],
 ["Finger paint","First steps","Stack a tower"],
 ["Doodle club","Sports day","Build blocks"],
 ["Art class","Relay race","Paper plane"],
 ["Class poster","Track team","Fix a Mini 4WD"],
 ["Art show","School league","Robot arm"],
 ["Illustration","Sports science","Engineering"],
 ["Solo show","Coach juniors","Design racers"]]
const CAREERS=["Illustrator","Coach","Mechanic"]
const PRIZES=["School art show","Relay victory","Car finished race"]
const CLASSES=[["Paint sky","Paint sea","Add a sail"],["Warm up","Start running","Finish"],["Fit chassis","Fit motor","Fit wheels"]]
const TRAITS=["Mindful","Lively","Curious"]
var tab=0
var selected=0
var page=0
var name_index=0
var lesson=-1
var pieces=[]
var step=0
var ask=""
var heading=""
var detail=""
var celebrating=0.
var last_lesson=-1
var outing
var ancestor=-1
var playroom=preload("res://scripts/features/lights/grow_stage.gd").new()

func mount(_h,g):
 playroom.mount(g)

func release():
 playroom.release()

static func stored(s):
 return s.get("extensions",{}).get("lights",{}).get("kids",{})

static func initial():
 return {"first":{},"more":[],"due":0,"names":[],"help":0,"badges":0}

static func record(name,born):
 return {"name":name,"born":born,"last":0,"marks":[0,0,0],"bond":0}

static func read(h):
 return initial() if h.data.is_empty() else h.data

static func profiles(s):
 var f=N.family(s)
 if not f.get("born",0):return []
 var d=stored(s)
 var first=d.get("first",{})
 if first.is_empty():first=record(f.name,int(f.born))
 return [first]+d.get("more",[])

static func at_home(s,k):
 return N.present(s,k)

static func bond(s,child_name):
 var f=N.family(s)
 if f.get("born",0) and f.name==child_name:return N.child_bond(s)
 for k in stored(s).get("more",[]):
  if k.name==child_name:return mini(100,int(k.bond)+int(k.get("diary",{}).get("care",0)))
 return 0

# Extra care at home should not consume a lesson or the original apartment visit.
static func add_bond(s,child_name,amount):
 var gain=clampi(int(amount),0,100-bond(s,child_name))
 if not gain:return 0
 for k in profiles(s):
  if k.name!=child_name:continue
  var d=s.extensions.get_or_add("lights",{}).get_or_add("kids",{})
  if d.is_empty():d.merge(initial())
  if N.family(s).name==child_name:d.first=k
  var a=k.get_or_add("diary",Days.fresh())
  a.care+=gain
  return gain
 return 0

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=6+int(d.has("heir")) or not d.get("more") is Array or not d.get("names") is Array or not d.get("first") is Dictionary:return false
 if d.more.size()+d.names.size()>2 or not Num.integer(d.get("due"),0,s.day+2) or not Num.integer(d.get("help"),0,s.day) or not Num.integer(d.get("badges"),0,7):return false
 if (d.due!=0)==d.names.is_empty():return false
 var f=N.family(s)
 if not f.get("born",0):return not d.has("heir") and d.first.is_empty() and d.more.is_empty() and d.names.is_empty()
 var previous=int(f.born)
 var names=[f.name]
 if not d.first.is_empty():
  if not _profile(d.first,previous,s.day) or d.first.name!=f.name or d.first.born!=f.born:return false
 for child in d.more:
  if not _profile(child,previous,s.day) or child.get("name") not in NAMES or child.name in names or child.born<f.born+2:return false
  previous=int(child.born)
  names.append(child.name)
 if d.has("heir") and d.heir not in names:return false
 for k in [d.first]+d.more:
  if (k.get("away",false) or (d.has("heir") and d.heir==k.get("name"))) and Years.age(s,k.born)<18:return false
 if d.due and d.due<previous+2:return false
 for id in d.names:
  if not Num.integer(id,0,NAMES.size()-1) or NAMES[id] in names:return false
  names.append(NAMES[id])
 return true

static func _profile(child,earliest,day):
 if not child is Dictionary or child.size()!=5+int(child.has("diary"))+int(child.has("away")) or not Num.integer(child.get("born"),earliest,day):return false
 if not child.get("name") is String:return false
 if not child.get("away",false) is bool:return false
 if child.has("diary") and not Days.valid(child.diary,child.born,day):return false
 if not Num.integer(child.get("last"),0,day) or (child.last!=0 and child.last<child.born):return false
 if not Num.integer(child.get("bond"),0,100) or not child.get("marks") is Array or child.marks.size()!=3:return false
 var points=0
 for n in child.marks:
  if not Num.integer(n,0,100):return false
  points+=int(n)
 return (child.last!=0)==(points>0) and (points>0)==(child.bond>0)

static func blocked(s):
 var d=stored(s)
 if d.get("due",0)>0:return "Welcome the baby before passing the torch"
 for child in profiles(s):
  if Years.age(s,child.born)<18:return "Wait until "+child.name+" turns 18 to pass the torch"
 return ""

# Called on the successor COPY before removing the original neighborhood.
static func archive(candidate,history):
 var l=candidate.extensions.get("lights",{})
 var saved={}
 for key in ["family","kids"]:
  if l.has(key):
   saved[key]=l[key]
   l.erase(key)
 if not saved.is_empty():history.lights=saved

static func stage(age):
 for i in 7:
  if age<[1,3,6,12,15,18,22][i]:return i
 return 7

static func talent(s,k):
 var id=int(N.family(s).get("who",0))
 var pos=NAMES.find(k.name)
 return (id+pos+int(k.born))%3

static func strongest(k):
 var n=k.marks.max()
 if n==0:return -1
 for i in 3:
  if k.marks[i]==n:return i
 return -1

static func pay_for(k,age,i):
 if age<22:return 0
 return 8+mini(12,int(k.marks[i]))+int(k.get("diary",{}).get("courage",0))/10

func start(_h):
 pass

func tick(_h,dt):
 celebrating=maxf(0.,celebrating-dt)

func _save(h,d,msg):
 if not is_same(d,h.data):h.data.merge(d,true)
 h.save()
 h.toast(msg)
 celebrating=2.3

func _newnames(h,count):
 var all_names=profiles(h.s).map(func(k):return k.name)
 var ids=[]
 for i in NAMES.size():
  var k=(name_index+i)%NAMES.size()
  if NAMES[k] not in all_names:ids.append(k)
  if ids.size()==count:break
 return ids

func _name_text(ids):
 var list=[]
 for i in ids:list.append(NAMES[i])
 return ", ".join(list)

func _confirm(op,title,text):
 ask=op
 heading=title
 detail=text

func _resolve(h,op):
 var d=read(h)
 var f=N.family(h.s)
 if op in ["heir","move"]:
  var children=profiles(h.s)
  if selected>=children.size() or Years.age(h.s,children[selected].born)<18:return
  if op=="move":
   var k=children[selected]
   k.away=not k.get("away",false)
   if selected==0:d.first=k
   var note=k.name+(" moved out and visits on weekends" if k.away else " moved back home")
   h.sim.event(note)
   _save(h,d,note)
   return
  d.heir=children[selected].name
  _save(h,d,"Name "+d.heir+" as heir. Confirm later in Family Album.")
  return
 if f.get("step")!="married":return
 if op in ["baby","birth"]:
  if N.finish(h.sim,int(f.who),op,N.CHILDREN[name_index%4]):
   h.toast("Come back in two days for the baby" if op=="baby" else "Welcome to the family")
   if op=="birth":tab=0
  else:h.toast(N.blocked(h.sim,int(f.who),op))
  return
 if not f.born:return
 if h.s.time+30>1439:
  h.toast("Too late. Try tomorrow.")
  return
 if op=="welcome":
  if not d.due or d.due>h.s.day:return
  var names=_name_text(d.names)
  for i in d.names:d.more.append(record(NAMES[i],int(h.s.day)))
  d.names=[]
  d.due=0
  h.sim.advance(30)
  selected=d.more.size()
  tab=0
  h.sim.Lights.Roots.welcome(h.sim)
  _save(h,d,"Welcome home, "+names)
 elif op in ["one","two"] and not d.due:
  var count=1 if op=="one" else 2
  if d.more.size()+count>2:return
  d.names=_newnames(h,count)
  d.due=int(h.s.day)+2
  h.sim.advance(15)
  _save(h,d,"Come back on day %d for the baby"%d.due)

func _baby(h,d,p):
 var f=N.family(h.s)
 if f.get("step")!="married":
  if Rect2(529,285,396,62).has_point(p):tab=1
  return
 if d.due:
  if Rect2(528,276,395,61).has_point(p):
   if d.due>h.s.day:h.toast("Baby arrives on day %d"%d.due)
   else:_confirm("welcome","Welcome "+_name_text(d.names)+"?","Family Album will record today. Takes 30 min.")
  return
 if f.due and not f.born:
  if Rect2(528,276,395,61).has_point(p):_confirm("birth","Meet "+f.name+"?","Uses existing family and neighbor records. Takes 30 min.")
  return
 if d.more.size()>=2:return
 if Rect2(526,176,398,54).has_point(p):
  name_index=(name_index+1)%(NAMES.size() if f.born else N.CHILDREN.size())
 elif Rect2(526,254,398,61).has_point(p):
  var name=N.CHILDREN[name_index%4] if not f.born else _name_text(_newnames(h,1))
  _confirm("baby" if not f.born else "one","Expecting "+name+"?","Arrives in two days. All kids must grow up before succession.")
 elif f.born and d.more.is_empty() and Rect2(526,332,398,61).has_point(p):
  _confirm("two","Expecting twins "+_name_text(_newnames(h,2))+"?","Arrives in two days. All kids must grow up before succession.")

func _play(h,k,slot):
 var d=read(h)
 var visitor=k.is_empty()
 if h.s.time+30>1439:
  h.toast("Rest now. Class resumes tomorrow.")
  return
 if (d.help if visitor else k.last)==h.s.day:
  h.toast("Class done today")
  return
 if slot!=pieces.find(step):
  step=0
  h.toast("Try again in the order shown")
  return
 step+=1
 if step<3:return
 h.sim.advance(30,2)
 if visitor:
  d.help=h.s.day
  d.badges=int(d.badges)|(1<<lesson)
  N.Daily.benefit(h.sim,{"social":13,"fun":8},["painting","sport","coding"][lesson])
  _save(h,d,"The kids learned and you gained skill points!")
 else:
  var age=Years.age(h.s,k.born)
  var wage=pay_for(k,age,lesson)
  var before=int(k.marks[lesson])
  var bonus=int(h.sim.Lights.Roots.lesson(h.s,k.name,lesson))
  var points=mini(100-before,1+int(lesson==talent(h.s,k))+bonus)
  k.marks[lesson]=before+points
  k.bond=mini(100,int(k.bond)+5)
  k.last=h.s.day
  if selected==0:d.first=k
  N.Daily.benefit(h.sim,{"fun":8})
  var result="%s learned a skill! %s +%d  ·  Bond %d"%[k.name,SKILLS[lesson],points,bond(h.s,k.name)]
  if wage:
   h.s.bank+=wage
   result="%s worked as a %s. Bank +$%d"%[k.name,CAREERS[lesson],wage]
  elif age>=6 and int(before/5)<int(k.marks[lesson]/5):
   result=k.name+" · "+SKILLS[lesson]+" reached %d. "%k.marks[lesson]+PRIZES[lesson]
   h.sim.event(result)
  _save(h,d,result)
 last_lesson=lesson
 lesson=-1
 tab=0

func input(h,kind,p):
 if kind!="down":return
 if ask!="":
  var op=ask
  ask=""
  if Art.yes(p):_resolve(h,op)
  return
 var index=Art.tab(TABS,p)
 if index>=0:
  tab=index
  playroom.clear()
  outing=null
  ancestor=-1
  lesson=-1
  page=0
  return
 var d=read(h)
 var kids=profiles(h.s)
 var k={} if kids.is_empty() else kids[selected]
 if outing:
  if outing.handle(h,p):
   playroom.clear()
   outing=null
  return
 if ancestor>=0:
  if Rect2(527,351,401,53).has_point(p):ancestor=-1
  return
 if lesson>=0:
  for i in 3:
   if Rect2(516,196+i*70,415,56).has_point(p):_play(h,k,i)
  return
 if Rect2(22,349,443,63).has_point(p):
  if kids.is_empty():tab=1
  else:
   selected=clampi(int((p.x-22)*kids.size()/443.),0,kids.size()-1)
   tab=0
  return
 if tab==2:
  _baby(h,d,p)
 elif tab==3:
  if Rect2(510,350,204,54).has_point(p):page=mini(page+1,N.Daily.read(h.s).get("archive",[]).size()/3)
  elif Rect2(733,350,204,54).has_point(p):page=maxi(page-1,0)
  else:
   var count=N.Daily.read(h.s).get("archive",[]).size()
   for i in 3:
    var gen=count-i-page*3
    if not Rect2(506,96+i*82,435,76).has_point(p):continue
    if gen>=0 and gen<count:ancestor=gen
    elif gen==count:h.toast("Name an adult heir under Growth")
 elif tab==0:
  if not k.is_empty() and Rect2(518,344,203,58).has_point(p):
   outing=Days.new()
   outing.start(h,k,stage(Years.age(h.s,k.born)),selected)
  elif not k.is_empty() and Years.age(h.s,k.born)>=18 and Rect2(520,282,213,49).has_point(p):
   _confirm("heir","Name "+k.name+" as heir?","Only changes your choice. Pass the torch in Family Album at 70.")
  elif not k.is_empty() and Years.age(h.s,k.born)>=18 and Rect2(742,282,184,49).has_point(p):
   if k.get("away",false):_confirm("move","Invite "+k.name+" back home?","See each other every day at home")
   else:_confirm("move","Let "+k.name+" move out?","Home on weekends. Classes, work and chats still available.")
  elif Rect2(733,344,200,58).has_point(p) or (k.is_empty() and Rect2(525,342,402,60).has_point(p)):tab=1
 elif tab==1:
  for i in 3:
   if not Rect2(521,162+73*i,411,59).has_point(p):continue
   if (d.help if k.is_empty() else k.last)==h.s.day:
    h.toast("Come back for class tomorrow")
    return
   if h.s.time+30>1439:
    h.toast("It's late. Try again tomorrow.")
    return
   lesson=i
   step=0
   pieces=[0,1,2]
   pieces.shuffle()
   if pieces==[0,1,2]:pieces=[1,2,0]
   return

func draw(h):
 var d=read(h)
 var kids=profiles(h.s)
 var k={} if kids.is_empty() else kids[selected]
 var age=-1 if k.is_empty() else Years.age(h.s,k.born)
 if outing and outing.stage<4 and playroom.host and not outing.journal_only:
  playroom.render(h,outing)
  Art.tabs(h,TABS,tab)
  h.btn(22,349,443,63,k.name+"  ·  "+STAGES[outing.stage]+"  ·  Age %d"%age,Art.GOLD)
  outing.draw(h,k,true)
  return
 Art.room(h,true)
 if lesson>=0 and k.is_empty():Art.board(h,lesson,step)
 elif lesson>=0 or outing:
  var title=Days.LABEL[stage(age)] if outing else STUDY[stage(age)][lesson]
  h.box(102,81,285,96,"226c5b",3)
  h.text(title,245,111,20,"f9f8c5")
  var done=step if not outing else (4 if outing.result!="" or outing.journal_only else outing.phase)
  var n=3 if not outing else maxi(1,outing.sequence.size())
  for i in n:h.dot(245+(i-(n-1)*.5)*30,147,7,Art.GOLD if done>i else "b7e2ca")
 elif celebrating and last_lesson>=0 and k.is_empty():Art.board(h,last_lesson,3)
 Art.sidebar(h)
 Art.tabs(h,TABS,tab)
 var total=kids.size()
 if not total:
  Art.actor(h,237,302,0,1.16,.65+.2*sin(h.time*4))
  Art.actor(h,119,302,9,.87,.07)
  Art.actor(h,345,302,6,.85,.1)
  h.btn(22,349,443,63,"Volunteer to teach",Art.GOLD)
 else:
  for i in total:
   var child=kids[i]
   var child_age=Years.age(h.s,child.born)
   var id=(int(N.family(h.s).who)+int(child.born)+i)%19+1
   var x=241+(i-(total-1)*.5)*110
   var scale=.66+minf(child_age,18.)*.032
   Art.actor(h,x,303,id,scale,.69+.24*sin(h.time*3) if selected==i else .03)
   if selected==i:Art.heart(h,x,303-scale*118-6*sin(h.time*2),.8)
   var w=443./total
   h.btn(22+i*w,349,w-6,63,child.name+"  Age %d"%child_age,Art.GOLD if i==selected else Art.SHELL)
  if celebrating>0:
   for i in 9:h.text("★",88+i*37,226+sin(i)*34+celebrating*12,21,Art.GOLD)
 if outing:outing.draw(h,k)
 elif ancestor>=0:_memory(h,N.Daily.read(h.s).archive[ancestor])
 elif tab==0:_growth(h,d,k,age)
 elif tab==1:_class(h,k,age)
 elif tab==2:_plan(h,d)
 else:_tree(h,kids)
 if ask!="":Art.confirm(h,heading,detail)

func _growth(h,d,k,age):
 if k.is_empty():
  h.text("Community class",725,135,25,Art.GREEN)
  h.text("What will you teach today?",725,179,18)
  for i in 3:
   var earned=int(d.badges)&(1<<i)
   h.dot(593+132*i,246,36,"ffe1a2" if earned else "ecdfcd")
   h.text("★" if earned else "☆",593+132*i,245,37,"cb6944")
   h.text(SKILLS[i],593+132*i,300,18)
 else:
  var top=strongest(k)
  var interest=talent(h.s,k)
  h.text(k.name+"  ·  "+STAGES[stage(age)]+"  ·  "+TRAITS[interest],725,128,23,Art.GREEN)
  var goal="Still exploring interests"
  if top!=-1:goal=("Best job  " if age>=22 else "Dream job  ")+CAREERS[top]
  if 6<=age and age<22:goal="Study %d    Confidence %d"%[Days.score(k),k.get("diary",{}).get("courage",0)]
  h.text("Bond %d    "%bond(h.s,k.name)+goal,725,163,17)
  for i in 3:
   var y=196+i*32
   h.text(SKILLS[i]+(" ★" if i==interest else ""),558,y,17)
   h.box(614,y-7,228,14,"e9dfcc",7)
   h.box(614,y-7,228*k.marks[i]/100.,14,["ee8656","54a880","6198bf"][i],7)
   h.text(k.marks[i],887,y,18)
  if age>=18:
   var heir=d.get("heir",N.family(h.s).name)
   h.btn(520,282,213,49,("Heir  ·  "+heir if heir==k.name else "Name "+k.name+" as heir"),"e6e5cd",Art.WATER,16)
   var move_label="Move out"
   if k.get("away",false):move_label="Weekends  ·  Move back" if at_home(h.s,k) else "Lives away  ·  Move back"
   h.btn(742,282,184,49,move_label,"d2e7ef",Art.WATER,16)
  else:
   h.text("20 min each  ·  Confidence affects future pay",725,310,15,Art.WATER)
  var caption="Journal" if k.get("diary",{}).get("day",0)==h.s.day else Days.LABEL[stage(age)]
  h.btn(518,344,203,58,caption,"b6e3d1")
  h.btn(733,344,200,58,"Go to work" if age>=22 else ("Family class" if age<6 else "Take class"),Art.GOLD)
  return
 h.btn(525,342,402,60,"Class   ·   30 min",Art.GOLD)

func _class(h,k,age):
 if lesson>=0:
  h.text("Repeat in order   %d / 3"%step,725,118,20,Art.GREEN)
  var seq=CLASSES[lesson] if k.is_empty() else Days.TASKS[stage(age)][lesson]
  h.text(" → ".join(seq),725,160,18)
  for i in 3:
   h.btn(516,196+i*70,415,56,seq[pieces[i]],Art.GOLD if pieces[i]>=step else Art.PAPER)
  return
 h.text("Community class" if k.is_empty() else "For "+k.name+" today",725,126,20,Art.GREEN)
 for i in 3:
  var text=SKILLS[i]+" Basics" if k.is_empty() else STUDY[stage(age)][i]
  if age>=22:text+="   ·   Bank +$%d"%pay_for(k,age,i)
  if not k.is_empty() and h.sim.Lights.Roots.lesson(h.s,k.name,i):text+="  ·  Roots +1"
  h.btn(521,162+73*i,411,59,text,["fad5ad","bce5ca","c9e7f1"][i])
 var guide="One class per day   ·   30 min"
 if age>=22:guide="One shift a day. More skill means higher pay."
 elif age>=6:guide="Once daily. Earn school honors every 5 skill points."
 h.text(guide,725,394,16,Art.WATER)

func _plan(h,d):
 var f=N.family(h.s)
 if f.get("step")!="married":
  h.text("Starting a family",725,156,23,Art.GREEN)
  h.text("Marry to plan for a baby",725,210,18)
  h.btn(529,285,396,62,"Volunteer first",Art.GOLD)
  return
 if d.due or (f.due and not f.born):
  h.text("Due on day %d"%[d.due if d.due else f.due],725,154,22)
  h.text(_name_text(d.names) if d.due else f.name,725,213,25,Art.GREEN)
  h.btn(528,276,395,61,"Welcome home",Art.GOLD)
  return
 if d.more.size()==2:
  h.text("Three kids at home",725,198,23,Art.GREEN)
  h.text("Each child can choose their own interests",725,252,18)
  return
 h.text("Plan a baby",725,127,23)
 var name=N.CHILDREN[name_index%4] if not f.born else _name_text(_newnames(h,1))
 h.btn(526,176,398,54,"Next name  ·  "+name,Art.PAPER)
 h.btn(526,254,398,61,"Welcome a baby",Art.GOLD)
 if f.born and d.more.is_empty():h.btn(526,332,398,61,"Twins  ·  "+_name_text(_newnames(h,2)),"c9ead0")

static func archived_names(old):
 var names=[]
 var n=old.memories.get("neighborhood")
 if n is Dictionary and n.get("family") is Dictionary:
  var f=n.family
  if f.get("born",0) and f.get("name") in N.CHILDREN:names.append(f.name)
 var l=old.memories.get("lights")
 if l is Dictionary and l.get("kids") is Dictionary and l.kids.get("more") is Array:
  for child in l.kids.more.slice(0,2):
   if child is Dictionary and child.get("name") in NAMES:names.append(child.name)
 return names

func _tree(h,kids):
 var rows=N.Daily.read(h.s).get("archive",[])
 for i in 3:
  var gen=rows.size()-i-page*3
  if gen<0:break
  var now=gen==rows.size()
  var partner=N.family(h.s).get("who",0) if now else rows[gen].partner
  var name=N.Daily.name_of(h.s) if now else rows[gen].name
  if N.Date._adult(partner):name+="  +  "+h.sim.PEOPLE[int(partner)]
  var offspring=[]
  if now:
   for child in kids:offspring.append(child.name)
  else:offspring=archived_names(rows[gen])
  var y=124+i*82
  h.dot(531,y+9,17,Art.GREEN if now else Art.WATER)
  if gen>0 and i<2:h.line(531,y+24,531,y+72,"b1c8b0",4)
  h.text(gen+1,531,y+9,16,Art.SHELL)
  h.text(name,746,y,19,Art.GREEN,315)
  if not now:h.text("Look back",918,y,15,Art.CORAL)
  var sub="No children yet" if now else "To "+rows[gen].heir
  h.text("Children  ·  "+"   ".join(offspring) if offspring.size() else sub,746,y+30,16,Art.WATER,365)
 h.btn(510,350,204,54,"Earlier",Art.PAPER)
 h.btn(733,350,204,54,"Later",Art.PAPER)

func _memory(h,row):
 h.text("Generation %d    "%(ancestor+1)+row.name+" · Letter",726,123,23,Art.GREEN,420)
 h.text("Day %d    ·    Age %d    ·    Heir "%[row.day,row.age]+row.heir,725,164,17,Art.WATER,416)
 var estate=row.memories.get("estate")
 if estate is Dictionary and estate.get("summary") is String:
  h.text(estate.summary,725,209,17,Art.BLUE,424)
  if estate.get("stores") is String:h.text(estate.stores,725,243,17,Art.BLUE,424)
  if estate.get("story") is String:h.text(estate.story,725,298,18,Art.CORAL,419)
 else:
  h.text("Gained %d skill levels this generation"%row.stars,726,241,19,Art.GREEN)
 h.btn(527,351,401,53,"Family tree",Art.GOLD)
