extends RefCounted

const Book=preload("res://scripts/features/first_date_book.gd")
const Cards=preload("res://scripts/features/friend_story_ui.gd")
const C="screen/first_date/"
const WINE=Color("823750")
const ROSE=Color("eb676c")
const BLUSH=Color("ffded7")
const PEACH=Color("fff0d8")
const FRAME=[Color("fffdf7"),Color("244957"),Color("ffe1d6")]
const STYLES=["白相纸","海蓝胶片","桃色花笺"]
const TITLES={"ready":"表达心意","friends":"我们的友谊","accepted":"约好时间","reschedule":"换个日子",
 "booked":"白沙滩之约","beach":"海边的约会","photo":"拍张合影","decide":"约会之后",
 "memory":"第一次约会","dating":"恋爱中","busy":"好朋友","end":"回到朋友"}

static func heart(g,x,y,r,color):
 var pts=PackedVector2Array()
 for i in 48:
  var a=TAU*i/48.
  var d=sin(a)
  var h=13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)
  pts.append(g.origin+Vector2(x+r*d*d*d,y-r*(h+2.)/16.))
 g.ui.draw_colored_polygon(pts,color)
 g.ui.draw_circle(g.origin+Vector2(x-r*.48,y-r*.48),r*.16,Color("ffffffb0"),true,-1,true)

static func menu(g,cmd,id):
 var box=g.rect(612,124,248,113)
 g.card(box,WINE,19,4)
 var step=Book.active(g.s).get("step","")
 var heading="心意与约会"
 var hint="想和谁聊聊心里话？"
 if id:
  heading=Book.relationship(g.s) if step=="dating" else TITLES[step]
  var name=g.Life.PEOPLE[id]
  match step:
   "booked":
    var a=Book.active(g.s)
    var today=a.day==g.s.day
    if a.day<g.s.day or (today and g.s.time>Book.LAST):hint="和 "+name+" 重新约时间"
    else:hint=name+("  ·  今天" if today else "  ·  明天")+" 16:00"
   "dating":hint="和 "+name+" 的第一张合影"
   "accepted":hint=name+" 答应和你约会了"
   "decide":hint="听听 "+name+" 的想法"
 g.txt("白沙滩   /   落日时分",631,146,15,BLUSH)
 g.txt(heading,631,175,22,g.WHITE)
 g.txt(hint,631,210,16,g.GOLD,0,215)
 heart(g,816,171,24,ROSE)
 heart(g,799,185,12,g.GOLD)
 g.hit(box,cmd)

static func directory(g,f):
 var ids=f.candidates(g)
 var rows=ceili(ids.size()/5.)
 var cols=mini(ids.size(),5)
 var w=maxi(480,32+cols*179)
 g.panel(w,82+96*rows,"心意与约会","chat")
 g.txt("选择一位朋友",w-86,34,17,WINE,2,185)
 for i in ids.size():
  var id=ids[i]
  var x=(w-cols*179)/2+4+179*(i%5)
  var y=67+96*(i/5)
  var box=g.rect(x,y,171,88)
  var special=Book.active(g.s).get("who")==id
  g.card(box,BLUSH if special else g.PAPER,15,2)
  g.card(g.rect(x+7,y+7,70,74),Cards.MATS[(id-1)%4],12,0)
  Cards.portrait(g,id,x+7,y+11,70)
  g.txt(g.Life.PEOPLE[id],x+84,y+20,19,g.INK,0,81)
  g.txt("好感  %d"%g.sim.greet(id),x+84,y+44,15,g.SLATE,0,81)
  g.txt(f.label(g,id),x+84,y+67,15,WINE,0,81)
  g.hit(box,C+"who:"+str(id))

