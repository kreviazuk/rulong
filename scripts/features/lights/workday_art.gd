extends RefCounted

const A=preload("res://scripts/features/lights/family_art.gd")
const UI=preload("res://scripts/features/lights/vitality_ui.gd")
const BLUE=A.BLUE
const GREEN=A.GREEN
const IVORY=A.SHELL
const MINT="ade2cf"
const GOLD=A.GOLD
const BRICK="bb503c"
const INK="173442"
const TINT=["e8b17b","97d9d0","8ec8a8","e6b586","285665"]

static func draw(h,w):
 h.box(0,0,1000,450,A.PAPER)
 if w.mode=="done":
  if w.scene.host:w.scene.clear()
  slip(h,w)
  return
 h.box(18,13,814,49,BLUE,16)
 h.text(w.TITLES[w.kind],185,38,22,IVORY,304)
 h.text("Paid shift" if w.paid else "Practice",418,38,17,MINT)
 h.text("Task %d / 3"%(w.stage+1),580,38,18,IVORY)
 for i in 3:
  var x=689+48*i
  h.dot(x,37,17,(GOLD if w.stars[i] else "df9777") if i<w.stage else ("6aaba0" if i==w.stage else "4d7880"))
  h.text(str(i+1),x,37,17,BLUE if i<w.stage else IVORY)
 UI.button(h,w.EXIT,"Leave",IVORY)
 h.box(17,76,638,359,TINT[w.kind],20)
 h.box(668,76,315,359,IVORY,20)
 var face=w.Work.PEOPLE[w.job][1]
 h.dot(715,121,32,MINT)
 h.face(face,715,121,60)
 h.text(h.sim.PEOPLE[face],855,108,20,BLUE,179)
 var help="One save" if w.team else "Trust 50 for help"
 h.text("Save used" if w.assisted else help,855,136,16,GREEN,177)
 for i in 2:h.text(w.BRIEF[w.kind][i],826,181+i*26,17,BLUE,294)
 h.line(689,232,962,232,"d1e2da",2)
 if w.scene.host:w.scene.render(h,w)
 match w.job:
  "barista":cafe(h,w)
  "cashier":market(h,w)
  "taxi":taxi(h,w)
  "hotel":hotel(h,w)
  "developer":board(h,w)
 if w.feedback!="":h.text(w.feedback,826,319,17,BRICK,285)
 if w.mode=="leave":overlay(h,w)

static func slip(h,w):
 var r=w.receipt
 var success=not r.is_empty()
 var score=w.stars.count(true)
 h.box(118,23,764,402,IVORY,24)
 h.box(118,23,321,402,BLUE,23)
 h.text(w.TITLES[w.kind],279,74,23,GOLD,294)
 h.dot(279,193,81,MINT)
 h.face(w.Work.PEOPLE[w.job][1],279,193,148)
 for i in 3:
  h.dot(218+61*i,328,24,GOLD if w.stars[i] else "709491")
  h.text(str(i+1),218+61*i,328,22,BLUE)
 h.text("Full marks" if score==3 else "%d / 3 on target"%score,279,382,19,IVORY)
 var title="Shift complete" if success else ("Shift unavailable" if w.paid else "Practice complete")
 h.text(title,661,76,27,GREEN,391)
 var messages=["No wages or time spent.","Train with any team, anytime.","A paid shift lasts three hours."]
 if success:
  messages=["Base $%d   +   Bonus $%d   =   $%d"%[r.wage-r.bonus,r.bonus,r.wage],
   ("Promoted! " if r.promoted else "")+h.sim.careers.promoted(w.job),
   "Project +%d   ·   "%w.progress+("Teammate helped" if w.assisted else "%d / 2 shifts today"%h.s.shift)]
  if w.progress==0:messages[2]="%d / 2 shifts today"%h.s.shift+("   ·   Teammate helped" if w.assisted else "")
 for i in 3:
  h.text(messages[i],658,144+56*i,20,BLUE,389)
  h.line(471,173+56*i,850,173+56*i,"d0dfd6",2)
 UI.button(h,w.RETURN,"Back to jobs",GOLD,BLUE,20)

static func overlay(h,w):
 h.box(0,0,1000,450,"163344b3")
 h.box(202,98,596,248,IVORY,20)
 h.text("Leave this task?",500,153,27,BLUE)
 h.text("No work time or wages will be recorded.",500,201,19,GREEN)
 UI.button(h,w.STAY,"Keep going",MINT)
 UI.button(h,w.QUIT,"Leave now","ffcca8")

