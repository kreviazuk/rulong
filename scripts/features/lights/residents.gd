extends RefCounted

const Neighborhood=preload("res://scripts/features/neighborhood_book.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Date=preload("res://scripts/features/first_date_book.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const IDS=Date.ADULTS
const JOBS=["咖啡师","园艺师","采购员","接待员","烘焙师","护理员","老师","技师","会计","编辑","花艺师","厨师","邮递员","策展人","司机"]
const HOMES=["老街阁楼","海景公寓","山坡小屋","花园洋房"]
const SPEND=["添了一盆绿植","换了新沙发","买下心仪的自行车","买了二手小车"]
const PLANS=["想在窗前种一排薄荷","想有个看得见海的房间","想办一场自己的画展","想当赛车俱乐部的领队","想和老朋友搭伙开店"]
const SECRETS=["午休时偷偷写起了侦探小说","珍藏着一张没有寄出的明信片","打算领养码头那只橘猫","连续半年给灯塔守夜人送早餐","小时候曾是四驱车比赛冠军"]
const SPOTS=[2,9,13,4,3,11,10,7,14,6]
const VERBS=["买菜","读书","看展","买面包","下棋","吃点心","挑花","看车","拍照","跑步"]
const TRAITS=["慢热","热心","好胜","爱家","浪漫"]
var index=0
var logs=false
var offset=0

static func world(s):
 return s.get("extensions",{}).get("lights",{}).get("residents",{})

static func active(s):
 return world(s).get("on",false)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=7 or not d.get("on") is bool or not Num.integer(d.get("day"),1,s.day) or not Num.integer(d.get("help"),0,s.day):return false
 if not d.get("news") is Array or d.news.size()>36:return false
 for text in d.news:
  if not text is String or text.length()>96:return false
 if not d.get("people") is Array or d.people.size()!=19 or not d.get("order") is Array or d.order.size()!=19:return false
 var seen=[]
 for id in d.order:
  if not Date._adult(id) or int(id) in seen:return false
  seen.append(int(id))
 for r in d.people:
  if not r is Dictionary or r.size()!=6:return false
  for k in ["job","level","money","home","items","worked"]:
   if not Num.integer(r.get(k),0,{"job":14,"level":3,"money":999999,"home":3,"items":9999,"worked":99999}[k]):return false
 if not d.get("links") is Array or d.links.size()!=9:return false
 for link in d.links:
  if not link is Dictionary or link.size()!=4:return false
  if not Num.integer(link.get("trust"),0,100) or not Num.integer(link.get("phase"),0,3):return false
  if not Num.integer(link.get("fight"),0,s.day) or not Num.integer(link.get("since"),1,s.day):return false
 return true

static func number(s,id):
 return posmod(hash("%d-%d"%[s.extensions.get("seasons",{}).get("seed",29),id]),999983)

static func setup(sim):
 var d=sim.extension_state("lights").get_or_add("residents",{})
 if not d.is_empty():return
 var queue=IDS.duplicate()
 queue.sort_custom(func(a,b):return number(sim.s,a)<number(sim.s,b))
 d.merge({"day":sim.s.day,"help":0,"on":true,"news":[],"people":[],"links":[],"order":queue})
 for id in IDS:
  d.people.append({"job":(id-1)%15,"level":0,"money":42+number(sim.s,id)%120,"home":id%2,"items":0,"worked":0})
 for j in 9:d.links.append({"trust":17+j*4,"phase":0,"fight":0,"since":sim.s.day})
 bulletin(sim,"街坊通讯开张了！过夜后再来看看吧。")
 sim.dirty=true

static func pos(d,id):
 # The order is saved as JSON and may contain floats.
 for i in d.get("order",[]).size():
  if int(d.order[i])==id:return i
 return -1

static func peer(s,id):
 var d=world(s)
 var i=pos(d,id)
 if i<0 or i>=18:return -1
 return int(d.order[i^1])

static func protected(s,id):
 if Date.active(s).get("who")==id:return true
 for x in Daily.read(s).get("parents",[]):
  if x==id:return true
 return false

static func status(s,id):
 var d=world(s)
 var i=pos(d,id)
 if i<0 or i>=18:return "独自活动"
 var pair=d.links[i/2]
 if pair.fight:return "闹别扭"
 if pair.phase and not protected(s,id) and not protected(s,peer(s,id)):
  return ["","交往中","新婚家庭","有了宝宝"][pair.phase]
 return "挚友" if pair.trust>=66 else ("好朋友" if pair.trust>=35 else "点头之交")

static func bulletin(sim,line):
 var news=world(sim.s).news
 news.push_front("第 %d 天    %s"%[sim.s.day,line])
 if news.size()>36:news.pop_back()

static func checkin(sim):
 var s=sim.s
 if not active(s):return
 var d=world(s)
 if d.day>=s.day:return
 d.day=s.day
 for i in 19:
  var r=d.people[i]
  var id=IDS[i]
  var name=sim.PEOPLE[id]
  var roll=number(s,id+int(s.day)*41)
  var work=(int(s.day)-2)%7<5
  if work:
   r.money=mini(999999,int(r.money)+32+int(r.level)*14)
   r.worked=mini(99999,int(r.worked)+1)
  r.money=maxi(0,int(r.money)-13-int(r.home)*3)
  if work and r.worked>=3 and r.level<3 and roll%4<2:
   r.worked=0
   r.level+=1
   bulletin(sim,name+(" 开了自己的工作室" if r.level==3 else " 晋升为"+title(r)))
  elif work and r.worked>=5 and roll%6==0:
   r.job=(int(r.job)+1+roll%12)%15
   r.level=0
   r.worked=0
   bulletin(sim,name+" 换了工作，当上了"+title(r))
  if r.money>=210 and r.home<3 and roll%3==0:
   r.money-=155
   r.home+=1
   bulletin(sim,name+" 搬到了"+HOMES[r.home])
  elif r.money>=85 and roll%7==0:
   var k=mini(int(r.items),3)
   var cost=[27,61,84,165][k]
   if r.money>=cost:
    r.money-=cost
    r.items=mini(9999,int(r.items)+1)
    bulletin(sim,name+" "+SPEND[k])
 for i in 9:
  var link=d.links[i]
  var a=int(d.order[i*2])
  var b=int(d.order[i*2+1])
  var names=sim.PEOPLE[a]+" 和 "+sim.PEOPLE[b]
  var roll=number(s,int(s.day)*79+i*11)
  var safe=protected(s,a) or protected(s,b)
  if safe and link.phase:
   link.phase=0
   link.since=s.day
  if link.fight:
   if s.day-link.fight>=3:
    link.fight=0
    bulletin(sim,names+" 又坐到一张桌前了")
   continue
  if roll%13==0:
   link.fight=s.day
   link.trust=maxi(0,int(link.trust)-12)
   bulletin(sim,names+" 因为比赛输赢闹了别扭")
   continue
  link.trust=mini(100,int(link.trust)+3+roll%6)
  if safe or link.trust<65 or s.day-link.since<3 or link.phase==3:continue
  if link.phase==0 and (sim.greet(a)>=6 or sim.greet(b)>=6 or roll%6!=0):continue
  if link.phase>0 and roll%3!=0:continue
  link.phase+=1
  link.since=s.day
  bulletin(sim,names+[""," 开始交往了"," 在海边办了婚礼"," 迎来了宝宝"][link.phase])
 var solo=int(d.order[18])
 bulletin(sim,sim.PEOPLE[solo]+" 今天想一个人去"+VERBS[(9+int(s.day))%10])
 sim.dirty=true

static func date_guest(s):
 var a=Date.active(s)
 if a.get("step")=="booked" and a.day==s.day and s.time>=Date.START and s.time<=Date.LAST:return int(a.who)
 return -1

static func attached(s,id):
 var d=world(s)
 var i=pos(d,id)
 if i<0 or i>=18 or d.links[i/2].phase==0:return -1
 return peer(s,id)

static func new_date(sim,id):
 var s=sim.s
 var other=attached(s,id)
 if other<0:return
 var d=world(s)
 var link=d.links[pos(d,id)/2]
 link.phase=0
 link.since=s.day
 bulletin(sim,sim.PEOPLE[id]+" 和 "+sim.PEOPLE[other]+" 决定回到朋友关系。")

static func outing(g,id):
 var s=g.s
 var d=world(s)
 if not active(s) or id not in IDS:return []
 var person=d.people[IDS.find(id)]
 if s.time>=780 and s.time<900 and (int(s.day)-1)%7<5:
  return [g.Life.KEY[person.job],title(person)+"值班"]
 if s.time<900 or s.time>=1020:return []
 var i=pos(d,id)
 var pair=peer(s,id)
 var idx=(i/2+int(s.day))%10
 var companion=""
 if pair>0 and d.links[i/2].fight==0 and pair not in [Neighborhood.visitor(s),Neighborhood.guest(s),Neighborhood.villa_visitor(s),date_guest(s)]:
  companion="和 "+g.Life.PEOPLE[pair]+" "
 elif i%2:idx=(idx+5)%10
 return [g.Life.KEY[SPOTS[idx]],companion+VERBS[idx]]

static func title(r):
 return ["见习","资深","首席","独立"][r.level]+JOBS[r.job]

func start(h):
 setup(h.sim)

func tick(_h,_dt):pass

func help_out(h,romance):
 var d=h.data
 var s=h.s
 var id=IDS[index]
 var other=peer(s,id)
 if not d.on:return h.toast("先恢复街坊日程")
 if d.help==s.day:return h.toast("今天已牵过一次线，明天再来吧")
 if other<0:return h.toast("他想独自逛逛，不妨换一位街坊")
 var link=d.links[pos(d,id)/2]
 if romance and (link.phase!=0 or link.fight or link.trust<35 or protected(s,id) or protected(s,other)):
  return h.toast("两位单身好友才能牵线，先看看关系吧")
 if s.time+25>1439:return h.toast("今天太晚了，明天再约")
 var text="去喝茶谈心"
 if romance:
  link.phase=1
  link.since=s.day
  text="在你的撮合下开始交往"
 elif link.fight:
  link.fight=0
  text="在你的调解下和好了"
 link.trust=mini(100,int(link.trust)+15)
 d.help=s.day
 h.sim.advance(25)
 h.sim.reward(id,1)
 h.sim.reward(other,1)
 Daily.benefit(h.sim,{"fun":9,"social":26})
 var line=h.sim.PEOPLE[id]+" 和 "+h.sim.PEOPLE[other]+" "+text
 bulletin(h.sim,line)
 h.sim.event(line)
 h.save()
 h.toast(line)

func input(h,kind,p):
 if kind!="down":return
 if Rect2(20,14,174,50).has_point(p):
  logs=not logs
  offset=0
 elif Rect2(770,14,210,50).has_point(p):
  h.data.on=not h.data.on
  h.data.day=h.s.day
  h.save()
 elif logs:
  if Rect2(647,378,150,54).has_point(p):offset=maxi(0,offset-6)
  if Rect2(810,378,160,54).has_point(p) and offset+6<h.data.news.size():offset+=6
 else:
  for i in 19:
   if seat(i).has_point(p):index=i
  if Rect2(459,366,246,58).has_point(p):help_out(h,false)
  if Rect2(719,366,247,58).has_point(p):help_out(h,true)

func seat(i):
 return Rect2(19+103*(i%4),78+72*(i/4),96,68)

func draw(h):
 var s=h.s
 var d=h.data
 h.box(0,0,1000,450,"f6ebd7")
 h.btn(20,14,174,50,"返回街坊" if logs else "街坊通讯","237269","ffffff")
 h.text(d.news[0] if d.news.size() else "今日街坊",479,38,18,"244456",530)
 h.btn(770,14,210,50,"自主日程  ·  开" if d.on else "自主日程  ·  关","c5ebd8" if d.on else "fffdf7")
 if logs:
  h.box(19,79,961,282,"fffdf7",18)
  for j in mini(6,d.news.size()-offset):
   h.dot(55,103+j*46,6,"e77951")
   h.text(d.news[j+offset],500,103+j*46,19,"153d4b",810)
  h.text("每次过夜，记下街坊的新鲜事。保留最近 36 条",290,404,16,"497877",524)
  h.btn(647,378,150,54,"上一页","fffdf7")
  h.btn(810,378,160,54,"下一页","fffdf7")
  return
 for i in 19:
  var r=seat(i)
  var c=r.get_center()
  h.box(r.position.x,r.position.y,96,68,"ffcd6a" if i==index else "fffdf7",13)
  h.face(IDS[i],c.x,c.y-11,44)
  h.text(h.sim.PEOPLE[IDS[i]],c.x,c.y+21,14)
 var id=IDS[index]
 var a=d.people[index]
 var other=peer(s,id)
 var label=status(s,id)
 var seed_id=number(s,id)
 h.box(442,78,540,360,"fffdf6",20)
 h.box(456,90,511,136,"205360",17)
 h.dot(528,158,51,"ffda93")
 h.face(id,528,158,102)
 h.text(h.sim.PEOPLE[id]+"  ·  "+TRAITS[seed_id%5],760,118,22,"fff6d9")
 h.text(title(a)+"   /   "+HOMES[a.home],761,157,18,"bcf6e0")
 h.text("余钱 $%d   ·   添置 %d 件物品"%[a.money,a.items],761,193,17,"ffdb99")
 if other>0:
  var link=d.links[pos(d,id)/2]
  h.face(other,507,267,58)
  h.text(h.sim.PEOPLE[other]+"   ·   "+label+"   /   默契 %d"%link.trust,742,266,19)
 else:h.text("今天独自出门，享受一个人的时光",707,263,19)
 var clue=SECRETS[seed_id%5] if h.sim.greet(id)>=4 else "心愿  ·  "+PLANS[seed_id%5]+"   好感 4 解锁秘密"
 h.text(clue,710,321,17,"9a5440",488)
 h.btn(459,366,246,58,("帮忙调解" if label=="闹别扭" else "约两人喝茶")+" · 25 分","cbece1")
 h.btn(719,366,247,58,"帮忙牵线 · 25 分")
