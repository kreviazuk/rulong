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
 var target="From 17:00    ·    View hours" if i<0 else "Go to "+Book.NAMES[Rows[i].place]+"  ·  Meet "+g.Life.PEOPLE[Rows[i].who]
 var box=g.rect(351,124,248,113)
 g.card(box,SKY,19,4)
 g.txt("Night Journal",370,146,15,BLUE,0,205)
 g.txt("Up All Night",370,175,22,g.WHITE)
 g.txt("%d / 4"%count,572,175,16,WARM,2)
 g.txt(target,370,210,16,WARM,0,183)
 g.pic("moon",570,209,26)
 g.hit(box,C+"night")

static func _banner(g,count):
 g.card(g.rect(19,67,874,93),SKY,17,1)
 g.txt("A light for the night shift",40,94,22,WARM)
 g.txt("Help four neighbors set up a table by the diner. Come back tomorrow if you miss anyone.",40,132,16,BLUE,0,487)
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
 g.txt("Lights on    %d  /  4"%count,710,142,15,WARM,1)

static func draw(g,night):
 var now=Book.current(g.s.time)
 var kept=Book.read(g.s)
 g.panel(912,462,"Up All Night    ·    Shopping Street","moon",C+"back")
 g.txt(g.sim.day_label()+"   "+g.sim.time_label(),833,35,18,g.TEAL,2,300)
 _banner(g,kept.size())
 if night.waiting>=0:
  var row=Rows[night.waiting]
  var at=Book.clock(row.from_min)
  g.txt("Wait until "+at+" and meet "+g.Life.PEOPLE[row.who]+"?",456,224,25,g.INK,1,790)
  g.txt("Time will move from "+g.sim.time_label()+" to "+at+" for free. Missed events return another day.",456,283,18,g.SLATE,1,798)
  g.button(108,357,333,61,"Maybe later",C+"cancel_wait",g.PAPER)
  g.button(455,357,349,61,"Wait till "+at+" and go",C+"confirm_wait",g.GOLD)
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
   g.txt("Replay",x+170,197,15,g.TEAL,1,50)
   g.hit(g.rect(x+135,175,71,43),C+"memory:"+str(i))
  g.txt(row.title,x+14,233,20,g.INK,0,181)
  g.txt(g.Life.PEOPLE[row.who]+"   ·   "+Book.NAMES[row.place],x+14,262,16,g.SLATE,0,183)
  g.txt(("Open" if opened else "Closed")+"   "+Book.clock(hours[0])+" – "+Book.clock(hours[1]),x+14,294,15,g.TEAL if opened else g.SLATE,0,185)
  if active:g.button(x+12,316,186,47,"Meet "+g.Life.PEOPLE[row.who],C+"go_night",g.GOLD,"",16)
  elif i>now:g.button(x+12,316,186,47,"Wait till "+Book.clock(row.from_min),C+"wait_night:"+str(i),g.MINT,"",16)
  else:g.txt("Tomorrow at "+Book.clock(row.from_min),x+105,340,16,g.SLATE,1)
 g.txt("Practice inside after hours. The table stays outside all night.",26,418,16,g.SLATE,0,630)
 if now>=0:g.button(667,393,223,50,"Visit the table",C+"table",g.TEAL,"compass",17)
