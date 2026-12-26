extends RefCounted

const CENTER=Vector2(266,255)
const SCALE=.89
const OUTER=170.
const DOUBLE=162.
const TRIPLE_OUT=107.
const TRIPLE=99.
const GREEN=15.9
const BULL=6.35
const FELT=Color("194b50")
const RIM=Color("112e38")
const BRASS=Color("ddb472")
const WIRE=Color("e2ce9b")
const IVORY=Color("fae6bd")
const BLACK=Color("243a40")
const RED=Color("e75942")
const JADE=Color("249578")
const BLUE=Color("8bdcf4")
const PLAYER=Color("ffc244")
const SHADE=Color("051e2890")
var values
var faces=[]
var wires=PackedVector2Array()

# Precompute the flat bed of the target. Arcs are shared between neighbors.
func _init(sectors):
 values=sectors
 for i in 20:
  var a=(i-.5)*TAU/20.
  var dir=Vector2.UP.rotated(a)
  wires.append(dir*GREEN*SCALE)
  wires.append(dir*OUTER*SCALE)
  var even=i%2==0
  for band in [[GREEN,OUTER,BLACK if even else IVORY],[DOUBLE,OUTER,RED if even else JADE],[TRIPLE,TRIPLE_OUT,RED if even else JADE]]:
   var poly=PackedVector2Array()
   for k in 7:poly.append(Vector2.UP.rotated(a+k*TAU/120.)*band[1]*SCALE)
   for k in range(6,-1,-1):poly.append(Vector2.UP.rotated(a+k*TAU/120.)*band[0]*SCALE)
   faces.append([poly,band[2]])

func board(g):
 var ui=g.ui
 var c=g.origin+CENTER
 g.card(g.rect(20,64,492,383),FELT,19,3)
 g.card(g.rect(27,71,478,369),FELT,14,0,Color("407070"))
 for x in [-1,1]:
  for y in [-1,1]:
   var corner=c+Vector2(221*x,165*y)
   ui.draw_circle(corner,4.,BRASS,true,-1,true)
   ui.draw_line(corner-Vector2(2,1),corner+Vector2(2,1),RIM,1.,true)
   ui.draw_line(corner-Vector2(0,13*y),corner-Vector2(0,88*y),Color("508481"),1.5,true)
   ui.draw_line(corner-Vector2(13*x,0),corner-Vector2(80*x,0),Color("508481"),1.5,true)
 ui.draw_circle(c+Vector2(0,5),184.,SHADE,true,-1,true)
 ui.draw_circle(c,183.,BRASS,true,-1,true)
 ui.draw_circle(c,180.,RIM,true,-1,true)
 ui.draw_circle(c,176.,Color("375059"),false,1.,true)
 ui.draw_set_transform(c)
 for face in faces:ui.draw_colored_polygon(face[0],face[1])
 ui.draw_multiline(wires,WIRE,.85,true)
 ui.draw_circle(Vector2.ZERO,GREEN*SCALE,JADE,true,-1,true)
 ui.draw_circle(Vector2.ZERO,BULL*SCALE,RED,true,-1,true)
 for r in [BULL,GREEN,TRIPLE,TRIPLE_OUT,DOUBLE,OUTER]:
  ui.draw_arc(Vector2.ZERO,r*SCALE,0.,TAU,128,WIRE,1.,true)
 ui.draw_set_transform(Vector2.ZERO)
 for i in 20:
  var label=CENTER+Vector2.UP.rotated(i*TAU/20.)*164.
  g.txt(values[i],label.x,label.y,17,g.PAPER,1,31)

static func pulse(g,at,t,mine):
 var col=PLAYER if mine else BLUE
 col.a=1.-t
 g.ui.draw_circle(at,7.+24.*t,col,false,3.-t*2.,true)

static func pin(g,at,mine,large):
 var col=PLAYER if mine else BLUE
 g.ui.draw_circle(at,5.,RIM,true,-1,true)
 g.ui.draw_circle(at,3.,col,true,-1,true)
 if large:_dart(g.ui,at,mine,.82)

