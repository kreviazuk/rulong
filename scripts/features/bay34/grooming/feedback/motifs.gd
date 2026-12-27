extends RefCounted

# Small screen-space signs stay legible on low quality and need no icon font.
const INK = Color("163e43")
const JADE = Color("116958")
const MILK = Color("fffaf0")
const SUN = Color("ffcd63")
const ROSE = Color("dd6050")
const SEA = Color("78dccc")
const SCARVES = {"coral": Color("ee735f"), "mint": Color("5fceb1"), "gold": Color("f4b73b")}

static func paw(ui, c:Vector2, color:Color):
 ui.draw_circle(c + Vector2(0,3), 6., color, true,-1,true)
 for side in [-1,1]:
  ui.draw_circle(c + Vector2(side*4,5), 4., color, true,-1,true)
  ui.draw_circle(c + Vector2(side*3.55,-7.6), 3., color, true,-1,true)
  ui.draw_circle(c + Vector2(side*9.1,-2.6), 2.7, color, true,-1,true)

static func arrow(ui, c:Vector2, d:Vector2, color:Color, width=2.5):
 var tip = c + d*9
 ui.draw_line(c-d*9,tip,color,width,true)
 for sign_ in [-1,1]:
  ui.draw_line(tip - d*7 + d.orthogonal()*sign_*6,tip+d*.65,color,width,true)

static func heart(ui, c:Vector2, color:Color):
 ui.draw_circle(c+Vector2(-4,-3),5.8,color,true,-1,true)
 ui.draw_circle(c+Vector2(4,-3),5.8,color,true,-1,true)
 ui.draw_colored_polygon(PackedVector2Array([c+Vector2(-8.6,.5),c+Vector2(0,-4),
  c+Vector2(8.6,.5),c+Vector2(0,9)]),color)

static func scarf(ui, c:Vector2, color:Color):
 var left = c + Vector2(-12,-7)
 var right = c + Vector2(12,-7)
 var tip = c + Vector2(0,11)
 ui.draw_colored_polygon(PackedVector2Array([left,right,tip]),color)
 ui.draw_line(left,right,color.darkened(.18),3.,true)
 for a in [left,right]:
  ui.draw_dashed_line(a.lerp(c,.28),tip-Vector2(0,4),MILK,1.4,2.)

static func icon(g, c:Vector2, op:String, ink:Color):
 var ui = g.ui
 match op:
  "left","right","next":
   arrow(ui,c,Vector2.LEFT if op=="left" else Vector2.RIGHT,ink)
  "home":
   g.card(Rect2(c-Vector2(12,8),Vector2(24,17)),ink,4,0)
   g.card(Rect2(c-Vector2(5,11),Vector2(10,7)),ink,2,0)
   ui.draw_circle(c,5.,MILK,false,2.,true)
  "exit":
   for i in [-1,1]:
    var d = Vector2(7,i*7)
    ui.draw_line(c-d,c+d,ink,2.8,true)
  "soap":
   g.card(Rect2(c-Vector2(12,3),Vector2(24,13)),Color("ee987e"),6,0,ink)
   for off in [Vector2(-6,-4),Vector2(2,-7),Vector2(7,-1)]:
    ui.draw_circle(c+off,4.,MILK,true,-1,true)
    ui.draw_circle(c+off,4.,JADE,false,1.,true)
  "rinse":
   ui.draw_arc(c+Vector2(0,-4),8,PI,TAU,16,ink,3.,true)
   ui.draw_line(c+Vector2(-11,-4),c+Vector2(11,-4),ink,3.,true)
   for i in [-1,0,1]:
    ui.draw_line(c+Vector2(i*6.,0),c+Vector2(i*9.,8),ink,2.,true)
  "direction":
   for i in 4:
    var d = Vector2.from_angle(i*PI*.5 + .24)
    ui.draw_circle(c+d*7,3.75,ink,true,-1,true)
    ui.draw_line(c,c+d*7+d.orthogonal()*2,ink,3.,true)
   ui.draw_circle(c,3.,ink,true,-1,true)
  "calm": heart(ui,c,ROSE)
  "coral","mint","gold": scarf(ui,c,SCARVES[op])
  "switch","again":
   arrow(ui,c+Vector2.UP*6,Vector2.RIGHT,ink,2.)
   arrow(ui,c+Vector2.DOWN*6,Vector2.LEFT,ink,2.)
  "done":
   ui.draw_polyline(PackedVector2Array([c+Vector2(-9,0),c+Vector2(-3,6),c+Vector2(9,-8)]),ink,3.,true)
