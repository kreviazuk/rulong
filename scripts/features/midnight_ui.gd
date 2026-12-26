extends RefCounted
const Book=preload("res://scripts/features/midnight_book.gd")
const C="screen/midnight/"
const NIGHT=Color("182846")
const BLUE=Color("2d4364")
const GLASS=Color("111e3ee8")
const IVORY=Color("fff3d6")
const TEAL=Color("74ead7")
const LABELS={"post":"Post Office","clock":"Bell Tower","cafe":"Café"}
const ACTIONS={"post":"Read the letter","clock":"Check the tower","cafe":"Hear the café message"}

static func draw(g,f):
 match f.mode:
  "ticket","souvenir":ticket(g,f)
  "arrival","returning","train":express(g,f)
  "walk":plaza(g,f)
  "post","cafe":clue(g,f)
  "clock":tower(g,f)

static func lang(g,f,x,y):
 g.button(x,y,88,44,"Hide" if f.cn else "Hints",C+"cn",g.MINT,"",16)

static func listen(g,x,y,id="listen"):
 g.button(x,y,51,46,"",C+id,g.GOLD,"sound")

static func mark(g,id,x,y,radius):
 if id==0:
  g.pic("moon",x,y,2.2*radius)
  return
 var star=PackedVector2Array()
 for i in 10:
  star.append(g.origin+Vector2(x,y)+Vector2.UP.rotated(i*PI/5.)*radius*(.47 if i%2 else 1.))
 g.ui.draw_colored_polygon(star,g.GOLD)
 star.append(star[0])
 g.ui.draw_polyline(star,Color("b97528"),1.35,true)

static func ticket(g,f):
 var home=f.mode=="souvenir"
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("0c152691"))
 g.origin=((g.view-Vector2(842,424))*.5).round()
 g.card(g.rect(0,0,842,424),IVORY,24,7)
 g.card(g.rect(0,0,258,424),NIGHT,23,0)
 g.card(g.rect(227,0,32,424),NIGHT,0,0)
 g.card(g.rect(12,12,232,400),NIGHT,17,0,BLUE,2)
 for i in 26:
  g.ui.draw_circle(g.origin+Vector2(259,12+16*i),2.9,Color("9d916e"),true,-1,true)
 g.txt("MAPLE   BAY   RAIL",128,45,17,g.GOLD,1,208)
 g.pic("play_train",129,116,104)
 g.txt("B E L L W I C K",128,191,22,IVORY,1,203)
 if home:
  g.txt("ROUND  TRIP",128,228,16,TEAL,1,210)
  mark(g,f.progress.stamp,128,298,34.)
  g.ui.draw_circle(g.origin+Vector2(128,298),48,g.GOLD,false,2.,true)
  g.txt("23:45    →    00:00",128,377,18,g.GOLD,1,197)
 else:
  g.txt("The last train isn't on the timetable.",128,225,15,TEAL,1,204)
  for i in 3:
   var y=253+i*42
   g.card(g.rect(25,y,205,36),BLUE,6,0)
   var ink=g.GOLD if i==2 else IVORY
   g.txt(["18:10","20:30","??:??"][i],37,y+17,17,ink,0,61)
   g.txt(["Harbour","Lakeside","Bellwick"][i],215,y+17,17,ink,2,113)
 g.txt("Souvenir Return Ticket" if home else "The Midnight Train",291,43,27,NIGHT,0,310)
 g.close_btn(782,20)
 lang(g,f,675,19)
 g.card(g.rect(289,83,522,117),NIGHT,15,1)
 listen(g,304,118)
 if home:
  g.txt(Book.TICKET[0],372,126,20,IVORY,0,424)
 else:
  g.txt(Book.ANNOUNCEMENT_LINES[0],372,108,20,IVORY,0,424)
  g.txt(Book.ANNOUNCEMENT_LINES[1],372,137,20,IVORY,0,424)
 var line=Book.TICKET if home else Book.ANNOUNCEMENT
 g.txt(line[1] if f.cn else ("Bellwick   /   Maple Bay" if home else "Station announcement"),372,174,15,TEAL,0,424)
 if home:
  g.txt("Bellwick's clock still reads midnight. You found a return ticket in your pocket.",293,243,19,NIGHT,0,506)
  g.txt("Bellwick    →    Maple Bay",293,292,21,g.TEAL,0,500)
  g.button(290,345,241,53,"Explore again",C+"revisit",g.PAPER,"moon")
  g.button(546,345,265,53,"Back to station","back",g.TEAL,"play_train")
  return
 for row in 2:
  var y=218+60*row
  g.txt("Platform" if row==0 else "Departure",292,y+23,18,NIGHT,0,108)
  for i in 3:
   var active=f.platform==i+1 if row==0 else f.departure==i
   var label=str(i+1) if row==0 else "%02d:%02d"%[f.TIMES[i]/60,f.TIMES[i]%60]
   var op="platform:"+str(i+1) if row==0 else "time:"+str(i)
   g.button(413+i*136,y,126,47,label,C+op,g.TEAL if active else g.PAPER,"",19)
 g.txt(f.hint if f.hint!="" else "Time in the model town won't affect today's plans.",291,372,16,g.CORAL if f.hint!="" else g.SLATE,0,327)
 g.button(638,346,173,52,"Board",C+"board",g.GOLD,"",18)

