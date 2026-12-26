extends RefCounted

const Climate=preload("res://scripts/features/climate.gd")
const Years=preload("res://scripts/features/lights/years.gd")

const KEY="neighborhood"
const Daily=preload("res://scripts/features/daily_book.gd")
const Date=preload("res://scripts/features/first_date_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")

static func data(s):return s.get("extensions",{}).get(KEY,{})
static func family(s):return data(s).get("family",{})

static func child_age(s):
 var born=int(family(s).get("born",0))
 return -1 if not born else Years.age(s,born)

# The apartment and the first child's lessons used to have their own totals.
# Keep each source intact for older saves, including independent daily caps.
static func child_bond(s):
 var k=s.get("extensions",{}).get("lights",{}).get("kids",{}).get("first",{})
 return mini(100,int(family(s).get("bond",0))+int(k.get("bond",0))+int(k.get("diary",{}).get("care",0)))

static func present(s,k):
 return not k.get("away",false) or Climate.weekend(s.day)

static func child_at_home(s):
 if not family(s).get("born",0):return false
 return present(s,s.extensions.get("lights",{}).get("kids",{}).get("first",{}))

static func guest(s):
 var friend=visitor(s)
 if friend>0:return friend
 var f=family(s)
 # Partners still go to work and see friends. Shared activities bring them home.
 if s.time<540 or s.time>=1140 or (f.get("home",0)==s.day and s.time<f.get("until",0)):
  return int(f.get("who",-1))
 return -1

const CHILDREN=["Robin","Sky","Sam","Sunny"]
const ACTIVITIES={
 "apart":["分开住",20,"Could we live apart for a while?","我们能先分开住吗？","Of course. We can take our time.","当然可以。我们可以慢慢来。","prop_keys"],
 "bye":["送客出门",5,"Thanks for coming over!","谢谢你今天来做客！","I had a great time. See you soon!","我今天很开心，下次再见！","prop_bag"],
 "visit":["登门拜访",30,"Can I come over for tea?","我能去你家喝杯茶吗？","Of course. I just put the kettle on.","好呀，水正烧着呢。","prop_cake"],
 "invite":["邀请来家",15,"Would you like to come over today?","今天来我家坐坐吗？","I'd love to. I'll bring some fruit!","好啊，我带点水果！","food_apple"],
 "talk":["一起喝茶",25,"Shall we sit by the window?","要不要坐窗边？","Let's watch the boats from here.","在这里正好可以看船。","prop_cake"],
 "live":["商量同居",30,"Would you like to move in with me?","你愿意搬来和我一起住吗？","Yes! Let's make this our home.","愿意！我们一起布置这个家吧。","prop_keys"],
 "ask":["向对方求婚",25,"Will you marry me?","你愿意和我结婚吗？","Yes! I can't wait to tell our friends.","我愿意！真想马上告诉朋友们。","prop_flowers"],
 "wed":["举行婚礼",60,"I promise to listen and grow with you.","我承诺倾听你的心声，和你一起成长。","I do. Let's start our next chapter.","我愿意。一起开始新的生活吧。","prop_cake"],
 "share":["分享晚餐",35,"How about a quiet meal together?","一起安安静静吃顿饭吧？","Let's take turns cooking this week.","这周我们轮流做饭吧。","food_pasta"],
 "baby":["商量要孩子",15,"How do you feel about having a child?","你想一起养育一个孩子吗？","I'd love to. Let's pick a name together.","我很愿意。一起选个名字吧。","prop_teddy"],
 "birth":["迎接宝宝",30,"Welcome to our family, little one!","欢迎你来到我们家，小宝贝！","Look at those tiny fingers!","看这小小的手指！","prop_teddy"],
 "play":["玩躲猫猫",15,"Where did the little bear go?","小熊躲到哪儿去了？","Peekaboo! Here it is!","躲猫猫！在这里呀！","prop_teddy"],
 "read":["一起读绘本",20,"Shall we read one more page?","再一起读一页吗？","Yes! Does the whale find its way home?","好呀！小鲸鱼找到回家的路了吗？","prop_book"],
 "study":["辅导功课",30,"Which part do you want help with?","哪里需要我帮忙？","Can you show me how to draw a map?","能教我怎么画地图吗？","prop_pencil"],
 "dream":["聊未来打算",30,"What would you like to do next?","接下来想做什么？","I'd like to explore the bay on my own.","我想自己去探索这片海湾。","prop_camera"]
}
const KIDS=["play","read","study","dream"]

