extends RefCounted

const Catalog=preload("res://scripts/features/festival/catalog.gd")
const Book=preload("res://scripts/features/daily_book.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const Num=Book.Learning
const TABS=["社团挑战","聚会请柬","今日插曲"]
const NAMES=["车模工坊","捉迷藏队","海鸟观察团","环岛车友会","潮池研究社","老物件收藏社","长坡挑战团","果岭小队","夜市同好会","灯塔怪谈社"]
const KEYS=["mini","hide","gull","kart","tide","auction","cart","golf","night","ghost"]
const PARTIES=["海风野餐","屋顶舞会","画友茶会"]
const STORIES=[
 ["决赛前，小车的马达突然冒烟了。","借出备用马达","一起拆开修","队友把奖杯刻上了两个人的名字。","那台修好的小车跑赢了新车！"],
 ["树屋里飘出一串笑声，比赛只剩一分钟。","悄悄绕到树后","装作没有听见","一群人跳出来，给了你满头的花瓣。","昨晚躲起来的朋友送来一幅藏宝图。"],
 ["一只海鸥叼走了面包店的招牌。","沿岸追过去","重画一块招牌","海鸥在旧招牌上孵出了一窝小鸟。","新招牌引来了排队拍照的客人。"],
 ["车队想把废弃车库改成练习场。","去动员邻居","画出弯道图","街坊们带着油漆和梯子来了。","新弯道被大家起名叫枫叶弯。"],
 ["退潮的水洼里，有一只搁浅的小章鱼。","找船长来帮忙","观察水道引流","船长寄来小章鱼回到大海的照片。","水流带走了小家伙，留下了一枚贝壳。"],
 ["旧唱机夹层里掉出一对刻着字的婚戒。","在镇上找失主","修好唱机找线索","老夫妻请你参加他们的金婚晚宴。","唱片里藏着求婚录音，主人认出了它。"],
 ["下坡前，大家都不敢第一个出发。","陪新手慢慢走","做个缓冲垫","那位新手报名当了安全员。","废纸箱变成了全镇最受欢迎的软垫墙。"],
 ["一只橘猫趴在球洞上睡着了。","轮流给它打伞","铺条绕行球道","橘猫又来了，这次还带着小猫。","新的绕行球道成了最难的一关。"],
 ["雨突然下起来，夜市的灯笼灭了一半。","招呼大家进屋","抢修屋檐灯串","大家约好以后每逢雨天就聚餐。","修好的灯串拼出了一条发光的小鱼。"],
 ["老旅舍半夜传出轻轻的敲门声。","叫上朋友探险","画一张声音地图","阁楼里藏着一对迷路的小松鼠。","你找到了在风里敲窗的旧风铃。"]]
var tab=0
var idx=0
var guests=[]
var theme=0
var page=0

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=9 or d.get("key") not in KEYS:return false
 for k in ["party","story","prize"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not Num.integer(d.get("branch"),0,1) or not Num.integer(d.get("stars"),0,3):return false
 if not Num.integer(d.get("base"),0,Catalog.read(s,d.key).rounds) or not Num.integer(d.get("record"),0,Catalog.read(s,d.key).best):return false
 if not d.get("wins") is Dictionary:return false
 for k in d.wins:
  if k not in KEYS or not Num.integer(d.wins[k],1,s.day):return false
 return true

func start(h):
 if h.data.is_empty():
  var old=Catalog.read(h.s,"mini")
  h.data.merge({"key":"mini","base":old.rounds,"record":old.best,"wins":{},"prize":0,"party":0,"stars":0,"story":0,"branch":0})
  h.save()
 idx=KEYS.find(h.data.key)

func tick(_h,_dt):pass

static func person(day):
 return Residents.IDS[(int(day)*3+4)%19]

static func story(day):
 return (int(day)-1)%10

static func ready(h):
 return h.data.prize!=h.s.day and Catalog.read(h.s,h.data.key).rounds>h.data.base

func challenge(h):
 var d=h.data
 var key=KEYS[idx]
 if key!=d.key:
  if ready(h):
   idx=KEYS.find(d.key)
   return h.toast("已返回待领奖的社团，先收下挑战奖吧")
  d.key=key
  var row=Catalog.read(h.s,key)
  d.base=row.rounds
  d.record=row.best
  h.save()
 if h.action.is_valid():h.action.call("game",key)

func claim(h):
 if ready(h) and KEYS[idx]!=h.data.key:
  idx=KEYS.find(h.data.key)
  return h.toast("已切换到待领奖的社团，点领取挑战奖")
 if not ready(h):return h.toast("每天可领奖一次，先去玩完一局吧")
 var d=h.data
 var row=Catalog.read(h.s,d.key)
 var prize=18 if row.best>d.record else 10
 d.wins[d.key]=int(d.wins.get(d.key,0))+1
 d.prize=h.s.day
 d.base=row.rounds
 d.record=row.best
 h.s.cash+=prize
 h.sim.reward(Residents.IDS[KEYS.find(d.key)],2)
 Book.benefit(h.sim,{"fun":25,"social":15})
 h.sim.event(NAMES[KEYS.find(d.key)]+"  ·  团体挑战奖 $%d"%prize)
 h.save()
 h.toast("获得奖金 $%d，队长好感 +2"%prize)

func host(h):
 if h.data.party==h.s.day:return h.toast("今天办过聚会了，明天再来")
 if guests.is_empty():return h.toast("先邀请一到三位朋友")
 if h.s.time+60>1439:return h.toast("太晚了，明天再聚吧")
 var matches=0
 for id in guests:
  if id%3==theme:matches+=1
  h.sim.reward(id,3 if id%3==theme else 1)
 var stars=mini(3,1+matches+int(guests.size()==3))
 h.data.party=h.s.day
 h.data.stars=stars
 h.sim.advance(60,5)
 Book.benefit(h.sim,{"social":12*stars,"fun":8*stars},["cooking","music","painting"][theme],stars)
 var line=PARTIES[theme]+"  ·  %d 位来宾，%d 星评价"%[guests.size(),stars]
 h.sim.event(line)
 if Residents.active(h.s):Residents.bulletin(h.sim,line)
 h.toast(line)
 h.save()

func respond(h,b):
 if h.data.story==h.s.day:return
 if h.s.time+30>1439:return h.toast("今天太晚了")
 h.data.story=h.s.day
 h.data.branch=b
 h.sim.advance(30)
 var id=person(h.s.day)
 h.sim.reward(id,3 if b==0 else 1)
 Book.benefit(h.sim,{"social":25} if b==0 else {"fun":20},"" if b==0 else Book.SKILLS[story(h.s.day)%5],2)
 h.sim.event(h.sim.PEOPLE[id]+"  ·  "+STORIES[story(h.s.day)][1+b])
 h.save()
 h.toast("明天再来看看后续吧")

func input(h,kind,p):
 if kind!="down":return
 for i in 3:
  if Rect2(18+i*172,14,161,49).has_point(p):
   tab=i
   return
 match tab:
  0:
   for i in 10:
    if Rect2(20+i%2*216,83+i/2*70,206,61).has_point(p):idx=i
   if Rect2(482,362,224,59).has_point(p):challenge(h)
   if Rect2(722,362,238,59).has_point(p):claim(h)
  1:
   for i in 3:
    if Rect2(498+i*159,189,149,56).has_point(p):theme=i
   for i in 10:
    if not Rect2(20+i%5*91,95+i/5*108,85,101).has_point(p):continue
    if page*10+i>=19:continue
    var id=Residents.IDS[page*10+i]
    if guests.has(id):guests.erase(id)
    elif guests.size()<3:guests.append(id)
    else:h.toast("本次最多邀请三人")
   if Rect2(23,344,438,65).has_point(p):page=1-page
   if Rect2(501,346,452,63).has_point(p):host(h)
  2:
   for i in 2:
    if Rect2(309+i*330,336,310,74).has_point(p):respond(h,i)

func draw(h):
 var d=h.data
 h.box(0,0,1000,450,"f7e9d5")
 for i in 3:h.btn(18+i*172,14,161,49,TABS[i],"246d68" if i==tab else "fffdf7","ffffff" if i==tab else "294958")
 h.text("本日聚会  "+("%d 星"%d.stars if d.party==h.s.day else "待安排")+"    /    已得奖 %d 个社团"%d.wins.size(),759,38,17,"355768",430)
 if tab==0:
  for i in 10:
   var key=KEYS[i]
   var x=20+i%2*216
   var y=83+i/2*70
   h.btn(x,y,206,61,NAMES[i],"ffd372" if idx==i else "fffdf7")
   h.dot(x+14,y+30,6,Catalog.TICKETS[key][2])
  var key=KEYS[idx]
  var c=Catalog.TICKETS[key]
  var row=Catalog.read(h.s,key)
  h.box(460,80,522,356,"fffdf5",21)
  h.box(476,94,489,147,c[2],17)
  h.dot(561,166,51,"ffdfa6")
  h.face(Residents.IDS[idx],561,166,106)
  h.text(c[0],780,136,25,"fffdf7")
  h.text(c[1],782,190,18,"fff5d7",325)
  h.text("最高分 %d      已玩 %d 局      得奖 %d 次"%[row.best,row.rounds,d.wins.get(key,0)],721,277,19)
  h.text("每天一奖    /    完成一局 $10，破纪录 $18",721,320,17,"ac583c")
  h.btn(482,362,224,59,"加入并开玩" if key!=d.key else "进入挑战")
  h.btn(722,362,238,59,("领取挑战奖" if key==d.key else "回有奖社团") if ready(h) else ("明天再来" if d.prize==h.s.day else "等待完赛"),"bde9d6" if ready(h) else "e3e6e0")
 elif tab==1:
  for i in 10:
   if page*10+i>=19:break
   var id=Residents.IDS[page*10+i]
   var x=20+i%5*91
   var y=95+i/5*108
   h.box(x,y,85,101,"ffd373" if guests.has(id) else "fffdf7",14)
   h.face(id,x+42,y+33,57)
   h.text(h.sim.PEOPLE[id],x+42,y+70,15)
   h.text(PARTIES[id%3].right(2),x+42,y+89,13,"8b5a45")
  h.btn(23,344,438,65,"换一批朋友   ·   %d / 2"%(page+1),"fffdf6")
  h.box(482,80,496,355,"fffdf7",22)
  for i in guests.size():h.face(guests[i],611+i*115,132,92)
  if guests.is_empty():h.text("点左侧头像邀请朋友",729,131,22)
  for i in 3:h.btn(498+i*159,189,149,56,PARTIES[i],"ffca62" if theme==i else "dce9dc")
  h.text("试试凑齐三人，照顾大家喜欢的主题",731,286,18)
  h.btn(501,346,452,63,"举办"+PARTIES[theme]+"   ·   60 分钟","256b64","ffffff")
 else:
  var id=person(h.s.day)
  var row=STORIES[story(h.s.day)]
  h.box(17,82,966,349,"fffdf7",24)
  h.dot(155,220,101,"ffdc90")
  h.face(id,155,218,208)
  h.text(h.sim.PEOPLE[id],155,363,24)
  if d.story and d.story<h.s.day:
   h.text("上次的后续   /   "+STORIES[story(d.story)][3+int(d.branch)],628,126,18,"a25540",636)
  h.text(row[0],630,206,23,"224352",625)
  if d.story==h.s.day:
   h.text("你选择了"+row[1+int(d.branch)]+"，明天来看后续。",630,332,20,"2b7564")
  else:
   h.text("今天帮个忙  ·  30 分钟",631,274,18,"5c7777")
   for i in 2:
    h.btn(309+i*330,336,310,74,"","bbe6d4" if i==0 else "ffd17e")
    h.text(row[1+i],464+i*330,358,19)
    h.text("好感 +3，社交 +25" if i==0 else Book.TITLES[story(h.s.day)%5]+" +2，好感 +1",464+i*330,388,16)