static func draw(g,f):
 if f.mode=="list":
  directory(g,f)
  return
 var name=g.Life.PEOPLE[f.who]
 var points=g.sim.greet(f.who)
 var m=Book.memory(g.s,f.who)
 g.panel(926,466,name+"    ·    "+(Book.relationship(g.s) if f.mode=="dating" else TITLES[f.mode]),"chat")
 g.txt("好感  %d"%points,513,34,17,WINE,2,98)
 if f.mode in ["ready","friends","busy","dating"] and not m.is_empty():
  g.button(532,12,185,46,"初次约会合影",C+"memory",BLUSH,"book",16)
 elif f.mode in ["ready","friends","busy","dating"] and f.candidates(g).size()>1:
  g.button(532,12,185,46,"朋友们",C+"list",g.PAPER,"chat",17)
 else:g.txt("第 %d 天    %s"%[g.s.day,g.sim.time_label()],713,34,17,g.SLATE,2,180)
 g.button(730,12,113,46,"中文 "+("开" if f.cn else "关"),C+"cn",g.MINT,"",16)
 if f.mode in ["photo","memory","decide","dating"]:
  var photo=m if f.mode=="memory" else Book.active(g.s)
  var style=f.finish_frame if f.mode=="photo" else int(photo.frame)
  var choice=f.activity if f.mode=="photo" else int(photo.choice)
  var title=f.lines().paths[choice].title
  photograph(g,f,style,title,int(photo.day))
 else:
  g.card(g.rect(18,68,348,378),g.PAPER,17,2)
  f.stage.draw(g,25,75,334,321)
  if f.mode=="beach":g.txt("白沙滩    /    White Sand Beach",192,420,17,g.INK,1,318)
  else:
   var story=Book.Stories.Lines.get_story(f.who)
   var token=story.paths[int(Book.Stories.record(g.s,f.who).choice)].token[1]
   g.txt("一起的回忆    ·    "+token,192,420,17,WINE,1,318)
 if f.mode=="memory":
  Cards.speech(g,f,f.lines().ask,68,"ask",false,C)
  Cards.speech(g,f,f.lines().paths[int(m.choice)].say,172,"mine",true,C)
  Cards.speech(g,f,f.primary(g),276,"listen",false,C)
  g.txt("白沙滩    ·    "+g.Life.Daily.name_of(g.s)+" & "+name,384,418,17,WINE,0,298)
  g.button(702,390,205,55,"收好照片",C+"back",g.GOLD,"book",18)
  return
 Cards.speech(g,f,f.primary(g),68,"listen",f.mode=="end",C)
 match f.mode:
  "ready","beach","decide":respond(g,f,points)
  "accepted","reschedule":schedule(g,f)
  "booked":booked(g,f)
  "photo":camera(g,f)
  "end":confirm(g,f,name)
  _:relationship(g,f,name)

static func respond(g,f,points):
 Cards.answer_rows(g,f,f.answers(),C)
 var hint="点一句试听，发送后才会确定"
 var label="先选一句"
 var chosen=f.preview>=0
 if f.mode=="ready":
  if points<Book.MIN_BOND:hint="好感达到 %d，对方才准备好约会"%Book.MIN_BOND
  var other=g.Life.Lights.Residents.attached(g.s,f.who)
  if points>=Book.MIN_BOND and other>0 and f.preview==0:hint="接受后将结束与 "+g.Life.PEOPLE[other]+" 的伴侣关系"
  if chosen:label="表达心意" if f.preview==0 else "继续做朋友"
 elif f.mode=="beach":
  hint="两种玩法都可以，选你喜欢的"
  if chosen:label="回应并去合影"
 else:
  hint="你想和 "+g.Life.PEOPLE[f.who]+" 交往吗？"
  if chosen:label="提出交往" if f.preview==0 else "继续做朋友"
 g.txt(hint,385,417,16,g.SLATE,0,297)
 g.button(694,390,213,55,label,C+"send" if chosen else "",g.GOLD if chosen else g.PALE,"chat",18)

static func schedule(g,f):
 g.txt("哪天去白沙滩？",385,193,20,WINE)
 g.txt("30 分钟   ·   免费",903,193,16,g.SLATE,2,235)
 for i in 2:
  var day=int(g.s.day)+i
  var selected=day==f.day
  var current=Book.active(g.s).day==day
  var late=i==0 and g.s.time>Book.LAST
  var x=382+i*269
  var box=g.rect(x,217,256,111)
  g.card(box,BLUSH if selected else g.PAPER,16,2,ROSE if selected else null,2)
  g.txt(("明天" if i else "今天")+"   ·   第 %d 天"%day,x+128,247,20,WINE if selected else g.INK,1)
  var when="已约这天" if current else ("已过时间" if late else "16:00 – 18:30")
  g.txt(when,x+128,292,18,g.SLATE,1)
  if not current:g.hit(box,C+("tomorrow" if i else "today"))
 g.txt("在这段时间碰面就好，约定会记在日历里。",644,357,16,g.SLATE,1,505)
 if f.mode=="accepted":g.button(382,390,203,55,"继续做朋友",C+"end",g.PAPER,"",17)
 else:g.button(382,390,203,55,"保留原约定",C+"back",g.PAPER,"",17)
 g.button(598,390,309,55,"约好"+("今天" if f.day==g.s.day else "明天")+"见",C+"book",g.GOLD,"planner",18)

