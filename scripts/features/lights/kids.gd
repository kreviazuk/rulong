extends RefCounted

const N=preload("res://scripts/features/neighborhood_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const Years=preload("res://scripts/features/lights/years.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Days=preload("res://scripts/features/lights/grow_days.gd")
const TABS=["成长","课堂","添丁","家谱"]
const NAMES=["小禾","星星","小满","安安","小岛","夏天"]
const STAGES=["婴儿","幼儿","幼儿园","小学","初中","高中","大学","工作"]
const SKILLS=["绘画","运动","机械"]
const STUDY=[
 ["翻彩色布书","练习翻身","摇一摇铃铛"],
 ["画手指画","扶着学走路","叠第一座塔"],
 ["涂鸦小组","亲子运动会","拼搭积木"],
 ["上美术课","参加接力赛","做纸飞机"],
 ["办班级板报","报名田径队","修小赛车"],
 ["办毕业画展","打校际联赛","做机械手臂"],
 ["读插画设计","读运动科学","读工程设计"],
 ["开个人画展","训练小队员","参加车队研发"]]
const CAREERS=["插画师","教练","机械师"]
const PRIZES=["作品在校展亮相","赢得了接力赛","小赛车跑完了全程"]
const CLASSES=[["画天空","涂海面","加白帆"],["热身","起跑","冲线"],["装底盘","配马达","安车轮"]]
const TRAITS=["细心","活跃","好奇"]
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
 if d.get("due",0)>0:return "先迎接新宝宝，再安排交接"
 for child in profiles(s):
  if Years.age(s,child.born)<18:return "等 "+child.name+" 满 18 岁后再交接"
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
 return "、".join(list)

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
   var note=k.name+(" 搬到外面住，周末回家" if k.away else " 搬回家了")
   h.sim.event(note)
   _save(h,d,note)
   return
  d.heir=children[selected].name
  _save(h,d,"指定 "+d.heir+" 接手，正式交接仍在家庭相册里确认")
  return
 if f.get("step")!="married":return
 if op in ["baby","birth"]:
  if N.finish(h.sim,int(f.who),op,N.CHILDREN[name_index%4]):
   h.toast("两天后，回来迎接孩子吧" if op=="baby" else "欢迎加入这个家")
   if op=="birth":tab=0
  else:h.toast(N.blocked(h.sim,int(f.who),op))
  return
 if not f.born:return
 if h.s.time+30>1439:
  h.toast("太晚了，明天再来吧")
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
  _save(h,d,"欢迎回家，"+names)
 elif op in ["one","two"] and not d.due:
  var count=1 if op=="one" else 2
  if d.more.size()+count>2:return
  d.names=_newnames(h,count)
  d.due=int(h.s.day)+2
  h.sim.advance(15)
  _save(h,d,"第 %d 天，记得回来迎接宝宝"%d.due)

func _baby(h,d,p):
 var f=N.family(h.s)
 if f.get("step")!="married":
  if Rect2(529,285,396,62).has_point(p):tab=1
  return
 if d.due:
  if Rect2(528,276,395,61).has_point(p):
   if d.due>h.s.day:h.toast("第 %d 天才能迎接宝宝"%d.due)
   else:_confirm("welcome","一起迎接 "+_name_text(d.names)+"？","家庭相册会记住今天，耗时 30 分钟")
  return
 if f.due and not f.born:
  if Rect2(528,276,395,61).has_point(p):_confirm("birth","迎接 "+f.name+"？","使用原有街坊与家庭记录，耗时 30 分钟")
  return
 if d.more.size()>=2:return
 if Rect2(526,176,398,54).has_point(p):
  name_index=(name_index+1)%(NAMES.size() if f.born else N.CHILDREN.size())
 elif Rect2(526,254,398,61).has_point(p):
  var name=N.CHILDREN[name_index%4] if not f.born else _name_text(_newnames(h,1))
  _confirm("baby" if not f.born else "one","准备迎接 "+name+"？","两天后迎接新成员。所有孩子成年后才可交接")
 elif f.born and d.more.is_empty() and Rect2(526,332,398,61).has_point(p):
  _confirm("two","准备迎接双胞胎 "+_name_text(_newnames(h,2))+"？","两天后迎接新成员。所有孩子成年后才可交接")

func _play(h,k,slot):
 var d=read(h)
 var visitor=k.is_empty()
 if h.s.time+30>1439:
  h.toast("准备休息吧，明天再上课")
  return
 if (d.help if visitor else k.last)==h.s.day:
  h.toast("今天的课已经完成")
  return
 if slot!=pieces.find(step):
  step=0
  h.toast("从头来一次，顺序要和示范一致")
  return
 step+=1
 if step<3:return
 h.sim.advance(30,2)
 if visitor:
  d.help=h.s.day
  d.badges=int(d.badges)|(1<<lesson)
  N.Daily.benefit(h.sim,{"social":13,"fun":8},["painting","sport","coding"][lesson])
  _save(h,d,"小朋友学会了！你也收获了技能经验")
 else:
  var age=Years.age(h.s,k.born)
  var wage=pay_for(k,age,lesson)
  var before=int(k.marks[lesson])
  var points=mini(100-before,2 if lesson==talent(h.s,k) else 1)
  k.marks[lesson]=before+points
  k.bond=mini(100,int(k.bond)+5)
  k.last=h.s.day
  if selected==0:d.first=k
  N.Daily.benefit(h.sim,{"fun":8})
  var result="%s 学会了新本领，%s +%d  ·  亲密 %d"%[k.name,SKILLS[lesson],points,bond(h.s,k.name)]
  if wage:
   h.s.bank+=wage
   result="%s 做完%s的工作，家庭银行存款 +%d"%[k.name,CAREERS[lesson],wage]
  elif age>=6 and int(before/5)<int(k.marks[lesson]/5):
   result=k.name+" 的"+SKILLS[lesson]+"达到 %d 分，"%k.marks[lesson]+PRIZES[lesson]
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
  outing=null
  ancestor=-1
  lesson=-1
  page=0
  return
 var d=read(h)
 var kids=profiles(h.s)
 var k={} if kids.is_empty() else kids[selected]
 if outing:
  if outing.handle(h,p):outing=null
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
    elif gen==count:h.toast("在成长页为家庭选择成年继承人")
 elif tab==0:
  if not k.is_empty() and Rect2(518,344,203,58).has_point(p):
   outing=Days.new()
   outing.start(h,k,stage(Years.age(h.s,k.born)),selected)
  elif not k.is_empty() and Years.age(h.s,k.born)>=18 and Rect2(520,282,213,49).has_point(p):
   _confirm("heir","指定 "+k.name+" 将来接手？","仅变更人选。年满 70 岁后可在家庭相册正式交接")
  elif not k.is_empty() and Years.age(h.s,k.born)>=18 and Rect2(742,282,184,49).has_point(p):
   if k.get("away",false):_confirm("move","邀请 "+k.name+" 搬回家？","搬回后每天都能在家里见面")
   else:_confirm("move","让 "+k.name+" 搬出去住？","周末会回家。平日仍可安排课程、工作和交谈")
  elif Rect2(733,344,200,58).has_point(p) or (k.is_empty() and Rect2(525,342,402,60).has_point(p)):tab=1
 elif tab==1:
  for i in 3:
   if not Rect2(521,162+73*i,411,59).has_point(p):continue
   if (d.help if k.is_empty() else k.last)==h.s.day:
    h.toast("明天再来上课吧")
    return
   if h.s.time+30>1439:
    h.toast("今天太晚了，明天再来")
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
  h.btn(22,349,443,63,"报名做兴趣课志愿者",Art.GOLD)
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
   h.btn(22+i*w,349,w-6,63,child.name+"  %d 岁"%child_age,Art.GOLD if i==selected else Art.SHELL)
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
  h.text("社区兴趣课",725,135,25,Art.GREEN)
  h.text("今天想教孩子们什么？",725,179,18)
  for i in 3:
   var earned=int(d.badges)&(1<<i)
   h.dot(593+132*i,246,36,"ffe1a2" if earned else "ecdfcd")
   h.text("★" if earned else "☆",593+132*i,245,37,"cb6944")
   h.text(SKILLS[i],593+132*i,300,18)
 else:
  var top=strongest(k)
  var interest=talent(h.s,k)
  h.text(k.name+"  ·  "+STAGES[stage(age)]+"  ·  "+TRAITS[interest],725,128,23,Art.GREEN)
  var goal="还在探索自己的爱好"
  if top!=-1:goal=("最擅长的工作  " if age>=22 else "未来想试试  ")+CAREERS[top]
  if 6<=age and age<22:goal="成绩 %d    自信 %d"%[Days.score(k),k.get("diary",{}).get("courage",0)]
  h.text("亲密 %d    "%bond(h.s,k.name)+goal,725,163,17)
  for i in 3:
   var y=196+i*32
   h.text(SKILLS[i]+(" ★" if i==interest else ""),558,y,17)
   h.box(614,y-7,228,14,"e9dfcc",7)
   h.box(614,y-7,228*k.marks[i]/100.,14,["ee8656","54a880","6198bf"][i],7)
   h.text(k.marks[i],887,y,18)
  if age>=18:
   var heir=d.get("heir",N.family(h.s).name)
   h.btn(520,282,213,49,("继承人  ·  "+heir if heir==k.name else "指定 "+k.name+" 接手"),"e6e5cd",Art.WATER,16)
   var move_label="搬出去住"
   if k.get("away",false):move_label="周末回家  ·  搬回" if at_home(h.s,k) else "在外居住  ·  搬回"
   h.btn(742,282,184,49,move_label,"d2e7ef",Art.WATER,16)
  else:
   h.text("每次陪伴 20 分钟  ·  自信会影响成年收入",725,310,15,Art.WATER)
  var caption="成长手记" if k.get("diary",{}).get("day",0)==h.s.day else Days.LABEL[stage(age)]
  h.btn(518,344,203,58,caption,"b6e3d1")
  h.btn(733,344,200,58,"去工作" if age>=22 else ("亲子课堂" if age<6 else "上兴趣课"),Art.GOLD)
  return
 h.btn(525,342,402,60,"去上课   ·   30 分钟",Art.GOLD)

func _class(h,k,age):
 if lesson>=0:
  h.text("请按示范顺序点选   %d / 3"%step,725,118,20,Art.GREEN)
  var seq=CLASSES[lesson] if k.is_empty() else Days.TASKS[stage(age)][lesson]
  h.text(" → ".join(seq),725,160,18)
  for i in 3:
   h.btn(516,196+i*70,415,56,seq[pieces[i]],Art.GOLD if pieces[i]>=step else Art.PAPER)
  return
 h.text("社区兴趣课" if k.is_empty() else "为 "+k.name+" 安排今天的活动",725,126,20,Art.GREEN)
 for i in 3:
  var text=SKILLS[i]+" 启蒙" if k.is_empty() else STUDY[stage(age)][i]
  if age>=22:text+="   ·   银行 +%d"%pay_for(k,age,i)
  h.btn(521,162+73*i,411,59,text,["fad5ad","bce5ca","c9e7f1"][i])
 var guide="每天上一次课   ·   30 分钟"
 if age>=22:guide="每天工作一次，专长越高报酬越多"
 elif age>=6:guide="每天一次，专长每满 5 分可获校园荣誉"
 h.text(guide,725,394,16,Art.WATER)

func _plan(h,d):
 var f=N.family(h.s)
 if f.get("step")!="married":
  h.text("未来的小家庭",725,156,23,Art.GREEN)
  h.text("结婚后双方可以商量迎接新成员",725,210,18)
  h.btn(529,285,396,62,"先去当志愿者",Art.GOLD)
  return
 if d.due or (f.due and not f.born):
  h.text("第 %d 天迎接"%[d.due if d.due else f.due],725,154,22)
  h.text(_name_text(d.names) if d.due else f.name,725,213,25,Art.GREEN)
  h.btn(528,276,395,61,"欢迎回家",Art.GOLD)
  return
 if d.more.size()==2:
  h.text("家里已有三位小朋友",725,198,23,Art.GREEN)
  h.text("每个孩子都可以选择自己的爱好",725,252,18)
  return
 h.text("商量迎接宝宝",725,127,23)
 var name=N.CHILDREN[name_index%4] if not f.born else _name_text(_newnames(h,1))
 h.btn(526,176,398,54,"换名字  ·  "+name,Art.PAPER)
 h.btn(526,254,398,61,"迎接一位新成员",Art.GOLD)
 if f.born and d.more.is_empty():h.btn(526,332,398,61,"双胞胎  ·  "+_name_text(_newnames(h,2)),"c9ead0")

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
  if not now:h.text("回看",918,y,15,Art.CORAL)
  var sub="尚无子女" if now else "交给 "+rows[gen].heir
  h.text("孩子  ·  "+"   ".join(offspring) if offspring.size() else sub,746,y+30,16,Art.WATER,365)
 h.btn(510,350,204,54,"看上一代",Art.PAPER)
 h.btn(733,350,204,54,"看下一代",Art.PAPER)

func _memory(h,row):
 h.text("第 %d 代    "%(ancestor+1)+row.name+" 的家书",726,123,23,Art.GREEN,420)
 h.text("第 %d 天    ·    %d 岁    ·    交给 "%[row.day,row.age]+row.heir,725,164,17,Art.WATER,416)
 var estate=row.memories.get("estate")
 if estate is Dictionary and estate.get("summary") is String:
  h.text(estate.summary,725,209,17,Art.BLUE,424)
  if estate.get("stores") is String:h.text(estate.stores,725,243,17,Art.BLUE,424)
  if estate.get("story") is String:h.text(estate.story,725,298,18,Art.CORAL,419)
 else:
  h.text("这一代点亮了 %d 级技能"%row.stars,726,241,19,Art.GREEN)
 h.btn(527,351,401,53,"回到家谱",Art.GOLD)
