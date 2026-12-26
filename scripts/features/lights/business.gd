extends RefCounted

# These are local gigs and player-owned businesses. They never replace the
# career registry, official work shifts, or the identities of existing NPCs.
const Book=preload("res://scripts/features/daily_book.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Weather=preload("res://scripts/features/climate.gd")
const Craft=preload("res://scripts/features/lights/career_play.gd")
const Flats=preload("res://scripts/features/lights/career_flats.gd")
const UI=preload("res://scripts/features/lights/business_ui.gd")
const GROUPS=["美味与手艺","艺术与舞台","探索与运动","创意与服务"]
const LEVEL=["学徒","熟手","领班","大师"]
const STEPS=[0,2,5,9]
const JOBS=[
 ["面包师",0,"海盐面包","和面","发酵","烘烤"],
 ["甜品师",0,"草莓蛋糕","烤蛋糕胚","抹奶油","装饰草莓"],
 ["茶艺师",0,"明前春茶","温杯","冲泡","分茶"],
 ["海鲜主厨",0,"鲜虾手卷","煮虾","卷海苔","装盘"],
 ["调饮师",0,"桃子冰沙","洗桃去核","加冰搅打","封杯"],
 ["陶艺师",2,"釉彩小碗","揉泥","拉坯","上釉烧制"],
 ["插画师",2,"灯塔海报","画草图","勾线","上色"],
 ["摄影师",2,"毕业合照","排队形","按快门","洗印照片"],
 ["服装设计师",2,"演出礼服","量尺寸","裁布","缝合"],
 ["街头歌手",1,"码头演出","调音","开唱","谢幕"],
 ["乐队鼓手",1,"夏夜摇滚","架鼓","起拍","演奏尾声"],
 ["舞台导演",1,"人偶剧","选演员","排练","公演"],
 ["帆船教练",3,"初次出航","穿救生衣","解缆","扬帆"],
 ["游泳教练",3,"泳池训练","热身","水中练习","拉伸放松"],
 ["自行车手",3,"环岛计时","穿戴护具","出发","冲线"],
 ["花园管家",3,"移栽小树","挖坑","栽树","浇透水"],
 ["海岛向导",3,"日出之旅","集合点名","带队登顶","返程"],
 ["宠物美容师",3,"小狗洗护","洗毛","吹干","梳毛"],
 ["游戏设计师",4,"拼图游戏","设计关卡","试玩","上线"],
 ["机械师",4,"复古赛车","排查故障","更换零件","试车"],
 ["机器人教练",4,"校园竞赛","组装","编程","上场"],
 ["见习侦探",4,"失踪的邮包","查看现场","比对证词","归还邮包"],
 ["小学老师",2,"美术课","备课","授课","点评作品"],
 ["电台主持人",1,"午夜点歌","准备歌单","直播","录音归档"]]
# shop, product, founding cost, wholesale, base price, employee specialty
const SHOPS=[
 ["咖啡馆","手冲咖啡",125,5,11,1],["便利店","午餐便当",145,7,14,3],
 ["甜品餐厅","奶油蛋糕",150,8,16,5],["花店","花束",95,4,10,11],
 ["宠物店","宠物零食",105,5,12,4],["游戏厅","游玩券",210,3,12,14],
 ["四驱车行","赛车套件",250,14,27,8],["古董店","复古摆件",230,12,24,13],
 ["水族馆","参观票",275,6,17,17],["海滨旅店","客房礼包",320,15,30,15]]
# A matching career rank increases the number of customers served per shift.
const SPECIALIST=[4,0,1,15,17,18,19,5,13,16]
const STAFF=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]
const BAR=["兼职体验","开店选址","店铺管理","出租房"]
const TOOLS=["进货","定价","雇员","广告","装修","扩建"]
const FEES=[0,85,175]
const LIMIT=99999999
var mode="jobs"
var page=0
var job=0
var shop=0
var tool=-1
var progress=0
var slips=0
var order=[0,1,2]
var message=""
var shift_day=0
var craft
var flats=Flats.new()

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.has("rentals") and not Flats.valid(d.rentals,s.day):return false
 if d.size()!=4+int(d.has("rentals")) or not Num.integer(d.get("last"),0,s.day) or not Num.integer(d.get("career"),0,JOBS.size()-1):return false
 if not d.get("xp") is Array or d.xp.size()!=JOBS.size() or not d.get("stores") is Dictionary:return false
 var used=[]
 var experience=0
 for n in d.xp:
  if not Num.integer(n,0,STEPS[-1]):return false
  experience+=int(n)
 if experience>d.last or (experience==0)!=(d.last==0):return false
 if d.last>0 and d.xp[int(d.career)]==0:return false
 for k in d.stores:
  if not k is String or not k.is_valid_int() or str(int(k))!=k or int(k) not in range(SHOPS.size()):return false
  var a=d.stores[k]
  if not a is Dictionary or a.size()!=10+int(a.has("delegate")) or not a.get("ad") is bool:return false
  if not Num.integer(a.get("tier"),0,2) or not Num.integer(a.get("stock"),0,20+10*a.tier):return false
  if not Num.integer(a.get("sold"),0,LIMIT) or not Num.integer(a.get("profit"),-LIMIT,LIMIT):return false
  if not Num.integer(a.get("price"),-2,2) or not Num.integer(a.get("staff"),0,20):return false
  if not Num.integer(a.get("start"),1,s.day) or not Num.integer(a.get("day"),0,s.day):return false
  if not Num.integer(a.get("style"),0,3) or (a.day and a.day<a.start):return false
  if (a.day==0)!=(a.sold==0) or (a.day==0 and a.profit):return false
  if a.sold>(a.day-a.start+1)*22 and a.day>0:return false
  if a.sold<[0,10,30][a.tier]:return false
  if not a.get("delegate",false) is bool or (a.get("delegate",false) and not a.staff):return false
  if a.staff!=0:
   if int(a.staff) not in STAFF or int(a.staff) in used:return false
   used.append(int(a.staff))
 return true

