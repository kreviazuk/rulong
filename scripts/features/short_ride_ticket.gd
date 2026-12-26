extends RefCounted

const STAMPS=["Coffee Date","Hand in Hand","Counting Steps","A Duet","Crooked Hearts","Two Smiles"]
const RED=Color("bb503c")
const BLUE=Color("156361")

static func draw(g,x,y,branch:int,detail:int,day:int):
 var motif=clampi(branch*2+detail,0,5)
 var p=g.origin+Vector2(x,y)
 # Rounded halves leave open notches at both ends of the perforation.
 g.card(g.rect(x,y,300,134),Color("ffe3a9"),12,0,Color("deb173"))
 g.card(g.rect(x+300,y,100,134),Color("ffefca"),12,0,Color("deb173"))
 g.ui.draw_rect(g.rect(x+295,y+11,10,112),Color("ffefca"))
 for j in 11:g.ui.draw_line(p+Vector2(300,15+j*10),p+Vector2(300,20+j*10),Color("bf8c53"),2.)
 g.card(g.rect(x+13,y+12,274,27),BLUE,5,0)
 g.txt("MAPLE BAY",x+23,y+25,15,g.CREAM)
 g.txt("Souvenir Ticket",x+276,y+25,15,g.CREAM,2)
 g.txt("Station",x+18,y+65,21,g.INK,0,91)
 g.txt("Florist",x+280,y+65,21,g.INK,2,87)
 g.ui.draw_line(p+Vector2(117,66),p+Vector2(179,66),BLUE,2.,true)
 g.ui.draw_circle(p+Vector2(117,66),4.,BLUE,true,-1,true)
 g.ui.draw_polyline(PackedVector2Array([p+Vector2(171,60),p+Vector2(180,66),p+Vector2(171,72)]),BLUE,2.,true)
 g.ui.draw_line(p+Vector2(17,90),p+Vector2(282,90),Color("dba357"),1.)
 g.txt("Day %d"%day,x+18,y+110,16,BLUE,0,120)
 g.txt("Alex   +   Ben",x+280,y+110,16,RED,2)
 _seal(g.ui,p+Vector2(350,53),motif)
 g.txt(STAMPS[motif],x+350,y+108,16,RED,1,90)

static func _seal(ui,c:Vector2,motif:int):
 ui.draw_circle(c,34.,RED,false,2.,true)
 ui.draw_circle(c,29.,RED,false,1.,true)
 for j in 24:ui.draw_circle(c+Vector2.from_angle(TAU*j/24.)*31.5,1.,RED,true,-1,true)
 match motif:
  0:
   ui.draw_circle(c+Vector2(12,2),7.,RED,false,3.,true)
   ui.draw_rect(Rect2(c+Vector2(-15,-6),Vector2(27,13)),RED)
   ui.draw_arc(c+Vector2(-1,5),11.,0.,PI,20,RED,6.,true)
   ui.draw_line(c+Vector2(-19,18),c+Vector2(17,18),RED,2.,true)
   for i in [-7,2]:ui.draw_arc(c+Vector2(i,-15),5.,-1.2,1.2,12,RED,2.,true)
  1,2:
   for side in [-1,1]:
    var at=c+Vector2(side*9,-side*5)
    ui.draw_line(at+Vector2(0,1),at+Vector2(side*2,-7),RED,9.,true)
    ui.draw_circle(at+Vector2(side*2,-7),4.5,RED,true,-1,true)
    ui.draw_circle(at+Vector2(0,7),3.7,RED,true,-1,true)
    if motif==2:ui.draw_circle(c+Vector2(-side*10,-side*19),2.5,RED,true,-1,true)
   if motif==1:_heart(ui,c+Vector2(-10,-16),4.)
  3:
   ui.draw_line(c+Vector2(-6,-10),c+Vector2(15,-16),RED,5.,true)
   for side in [-1,1]:
    var at=c+Vector2(4+side*10,9-side*3)
    ui.draw_line(at,at+Vector2(0,-22),RED,3.,true)
    ui.draw_circle(at+Vector2(-4,0),6.,RED,true,-1,true)
  4:_heart(ui,c,16.)
  5:
   for side in [-1,1]:
    var at=c+Vector2(side*11,-side*4)
    ui.draw_circle(at,10.,RED,false,2.,true)
    for eye in [-3,3]:ui.draw_circle(at+Vector2(eye,-3),1.45,RED,true,-1,true)
    ui.draw_arc(at,5.,.4,PI-.4,12,RED,2.,true)

static func _heart(ui,c:Vector2,r:float):
 ui.draw_circle(c+Vector2(-.48,-.43)*r,.59*r,RED,true,-1,true)
 ui.draw_circle(c+Vector2(.52,-.18)*r,.59*r,RED,true,-1,true)
 ui.draw_colored_polygon(PackedVector2Array([c+Vector2(-1.,-.13)*r,c+Vector2(-.24,1.14)*r,c+Vector2(.8,.34)*r,c+Vector2(.4,-.37)*r,c+Vector2(-.56,-.61)*r]),RED)
