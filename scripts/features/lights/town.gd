extends RefCounted

const Daily=preload("res://scripts/features/daily_book.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Climate=preload("res://scripts/features/climate.gd")
const Fair=preload("res://scripts/features/lights/town_fair.gd")
const UI=preload("res://scripts/features/lights/town_ui.gd")
const TABS=["建设海湾","新邻居","四季节庆"]
const PROJECTS=[
 ["海风花园","给坡上的空地种满四季花草。","每级让义工和节庆多获得 1 枚贝壳。"],
 ["帆船码头","修好浮桥，迎接往来的游客。","每级让所有自营店铺多来 1 位客人。"],
 ["新月公寓","加盖带露台的海景小楼。","每级多出 2 户住所，可同时住满 5 户。"],
 ["海鸥钟楼","请老钟表匠装好齿轮和铜钟。","每级为四季节庆挑战增加 3 秒。"],
 ["松树书屋","筹办面向新邻居的免费工坊。","每级让当天义工的技能进度多加 1 点。"],
 ["夜市灯廊","在步道挂上暖色的玻璃灯。","每级让所有自营店铺多来 1 位客人。"]]
# Guest households use their own keys so they neither displace original NPCs
# nor depend on a particular generation of the player.
const FAMILIES=[
 ["小禾","园丁","来海边培育一种会开蓝花的玫瑰。",1,0,2],
 ["鹿川","船匠","带着女儿环岛，想租一间工作室。",2,1,3],
 ["小枣","面包师","想给新搬来的客人烤一只牛角包。",1,2,0],
 ["林奶奶","钟表匠","一家三代都在修钟，最爱听整点报时。",3,3,4],
 ["阿松","绘本作家","来为下一本绘本采风，还带着两只猫。",1,4,2],
 ["蓝蓝","小提琴手","想和家人在夜市办一场露天音乐会。",2,5,1],
 ["小麦","厨师","每周末都想去码头挑海鲜。",2,1,0],
 ["子舟","工程师","想在书屋里教小朋友做机器人。",1,4,4]]
const PROJECT_COST=[3,6]
const CASH_COST=[28,58]
const CAP=999999
var mode="map"
var project=0
var focus=-1
var note=""
var fair
var gift=0
var season=0

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=8:return false
 for k in ["worked","fairday","greeted"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not Num.integer(d.get("shells"),0,CAP) or not Num.integer(d.get("friends"),0,255):return false
 if not d.get("projects") is Array or d.projects.size()!=PROJECTS.size():return false
 for n in d.projects:
  if not Num.integer(n,0,2):return false
 if not d.get("best") is Array or d.best.size()!=4:return false
 for n in d.best:
  if not Num.integer(n,0,100):return false
 if not d.get("residents") is Dictionary or d.residents.size()>capacity(d):return false
 for k in d.residents:
  if not k is String or k not in ["0","1","2","3","4","5","6","7"]:return false
  var a=d.residents[k]
  if not a is Dictionary or a.size()!=3:return false
  if not Num.integer(a.get("since"),1,s.day) or not Num.integer(a.get("until"),a.since+2,a.since+8):return false
  if not Num.integer(a.get("bond"),0,3) or a.bond>int(s.day)-int(a.since)+1:return false
  if a.bond==3 and not (int(d.friends)&(1<<int(k))):return false
 return true

static func capacity(d):return 1+2*int(d.projects[2])

static func occupied(d,day):
 var ids=[]
 for key in d.residents:
  if d.residents[key].until>=day:ids.append(int(key))
 return ids

static func population(d,day):
 var n=0
 for id in occupied(d,day):n+=FAMILIES[id][3]
 return n

static func applicants(d,day):
 var ids=[]
 var living=occupied(d,day)
 for i in FAMILIES.size():
  var k=posmod(int(day)-1+i,FAMILIES.size())
  if k not in living:ids.append(k)
  if ids.size()==2:break
 return ids

func start(h):
 if h.data.is_empty():
  h.data.merge({"shells":0,"worked":0,"fairday":0,"greeted":0,"best":[0,0,0,0],
   "projects":[0,0,0,0,0,0],"residents":{},"friends":0})
 season=Climate.season(h.s.day)

func tick(h,dt):
 if mode!="playing":return
 if fair.day!=h.s.day:
  mode="fair"
  fair=null
  return
 fair.tick(dt)
 if fair.finished:finish(h)

func volunteer(h):
 var d=h.data
 if d.worked==h.s.day:return h.toast("今天的义工已经结束了")
 if h.s.time+40>1439 or h.s.energy<5:return h.toast("先休息，明天再来吧")
 var shells=3+int(d.projects[0])
 d.worked=h.s.day
 d.shells=mini(CAP,int(d.shells)+shells)
 var skill=posmod(int(h.s.day)-1,Daily.SKILLS.size())
 Daily.benefit(h.sim,{"social":9,"fun":5},Daily.SKILLS[skill],1+int(d.projects[4]))
 h.sim.advance(40,5)
 note="义工完成   ·   贝壳 +%d   ·   练习%s"%[shells,Daily.TITLES[skill]]
 h.sim.event("建设海湾   ·   "+note)
 h.save()

func build(h):
 var d=h.data
 var level=int(d.projects[project])
 if level==2:return h.toast("该设施已全部建成")
 if d.shells<PROJECT_COST[level]:return h.toast("贝壳不足，可以做义工或参加节庆")
 if h.s.time+15>1439:return h.toast("今天太晚了，明天再开工")
 if not h.sim.pay(CASH_COST[level]):return h.toast("建设捐款不足，先去上班吧")
 d.shells-=PROJECT_COST[level]
 d.projects[project]+=1
 h.sim.advance(15)
 note="%s  ·  %d 级落成"%[PROJECTS[project][0],level+1]
 h.sim.event(note)
 h.save()

func move_in(h,id):
 var d=h.data
 if id not in applicants(d,h.s.day):return
 if occupied(d,h.s.day).size()>=capacity(d):return h.toast("房间满了，扩建新月公寓可以多住两户")
 if h.s.time+10>1439:return h.toast("今天搬家太晚了")
 # Remove only expired leases, at the next successful move-in.
 for k in d.residents.keys():
  if d.residents[k].until<h.s.day:d.residents.erase(k)
 var extra_days=int(d.projects[FAMILIES[id][4]])
 d.residents[str(id)]={"since":int(h.s.day),"until":int(h.s.day)+2+extra_days,"bond":0}
 focus=id
 h.sim.advance(10)
 note=FAMILIES[id][0]+"一家搬来了"
 h.sim.event(note)
 h.save()

func visit(h,id):
 var d=h.data
 if id not in occupied(d,h.s.day):return
 if d.greeted==h.s.day:return h.toast("一天可以拜访一户新邻居")
 if h.s.time+20>1439:return h.toast("邻居已经睡了，明天再来吧")
 var a=d.residents[str(id)]
 a.bond=mini(3,int(a.bond)+1)
 a.until=mini(int(a.since)+8,int(a.until)+1)
 d.greeted=h.s.day
 d.shells=mini(CAP,int(d.shells)+1)
 var k=FAMILIES[id][5]
 Daily.benefit(h.sim,{"social":14,"fun":6},Daily.SKILLS[k])
 h.sim.advance(20)
 note="和%s练习%s   ·   贝壳 +1"%[FAMILIES[id][0],Daily.TITLES[k]]
 if a.bond==3 and not (int(d.friends)&(1<<id)):
  d.friends=int(d.friends)|(1<<id)
  d.shells=mini(CAP,int(d.shells)+3)
  note="新交到一位老朋友！额外获得 3 枚贝壳"
 h.sim.event(note)
 h.save()

func begin(h):
 if h.data.fairday!=h.s.day:
  if h.s.energy<2:return h.toast("精力不足，先休息一下")
  if h.s.time+30>1439:return h.toast("太晚了，明天再来参加节庆")
 season=Climate.season(h.s.day)
 fair=Fair.new()
 fair.begin(season,h.s.day,20+int(h.data.projects[3])*3)
 mode="playing"

func finish(h):
 if mode!="playing" or fair.day!=h.s.day:return
 mode="result"
 var d=h.data
 d.best[season]=maxi(int(d.best[season]),fair.score)
 gift=0
 if d.fairday!=h.s.day:
  gift=1+fair.score/25+int(d.projects[0])
  if Climate.weekend(h.s.day):gift*=2
  d.shells=mini(CAP,int(d.shells)+gift)
  d.fairday=h.s.day
  h.sim.advance(30,2)
  Daily.benefit(h.sim,{"fun":12,"social":8})
  h.sim.event("%s   ·   获得 %d 枚贝壳"%[Climate.FESTIVALS[season],gift])
 h.save()

func input(h,kind,p):
 if mode=="playing":
  if fair.day!=h.s.day:return
  fair.input(kind,p)
  if fair.finished:finish(h)
  return
 if kind!="down":return
 for i in 3:
  if Rect2(15+i*162,12,151,48).has_point(p):
   mode=["map","homes","fair"][i]
   note=""
   season=Climate.season(h.s.day)
   if mode=="homes":
    var ids=occupied(h.data,h.s.day)+applicants(h.data,h.s.day)
    focus=ids[0]
   return
 match mode:
  "map":
   for j in PROJECTS.size():
    if UI.plot(j).has_point(p):
     project=j
     note=""
     return
   if Rect2(678,278,295,55).has_point(p):build(h)
   elif Rect2(678,347,295,54).has_point(p):volunteer(h)
  "homes":
   var living=occupied(h.data,h.s.day)
   var all=living+applicants(h.data,h.s.day)
   for j in all.size():
    if UI.room(j).has_point(p):
     focus=all[j]
     note=""
     return
   if Rect2(659,321,297,67).has_point(p):
    if focus in living:visit(h,focus)
    else:move_in(h,focus)
  "fair","result":
   if Rect2(645,325,307,67).has_point(p):begin(h)

func draw(h):
 if mode=="playing":fair.draw(h)
 else:UI.draw(h,self)
