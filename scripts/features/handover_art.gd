extends RefCounted

# Draw in a 124 x 86 space shared by the conversation and the clue buttons.
const Pen=preload("res://scripts/features/friend_game.gd")
const INK=Color("303e53")
const PAPER=Color("fff8dd")
const SUN=Color("ffe885")
const GOLD=Color("ffb638")
const CORAL=Color("f76346")
const RED=Color("bd3936")
const WOOD=Color("c88047")
const MINT=Color("69dbca")
const AQUA=Color("86dcf8")
const BLUE=Color("368cca")
const DEEP=Color("245b96")
const NIGHT=Color("334876")
const SHADOW=Color("42234f32")

static func draw(g,id:int,x,y,k=1.0):
 var c=g.ui
 c.draw_set_transform(g.origin+Vector2(x,y),0.,Vector2.ONE*k)
 match id:
  0:_badge(c)
  1:_bento(c)
  2:_ferry(c)
  3:_letter(c)
  4:_counter(c)
  5:_cart(c)
 c.draw_set_transform(Vector2.ZERO)

static func _box(c,x,y,w,h,r,fill,border=INK):
 var points=PackedVector2Array()
 for corner in 4:
  var center=Vector2(x+(w-r if corner in [1,2] else r),y+(h-r if corner>=2 else r))
  for i in 5:points.append(center+Vector2.from_angle((corner-2+i*.25)*PI*.5)*r)
 c.draw_colored_polygon(points,fill)
 if border!=null:
  points.append(points[0])
  c.draw_polyline(points,border,2.3,true)

static func _spark(c,x,y,r):
 Pen._shape(c,[x,y-r,x+2,y-2,x+r,y,x+2,y+2,x,y+r,x-2,y+2,x-r,y,x-2,y-2],SUN)

# The pin on the shift clipboard and the crew's paper boat share a silhouette.
static func _boat(c,x,y,k,gold):
 var dark=WOOD if gold else DEEP
 var light=SUN if gold else AQUA
 var mid=GOLD if gold else BLUE
 Pen._shape(c,[x-31*k,y+6*k,x,y-29*k,x+31*k,y+6*k],light,INK,2)
 Pen._shape(c,[x,y-27*k,x+28*k,y+6*k,x,y+16*k],dark)
 Pen._shape(c,[x-48*k,y-8*k,x,y+6*k,x+48*k,y-8*k,x+29*k,y+19*k,x-29*k,y+19*k],mid,INK,2.4)
 Pen._shape(c,[x-45*k,y-6*k,x,y+7*k,x+28*k,y+18*k,x-28*k,y+18*k],light)
 Pen._line(c,[x-45*k,y-7*k,x+29*k,y+19*k],INK,1.8)
 Pen._line(c,[x-35*k,y,x-28*k,y+10*k],PAPER,2.4)

static func _badge(c):
 Pen._oval(c,0,34,49,5,SHADOW)
 _box(c,-44,-31,66,66,7,WOOD)
 _box(c,-39,-26,56,55,4,PAPER,null)
 _box(c,-26,-36,30,15,5,MINT)
 Pen._line(c,[-20,-28,-2,-28],Color.WHITE,3)
 for y in [-10,3,16]:
  Pen._line(c,[-33,y,-30,y+3,-24,y-4],Color("299883"),3)
  Pen._line(c,[-19,y,-2,y],Color("b5bdbc"),2.6)
 Pen._shape(c,[12,12,6,36,17,31,22,38,29,21,37,35,41,27,51,29,40,7],CORAL,INK,2)
 Pen._dot(c,24,2,27,INK)
 Pen._dot(c,24,2,24.5,GOLD)
 Pen._dot(c,24,1,21,PAPER)
 Pen._dot(c,24,1,19,DEEP)
 _boat(c,24,3,.40,true)
 _spark(c,42,-20,9)
 _spark(c,54,-8,5)

static func _bento(c):
 Pen._oval(c,0,31,49,7,SHADOW)
 for y in [-37,-31]:
  Pen._line(c,[-28,y+4,46,y],INK,4.8)
  Pen._line(c,[-28,y+4,46,y],GOLD,2.6)
  Pen._line(c,[30,y+1,43,y],CORAL,3.4)
 _box(c,-49,-15,98,47,10,RED)
 _box(c,-51,-24,102,46,10,CORAL)
 _box(c,-46,-19,45,36,8,Color.WHITE)
 for v in [[-38,-8],[-35,9],[-27,-12],[-12,8],[-16,11],[-9,-11],[-33,-11]]:
  Pen._line(c,[v[0],v[1],v[0]+3,v[1]-2],Color("e6d7b4"),2.3)
 Pen._dot(c,-24,-1,8,RED)
 Pen._dot(c,-24,-3,6,CORAL)
 Pen._dot(c,-26,-5,2,PAPER)
 _box(c,4,-19,42,36,8,Color("713e37"))
 for x in [13,22,30]:
  Pen._dot(c,x,-10,8,Color("62ad53"))
  Pen._dot(c,x-2,-13,4,Color("b3d458"))
 Pen._dot(c,37,-10,7,CORAL)
 Pen._dot(c,35,-12,2,PAPER)
 for x in [10,21,32]:
  Pen._shape(c,[x,0,x+10,-3,x+12,11,x+2,14,x-2,11],GOLD,Color("ae532b"),1.6)
  Pen._line(c,[x,2,x+8,0],SUN,3.5)
 Pen._line(c,[-37,26,-11,26],CORAL,2.3)