static func partner(s):
 var a=Date.active(s)
 return int(a.who) if a.get("step")=="dating" else -1

static func care(s):
 var age=child_age(s)
 if age<0:return ""
 if age<3:return "play"
 if age<7:return "read"
 return "study" if age<14 else "dream"

static func milestone(s):
 var f=family(s)
 match f.get("step",""):
  "living":return "ask"
  "engaged":return "wed"
  "married":
   if f.born:return care(s)
   return "birth" if f.due else "baby"
 return "live"

static func visitor(s):
 var n=data(s)
 return int(n.guest) if n.get("invited",0)==s.day and s.time<n.get("until",0) else -1

static func villa_visitor(s):
 var home=s.extensions.get("lights",{}).get("build",{})
 return int(home.host) if home.get("owned",false) and home.invite==s.day and s.time<home.until else -1

static func blocked(sim,id,op):
 var s=sim.s
 var n=data(s)
 var f=family(s)
 if not sim.is_solo() or not Date._adult(id) or op not in ACTIVITIES:return "无法安排"
 if s.time+ACTIVITIES[op][1]>1439:return "今天太晚了，明天再来吧"
 if op in ["invite","visit"]:
  if id==f.get("who"):return "你们已经住在一起了"
  if villa_visitor(s)>0:return "海边新家还有客人呢"
  if visitor(s)>0:return "你家里还有客人呢"
  if s.time<480 or s.time>=1260:return "适合串门的时间是 08:00 – 21:00"
  if n.get("invited" if op=="invite" else "visited",0)==s.day:return "今天已经安排过了，明天再约"
  if op=="visit":return ""
  if sim.greet(id)<2:return "先去拜访一次，好感达到 2 再邀请"
 if not sim.housed():return "先租下或买下海景公寓"
 if op=="invite":return ""
 if op=="bye":return "" if visitor(s)==id else "朋友已经回去了"
 if op=="talk":
  if id!=guest(s):return "对方还在外面，晚上七点再来看看吧"
  return "今天已经一起喝过茶啦" if n.get("talk",0)==s.day else ""
 if id!=partner(s):return "需要先完成第一次约会并交往"
 if op=="apart":return "" if f.get("step") in ["living","engaged"] else "现在不能分开住"
 if visitor(s)>0 and visitor(s)!=id:return "先陪陪家里的客人吧"
 if op=="share" and not f.is_empty():
  if n.get("share",0)==s.day:return "今天已经一起用过餐了"
  if s.meals<1:return "一起做饭需要一份快捷食材"
  return ""
 if op!=milestone(s):return "目前还不能这样安排"
 if op=="ask" and s.day<=f.since:return "一起住一晚，明天再求婚吧"
 if op=="wed" and s.day<=f.engaged:return "婚礼最早可以安排在明天"
 if op=="baby" and s.day<=f.wedding:return "先享受今天的婚礼吧"
 if op=="birth" and s.day<f.due:return "第 %d 天可以迎接宝宝"%f.due
 if op in KIDS and not child_at_home(s):return "孩子住在外面，周末回家再聊吧"
 if op in KIDS and f.get("care",0)==s.day:return "今天已经一起玩过了，明天再来"
 return ""

