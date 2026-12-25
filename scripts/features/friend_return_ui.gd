extends RefCounted

const Book=preload("res://scripts/features/friend_book.gd")
const Game=preload("res://scripts/features/friend_game.gd")
const UI=preload("res://scripts/features/friend_plans_ui.gd")
const Canvas=preload("res://scripts/features/friend_canvas.gd")
const C="screen/friend_plans/"
const ANSWERS=[
 ["I'd love to! See you today.","好呀，今天见！"],
 ["Could we meet tomorrow instead?","可以改成明天见吗？"],
 ["Maybe next time, but thanks for asking!","谢谢你邀请我，下次再约吧！"]]
const REPLIES=[
 ["Wonderful! See you soon.","好呀，一会儿见！"],
 ["Sure, tomorrow works for me!","没问题，明天我也有空！"],
 ["No worries! Let's catch up another time.","没关系！我们下次再聚。"]]
const CONFIRMED=["I'm looking forward to seeing you!","真期待和你见面！"]
const DAY_PARTS=["上午","下午","傍晚"]

static func draw(g,f):
 if f.mode=="card":
  keepsake(g,f)
  return
 var name=g.Life.PEOPLE[f.who]
 var declined=f.mode=="declined"
 var o=f.letter
 g.panel(926,466,name+" 的回邀","envelope")
 g.button(733,12,110,46,"中文 "+("开" if f.cn else "关"),C+"cn",g.MINT,"",16)
 g.button(560,12,159,46,"一起的回忆",C+"album",g.PAPER,"book",16)
 g.card(g.rect(18,68,348,378),g.PAPER,17,2)
 f.stage.draw(g,52,75,280,269)
 var goal=Book.Games.get_case(o.previous,o.index).goal
 g.card(g.rect(26,341,332,97),Game.PASTEL[o.previous],14,0)
 Game.art(g,o.previous,goal[0],goal[1],98,390,.66)
 g.txt("第 %d 天  ·  "%int(o.day-2)+Book.TITLES[o.previous],174,373,17,Game.ACCENT[o.previous],0,175)
 g.txt(Book.Games.OPTIONS[o.previous][0][goal[0]][0],174,405,17,g.INK,0,173)
 if declined:
  UI.speech(g,ANSWERS[2],382,101,525,100,f.cn,false,"",true)
  UI.speech(g,f.feedback,382,223,525,100,f.cn)
  g.txt("这次没有安排见面，随时可以再约。",644,356,17,g.SLATE,1,495)
  g.button(382,391,242,53,"去约朋友",C+"list",g.MINT,"chat",17)
  g.button(637,391,270,53,"收好来信",C+"done",g.GOLD,"envelope",17)
  return
 UI.speech(g,f.speech(g),382,68,525,96,f.cn)
 var day=g.s.day+int(f.choice==1)
 var w=Book.Schedule.window(f.who,f.kind,day)
 var cost=Book.COST[f.kind]
 var date="今天" if day==g.s.day else "明天"
 var price="$%d"%cost if cost else "免费"
 g.txt(date+DAY_PARTS[w.slot]+"    "+Book.Schedule.label(w),385,185,17,g.TEAL,0,254)
 g.txt(g.Life.ZH[Book.PLACES[f.kind]]+"   ·   45 分钟   ·   "+price,904,185,16,g.SLATE,2,260)
 for i in 3:
  var y=205+i*57
  var pick=i==f.choice
  var box=g.rect(382,y,525,50)
  g.card(box,g.MINT if pick else g.PAPER,13,2,g.TEAL if pick else null,2)
  g.card(g.rect(393,y+9,32,32),g.TEAL if pick else g.PALE,16,0)
  g.txt(["A","B","C"][i],409,y+24,16,g.WHITE if pick else g.INK,1)
  g.txt(ANSWERS[i][0],438,y+(14 if f.cn else 24),18,g.INK,0,417)
  if f.cn:g.txt(ANSWERS[i][1],438,y+35,15,g.TEAL,0,414)
  g.pic("sound",879,y+25,26)
  g.hit(box,C+"reply:"+str(i))
 var available=f.choice==2 or Book.available(g.sim,o,day)
 var note="选一句试听" if f.choice<0 else ["今天见","改约明天","婉拒邀请"][f.choice]
 if not available:note="时间冲突" if Book.conflict(g.sim,f.who,day) else "已过时间"
 g.txt(note,630,414,16,g.TEAL if available else g.CORAL,1,123)
 g.button(382,389,181,55,"先不回复",C+"list",g.PAPER,"",17)
 var ready=available and f.choice>=0
 g.button(699,389,208,55,"发送回复",C+"send" if ready else "",g.GOLD if ready else g.PALE,"envelope",18)

static func keepsake(g,f):
 var name=g.Life.PEOPLE[f.who]
 var r=Book.record(g.s,f.who)
 var lily=f.who==20 and r.previous==1
 g.panel(926,466,name+"   ·   "+("花束里的海湾" if lily else "我们的两次出门"),"envelope")
 g.button(562,12,157,46,"翻看回忆",C+"album",g.PAPER,"book",16)
 g.button(733,12,110,46,"中文 "+("开" if f.cn else "关"),C+"cn",g.MINT,"",16)
 g.card(g.rect(18,68,542,377),g.PAPER,18,3)
 var a=int(r.previous)
 var prev=Book.Games.get_case(a,int(r.index)).goal
 var goal=f.scene.goal
 if lily:
  Canvas.paint(g,31,81,int(r.index))
  Game.art(g,a,prev[0],prev[1],96,393,.62)
  g.txt("Lily",174,377,21,g.INK,0,364)
  g.txt(["白雏菊和蓝丝带","向日葵和金丝带","粉色郁金香和红丝带"][int(r.index)]+"    ·    美术馆",174,410,17,g.TEAL,0,367)
 else:
  for i in 2:
   var x=31+262*i
   var kind=a if i==0 else f.kind
   var pair=prev if i==0 else goal
   g.card(g.rect(x,81,254,220),Game.PASTEL[kind],15,0)
   Game.art(g,kind,pair[0],pair[1],x+127,181,1.16)
   g.txt(Book.TITLES[kind],x+127,272,18,Game.ACCENT[kind],1)
  UI.speech(g,Book.Returns.invite(f.who,a,r.index),31,322,516,106,f.cn,false)
 g.card(g.rect(573,68,335,377),g.PAPER,18,3)
 f.stage.draw(g,622,74,236,227)
 UI.speech(g,f.speech(g),580,295,321,91,f.cn,false)
 g.button(582,394,147,44,"听留言",C+"listen",g.MINT,"sound",16)
 g.button(739,394,159,44,"回到合影",C+"return",g.GOLD,"",17)