static func _ferry(c):
 Pen._oval(c,2,-3,44,37,NIGHT)
 Pen._dot(c,26,-22,11,SUN)
 Pen._dot(c,22,-26,9,NIGHT)
 _spark(c,-24,-26,5)
 _spark(c,7,-31,4)
 Pen._dot(c,-6,-34,1.7,PAPER)
 Pen._oval(c,0,26,55,10,BLUE)
 _box(c,-14,-26,14,20,3,CORAL)
 Pen._line(c,[-13,-20,-1,-20],PAPER,3)
 _box(c,-24,-14,47,21,4,PAPER)
 for x in [-18,-5,8]:_box(c,x,-10,10,7,2,DEEP,null)
 _box(c,-38,0,73,16,4,Color.WHITE)
 Pen._line(c,[-35,5,33,5],BLUE,4)
 Pen._shape(c,[-48,11,17,11,49,5,39,20,30,26,-36,26],DEEP,INK,2.5)
 Pen._line(c,[-40,16,23,16,42,12],AQUA,3)
 for x in [-27,-15,-3,9]:Pen._dot(c,x,21,2.2,SUN)
 Pen._dot(c,25,9,7,CORAL)
 Pen._dot(c,25,9,3,PAPER)
 for x in [-42,-19,4,27]:
  Pen._line(c,[x,29,x+6,26,x+12,29,x+23,29],MINT,3.8)
 Pen._line(c,[-23,38,4,38],BLUE,3)
 Pen._line(c,[12,37,25,37],MINT,3)

static func _letter(c):
 Pen._oval(c,0,32,48,6,SHADOW)
 Pen._shape(c,[-36,-35,20,-35,36,-19,36,25,-36,25],PAPER,INK,2.4)
 Pen._shape(c,[20,-35,36,-19,20,-19],SUN,INK,2)
 Pen._line(c,[-27,-25,10,-25],Color("97c8d4"),2.5)
 Pen._line(c,[-27,-17,-9,-17],Color("97c8d4"),2.5)
 for x in [18,26]:Pen._dot(c,x,-8,5.5,CORAL)
 Pen._shape(c,[13,-6,31,-6,22,4],CORAL)
 _boat(c,-2,12,1.,false)
 _spark(c,-46,-8,8)
 _spark(c,46,-16,6)

static func _pack(c,x,y):
 _box(c,x,y,32,13,3,CORAL)
 Pen._line(c,[x+2,y+4,x+30,y+4],SUN,2)
 Pen._shape(c,[x+10,y+1,x+22,y+1,x+22,y+12,x+10,y+12],PAPER)
 Pen._dot(c,x+16,y+6.5,3,RED)

static func _six_meals(c,x,y):
 for column in [x,x+34]:
  for i in 3:_pack(c,column,y-i*13)

static func _counter(c):
 Pen._oval(c,0,33,55,6,SHADOW)
 _box(c,-48,15,96,18,3,WOOD)
 Pen._line(c,[-41,25,40,25],GOLD,3)
 _box(c,-54,10,108,10,4,GOLD)
 _box(c,-40,-24,10,26,3,INK)
 _box(c,-52,-33,34,26,5,BLUE)
 _box(c,-48,-29,26,17,3,INK,null)
 Pen._line(c,[-44,-17,-38,-24],MINT,4)
 Pen._line(c,[-35,-17,-29,-24],MINT,3)
 _box(c,-53,-2,36,13,4,MINT)
 Pen._line(c,[-44,4,-27,4],INK,3)
 _six_meals(c,-13,-2)
 _spark(c,20,-34,6)

static func _cart(c):
 Pen._oval(c,2,33,57,7,BLUE)
 _box(c,-56,28,112,8,3,WOOD)
 for x in [-30,1,32]:Pen._line(c,[x,29,x-2,35],INK,2)
 _box(c,46,-3,10,33,4,WOOD)
 Pen._line(c,[46,6,56,6],PAPER,4)
 Pen._line(c,[-55,-28,-43,-28,-34,9],INK,8)
 Pen._line(c,[-55,-28,-43,-28,-34,9],AQUA,3)
 for x in [-19,24]:
  Pen._dot(c,x,20,10,INK)
  Pen._dot(c,x,20,5,AQUA)
  Pen._dot(c,x,20,2,DEEP)
 _six_meals(c,-30,-6)
 _box(c,-40,7,82,9,4,BLUE)
 Pen._line(c,[-33,10,14,10],AQUA,2)
