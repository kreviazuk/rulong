extends RefCounted

# Small illustrations drawn in a 100-unit local square, independent of HUD offsets.
const INK=Color("633d37")
const CREAM=Color("fff6d9")
const WHITE=Color("fffdf6")
const GOLD=Color("ffc353")
const CORAL=Color("f47b66")
const AQUA=Color("60c8bc")
const TEAL=Color("277e80")
const BLUE=Color("559ec9")
const FOAM=Color("bfebf1")
const SHADE=Color("87462838")

static func draw(g,index:int,p:Vector2,size:float):
 if size<=0. or index<0 or index>5:return
 var c=g.ui
 c.draw_set_transform(p-Vector2.ONE*size*.5,0.,Vector2.ONE*(size*.01))
 _line(c,[28,84,74,84],SHADE,8.)
 match index:
  0:_milk(c)
  1:_plate(c)
  2:_bear(c)
  3:_book(c)
  4:_pillow(c)
  5:_clothes(c)
 c.draw_set_transform(Vector2.ZERO)

static func _path(xy:Array)->PackedVector2Array:
 var pts=PackedVector2Array()
 for i in range(0,xy.size(),2):pts.append(Vector2(xy[i],xy[i+1]))
 return pts

static func _line(c,xy:Array,color:Color,width=3.):
 c.draw_polyline(_path(xy),color,width,true)

static func _shape(c,xy:Array,color:Color,border=INK,width=3.4):
 var pts=_path(xy)
 c.draw_colored_polygon(pts,color)
 if width>0.:
  pts.append(pts[0])
  c.draw_polyline(pts,border,width,true)

static func _dot(c,x,y,r,color:Color,border=INK,width=0.):
 var center=Vector2(x,y)
 c.draw_circle(center,r,color,true,-1.,true)
 if width>0.:c.draw_circle(center,r,border,false,width,true)

static func _star(c,x,y,r,color:Color):
 _shape(c,[x,y-r,x+r*.28,y-r*.26,x+r,y,x+r*.28,y+r*.3,
  x,y+r,x-r*.28,y+r*.3,x-r,y,x-r*.28,y-r*.26],color,INK,0.)

static func _milk(c):
 # Gabled carton, crimped seam, a cream splash and a smiling drop.
 _shape(c,[23,31,36,17,36,10,73,14,73,21,81,37,81,77,62,88,23,82],CREAM)
 _shape(c,[62,35,73,21,81,37,81,77,62,88],BLUE,INK,2.8)
 _shape(c,[23,31,36,17,73,21,62,35],AQUA,INK,2.8)
 _line(c,[36,16,72,20],WHITE,3.)
 _line(c,[34,26,39,21,57,23],Color("b9ffea"),2.6)
 _shape(c,[25,34,60,37,60,83,25,78],WHITE,INK,0.)
 _shape(c,[25,66,32,64,44,68,53,67,60,64,60,85,25,80],AQUA,INK,0.)
 _line(c,[26,74,58,78],CREAM,2.)
 _line(c,[67,44,77,39],FOAM,3.)
 _line(c,[67,75,77,69],FOAM,3.)
 _shape(c,[43,39,51,50,54,56,53,62,49,66,43,68,37,66,33,62,32,56,35,50],FOAM,TEAL,2.7)
 _dot(c,40,51,2.6,WHITE)
 for x in [38,48]:_dot(c,x,57,1.9,INK)
 _line(c,[41,61,43,62,45,61],TEAL,1.9)

static func _bubble(c,x,y,r):
 _dot(c,x,y,r,FOAM,TEAL,2.6)
 _dot(c,x-r*.12,y-r*.16,r*.68,Color("e9fdf9"))
 _dot(c,x-r*.34,y-r*.34,r*.265,Color.WHITE)

static func _plate(c):
 _dot(c,46,52,35,Color("e0ac68"),INK,3.6)
 _dot(c,46,49,34,CREAM,INK,3.1)
 _dot(c,46,49,30,WHITE,Color("eab263"),2.7)
 _dot(c,46,49,22,FOAM,TEAL,2.6)
 _dot(c,47,51,19,WHITE)
 _star(c,40,43,9,GOLD)
 _star(c,53,54,6,AQUA)
 _bubble(c,75,28,12)
 _bubble(c,59,18,7)
 _bubble(c,81,48,6)
 _bubble(c,20,69,9)
 _bubble(c,31,78,6)