static func cafe(h,w):
 if not w.scene.host:
  h.box(34,90,604,322,"9e5437",24)
  h.box(50,102,572,282,"733d30",23)
  h.box(77,120,515,226,"472e29",18)
  for i in 3:
   h.dot(111,171+i*60,18,"d89966")
   h.dot(111,171+i*60,12,["915a41","f4dfb8","fff8df"][i])
  h.oval(339,352,167,18,"291c20")
  h.oval(339,345,157,16,IVORY)
  h.oval(447,267,48,43,"e3d4bb")
  h.oval(447,267,34,31,"462e2a")
  h.box(222,166,228,181,"efe4d2",19)
  h.box(234,173,204,165,"c49b78",13)
  var amount=w.fill*.69
  if w.held:
   h.line(333,129,333,333-amount,"ba723b",8)
   h.line(340,129,340,333-amount,"e19a5b",4)
  if amount>0:
   h.box(234,336-amount,204,amount,["8d4629","b97248","d49063"][w.stage],9)
   h.oval(336,336-amount,101,6,"ffdfa7")
  var y=336-w.target*.69
  h.box(204,y-9,265,18,"8df9c58c",5)
  h.line(205,y,470,y,"83f6c4",3)
  for x in [213,460]:h.dot(x,y,6,IVORY)
  h.box(293,109,84,33,"939ba2",8)
  h.box(268,101,134,19,"d7dfdc",8)
 h.text(w.TICKETS[w.stage],826,257,21,BLUE)
 h.text("%d / %d ml"%[w.fill,w.target],826,289,19,GREEN)
 UI.button(h,w.ACTION,"Release" if w.held else "Hold to pour",MINT if w.held else GOLD)

static func market(h,w):
 if not w.scene.host:
  h.box(35,134,369,213,"577778",22)
  for i in 13:
   var x=49+fposmod(i*27+h.time*12,338)
   h.box(x,143,8,194,"71928f",4)
  h.box(277,155,82,165,BLUE,15)
  h.box(290,170,56,133,INK,12)
  var beam=MINT if w.scanned else "ff755d"
  h.line(318,182,318,292,beam,7)
  h.line(317,185,317,290,IVORY,2)
  for i in 2:
   var p=w.bag(i).position
   var paint=["cfedf5","ffe4a8"][i]
   h.box(p.x+52,p.y-10,79,45,BLUE,17)
   h.box(p.x+60,p.y-3,63,43,TINT[1],16)
   h.box(p.x,p.y,183,117,paint,14)
   h.box(p.x+11,p.y+10,161,26,"345469",12)
   h.text(["Chilled","Pantry"][i],p.x+91,p.y+75,22,BLUE)
  h.text("Keep items over the light as you drag.",225,386,17,BLUE,364)
  var p=w.pos
  h.oval(p.x,p.y+48,48,9,"152e374d")
  h.box(p.x-42,p.y-46,84,94,IVORY,14)
  h.box(p.x-42,p.y-46,84,17,"479bb4" if w.product%2==0 else "b56841",7)
  h.dot(p.x,p.y-6,19,"6abda4" if w.product%2==0 else GOLD)
  for j in 11:h.line(p.x-26+j*5,p.y+21,p.x-26+j*5,p.y+38,BLUE,2+j%3)
 else:
  for i in 2:
   var pt=w.bag(i).get_center()
   if not w.held or pt.distance_to(w.pos)>68:h.text(["Chilled","Pantry"][i],pt.x,pt.y+13,19,BLUE)
  h.text("Drag across the scanner light",221,383,17,BLUE,352)
 h.text(w.STOCK[w.product],826,258,23,BLUE)
 h.text("Scanned" if w.scanned else "Waiting for scan",826,289,17,GREEN)
 h.box(697,348,258,56,"e2f0e4",15)
 h.text("Keep cold" if w.product%2==0 else "Store dry",826,376,20,GREEN)

