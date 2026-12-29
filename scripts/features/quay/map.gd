extends RefCounted

# The world map uses the real door positions. These offsets move the
# captions only, keeping the two rows clear of the bridges and hall.
const OFFSETS=[Vector2(-23,-38),Vector2(-10,-38),Vector2(14,-38),Vector2(-33,36),Vector2(0,36),Vector2(20,36),Vector2(0,-34),Vector2(54,-5)]
const INK=Color("174954")
const IVORY=Color("fff9e6")
const PAINT=["cd5539","704b95","247895","955177","be5630","428061","1c7983","9f493a"]

static func _line(g,a,b,c,w=2.):
 g.ui.draw_line(g.origin+a,g.origin+b,c,w,true)

static func _dot(g,p,r,c):
 g.ui.draw_circle(g.origin+p,r,c,true,-1,true)

static func _ring(g,p,r,c,w=2.):
 g.ui.draw_circle(g.origin+p,r,c,false,w,true)

static func _star(g,p,r,c):
 var points=PackedVector2Array()
 for i in 10:
  points.append(g.origin+p+Vector2.from_angle(-PI*.5+i*PI*.2)*r*(1. if i%2==0 else .48))
 g.ui.draw_colored_polygon(points,c)

static func _illustration(g,p,index,c):
 match index:
  0:
   for dx in [-5,5]:
    var peg=p+Vector2(dx,-dx*.6)
    _line(g,peg+Vector2(0,8),peg+Vector2(0,-7),INK,3.)
    _ring(g,peg,6.,c,3.)
  1:
   _star(g,p,14.,c)
   _star(g,p,6.,g.GOLD)
  2:
   var a=g.origin+p
   g.ui.draw_colored_polygon(PackedVector2Array([a+Vector2(-13,-2),a+Vector2(14,-4),a+Vector2(6,4),a+Vector2(-10,4)]),c)
   _line(g,p+Vector2(-5,-4),p+Vector2(0,-10),INK)
   _line(g,p+Vector2(0,-10),p+Vector2(6,-4),INK)
   _line(g,p+Vector2(-11,8),p+Vector2(9,8),c)
  3:
   for dx in [-6,1]:
    _line(g,p+Vector2(dx,-9),p+Vector2(dx,8),c,4.)
    _dot(g,p+Vector2(dx,-9),3.,c)
    _dot(g,p+Vector2(dx,4),4.7,c)
    _line(g,p+Vector2(dx-2,-4),p+Vector2(dx+2,-4),g.GOLD)
   _dot(g,p+Vector2(6,6),6.,INK)
   _dot(g,p+Vector2(4,4),1.,IVORY)
   _dot(g,p+Vector2(7,3),1.,IVORY)
  4:
   _ring(g,p,11.,c,2.5)
   _line(g,p+Vector2(-11,0),p+Vector2(11,0),c)
   _line(g,p+Vector2(0,-11),p+Vector2(0,11),c)
   for k in [-1,1]:
    g.ui.draw_arc(g.origin+p+Vector2(17*k,0),11.,-1.+PI*(1+k)*.5,1.+PI*(1+k)*.5,14,c,2.,true)
  5:
   _dot(g,p,10.,c)
   for dx in [-4,4]:_dot(g,p+Vector2(dx,-2),1.65,IVORY)
   _dot(g,p+Vector2(0,2),3.,g.GOLD)
   _line(g,p+Vector2(-13,8),p+Vector2(13,8),INK,3.)
  6:
   for dx in [-7,7]:_line(g,p+Vector2(dx,13),p+Vector2(0,-1),INK)
   _ring(g,p+Vector2(0,-2),10.,c)
   for i in 8:
    var tip=p+Vector2(0,-2)+Vector2.from_angle(i*PI*.25)*10.
    _line(g,p+Vector2(0,-2),tip,c,1.)
    _dot(g,tip,2.7,g.CORAL if i%2 else g.GOLD)
   _dot(g,p+Vector2(0,-2),3.,c)
  7:
   _line(g,p+Vector2(0,7),p+Vector2(0,14),g.CORAL,3.)
   _dot(g,p,10.,c)
   _line(g,p+Vector2(0,-8),p+Vector2(0,8),g.GOLD,4.)
   for y in [-10,10]:_line(g,p+Vector2(-6,y),p+Vector2(6,y),INK,3.)