func start(h):
 if h.data.is_empty():
  var skills=[]
  skills.resize(JOBS.size())
  skills.fill(0)
  h.data.merge({"xp":skills,"stores":{},"last":0,"career":0})
 job=int(h.data.career)
 page=job/6
 if not h.data.stores.is_empty():shop=int(h.data.stores.keys()[0])

func tick(_h,dt):
 if mode=="craft":craft.tick(dt)

static func rank_of(h,j):
 var n=int(h.data.xp[j])
 for i in range(3,0,-1):
  if n>=STEPS[i]:return i
 return 0

func wage(h):
 return 26+rank_of(h,job)*12+2*Book.level(h.s,Book.SKILLS[JOBS[job][1]])

func blocked(h):
 if h.data.last==h.s.day:return "今天已经做过兼职了，明天再来"
 if h.s.time+75>1439:return "快午夜了，改天再来"
 if h.s.energy<9:return "精力不足，先去休息"
 return ""

func begin_shift(h,field=false):
 var problem=blocked(h)
 if problem!="":
  h.toast(problem)
  return
 mode="shift"
 if field and job in Craft.JOBS:
  craft=Craft.new()
  craft.start(job)
  mode="craft"
 shift_day=h.s.day
 progress=0
 slips=0
 message=""
 order.shuffle()
 if order==[0,1,2]:order.reverse()

func task(h,choice):
 if blocked(h)!="" or shift_day!=h.s.day:
  mode="jobs"
  return
 if choice!=progress:
  if choice>progress:
   slips=mini(slips+1,3)
   message="别急，先"+JOBS[job][3+progress]
  return
 progress+=1
 message="做得好，继续下一步"
 if progress<3:return
 _complete(h,-slips*3)

func _complete(h,extra):
 if blocked(h)!="" or shift_day!=h.s.day:
  mode="jobs"
  return
 var was=rank_of(h,job)
 var reward=wage(h)+extra
 h.data.xp[job]=mini(STEPS[-1],int(h.data.xp[job])+1)
 h.data.last=int(h.s.day)
 h.data.career=job
 h.sim.advance(75,9)
 h.s.cash+=reward
 h.s.pay+=reward
 Book.benefit(h.sim,{"social":6,"fun":4},Book.SKILLS[JOBS[job][1]])
 var suffix="  ·  晋升"+LEVEL[rank_of(h,job)] if rank_of(h,job)>was else ""
 if mode=="craft":suffix+="  ·  含实操奖金 %d"%extra
 message="完成%s，工资 +%d%s"%[JOBS[job][2],reward,suffix]
 h.sim.event(JOBS[job][0]+"  ·  "+message)
 mode="result"
 h.save()

