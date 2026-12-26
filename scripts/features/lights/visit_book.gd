extends RefCounted

const Residents=preload("res://scripts/features/lights/residents.gd")
const N=Residents.Neighborhood
const D=Residents.Date
const Num=Residents.Num
const Daily=Residents.Daily
const SCENES=preload("res://scripts/features/lights/visit_stories.gd").SCENES
const IDS=Residents.IDS
const KEY="visits"
const MAX_LOG=48
const GIFTS=["推理小说","薄荷盆栽","迷你赛车","枫糖饼干","贝壳风铃"]
const TASTES=["爱看书","爱花草","爱赛车","爱甜食","爱海风"]
const PRICES=[6,4,9,5,7]
const PLACES=["窗边书桌","阳台花架","小小车库","餐桌中间","卧室窗口"]
const TOPICS=["听海边的故事","一起种薄荷","聊聊比赛","交换家常菜谱","数数夜里的星星"]
const OPS=["chat","joke","secret","gift","visit","invite","help","love","walk","game","fight","sorry"]
const LABELS=["聊聊天","讲笑话","说心事","送礼物","去串门","请来家里","搭把手","牵牵手","一起散步","一起玩","闹别扭","道个歉"]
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
   var limit={"name":24,"label":32,"text":64}[field]
   if not entry.get(field) is String or entry[field].strip_edges()=="" or entry[field].length()>limit:return false
 var stamp=0
 for m in d.mail:
  if not m is Dictionary or m.size()!=4 or not D._adult(m.get("id")):return false
  if not Num.integer(m.get("stamp"),stamp+1,d.stamp) or not Num.integer(m.get("scene"),0,SCENES.size()-1):return false
  if not Num.integer(m.get("choice"),0,1) or (int(m.stamp)-1)%3!=int(m.scene)%3:return false
  stamp=int(m.stamp)
 return true

static func inherit_house(candidate,history):
 var d=read(candidate)
 if d.is_empty():return
 # The family keeps the album, but a successor has a fresh relationship
 # with every neighbour. Do not re-offer a resolved event on the same day.
 history.get_or_add("lights",{}).visits={"people":d.people,"log":d.log.duplicate(true)}
 d.people={}
 d.mail=[]
 var home=candidate.extensions.lights.get("build",{})
 if home.get("invite",0)==candidate.day:home.until=maxi(1,floori(candidate.time))

static func visitor(s):
 var id=N.villa_visitor(s)
 return id if id>0 else N.visitor(s)

static func slot(s):
 return 3*(int(s.day)-1)+(1 if s.time<720 else (2 if s.time<1080 else 3))

static func _due(d,day):
 return not d.get("mail",[]).is_empty() and d.mail[0].stamp<=(day-1)*3

static func notice(s):
 var d=read(s)
 if _due(d,s.day):return "街坊回信"
 if s.time<480 or s.time>=1380 or d.get("stamp",0)>=slot(s):return ""
 if s.time<720:return "有人敲门"
 return "午后小事" if s.time<1080 else "晚间小事"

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
 logbook.push_front({"day":int(sim.s.day),"id":int(id),"name":Daily.name_of(sim.s),"label":label.left(32),"text":note.left(64)})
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
 var title=label.strip_edges().left(32)
 for entry in read(sim.s).get("log",[]):
  if entry.day!=sim.s.day:break
  if entry.id==id and entry.label==title:return
 _change(sim,id,0,1)
 _record(sim,id,title,"那天我们在一起，连海风都记得。")

static func home_reason(sim,id):
 var s=sim.s
 var build=s.extensions.get("lights",{}).get("build",{})
 if not build.get("owned",false) and not sim.housed():return "先租公寓或在海边造家，就能请客啦"
 if N.family(s).get("who")==id:return "你们已经住在一起了"
 if visitor(s)>0:return "先陪陪家里的客人吧"
 if _out(s,id):return "已经约好外出，先去赴约吧"
 if s.time<480 or s.time>=1260:return "请在 08:00 到 21:00 之间邀请"
 if build.get("invite",0)==s.day or N.data(s).get("invited",0)==s.day:return "今天已经请过客，明天再约吧"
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