static func express(g,f):
 var x=g.margin
 var arrived=f.mode=="train"
 var out=f.mode=="arrival"
 g.card(g.rect(x,16,328,47),GLASS,23,2)
 g.pic("play_train",x+30,39,34)
 g.txt("23:45     Maple Bay   →   Bellwick" if out else "00:00     Bellwick   →   Maple Bay",x+56,39,17,IVORY,0,256)
 if not arrived:
  g.button(g.view.x-x-112,16,112,46,"Skip",C+"skip",g.PAPER)
  return
 g.close_btn(g.view.x-x-42,16)
 var y=g.view.y-105
 g.card(g.rect(x,y,g.view.x-2*x,88),GLASS,20,2)
 listen(g,x+16,y+20)
 g.txt(Book.RETURN[0],x+85,y+(27 if f.cn else 42),21,IVORY,0,g.view.x-2*x-422)
 if f.cn:g.txt(Book.RETURN[1],x+85,y+59,17,TEAL)
 lang(g,f,g.view.x-x-313,y+21)
 g.button(g.view.x-x-209,y+17,193,52,"Ride home",C+"home",g.GOLD,"play_train")

static func plaza(g,f):
 var p=f.progress
 var x=g.margin
 g.card(g.rect(x,16,252,46),GLASS,23,2)
 g.pic("moon",x+29,39,33)
 g.txt("00:00    Bellwick",x+54,38,17,IVORY,0,182)
 g.button(g.view.x-x-125,16,125,46,"Leave model","back",g.PAPER,"",17)
 var labels_y=minf(g.view.y-88,f.stage.project(g,Vector3(0,0,2.25)).y+31)
 for key in f.DOORS:
  var dx=f.DOORS[key].x
  var foot=f.stage.project(g,Vector3(dx,0,-1.))
  var top=f.stage.project(g,Vector3(dx,4.1,-1.))
  var saved=key!="clock" and p[key]
  var label=LABELS[key]
  var pt=Vector2(foot.x,labels_y).round()
  var box=g.rect(pt.x-74,pt.y-20,148,40)
  g.hit(g.rect(foot.x-91,top.y,182,foot.y-top.y+20),C+"go:"+key)
  var active=f.nearby()==key
  g.card(box,g.TEAL if saved else GLASS,20,2,g.GOLD if active else Color("ffefc35d"),2 if active else 1)
  if saved:
   g.ui.draw_circle(pt+Vector2(-53,0),5,g.GOLD,true,-1,true)
  g.txt(label,pt.x+(6 if saved else 0),pt.y-1,17,IVORY if saved or key!="clock" else g.GOLD,1,116)
  g.hit(box,C+"go:"+key)
 var y=g.view.y-34
 var tip="Visit the post office and café for two clues."
 if p.post and p.cafe:tip="Stamp your ticket at the tower. Ring the bell to call the train."
 elif p.post:tip="There's a message at the café."
 elif p.cafe:tip="There's a letter at the post office."
 g.card(g.rect(g.view.x*.5-168,y-21,336,42),GLASS,21,1)
 g.txt(tip,g.view.x*.5,y-1,16,IVORY,1,307)
 g.quiet.stick(g)
 var near=f.nearby()
 if near!="":g.quiet.action_button(g,ACTIONS[near],C+"use",{"post":"book","cafe":"cup","clock":"moon"}[near])