static func booked(g,f):
 var a=Book.active(g.s)
 var today=a.day==g.s.day
 var missed=a.day<g.s.day or (today and g.s.time>Book.LAST)
 var wait=today and g.s.time<Book.START
 g.card(g.rect(382,177,525,195),WINE,18,3)
 g.txt("WHITE SAND BEACH",406,208,16,BLUSH)
 g.txt("第 %d 天  ·  16:00 – 18:30"%a.day,406,251,25,g.WHITE,0,460)
 g.txt("白沙滩见   ·   30 分钟   ·   免费",406,290,17,BLUSH)
 var hint="可以出发了，沿着海岸大道去海边吧。"
 if missed:hint="错过了见面时间，换个日子吧。"
 elif not today:hint="明天见，今天先忙自己的事吧。"
 elif wait:hint="可以等到下午四点，也可以稍后再来。"
 g.txt(hint,406,342,17,g.GOLD,0,478)
 heart(g,855,213,17,ROSE)
 g.button(382,390,133,55,"取消约会",C+"end",g.PAPER,"",17)
 if missed:
  g.button(527,390,380,55,"重新约时间",C+"move",g.GOLD,"planner",18)
  return
 g.button(527,390,118,55,"改期",C+"move",g.MINT,"",17)
 if wait:g.button(658,390,249,55,"等到 16:00",C+"wait",g.GOLD,"sun",18)
 elif today:g.button(658,390,249,55,"开始约会" if f.at_beach(g) else "去白沙滩",C+"go",g.GOLD,"compass",18)
 else:g.button(658,390,249,55,"明天见",C+"done",g.GOLD,"",18)

static func photograph(g,f,index,title,day):
 var blue=index==1
 var ink=g.WHITE if blue else WINE
 g.card(g.rect(18,68,348,378),FRAME[index],9,5)
 f.stage.draw(g,30,80,324,312)
 if blue:
  for i in 18:
   for x in [21,357]:g.card(g.rect(x,83+17*i,6,10),PEACH,2,0)
 elif index==2:
  for x in [37,334]:
   heart(g,x,92,13,WINE)
   heart(g,x+9,101,8,ROSE)
 g.txt(title,41,418,20,ink,0,202)
 g.txt("第 %d 天"%day,341,418,16,ink,2,95)

static func camera(g,f):
 g.txt("选一款相框",385,193,19,WINE)
 g.txt(g.Life.Daily.name_of(g.s)+"  &  "+g.Life.PEOPLE[f.who],902,193,17,g.SLATE,2,249)
 for i in 3:
  var x=382+i*178
  var box=g.rect(x,219,169,111)
  var selected=f.finish_frame==i
  g.card(box,FRAME[i],15,2,g.GOLD if selected else null,3)
  heart(g,x+84,251,16,ROSE if i!=1 else g.GOLD)
  g.txt(STYLES[i],x+84,301,17,g.WHITE if i==1 else WINE,1)
  g.hit(box,C+"frame:"+str(i))
 var first=Book.memory(g.s,f.who).is_empty()
 g.txt("第一张合影会一直留在相册里。" if first else "相册里仍会保留你们第一次的合影。",644,358,16,g.SLATE,1,505)
 g.button(382,390,188,55,"换个玩法",C+"back",g.PAPER,"",17)
 g.button(582,390,325,55,"拍下合影  ·  30 分钟",C+"snap",g.GOLD,"",18)

static func confirm(g,f,name):
 var dating=Book.active(g.s).step=="dating"
 g.card(g.rect(382,178,525,195),PEACH,16,2)
 g.txt("确定和 "+name+" 回到朋友关系吗？" if dating else "取消这次约会，继续做朋友吗？",645,232,21,WINE,1,501)
 g.txt("好感、纪念品和已有合影都会保留。",645,284,17,g.SLATE,1,493)
 g.txt("明天起可以重新表达心意。",645,325,17,g.SLATE,1,493)
 g.button(382,390,243,55,"再想想",C+"back",g.MINT,"",18)
 g.button(638,390,269,55,"确认做朋友",C+"confirm",g.GOLD,"",18)

static func relationship(g,f,name):
 var dating=f.mode=="dating"
 g.card(g.rect(382,178,525,195),WINE if dating else PEACH,16,2)
 heart(g,644,220,21,ROSE if dating else g.GOLD)
 var title=g.Life.Daily.name_of(g.s)+"   &   "+name if dating else "和 "+name+" 继续做朋友"
 g.txt(title,644,276,23,g.WHITE if dating else WINE,1,495)
 var message="还可以一起出门、聊天，回看以前的故事。"
 if dating:message="在「我的生活」里一起安排家里的事。" if Book.household(g.s)!="" else "你们决定正式交往了。"
 elif f.slow:message="多相处一段时间吧，今天的好感不会减少。"
 elif f.mode=="busy":message="你已经有约会对象了，和这位朋友仍可以照常出门。"
 g.txt(message,644,328,17,BLUSH if dating else g.SLATE,1,493)
 var can_end=dating and Book.household(g.s)==""
 if can_end:g.button(382,390,210,55,"回到朋友关系",C+"end",g.PAPER,"",17)
 g.button(606 if can_end else 382,390,301 if can_end else 525,55,"回到小镇" if f.origin=="screen/coast" else "返回",C+"done",g.GOLD,"",18)