static func leave(sim,id):
 if visitor(sim.s)!=id or id<=0:return false
 var s=sim.s
 if N.villa_visitor(s)==id:s.extensions.lights.build.until=maxi(1,floori(s.time))
 else:N.data(s).until=maxi(1,floori(s.time))
 _record(sim,id,"送到门口","约好下次再来喝茶。")
 sim.save()
 return true

static func gift_label(gift):
 if gift=="food":return "食材 +1"
 if gift=="cash":return "现金 +8"
 return Daily.TITLES[Daily.SKILLS.find(gift)]+"经验"

static func respond(sim,event,pick):
 var s=sim.s
 var current=scene(s)
 if current.is_empty() or event!=current or not sim.is_solo():return "这一页已经翻过去了"
 var row=SCENES[int(current.scene)]
 var id=int(current.id)
 var d=state(sim)
 if current.choice>=0:
  if pick!=0:return "点收下打开回信"
  var choice=row[2+int(current.choice)]
  var gift=choice[6]
  if gift=="food":s.meals+=1
  elif gift=="cash":s.cash+=8
  else:Daily.benefit(sim,{},gift)
  _change(sim,id,0,1)
  d.mail.pop_front()
  _record(sim,id,row[0]+" · 回信",choice[5])
  sim.save()
  return "收到 "+sim.PEOPLE[id]+" 的回礼，"+gift_label(gift)
 if pick==2:
  d.stamp=current.stamp
  _record(sim,id,row[0],"这次没空，约好以后再聊。")
  sim.save()
  return "已经婉拒，今天的安排照旧"
 if pick not in [0,1]:return "请选择一种回应"
 var option=row[2+pick]
 if s.time+option[1]>1439:return "太晚了，今天早点休息吧"
 if option.size()>7 and option[7]:
  var reason=home_reason(sim,id)
  if reason!="":return reason
 if not sim.pay(option[2]):return "现金不够，换个办法吧"
 sim.advance(option[1])
 if option.size()>7 and option[7]:_welcome(sim,id)
 _change(sim,id,2,4)
 Daily.benefit(sim,{"fun":10,"social":20},option[3])
 d.stamp=current.stamp
 d.mail.append({"stamp":current.stamp,"scene":current.scene,"id":id,"choice":pick})
 _record(sim,id,row[0]+" · "+option[0],option[4])
 var message=sim.PEOPLE[id]+" · "+option[0]
 sim.event(message)
 if Residents.active(s):Residents.bulletin(sim,message)
 sim.save()
 return option[4]+" 明天有回信。"

static func latest(s,id):
 for entry in read(s).get("log",[]):
  if entry.id==id:return entry
 return {}

static func used(s,id,i):
 var row=read(s).get("people",{}).get(str(int(id)),{})
 return row.get("day",0)==s.day and int(row.mask)&(1<<i)!=0

static func check_action(sim,id,op):
 var s=sim.s
 if not sim.is_solo() or not D._adult(id) or op not in OPS:return "请选择一位成年街坊"
 var row=profile(s,id)
 if op=="invite" and visitor(s)==id:return ""
 if op=="sorry":
  if not row.hurt:return "你们没有闹别扭，放心吧"
 elif row.hurt:return "还有点别扭，先说声对不起吧"
 if op in ["walk","game"]:
  if _out(s,id):return "已经约好外出，先赴约吧"
  if visitor(s)==id:return "先送客人到门口，再约出门吧"
  return ""
 if used(s,id,OPS.find(op)):return "今天试过啦，明天再来吧"
 if s.time+TIMES[OPS.find(op)]>1439:return "太晚了，明天再聊吧"
 if Residents.date_guest(s)==id:return "对方在白沙滩等你，先去赴约吧"
 if op=="invite":return home_reason(sim,id)
 if op=="visit":
  if _out(s,id):return "已约好在外面见，先赴约吧"
  return N.blocked(sim,id,"visit")
 if op=="love":
  if N.partner(s)!=id or not D._unrelated(s,id):return "只和恋人牵手。可以在「相伴与家务」了解关系进度"
  var pair=s.extensions.get("lights",{}).get("family",{})
  if pair.get("pair")==id and pair.get("apart",false):return "先去「相伴与家务」谈谈和好吧"
 return ""

