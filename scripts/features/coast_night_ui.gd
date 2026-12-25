extends RefCounted
const Book=preload("res://scripts/features/coast_night.gd")
const Rows=Book.Lines.ROWS
const C="screen/coast/"
const SKY=Color("233551")
const WARM=Color("ffdfa4")
const BLUE=Color("c3dbe9")

static func menu(g):
 var i=Book.current(g.s.time)
 var count=Book.read(g.s).size()
 var target="17:00 起    ·    看营业时间" if i<0 else "去"+Book.NAMES[Rows[i].place]+"找 "+g.Life.PEOPLE[Rows[i].who]
 var box=g.rect(351,124,248,113)
 g.card(box,SKY,19,4)
 g.txt("商业街    /    夜间手记",370,146,15,BLUE)
 g.txt("不眠之夜",370,175,22,g.WHITE)
 g.txt("%d / 4"%count,572,175,16,WARM,2)
 g.txt(target,370,210,16,WARM,0,183)
 g.pic("moon",570,209,26)
 g.hit(box,C+"night")

static func _banner(g,count):
 g.card(g.rect(19,67,874,93),SKY,17,1)
 g.txt("为夜班的人留一盏灯",40,94,22,WARM)
 g.txt("帮四位街坊布置餐厅外的夜班餐桌。错过了，明天也能来。",40,132,16,BLUE,0,487)
 var prev=g.origin+Vector2(547,80)
 for i in 9:
  var u=i/8.
  var at=g.origin+Vector2(547+u*327,80+21.*4.*u*(1.-u))
  if i>0:g.ui.draw_line(prev,at,Color("8293a0"),1.6,true)
  if i%2==1:
   var lit=i/2<count
   var bulb=at+Vector2(0,13)
   g.ui.draw_line(at,bulb,BLUE,2.,true)
   if lit:g.ui.draw_circle(bulb,14.,Color("ffbf4428"),true,-1,true)
   g.ui.draw_circle(bulb,6.8,WARM if lit else Color("63748a"),true,-1,true)
  prev=at
 g.txt("已经点亮    %d  /  4"%count,710,142,15,WARM,1)

static func draw(g,night):
 var now=Book.current(g.s.time)
 var kept=Book.read(g.s)
 g.panel(912,462,"不眠之夜    ·    商业街","moon",C+"back")
 g.txt(g.sim.day_label()+"   "+g.sim.time_label(),833,35,18,g.TEAL,2,300)
 _banner(g,kept.size())
 if night.waiting>=0:
  var row=Rows[night.waiting]
  var at=Book.clock(row.from_min)
  g.txt("等到今天 "+at+"，再去找 "+g.Life.PEOPLE[row.who]+"？",456,224,25,g.INK,1,790)
  g.txt("游戏时间将从 "+g.sim.time_label()+" 推进到 "+at+"，不会扣钱。错过的活动可改天再来。",456,283,18,g.SLATE,1,798)
  g.button(108,357,333,61,"先不等",C+"cancel_wait",g.PAPER)
  g.button(455,357,349,61,"等到 "+at+" 并出发",C+"confirm_wait",g.GOLD)
  return
 for i in Rows.size():
  var row=Rows[i]
  var x=20+i*221
  var active=i==now
  var hours=Book.HOURS[row.place]
  var seen=kept.has(row.id)
  var opened=Book.is_open(row.place,g.s.time)
  g.card(g.rect(x,174,210,202),g.PAPER,16,2,g.TEAL if active else Color("e6dfd1"),2 if active else 1)
  var end=Rows[i+1].from_min if i<3 else 1440
  g.txt(Book.clock(row.from_min)+" – "+Book.clock(end),x+14,196,16,g.TEAL if active else g.SLATE)
  if seen:
   g.card(g.rect(x+142,181,56,32),g.MINT,12,0)
   g.txt("回听",x+170,197,15,g.TEAL,1)
   g.hit(g.rect(x+135,175,71,43),C+"memory:"+str(i))
  g.txt(row.title,x+14,233,20,g.INK,0,181)
  g.txt(g.Life.PEOPLE[row.who]+"   ·   "+Book.NAMES[row.place],x+14,262,16,g.SLATE)
  g.txt(("营业中" if opened else "已打烊")+"   "+Book.clock(hours[0])+" – "+Book.clock(hours[1]),x+14,294,15,g.TEAL if opened else g.SLATE,0,185)
  if active:g.button(x+12,316,186,47,"现在去找 "+g.Life.PEOPLE[row.who],C+"go_night",g.GOLD,"",16)
  elif i>now:g.button(x+12,316,186,47,"等到 "+Book.clock(row.from_min),C+"wait_night:"+str(i),g.MINT,"",16)
  else:g.txt("明天 "+Book.clock(row.from_min)+" 再见",x+105,340,16,g.SLATE,1)
 g.txt("打烊后还能进店练英语，门外的夜班餐桌会一直留着。",26,418,16,g.SLATE,0,630)
 if now>=0:g.button(667,393,223,50,"去看夜班餐桌",C+"table",g.TEAL,"compass",17)