static func finish(sim,id,op,child=""):
 if blocked(sim,id,op)!="" or (op=="baby" and child not in CHILDREN):return false
 var s=sim.s
 var n=sim.extension_state(KEY)
 var f=family(s)
 var person=sim.PEOPLE[id]
 var act=ACTIVITIES[op]
 var note=""
 var gains={"social":23,"fun":8}
 sim.advance(act[1])
 match op:
  "apart":
   n.erase("family")
   note="We decided to live apart for now."
  "bye":
   n.until=floori(s.time)
   note="I walked %s to the door."%person
  "visit":
   n.visited=s.day
   note="I visited %s for tea."%person
  "invite":
   n.invited=s.day
   n.guest=id
   n.until=mini(1439,ceili(s.time)+180)
   note="%s came over to my place."%person
  "talk","share":
   n[op]=s.day
   if op=="share":
    s.meals-=1
    gains.hunger=45
    note="%s and I cooked dinner together."%person
   else:note="I shared a pot of tea with %s."%person
  "live":
   n.family={"who":id,"step":"living","since":s.day,"engaged":0,"wedding":0,"due":0,"born":0,"name":"","care":0,"bond":0}
   if visitor(s)==id:n.until=floori(s.time)
   note="%s moved in with me."%person
  "ask":
   f.engaged=s.day
   f.step="engaged"
   note="%s and I got engaged!"%person
  "wed":
   f.wedding=s.day
   f.step="married"
   note="%s and I got married!"%person
  "baby":
   f.name=child
   f.due=s.day+2
   note="We chose the name %s for our baby."%child
  "birth":
   f.born=s.day
   note="Welcome to the family, %s!"%f.name
  _:
   f.care=s.day
   f.bond=mini(100,int(f.bond)+5)
   note="I spent time with %s. %s"%[f.name,act[2]]
 if family(s).get("who")==id:
  n.family.home=s.day
  n.family.until=mini(1439,ceili(s.time)+120)
 if op not in ["live","apart","bye","ask"]:sim.reward(id,2)
 sim.event(note)
 Learning.lock_in(sim,"family-visit-"+op,act[2],act[3])
 Daily.benefit(sim,gains,"cooking" if op=="share" else "")
 sim.save()
 return true

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var n=data(s)
 if not n is Dictionary or not Date.LifePath.is_solo(s):return false
 for key in n:
  match key:
   "visited","invited","talk","share":
    if not Learning.integer(n[key],1,s.day):return false
   "guest","until","family":pass
   _:return false
 if n.has("invited") or n.has("guest") or n.has("until"):
  if not n.has("invited") or not Date._adult(n.get("guest")) or not Learning.integer(n.get("until"),1,1439):return false
 if not n.has("family"):return true
 var f=n.family
 if not f is Dictionary or not Date._adult(f.get("who")) or f.who!=partner(s):return false
 if f.get("step") not in ["living","engaged","married"]:return false
 if not Learning.integer(f.get("since"),Date.active(s).day,s.day):return false
 if f.has("home") or f.has("until"):
  if not Learning.integer(f.get("home"),f.since,s.day) or not Learning.integer(f.get("until"),1,1439):return false
 for key in ["engaged","wedding","born","care"]:
  if not Learning.integer(f.get(key),0,s.day):return false
 if not Learning.integer(f.get("due"),0,s.day+2) or not Learning.integer(f.get("bond"),0,100):return false
 if (f.step!="living")!=(f.engaged>0) or (f.step=="married")!=(f.wedding>0):return false
 if (f.engaged and f.engaged<=f.since) or (f.wedding and f.wedding<=f.engaged):return false
 if f.due:
  if not f.wedding or f.due<f.wedding+3 or f.get("name") not in CHILDREN:return false
 elif f.get("name")!="":return false
 if f.born and (not f.due or f.born<f.due):return false
 if f.care and (not f.born or f.care<f.born):return false
 return (f.bond>0)==(f.care>0)