static func interact(sim,id,op,gift=-1):
 var why=check_action(sim,id,op)
 if why!="":return why
 var s=sim.s
 if op in ["walk","game"]:return ""
 if op=="invite" and visitor(s)==id:
  leave(sim,id)
  return "送到门口，约好下次见"
 if op=="gift":
  if not Num.integer(gift,0,4):return "选一份礼物吧"
  if not sim.pay(PRICES[gift]):return "现金不足，换一份心意吧"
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
   reply="还记得那次「"+past.label+"」吗？" if not past.is_empty() else "原来你也喜欢，聊起来就忘了时间。"
   trust=3 if t==0 else 2
  "joke":
   if t==0 and row.trust<5:
    reply="笑点在哪里？等我反应一会儿。"
    trust=0
    bond=0
   else:
    reply="这个笑话我得记住，留到下次聚会！"
    trust=4 if t==2 else 2
    fun=14
  "secret":
   if row.trust<(8 if t==0 else 5):return "还没准备好。先聊聊或送礼，让信任达到 %d 吧"%(8 if t==0 else 5)
   reply="其实，我"+Residents.SECRETS[t]+"。"
   trust=5
   bond=3
  "gift":
   title="送了"+GIFTS[gift]
   var favorite=t==gift
   reply="这正是我想要的！就放在"+PLACES[t]+"吧。" if favorite else "谢谢你。下次能聊聊"+GIFTS[t]+"吗？"
   trust=5 if favorite else 1
   bond=4 if favorite else 1
   love=2 if favorite else 0
  "visit","invite":
   var goal=[6,2,4,3,3][t]
   if row.trust<goal and sim.greet(id)<goal:
    return "想再熟悉一点。友情或信任达到 %d 就好啦"%goal
   if op=="visit":
    sim.extension_state(N.KEY).visited=s.day
    reply="坐窗边吧，那里能看见进港的船。"
   else:reply="带了份小点心来，可以待上三个钟头！"
   trust=4 if t==3 else 3
   bond=2
  "help":
   title=["整理书架","换盆修枝","调整小赛车","一起备晚饭","补风铃挂线"][t]
   skill=["painting","sport","coding","cooking","music"][t]
   reply=["书架最上层的探险小说可以借你读。","空出来的小花盆，正好留给新苗。","听听，马达转得多稳！","分你一份，回家热热就能吃。","每一阵风经过，都会让我想到你。"][t]
   if t==3:s.meals+=1
   trust=5 if t==1 else 3
   bond=2
  "love":
   title="牵手看海"
   reply="看，水面上的倒影也牵着手。"
   love=8 if t==4 else 5
   trust=3
  "fight":
   title="一句话说重了"
   reply="我想一个人静一静，晚点再聊吧。"
   row.hurt=true
   trust=-6
   love=-5
   bond=0
   fun=-8
  "sorry":
   title="把话说开"
   reply="谢谢你愿意听。我们和好吧。"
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
 _change(sim,id,bond,trust,love)
 Daily.benefit(sim,{"social":-4 if op=="fight" else 12,"fun":fun},skill)
 _record(sim,id,title,reply)
 if op in ["invite","visit","help","love","sorry"]:sim.event(sim.PEOPLE[id]+" · "+title)
 sim.save()
 return reply