static func _bear(c):
 var fur=Color("d98b4d")
 var honey=Color("eda862")
 var inner=Color("b46343")
 for s in [-1,1]:
  _dot(c,50+s*21,24,12,fur,INK,3.2)
  _dot(c,50+s*21,24,7,inner)
  _dot(c,50+s*24,58,11,fur,INK,3.2)
 _dot(c,50,64,20,fur,INK,3.6)
 _dot(c,50,66,13,CREAM)
 for s in [-1,1]:
  _dot(c,50+s*19,76,12,honey,INK,3.3)
  _dot(c,50+s*19,77,6.6,Color("f5c299"),inner,1.8)
 _shape(c,[37,48,50,53,63,48,63,62,50,58,37,62],CORAL,INK,2.8)
 _dot(c,50,55,4,GOLD,INK,2.)
 _dot(c,50,35,24,fur,INK,3.6)
 _dot(c,50,33,21,honey)
 c.draw_arc(Vector2(50,35),19,3.75,4.53,9,Color("ffd292"),3.,true)
 for s in [-1,1]:
  _dot(c,50+s*10,33,3.4,INK)
  _dot(c,49+s*10,32,1.1,WHITE)
  _dot(c,50+s*16,41,3.3,Color("f28a68"))
 _dot(c,50,43,10,CREAM)
 _dot(c,50,40,3.8,INK)
 _line(c,[44,46,47,47,50,45,53,47,56,46],INK,2.1)

static func _book(c):
 # Coral board covers beneath a curved spread, with a ribbon bookmark.
 _shape(c,[10,25,27,23,50,31,71,23,90,25,90,77,72,76,54,82,46,82,28,76,10,77],CORAL)
 _shape(c,[14,23,24,19,35,19,44,22,50,26,55,22,66,19,77,19,86,23,86,71,
  76,68,63,68,50,76,37,68,24,68,14,71],CREAM,INK,3.)
 _line(c,[50,27,50,74],Color("cc9455"),2.5)
 _line(c,[54,28,64,23,76,23,82,25],WHITE,2.7)
 _shape(c,[19,29,30,26,44,30,44,57,30,54,19,57],FOAM,INK,0.)
 _dot(c,28,35,5.6,GOLD)
 _shape(c,[19,51,27,42,35,48,41,38,44,42,44,57,29,54,19,57],AQUA,INK,0.)
 _shape(c,[19,52,27,49,38,54,44,53,44,58,29,55,19,58],TEAL,INK,0.)
 _line(c,[20,62,30,60,42,63],Color("d5ab79"),2.4)
 _star(c,68,38,11,CORAL)
 _star(c,78,32,4,GOLD)
 for y in [51,58,65]:_line(c,[57,y,68,y-4,80,y-4],Color("ac7458"),2.7)
 _shape(c,[69,68,78,68,78,86,74,82,69,86],GOLD,INK,2.)

static func _pillow(c):
 _shape(c,[9,36,11,28,17,28,23,31,36,25,54,22,72,23,79,18,85,19,86,26,
  84,33,89,45,90,57,87,64,91,70,90,76,84,77,77,73,64,78,42,80,27,78,
  19,84,13,82,12,75,15,68,11,61,9,50,13,41],CORAL,INK,3.7)
 _shape(c,[14,33,23,37,41,29,61,26,74,28,81,23,78,35,84,46,84,58,80,64,
  84,71,76,67,61,72,43,75,26,72,18,78,21,66,15,57,15,47,19,40],CREAM,Color("d65e55"),1.9)
 _line(c,[19,52,22,43,33,36,54,31,67,31],WHITE,4.)
 _line(c,[25,62,31,67,43,69,62,66,74,61],Color("f3d7ab"),3.1)
 # Stitched crescent.
 _dot(c,48,50,13,GOLD)
 _dot(c,54,45,11,CREAM)
 _star(c,61,42,6,CORAL)
 _star(c,68,53,3.6,GOLD)

static func _clothes(c):
 # Folded edges are round at the left and split at the right.
 for i in range(2):
  var y=72-17*i
  var base=GOLD if i==0 else AQUA
  var seam=Color("ba6b3e") if i==0 else TEAL
  _shape(c,[20,y-9,79,y-9,86,y-6,86,y+5,82,y+10,20,y+10,14,y+7,11,y,14,y-6],base,INK,3.3)
  _line(c,[16,y+1,18,y-3,21,y-4,52,y-4],CREAM,2.6)
  _line(c,[54,y+3,79,y+3,85,y],seam,2.7)
  _line(c,[31,y-6,31,y+7],WHITE,3.1)
 _shape(c,[17,31,31,23,40,19,60,19,69,23,83,31,86,42,82,48,18,48,14,42],CORAL,INK,3.4)
 _shape(c,[38,20,62,20,59,26,54,29,46,29,41,26],CREAM,INK,2.7)
 _line(c,[19,33,30,37,29,46],Color("bf5150"),2.7)
 _line(c,[81,33,70,37,71,46],Color("bf5150"),2.7)
 _line(c,[26,29,35,25],Color("ffc4a2"),3.)
 _star(c,58,38,6.,CREAM)