static func taxi(h,w):
 if not w.scene.host:
  for i in 6:
   var x=178+(i%3)*139
   var y=173+(i/3)*96
   h.box(x-21,y-6,67,35,"568d72",10)
   h.box(x-21,y-11,67,35,["ebe0ae","eec6a1","f7e4cc"][i%3],10)
   h.box(x-22,y-15,69,16,"d97454",6)
   for n in 3:h.box(x-15+19*n,y+6,12,10,BLUE,2)
  for i in 12:
   var p=w.node(i)
   for step in [1,4]:
    if i+step>11 or (step==1 and i%4==3):continue
    var q=w.node(i+step)
    h.line(p.x,p.y,q.x,q.y,"4a666b",24)
    for j in 5:
     var start=p.lerp(q,.2*j)
     var end=p.lerp(q,.2*j+.1)
     h.line(start.x,start.y,end.x,end.y,IVORY,2)
    if not w.neighbor(i,i+step):
     var stop=(p+q)*.5
     h.dot(stop.x,stop.y,15,BRICK)
     h.line(stop.x-8,stop.y,stop.x+8,stop.y,IVORY,5)
   h.dot(p.x,p.y,13,"4a666b")
   h.dot(p.x,p.y,6,IVORY)
  for i in range(1,w.trail.size()):
   var p=w.node(w.trail[i-1])
   var q=w.node(w.trail[i])
   h.line(p.x,p.y,q.x,q.y,GOLD,8)
  var flag=w.node(w.dest)
  h.dot(flag.x,flag.y,16,IVORY)
  h.line(flag.x,flag.y,flag.x,flag.y-41,BLUE,5)
  h.poly([flag+Vector2(0,-44),flag+Vector2(39,-32),flag+Vector2(0,-18)],"ea6246")
  var cab=w.node(w.car)
  for i in [-1,1]:h.dot(cab.x+16*i,cab.y+14,9,INK)
  h.box(cab.x-31,cab.y-12,62,25,GOLD,8)
  h.box(cab.x-21,cab.y-26,42,18,GOLD,7)
  for i in [-1,1]:h.box(cab.x-7+i*9,cab.y-22,14,11,BLUE,4)
 h.text("Drag or tap one intersection at a time.",336,391,19,BLUE)
 h.text("Trip %d"%(w.stage+1),826,256,20,BLUE)
 h.text("Best route   %d blocks"%w.par,826,289,17,GREEN)
 h.text("%d blocks traveled"%(w.trail.size()-1),826,377,20,BLUE,274)

static func hotel(h,w):
 if not w.scene.host:
  h.box(41,91,589,324,"944c39",20)
  h.box(58,103,553,287,"713e32",17)
  for i in 2:
   var p=w.dial(i).position
   h.box(p.x-6,p.y-6,201,223,"58362b",15)
   h.box(p.x,p.y,189,211,"e4d4be",13)
   h.box(p.x,p.y+70,189,70,IVORY,5)
   for n in 3:
    var value=1+posmod(w.room[i]-2+n,5+i)
    h.text(str(value),p.x+94,p.y+50+n*55,43 if n==1 else 29,BLUE if n==1 else "908477")
   h.text(["Floor","Door"][i],p.x+94,368,18,IVORY)
 else:
  for i in 2:h.text(["Floor","Door"][i],w.dial(i).get_center().x,381,19,IVORY)
 h.text("Room  %d0%d"%w.goal,826,264,25,BLUE)
 h.text("Tap above or below to fine-tune.",826,293,15,GREEN,280)
 UI.button(h,w.ACTION,"Issue key card",GOLD)

static func board(h,w):
 if not w.scene.host:
  for i in 12:
   var p=w.node(i)
   if i not in w.circuit:
    h.box(p.x-44,p.y-42,88,84,"204452",13)
    h.dot(p.x,p.y,6,BLUE)
    continue
   var on=i in w.live
   h.box(p.x-44,p.y-42,88,84,"468e86" if on else "3d7480",13)
   h.dot(p.x-32,p.y-30,3,"9ac4c3")
   for n in 4:
    if not (w.tiles[i]&(1<<n)):continue
    var tip=p+[Vector2.UP*47,Vector2.RIGHT*69,Vector2.DOWN*47,Vector2.LEFT*69][n]
    h.line(p.x,p.y,tip.x,tip.y,INK,17)
    h.line(p.x,p.y,tip.x,tip.y,GOLD if on else "84c3cd",9)
   h.dot(p.x,p.y,13,INK)
   h.dot(p.x,p.y,8,GOLD if on else "84c3cd")
 for i in [0,1]:
  var x=[51,610][i]
  var y=w.node(w.circuit[0 if i==0 else -1]).y
  h.dot(x,y,23,GOLD if i==0 else MINT)
  h.text(["IN","OUT"][i],x,y,15,BLUE)
 h.text("Signal   ·   %d / %d tiles lit"%[w.live.size(),w.circuit.size()],336,401,18,IVORY)
 h.text("Turn budget",826,260,21,BLUE)
 h.text("Aim for %d turns or less"%(w.par+1),826,289,17,GREEN)
 h.text("%d turns"%w.taps,826,377,20,BLUE)
