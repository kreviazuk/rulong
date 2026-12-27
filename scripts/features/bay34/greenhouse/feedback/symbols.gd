extends RefCounted

# Small flat illustrations share one palette with the ceramic pots and HUD.
const STEM = Color("296f51")
const LEAF = Color("66a755")
const GOLD = Color("edaa2c")
const WATER = Color("398cb6")
const INK = Color("245a50")

static func _petal(ui, center, radius, angle, color):
 var pts := PackedVector2Array()
 for j in 14:
  pts.append(center+(Vector2.from_angle(j*TAU/14.)*radius).rotated(angle))
 ui.draw_colored_polygon(pts,color)

static func seed(ui,p,i):
 match i:
  0:
   ui.draw_line(p+Vector2(-1,11),p+Vector2(0,-5),STEM,2.4,true)
   for side in [-1,1]:
    var center = p+Vector2(side*6.,-2.-side*2.)
    _petal(ui,center,Vector2(9.,5.6),-side*.75,LEAF if side>0 else STEM)
    ui.draw_line(p+Vector2(0,5-side*2),center+Vector2(side*3,-3),Color("b7d887"),1.4,true)
  1:
   var fruit = Color("de5943")
   ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-11,-1),p+Vector2(0,13),p+Vector2(11,-1)]),fruit)
   for side in [-1,1]: ui.draw_circle(p+Vector2(4.8*side,-2),6.4,fruit,true,-1,true)
   for x in [-1,0,1]: _petal(ui,p+Vector2(x*4.,-8.),Vector2(5,2.3),-x*.47,STEM)
   for q in [Vector2(-4,-2),Vector2(4,-2),Vector2(0,4)]: ui.draw_circle(p+q,1.35,Color("ffe39d"),true,-1,true)
  2:
   for j in 8:
    var angle = TAU*j/8.
    _petal(ui,p+Vector2.from_angle(angle)*7.4,Vector2(5.8,3.4),angle,Color.WHITE)
   ui.draw_circle(p,5.7,GOLD,true,-1,true)

static func sun(ui,p,tint=GOLD):
 ui.draw_circle(p,4.6,tint,true,-1,true)
 for j in 8:
  var v = Vector2.from_angle(TAU*j/8.)
  ui.draw_line(p+v*6.7,p+v*9.2,tint,1.9,true)

static func drop(ui,p,tint=WATER):
 ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,0),p+Vector2(0,-10),p+Vector2(6,0)]),tint)
 ui.draw_circle(p+Vector2(0,2),6.3,tint,true,-1,true)
 ui.draw_arc(p+Vector2(0,2),3.6,.5,1.65,6,Color.WHITE,1.4,true)

static func issue(ui,p,code):
 match code:
  "dry","water": drop(ui,p)
  "dim": sun(ui,p,Color("79859f"))
  "hot": sun(ui,p,Color("e87538"))
  "ready":
   ui.draw_polyline(PackedVector2Array([p+Vector2(-7,0),p+Vector2(-2,5),p+Vector2(7,-5)]),STEM,3.,true)
  "air","vent":
   for sign_ in [-1,1]:
    var c = p+Vector2(sign_*4,sign_*5)
    ui.draw_line(c-Vector2(11,sign_*3),c-Vector2(0,sign_*3),INK,1.8,true)
    ui.draw_arc(c,3.,-sign_*PI*.5,sign_*PI*.67,12,INK,1.8,true)
  "shade":
   ui.draw_line(p+Vector2(-10,-8),p+Vector2(10,-8),INK,2.,true)
   for j in 3:
    ui.draw_line(p+Vector2(-8,j*4-4),p+Vector2(5,j*4-4),INK,2.2,true)
   ui.draw_line(p+Vector2(8,-8),p+Vector2(8,7),INK,1.5,true)
   ui.draw_circle(p+Vector2(8,7),2,INK,true,-1,true)
  "rest":
   ui.draw_circle(p,9.,Color("ffcf68"),true,-1,true)
   ui.draw_circle(p+Vector2(4,-4),8.,Color("174c44"),true,-1,true)
  "harvest":
   ui.draw_arc(p,7.,PI,TAU,20,INK,2.,true)
   ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-11,-2),p+Vector2(11,-2),p+Vector2(7,8),p+Vector2(-7,8)]),INK)
   ui.draw_line(p+Vector2(-7,2),p+Vector2(7,2),Color("f5be60"),2.,true)