static func clue(g,f):
 var post=f.mode=="post"
 var line=Book.line(f.progress,f.mode)
 g.panel(684,288,"Post Office Letter" if post else "Café Message","book" if post else "cup")
 lang(g,f,515,13)
 g.card(g.rect(22,79,640,110),NIGHT,17,1)
 listen(g,41,110)
 g.txt(line[0],112,117,23,IVORY,0,524)
 g.txt(line[1] if f.cn else ("Return ticket  /  Stamp" if post else "Return ticket  /  Bell"),112,154,17,TEAL,0,526)
 g.txt("Take both clues to the clock tower.",25,237,17,g.SLATE,0,297)
 g.button(412,211,250,52,"Back to square" if f.progress[f.mode] else "Keep clue",C+"keep",g.TEAL)

static func tower(g,f):
 var ready=f.progress.post and f.progress.cafe
 g.panel(757,431,"Midnight Bell Tower","moon")
 lang(g,f,588,13)
 for i in 2:
  var key=["post","cafe"][i]
  var y=75+78*i
  g.card(g.rect(23,y,711,71),NIGHT,15,1)
  if f.progress[key]:
   var line=Book.line(f.progress,key)
   listen(g,38,y+12,"listen" if i==0 else "listen_cafe")
   g.txt(line[0],107,y+(21 if f.cn else 34),20,IVORY,0,482)
   if f.cn:g.txt(line[1],107,y+49,16,TEAL,0,482)
   g.txt(LABELS[key],713,y+35,16,TEAL,2,112)
  else:
   g.txt("Missing a letter" if i==0 else "Missing a message",50,y+35,19,IVORY)
   g.button(517,y+11,198,48,"Post office" if i==0 else "Café",C+"go:"+key,g.GOLD)
 if not ready:
  g.pic("play_train",106,324,103)
  g.txt("The last train's gone. How do I get home?",193,298,21,NIGHT,0,520)
  g.txt("I missed the last train. How do I get home?" if f.cn else "Find both clues to call the train back.",193,344,17,g.SLATE,0,520)
  return
 g.txt("Stamp",27,254,17,g.SLATE)
 g.txt("Bell",362,254,17,g.SLATE)
 for i in 2:
  var x=24+i*149
  g.button(x,276,138,52,"",C+"stamp:"+str(i),g.TEAL if f.stamp==i else g.PAPER)
  mark(g,i,x+29,302,15.)
  g.txt("Moon" if i==0 else "Star",x+85,301,18,IVORY if f.stamp==i else NIGHT,1,81)
 g.button(359,276,124,52,"Ring",C+"ring",g.GOLD)
 for i in 3:g.ui.draw_circle(g.origin+Vector2(510+i*29,302),10,g.TEAL if i<f.rings else Color("dacaaa"),true,-1,true)
 g.button(601,276,131,52,"Reset",C+"reset",g.PAPER)
 g.txt(f.hint if f.hint!="" else "Pick a stamp, follow the clues and ring the bell.",25,381,17,g.SLATE if f.hint=="" else g.CORAL,0,451)
 g.button(488,355,244,52,"Call the train",C+"call",g.TEAL,"play_train")
