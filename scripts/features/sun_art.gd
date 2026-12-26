extends RefCounted

# Printed illustration on Mia's card. The live viewfinder uses the coast
# camera instead. The jagged missing corner cuts through the gold capstone.
const INK=Color("18444a")
const RUST=Color("b64628")
const GOLD=Color("ffb634")
const PAPER=Color("fff8df")
const O=Vector2.ZERO

static func fill(c,points,tint):
 c.draw_colored_polygon(PackedVector2Array(points),tint)

static func seal(c,p,r,tint):
 c.draw_set_transform(p,-.24,Vector2.ONE*r/44.)
 for radius in [42,38,27]:c.draw_arc(O,radius,0,TAU,72,tint,2.1,true)
 for i in 24:
  var u=Vector2.from_angle(TAU*i/24.)
  c.draw_circle(u*32.5,1.65,tint,true,-1,true)
  if i%2==0:
   var v=u.orthogonal()*3.5
   fill(c,[u*13.+v,u*24.,u*13.-v],tint)
 c.draw_arc(O,9,0,TAU,48,tint,3,true)
 for y in [-9,0,9]:
  var path=PackedVector2Array()
  for x in 29:path.append(Vector2(-92.+x*1.72,y+3.*sin(x*.31)))
  c.draw_polyline(path,tint,2,true)
 c.draw_set_transform(O)

static func print_card(g,at,torn,stamped=false):
 var c=g.ui
 c.draw_set_transform(at)
 c.draw_rect(Rect2(-4,5,334,243),Color("3c2c1f24"))
 c.draw_rect(Rect2(-6,-5,334,243),g.PAPER)
 c.draw_rect(Rect2(4,5,314,180),Color("73cecb"))
 for i in 36:
  c.draw_rect(Rect2(4,5+i*5,314,5),Color("63c3c9").lerp(Color("ffe3ae"),i/35.))
 c.draw_circle(Vector2(89,68),31,Color("fff0ab"),true,-1,true)
 for p in [Vector2(50,47),Vector2(144,78),Vector2(264,118)]:
  for j in 3:
   c.draw_line(p+Vector2(j*7,j*4),p+Vector2(28+j*11,j*4),PAPER,4,true)
 fill(c,[Vector2(4,138),Vector2(61,86),Vector2(93,121),Vector2(122,107),Vector2(170,136),Vector2(267,85),Vector2(318,123),Vector2(318,174),Vector2(4,174)],Color("65989a"))
 fill(c,[Vector2(4,145),Vector2(43,112),Vector2(78,141),Vector2(140,152),Vector2(227,155),Vector2(292,126),Vector2(318,137),Vector2(318,185),Vector2(4,185)],Color("28656a"))
 var cap=Vector2(206,49)
 fill(c,[Vector2(88,164),cap,Vector2(301,164)],Color("f8bf60"))
 fill(c,[Vector2(88,164),cap,Vector2(152,164)],Color("b15a37"))
 for i in range(1,14):
  var k=i/14.
  c.draw_line(cap+Vector2(-53,115)*k,cap+Vector2(95,115)*k,Color("ffe495"),1.7,true)
 fill(c,[cap,cap+Vector2(-25,24),cap+Vector2(20,24)],GOLD)
 fill(c,[cap,cap+Vector2(-25,24),cap+Vector2(-11,24)],PAPER)
 c.draw_line(Vector2(181,73),Vector2(226,73),INK,3,true)
 for i in 11:
  var x=[13,30,51,68,86,112,137,260,288,300,310][i]
  var y=98+(i*39)%56
  var w=minf(13,minf(317-x,x-4))
  fill(c,[Vector2(x, y),Vector2(x+w,185),Vector2(x-w,185)],INK)
 c.draw_rect(Rect2(4,174,314,11),INK)
 c.draw_line(Vector2(62,162),Vector2(62,60),Color("603532"),4,true)
 fill(c,[Vector2(62,62),Vector2(107,73),Vector2(62,89)],Color("dd432c"))
 c.draw_circle(Vector2(62,59),4,GOLD,true,-1,true)
 if torn:
  var tear=PackedVector2Array([Vector2(142,-6),Vector2(167,17),Vector2(163,23),Vector2(191,41),Vector2(184,48),Vector2(230,77),Vector2(242,74),Vector2(279,103),Vector2(287,99),Vector2(329,123)])
  fill(c,Array(tear)+[Vector2(329,-6)],Color("e0c89b"))
  c.draw_polyline(tear,PAPER,5,true)
 c.draw_set_transform(O)
 g.txt("CLOUD PEAK",at.x-g.origin.x+15,at.y-g.origin.y+208,18,INK)
 if stamped:seal(c,at+Vector2(270,181),49,RUST)
 else:g.txt("Maple Bay",at.x-g.origin.x+243,at.y-g.origin.y+208,15,g.SLATE,1,114)

static func stripes(g,width):
 for i in 28:
  var x=width*i/28.
  for y in [2,348]:
   var p=g.origin+Vector2(21+x,y)
   fill(g.ui,[p,p+Vector2(12,0),p+Vector2(7,6),p+Vector2(-5,6)],RUST if i%2==0 else INK)
