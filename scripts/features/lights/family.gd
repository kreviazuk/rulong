extends RefCounted

const N=preload("res://scripts/features/neighborhood_book.gd")
const D=preload("res://scripts/features/first_date_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const TABS=["相伴","家务","账本","关系"]
const PLANS=["去海边画晚霞","骑车去野餐","在家做甜点"]
const WISHES=["想留住晚霞的颜色","想吹着海风去野餐","想学做一盘甜点"]
const JOBS=["洗衣","收拾客厅","做饭"]
const ROLES=["我来做","对方做"]
const COUPLE=["相拥看晚霞","牵手去野餐","做一盘爱心甜点"]
const NOTES=["两人合画的海景，已经挂在窗边","今天的风里有柠檬和面包的香味","最后一块饼干，一人分一半"]
var who=1
var actor=0
var tab=0
var ask=""
var heading=""
var detail=""
var outing=-1
var progress=0
var sparkle=0.
var paired=-1
var last_outing=-1

static func defaults(s):
 return {"pair":N.partner(s),"since":int(N.family(s).get("since",0)),"shared":false,"apart":false,
  "wallet":0,"shift":0,"chores":[0,0,0],"assigned":[0,1,0],"out":0,"photos":0,"last":0,"tension":0}

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=12 or not Num.integer(d.get("pair"),-1,20) or (d.pair!=-1 and not D._adult(d.pair)):return false
 for k in ["since","out","last","shift"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not d.get("shared") is bool or not d.get("apart") is bool:return false
 if not Num.integer(d.get("wallet"),0,9999999) or not Num.integer(d.get("photos"),0,7) or not Num.integer(d.get("tension"),0,6):return false
 if (d.pair==-1 and d.since!=0) or (d.since==0 and (d.shared or d.apart or d.wallet)):return false
 for k in ["assigned","chores"]:
  if not d.get(k) is Array or d[k].size()!=3:return false
  for v in d[k]:
   if not Num.integer(v,0,1 if k=="assigned" else s.day):return false
 return true

# The old street can change the household at any time. Personal pay is
# scoped to the actual relationship. Same-day work and visit limits survive.
static func read(h):
 var d=h.data
 if not d.is_empty() and d.pair==N.partner(h.s) and d.since==N.family(h.s).get("since",0):return d
 var n=defaults(h.s)
 for k in ["shift","chores","out","last","photos"]:
  if d.has(k):n[k]=d[k]
 return n

func start(h):
 paired=N.partner(h.s)
 who=int(D.active(h.s).get("who",1))
 actor=0

func tick(_h,dt):
 sparkle=maxf(0.,sparkle-dt)

func _save(h,d,msg):
 if not is_same(d,h.data):h.data.merge(d,true)
 h.save()
 sparkle=2.
 if msg!="":h.toast(msg)

func _prompt(op,title,msg):
 ask=op
 heading=title
 detail=msg

func _resolve(h,op):
 var s=h.s
 var f=N.family(s)
 var d=read(h)
 if op=="express":
  if h.sim.greet(who)>=D.MIN_BOND and D.express(h.sim,who,true):
   h.toast("已表达心意。到「第一次约会」商量见面时间")
  return
 if op=="live" or op=="wed" or op=="ask" or op=="apart":
  if N.finish(h.sim,who,op):
   _save(h,read(h),N.ACTIVITIES[op][0]+"，把这一天记下来")
   start(h)
  else:h.toast(N.blocked(h.sim,who,op))
  return
 if op=="end":
  if paired!=who or N.partner(s)!=who or f.get("due",0)>0:return
  if not f.is_empty() and f.step!="married":return
  if D.phase(s,who)!="dating":return
  # Date.decide owns the existing photograph and cooling-off period.
  if not f.is_empty():N.data(s).erase("family")
  if not D.decide(h.sim,who,false):
   if not f.is_empty():N.data(s).family=f
   return
  _save(h,read(h),"以后以朋友的身份见面")
  start(h)
  return
 if f.is_empty() or who!=N.partner(s):return
 if op=="sleep":
  d.apart=not d.apart
  if not d.apart:d.tension=0
  _save(h,d,"各自静一静，准备好再来谈" if d.apart else "已经和好，再次一起生活")
 elif op=="share":
  d.shared=not d.shared
  _save(h,d,"下一次兼职工资存入银行" if d.shared else "下一次兼职工资由伴侣保管")

func _can(h,minutes):
 if h.s.time+minutes>1439:
  h.toast("太晚了，明天再安排吧")
  return false
 return true

func _scene_point():
 return Vector2(111+130*progress,88+sin(progress*4.+1.)*11)

func _outing(h,p):
 if p.distance_to(_scene_point())>36:return
 progress+=1
 if progress<3:return
 var d=read(h)
 var s=h.s
 var i=outing
 outing=-1
 if d.out==s.day or not _can(h,35):return
 var liked=i==who%3
 last_outing=i
 d.out=s.day
 d.photos=int(d.photos)|(1<<i)
 d.tension=maxi(0,d.tension-(3 if liked else 1))
 h.sim.advance(35,3)
 h.sim.reward(who,3 if liked else 1)
 N.Daily.benefit(h.sim,{"social":24,"fun":18},["painting","sport","cooking"][i])
 _save(h,d,NOTES[i]+("  ·  正合心意" if liked else ""))

func _chores(h,d,p):
 if Rect2(505,350,437,57).has_point(p):
  if d.last==h.s.day:
   h.toast("今天已经聊过分工了")
   return
  if not _can(h,15):return
  h.sim.advance(15)
  d.last=h.s.day
  d.tension=maxi(0,d.tension-3)
  N.Daily.benefit(h.sim,{"social":14})
  _save(h,d,"分工都说清楚啦" if not N.family(h.s).is_empty() else "给自己留一段安静的时间")
  return
 var together=not N.family(h.s).is_empty()
 for i in 3:
  var y=143+i*65
  if not Rect2(505,y,441,55).has_point(p):continue
  if d.chores[i]==h.s.day:
   h.toast("这件家务今天已完成")
   return
  if p.x<788:
   if not together:
    h.toast("一起住后可商量分工")
    return
   d.assigned[i]=1-int(d.assigned[i])
   _save(h,d,"已重新商量"+JOBS[i]+"的分工")
   return
  if not _can(h,20):return
  if i==2 and h.s.meals<1:
   h.toast("先准备一份快捷食材")
   return
  if actor==0 and h.s.energy<4:
   h.toast("先休息一下，补充精力")
   return
  d.chores[i]=h.s.day
  h.sim.advance(20,4 if actor==0 else 0)
  if i==2:h.s.meals-=1
  N.Daily.benefit(h.sim,[{"hygiene":23},{"fun":19},{"hunger":46}][i],"cooking" if actor==0 and i==2 else "")
  if together:
   if actor!=d.assigned[i]:d.tension=mini(6,d.tension+2)
   else:
    h.sim.reward(who,1)
    d.tension=maxi(d.tension-1,0)
  _save(h,d,"临时替班，记得聊聊分工" if together and actor!=d.assigned[i] else JOBS[i]+"完成啦")
  return

func _money(h,d,p):
 var together=not N.family(h.s).is_empty()
 if Rect2(504,173,209,54).has_point(p):
  if actor==0:
   if not h.sim.pay(20):
    h.toast("手上不足 20 元")
    return
  elif together and d.wallet>=20:d.wallet-=20
  else:
   h.toast("伴侣的零钱不足 20 元")
   return
  h.s.bank+=20
  _save(h,d,"存入 20 元")
 elif Rect2(726,173,218,54).has_point(p):
  if actor!=0 or h.s.bank<20:
   h.toast("由本人取款，银行余额需满 20 元")
   return
  h.s.bank-=20
  h.s.cash+=20
  _save(h,d,"取出 20 元")
 elif together and Rect2(505,278,438,56).has_point(p):
  if actor!=1:
   h.toast("点击左下方伴侣姓名，切换到对方")
   return
  if d.shift==h.s.day:
   h.toast("今天已结束兼职")
   return
  if not _can(h,60):return
  d.shift=h.s.day
  h.sim.advance(60)
  if d.shared:h.s.bank+=30
  else:d.wallet=mini(9999999,d.wallet+30)
  _save(h,d,"兼职结束，30 元已到账")
 elif together and Rect2(505,351,438,55).has_point(p):
  _prompt("share","改用独立收入？" if d.shared else "改用共同账户？","仅改变未来兼职工资的去向，账户余额保留")

func _relation(h,d,p):
 if not Rect2(504,198,441,210).has_point(p):return
 var f=N.family(h.s)
 if p.y<258:
  if who!=paired:
   if D.phase(h.s,who)=="ready" and h.sim.greet(who)>=D.MIN_BOND:
    var old=h.sim.Lights.Residents.attached(h.s,who)
    var msg="接受后将结束与 "+h.sim.PEOPLE[old]+" 的伴侣关系" if old>0 else "确定后可以安排第一次约会"
    _prompt("express","向 "+h.sim.PEOPLE[who]+" 表达心意？",msg)
   else:h.toast("在时间菜单中查看朋友的故事和第一次约会")
   return
  if f.get("step")=="married":
   _prompt("sleep","和好并结束分房？" if d.apart else "暂时分房冷静？","分房期间暂停亲密约会，孩子与存款不受影响")
   return
  var op=N.milestone(h.s)
  var problem=N.blocked(h.sim,who,op)
  if problem!="":h.toast(problem)
  else:_prompt(op,N.ACTIVITIES[op][0]+"？","和 %s 一起迈出下一步，耗时 %d 分钟"%[h.sim.PEOPLE[who],N.ACTIVITIES[op][1]])
 elif p.y>282 and p.y<351 and paired==who:
  if f.get("step") in ["living","engaged"]:
   _prompt("apart","结束同住安排？","保留恋爱关系和银行存款，伴侣带走个人零钱")
  elif f.get("due",0):h.toast("共同育儿期间保留家庭，可选择分房冷静")
  else:_prompt("end","确定离婚？" if not f.is_empty() else "结束交往？","回到朋友关系，保留合照和银行存款，各自保留零钱")

func input(h,kind,p):
 if kind!="down":return
 if ask!="":
  var op=ask
  ask=""
  if Art.yes(p):_resolve(h,op)
  return
 if outing>=0:
  if Rect2(548,341,354,59).has_point(p):outing=-1
  else:_outing(h,p)
  return
 var index=Art.tab(TABS,p)
 if index>=0:
  tab=index
  return
 var d=read(h)
 if Rect2(22,350,443,62).has_point(p):
  if not N.family(h.s).is_empty():actor=0 if p.x<242 else 1
  elif D.active(h.s).is_empty() and (p.x<102 or p.x>383):
   who=D.ADULTS[posmod(D.ADULTS.find(who)+(1 if p.x>383 else -1),D.ADULTS.size())]
  return
 match tab:
  0:
   for i in 3:
    if not Rect2(506,171+62*i,438,53).has_point(p):continue
    if d.out==h.s.day:h.toast("今天已经一起出过门了")
    elif d.apart:h.toast("等彼此冷静下来，先到关系页和好吧")
    elif d.tension>=4:h.toast("先聊聊家务分配，再一起出门吧")
    elif _can(h,35):
     outing=i
     progress=0
    return
  1:_chores(h,d,p)
  2:_money(h,d,p)
  3:_relation(h,d,p)

func draw(h):
 var d=read(h)
 var s=h.s
 var name=h.sim.PEOPLE[who]
 var together=not N.family(s).is_empty()
 var status="冷静中" if d.apart else (D.relationship(s) if who==paired else ("好朋友" if h.sim.greet(who)>=8 else "街坊"))
 Art.room(h)
 if outing>=0:Art.outing(h,outing,progress)
 elif sparkle and last_outing>=0 and tab==0:Art.outing(h,last_outing,3)
 Art.actor(h,153,289,0,1.33,.35+.23*sin(h.time*3) if sparkle or outing>=0 else .08,d.tension<4)
 Art.actor(h,320,289,who,1.35,.35+.23*cos(h.time*3) if sparkle or outing>=0 else .08,d.tension<4)
 if paired==who and not d.apart:Art.heart(h,237,167+5*sin(h.time*2),1.45)
 h.box(29,291,430,32,Art.BLUE,14)
 h.text("%s  ·  %s    好感 %d    分歧 %d / 6"%[name,status,h.sim.greet(who),d.tension],245,307,17,Art.SHELL)
 if together:
  for i in 2:h.btn(23+i*226,350,211,62,"操控  ·  "+[N.Daily.name_of(s),name][i],Art.GOLD if i==actor else Art.SHELL)
 else:
  if D.active(s).is_empty():
   h.btn(23,350,76,62,"←",Art.SHELL)
   h.btn(385,350,76,62,"→",Art.SHELL)
  h.text("今天约 "+name,242,380,20,Art.BLUE,271)
 Art.sidebar(h)
 if outing>=0:
  var point=_scene_point()
  h.dot(point.x,point.y,34+2*sin(h.time*6),"ffed9d9f")
  h.dot(point.x,point.y,26,Art.GOLD)
  h.text("★",point.x,point.y,33,Art.CORAL)
  h.text("记录今天的心情",725,49,22)
  h.text(PLANS[outing],725,148,24,Art.WATER)
  h.text("点亮画面中的三颗星星",725,211,20)
  h.text("★".repeat(progress)+"☆".repeat(3-progress),725,271,38,Art.CORAL)
  h.btn(548,341,354,59,"稍后再约",Art.PAPER)
  return
 Art.tabs(h,TABS,tab)
 match tab:
  0:
   h.text("“"+WISHES[who%3]+"。”",725,123,22,Art.WATER)
   for i in 3:
    var label=(COUPLE if who==paired else PLANS)[i]
    h.btn(506,171+62*i,438,53,label+"   "+("★" if int(d.photos)&(1<<i) else "☆"),Art.GOLD if i==who%3 else "c6eada")
   h.text("今天已出游，明天再约" if d.out==s.day else "每次 35 分钟   ·   每天可出游一次",725,390,17,Art.WATER)
  1:
   h.text("点分工可换人，完成一项用 20 分钟" if together else "每项 20 分钟，做饭用一份快捷食材",725,115,17)
   for i in 3:
    var y=143+i*65
    h.text(JOBS[i],555,y+26,18)
    h.btn(614,y,158,55,ROLES[d.assigned[i]] if together else "我来做",Art.PAPER)
    h.btn(786,y,161,55,"已完成" if d.chores[i]==s.day else "去做",Art.GOLD if d.chores[i]!=s.day else "e0d9c8")
   h.btn(505,350,437,57,"聊聊分工  ·  15 分钟" if together else "独处放松  ·  15 分钟","bde7d1")
  2:
   h.text("现金  %d      银行  %d"%[s.cash,s.bank],725,132,22)
   h.btn(504,173,209,54,"存 20 元",Art.GOLD)
   h.btn(726,173,218,54,"取 20 元","cde5d8")
   if together:
    h.text("伴侣零钱 %d  ·  %s"%[d.wallet,"共同收入" if d.shared else "独立收入"],725,252,18)
    h.btn(505,278,438,56,"伴侣兼职   60 分钟   +30","b6e4dc")
    h.btn(505,351,438,55,"改为独立收入" if d.shared else "改为共同收入",Art.GOLD)
   else:h.text("同住后，可以和伴侣管理收入",725,309,18,Art.WATER)
  3:
   h.text(name+"  ·  "+status,725,127,22,Art.WATER)
   var step=N.family(s).get("step","")
   var title="如何相识"
   var sub="先约朋友出门，完成故事，再尝试表白"
   if paired==who:
    title=("和好" if d.apart else "冷静分房") if step=="married" else N.ACTIVITIES[N.milestone(s)][0]
    sub="一起迎接家庭的新变化"
    var end="分开住" if step in ["living","engaged"] else ("离婚" if step=="married" else "结束交往")
    if N.family(s).get("due",0)>0:end="共同育儿中"
    h.btn(504,284,441,62,end,Art.PAPER,Art.CORAL)
   elif D.phase(s,who)=="ready" and h.sim.greet(who)>=D.MIN_BOND:
    title="表达心意"
    sub="也可以一直做朋友"
   elif not D.active(s).is_empty():
    title="继续第一次约会"
    sub="从时间菜单进入「第一次约会」"
   h.text(sub,725,166,17,Art.WATER)
   h.btn(504,198,441,60,title,Art.GOLD)
   h.text("关系变化都会先征求你的同意",725,393,16,Art.WATER)
 if ask!="":Art.confirm(h,heading,detail)