func current(h):
 return h.data.stores.get(str(shop),{})

func select_shop(h,i):
 shop=i
 if current(h).is_empty():mode="quote"
 else:mode="manage"
 tool=-1
 message=""

func launch(h):
 var cost=SHOPS[shop][2]
 if not current(h).is_empty():return
 if h.s.energy<2:return h.toast("精力不足，先休息一下")
 if h.s.time+30>1439:
  h.toast("明天再来开张吧")
  return
 if not h.sim.pay(cost):
  h.toast("现金不足，先接一份兼职吧")
  return
 h.data.stores[str(shop)]={"day":0,"start":int(h.s.day),"tier":0,"stock":8,"price":0,"staff":0,"ad":false,"style":0,"sold":0,"profit":0}
 h.sim.advance(30,2)
 h.sim.event("我的"+SHOPS[shop][0]+"开张了")
 select_shop(h,shop)
 h.save()

func assigned(h,id):
 if not id:return false
 for k in h.data.stores:
  if int(k)!=shop and h.data.stores[k].staff==id:return true
 return false

func forecast(h):
 return estimate(h,current(h),shop)

static func estimate(h,a,idx):
 var item=SHOPS[idx]
 var staff=int(a.staff)
 var tier=int(a.tier)
 var salary=0 if staff==0 else (12 if staff==item[5] else 9)
 var unit=item[4]+2*int(a.price)
 var town=h.s.extensions.get("lights",{}).get("town",{})
 var bonus=0
 if town.has("projects"):
  bonus=int(town.projects[1])+int(town.projects[5])
  for family in town.residents.values():
   if family.until>=h.s.day:bonus+=1
 var visitors=5+posmod(int(h.s.day)*7+idx*3,5)+tier*3+bonus
 if Weather.weekend(h.s.day):visitors+=3
 if a.ad:visitors+=5
 if a.style:visitors+=1
 var orders=maxi(1,visitors-2*int(a.price))
 var capacity=6+3*tier+rank_of(h,SPECIALIST[idx])
 if staff:capacity+=7 if staff==item[5] else 4
 var sold=mini(int(a.stock),mini(capacity,orders))
 var revenue=sold*unit
 return {"salary":salary,"unit":unit,"orders":orders,"capacity":capacity,"sold":sold,
  "revenue":revenue,"margin":revenue-item[3]*sold-salary-12*int(a.ad),
  "minutes":45 if staff else 90,"drain":3 if staff else 8}

func serve(h):
 var a=current(h)
 var sale=forecast(h)
 if a.day==h.s.day:
  h.toast("今天已打烊，明天再营业")
  return
 if sale.sold==0:
  h.toast("货架空了，先去进货")
  return
 if h.s.time+sale.minutes>1439 or h.s.energy<sale.drain:
  h.toast("今天累了，休息好再开门")
  return
 if h.s.cash+sale.revenue<sale.salary:
  h.toast("收入不够发工资，请先补货")
  return
 if sale.margin<0 and tool!=6:
  tool=6
  return
 _settle(h.sim,a,sale,shop)
 h.sim.advance(sale.minutes,sale.drain)
 Book.benefit(h.sim,{"social":11,"fun":5})
 message="售出 %d 份，收入 %d，工资 %d，本班利润 %d"%[sale.sold,sale.revenue,sale.salary,sale.margin]
 tool=-1
 h.save()

static func _settle(sim,a,sale,idx):
 var staff=int(a.staff)
 sim.s.cash+=sale.revenue-sale.salary
 sim.s.pay+=maxi(0,sale.margin)
 a.day=sim.s.day
 a.sold=mini(LIMIT,int(a.sold)+sale.sold)
 a.profit=clampi(int(a.profit)+sale.margin,-LIMIT,LIMIT)
 a.stock-=sale.sold
 a.ad=false
 if staff:sim.reward(staff,1)
 sim.event(SHOPS[idx][0]+"售出 %d 份"%sale.sold)

