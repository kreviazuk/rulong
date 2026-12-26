extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const BIRTHDAY_PICNIC=4
# Ids are stable within a save. The same invitation must survive closing the
# page, changing outfits, meeting a new resident, and reopening the game.
const ROWS=[
 ["海边来电","Do you have a minute to catch up?","有空聊聊近况吗？","Sure! How was your trip?","聊聊最近的旅行","The ferry ride was beautiful. I saved you a postcard!","对方给你留了一张海湾明信片。",15,0,{"social":26,"fun":8},""],
 ["邻居求助","Could you help me carry a few boxes?","能来帮我搬几个箱子吗？","Sure. I'll take this end.","搭把手搬家","Thanks! The last box was full of books.","两个人终于把那一箱书搬上楼了。",25,0,{"social":18,"hygiene":-6},"sport"],
 ["晚餐聚会","We're bringing dishes to share. Are you coming?","我们准备了分享晚餐，你来吗？","I'll bring some fresh fruit.","带水果去聚会","Here, try my homemade soup!","你们交换了食谱，还尝到了热汤。",55,6,{"social":26,"fun":21,"hunger":48},"cooking"],
 ["画展帮手","Could you paint a sign for our little show?","愿意为小画展画块招牌吗？","I'd love to. How about a blue sailboat?","帮忙画招牌","Everyone loved your little boat!","小帆船成了画展的标志。",35,0,{"social":12,"fun":18},"painting"],
 ["街坊生日","Will you come to my birthday picnic?","要来参加我的生日野餐吗？","Happy birthday! I'll bring a cake.","带蛋糕去野餐","I made a wish before we cut the cake.","你们在草地野餐，一起吹了蜡烛。",45,8,{"social":25,"fun":26,"hunger":25},""],
 ["电脑出故障","My screen is frozen. Can you take a look?","电脑卡住了，能帮忙看看吗？","Let's restart it together.","帮忙修电脑","It works! I can finish my homework now.","电脑恢复了，朋友终于能继续写作业了。",20,0,{"social":16},"coding"],
 ["屋顶排练","We're rehearsing tonight. Can you join us?","我们今晚排练，一起来吗？","I'll keep the beat for you.","一起排练","That sounded great. Let's do it again soon!","你帮大家打节拍，排练很顺利。",30,0,{"fun":24,"social":14},"music"],
 ["刚出炉的面包","I baked too much bread. Would you like some?","我烤多了面包，你想要吗？","Yes, please. It smells amazing!","收下面包","Here's a warm loaf for tomorrow.","背包里多了一份面包。",5,0,{"social":10},""],
 ["你的生日","Happy birthday! Shall we celebrate together?","生日快乐！一起庆祝一下吧？","Yes! Let's share a slice of cake.","和朋友一起庆生","Here's to another year by the sea!","大家围在蛋糕旁，听你许下新的心愿。",45,0,{"social":30,"fun":32,"hunger":25},""]]
const PASS=["Thanks for asking. Maybe next time!","今天不方便，下次吧。","No problem. See you soon!","对方理解你的安排，约好下次再聊。"]
const PEOPLE=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]
const CARE=[
 ["吃点东西","吃掉一份背包面包，没有时花 $6 买一份点心。",8,12,{"hunger":36}],
 ["坐下歇脚","停下脚步喘口气，恢复 20 点精力。",25,20,{}],
 ["简单清洁","用随身湿巾擦手洗脸。回家洗澡能恢复更多。",8,0,{"hygiene":25}],
 ["上洗手间","用附近的洗手间，回家也能用自己的马桶。",5,0,{"bladder":100}],
 ["问候朋友","给熟悉的朋友发条消息，聊聊今天的见闻。",12,0,{"social":18}],
 ["读一本书","读几页海边探险小说，暂时忘掉烦恼。",20,0,{"fun":22}]]

static func today(s):
 var seed_value=int(s.extensions.get("seasons",{}).get("seed",29))
 var day=int(s.day)
 var data=Book.read(s)
 var start=int(data.get("start",day))
 var birthday=day>start and Book.Years.age(s,start)>Book.Years.age(s,start,day-1) and Book.age(s)%5==0 and Book.age(s)<100
 var ticket=posmod(hash("bay:%d:%d"%[seed_value,day]),2147483647)
 var row=8 if birthday else ticket%8
 # Keep yesterday's rescheduled party and a separate letter today. A
 # second birthday on the same date becomes a neighbour sharing bread.
 var picnic=s.extensions.get("picnic",{})
 if row==BIRTHDAY_PICNIC and picnic.get("sent")==day-1 and picnic.get("day")==day:row=7
 # An answered birthday letter stays the same on the day of succession.
 if data.get("response",0)==day:row=int(data.get("letter",row))
 return [row,PEOPLE[(ticket/8)%PEOPLE.size()]]

static func respond(sim,yes):
 var s=sim.s
 if not sim.is_solo() or Book.read(s).get("response",0)==s.day:return "今天已经回复过了"
 var pick=today(s)
 if pick[0]==BIRTHDAY_PICNIC:return "请打开生日请柬回信"
 var item=ROWS[pick[0]]
 if yes:
  if s.time+item[7]>=1440:return "今天时间不够了，可以婉拒"
  if not sim.pay(item[8]):return "现金不足，也可以婉拒邀请"
  sim.advance(item[7],3 if item[7]>20 else 0)
  Book.benefit(sim,item[9],item[10])
  sim.reward(pick[1],2)
  if pick[0]==7:s.bread+=1
 else:Book.benefit(sim,{"social":2})
 var data=Book.state(sim)
 data.response=s.day
 data.letter=pick[0]
 data.choice=1 if yes else 2
 if yes:
  Learning.lock_in(sim,"town-day-"+str(pick[0]),item[3],item[4])
  sim.event(sim.PEOPLE[pick[1]]+" · "+item[0]+"   "+item[6])
 else:
  Learning.lock_in(sim,"town-day-pass",PASS[0],PASS[1])
  sim.event("I asked "+sim.PEOPLE[pick[1]]+" to meet another day.")
 sim.save()
 return ""

static func care(sim,i):
 if not sim.is_solo() or i not in range(CARE.size()):return "无法安排"
 var s=sim.s
 var row=CARE[i]
 if Book.value(s,Book.NEEDS[i])>=100:return "现在不需要，稍后再来吧"
 if s.time+row[2]>=1440:return "该休息了，去旅舍或回家过夜吧"
 if i==0:
  if s.bread>0:s.bread-=1
  elif not sim.pay(6):return "没有面包，点心需要 $6"
 sim.advance(row[2],-row[3])
 Book.benefit(sim,row[4])
 sim.save()
 return ""