static func _dart(ui,at,mine,scale):
 var col=PLAYER if mine else BLUE
 var dark=Color("c17c22") if mine else Color("3497b4")
 var direction=-.58 if mine else .58
 ui.draw_set_transform(at,direction,Vector2.ONE*scale)
 ui.draw_line(Vector2(1,1),Vector2(3,-43),SHADE,5.,true)
 ui.draw_line(Vector2.ZERO,Vector2(0,-45),Color("c4d8d9"),2.3,true)
 ui.draw_line(Vector2(0,-8),Vector2(0,-28),BRASS,6.,true)
 for i in 4:ui.draw_line(Vector2(-3,-11-i*4),Vector2(3,-11-i*4),RIM,1.,true)
 ui.draw_colored_polygon(PackedVector2Array([Vector2(0,-34),Vector2(-9,-44),Vector2(-8,-57),Vector2(0,-53)]),col)
 ui.draw_colored_polygon(PackedVector2Array([Vector2(0,-34),Vector2(9,-44),Vector2(8,-57),Vector2(0,-53)]),dark)
 ui.draw_line(Vector2(0,-34),Vector2(0,-53),IVORY,1.4,true)
 ui.draw_set_transform(Vector2.ZERO)

static func flight(g,at,t,mine):
 # Projectile travels up from the cabinet's edge and arcs into the wire.
 var launch=g.origin+CENTER+Vector2(212 if mine else -212,136)
 var tip=launch.lerp(at,t)+Vector2.UP*190.*t*(1.-t)
 g.ui.draw_line(tip,tip.lerp(launch,.14),Color("fff3c482"),3.,true)
 _dart(g.ui,tip,mine,1.24-.42*t)

static func sight(g,p,inside):
 var ui=g.ui
 var col=PLAYER if inside else Color("ff7c65")
 ui.draw_circle(p,13.,RIM,false,4.,true)
 ui.draw_circle(p,13.,col,false,2.,true)
 ui.draw_circle(p,3.,RIM,true,-1,true)
 ui.draw_circle(p,1.5,g.WHITE,true,-1,true)
 for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
  ui.draw_line(p+axis*9.,p+axis*18.,RIM,4.,true)
  ui.draw_line(p+axis*9.,p+axis*18.,g.WHITE,1.7,true)

static func scores(g,rival,player_hits,other_hits,score,other_score):
 g.card(g.rect(530,64,376,158),g.PAPER,17,2)
 g.txt("Three darts",549,87,16,g.TEAL)
 for i in 3:g.txt("Dart %d"%(i+1),665+i*58,87,15,g.SLATE,1,56)
 g.txt("Total",860,87,16,g.TEAL,1)
 for row in 2:
  var y=130+51*row
  var hits=player_hits if row==0 else other_hits
  var accent=PLAYER if row==0 else BLUE
  g.card(g.rect(540,y-23,356,46),Color("fff1ca") if row==0 else Color("def2f3"),12,0)
  g.ui.draw_circle(g.origin+Vector2(556,y),5.,accent,true,-1,true)
  g.txt("You" if row==0 else rival,569,y,18,g.NAVY,0,70)
  for i in 3:
   var x=665+i*58
   if i<hits.size():g.txt(hits[i],x,y,21,g.INK,1,53)
   else:g.ui.draw_circle(g.origin+Vector2(x,y),3.,Color("9ab3ad"),true,-1,true)
  g.txt(score if row==0 else other_score,860,y,26,g.TEAL,1,64)

static func pad(g,area,heading,tip,clock,dragging,ready):
 var box=Rect2(g.origin+area.position,area.size)
 g.card(box,g.NAVY,18,2)
 g.card(box.grow(-7.),g.NAVY,13,0,Color("6ba998") if dragging else Color("3e686b"))
 g.txt(heading,718,266,20,g.GOLD,1,339)
 g.txt(tip,718,299,17,g.PAPER,1,339)
 if not ready:
  for k in 3:
   g.ui.draw_circle(g.origin+Vector2(697+21*k,371),5.+sin(clock*10.-k),g.MINT,true,-1,true)
  return
 var p=g.origin+Vector2(718,408)
 for side in [-1,1]:
  for i in 4:
   var a=p+Vector2(49*side,-9.-i*21.)
   g.ui.draw_line(a,a+Vector2((10 if i%2==0 else 17)*side,0),Color("679394"),2.,true)
 var offset=0. if dragging else 8.*sin(clock*4.)
 for i in 2:
  var q=p+Vector2(0,-57.+16*i+offset)
  g.ui.draw_polyline(PackedVector2Array([q+Vector2(-12,9),q,q+Vector2(12,9)]),g.MINT,3.,true)
 g.ui.draw_circle(p,20.,Color("36716f"),true,-1,true)
 g.ui.draw_circle(p,14.,PLAYER,true,-1,true)
 g.ui.draw_circle(p,7.,IVORY,true,-1,true)
 g.txt("Swipe up",623,391,17,g.MINT,2,80)
 g.txt("Release",813,391,17,g.MINT,0,80)