# Settle each delegated shop on the new morning. Use the same stock,
# ad, payroll, rank, and profit calculation as an attended shift.
static func overnight(sim):
 var d=sim.s.extensions.get("lights",{}).get("business",{})
 if d.is_empty():return
 Flats.collect(sim,d)
 var desk={"s":sim.s,"data":d}
 for key in d.stores:
  var store=d.stores[key]
  if not store.get("delegate",false) or store.day==sim.s.day:continue
  var idx=int(key)
  var sale=estimate(desk,store,idx)
  if sale.margin<4 or not sale.sold:
   sim.event(SHOPS[idx][0]+"的店员暂停营业，记得检查库存和售价")
   continue
  sale.salary+=4
  sale.margin-=4
  _settle(sim,store,sale,idx)
  sim.event(SHOPS[idx][0]+"由店员代管，扣除工资和代管费后利润 %d"%sale.margin)

func change(h,i):
 var a=current(h)
 var cost=0
 match tool:
  0:
   var amount=[1,5,10][i]
   if a.stock+amount>20+10*a.tier:
    h.toast("仓库放不下，试试少进一些")
    return
   cost=amount*SHOPS[shop][3]
   if not h.sim.pay(cost):return h.toast("进货款不足")
   a.stock+=amount
  1:a.price=i-2
  2:
   var staff=0 if i==0 else STAFF[i-1]
   if assigned(h,staff):return h.toast("已经在你的其他店铺当班")
   if a.staff!=staff:a.erase("delegate")
   a.staff=staff
  3:
   if a.ad:return h.toast("本期广告已投放")
   if not h.sim.pay(12):return h.toast("广告费不足")
   a.ad=true
  4:
   if a.style==i:return
   if not h.sim.pay(15):return h.toast("装修费不足")
   a.style=i
  5:
   var tier=int(a.tier)
   if tier>=2 or a.sold<[10,30][tier]:return h.toast("先积攒更多销量")
   if not h.sim.pay(FEES[tier+1]):return h.toast("扩建资金不足")
   a.tier+=1
  6:
   serve(h)
   return
  _:return
 tool=-1
 message=""
 h.save()

func input(h,kind,p):
 if mode=="craft" and (kind!="down" or p.y>70):
  craft.input(kind,p)
  if craft.done:_complete(h,craft.bonus())
  return
 if kind!="down":return
 if tool>=0:
  if Rect2(757,58,105,47).has_point(p):
   tool=-1
   return
  for i in [3,5,20,1,4,1,1][tool]:
   if UI.option(tool,i).has_point(p):
    change(h,i)
    return
  return
 for i in BAR.size():
  if Rect2(15+i*162,12,151,48).has_point(p):
   if i==2 and h.data.stores.is_empty():return h.toast("先在开店选址里挑一家店")
   if i==2 and current(h).is_empty():shop=int(h.data.stores.keys()[0])
   flats.ask=""
   mode=["jobs","shops","manage","rentals"][i]
   message=""
   return
 match mode:
  "rentals":flats.input(h,p)
  "jobs":
   for i in 4:
    if Rect2(16+i*157,78,148,46).has_point(p):page=i
   for i in 6:
    if UI.card(i).has_point(p):
     job=page*6+i
     mode="brief"
  "brief","result":
   if Rect2(391,337,203,68).has_point(p):mode="jobs"
   elif mode=="brief" and Rect2(614,337,329,68).has_point(p):begin_shift(h)
   elif mode=="brief" and job in Craft.JOBS and Rect2(392,253,554,63).has_point(p):begin_shift(h,true)
  "shift":
   for i in 3:
    if Rect2(380+i*200,242,186,112).has_point(p):
     task(h,order[i])
     return
  "shops":
   for i in SHOPS.size():
    if UI.slot(i).has_point(p):
     select_shop(h,i)
     return
  "quote":
   if Rect2(390,337,205,68).has_point(p):mode="shops"
   elif Rect2(610,337,333,68).has_point(p):launch(h)
  "manage":
   for i in 6:
    if UI.action(i).has_point(p):
     tool=i
     return
   if Rect2(402,333,280,65).has_point(p):
    var a=current(h)
    if not a.staff:return h.toast("先雇一位店员，就可以托管")
    a.delegate=not a.get("delegate",false)
    message="明早自动营业，另付 4 元。缺货或预计亏损会暂停" if a.delegate else "已关闭托管，改为亲自营业"
    h.save()
   if Rect2(702,333,275,72).has_point(p):serve(h)

func draw(h):UI.draw(h,self)
