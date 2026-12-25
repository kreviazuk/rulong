extends RefCounted

# Miniatures on the same scale on the letter and in the keepsake album.
const Pen=preload("res://scripts/features/friend_game.gd")
const INK=Color("513346")
const IVORY=Color("fff9e5")
const GOLD=Color("ffbf36")
const SUN=Color("ffe776")
const RED=Color("e9594c")
const PINK=Color("ffa39a")
const SEA=Color("348599")
const SKY=Color("8dd6ee")
const LEAF=Color("409066")
const LIME=Color("b7d659")
const MINT=Color("b4e8c6")
const WOOD=Color("bd6639")
const BUN=Color("f9b965")
const BLUE=Color("435b93")

static func poly(c,p,color):
 Pen._shape(c,p,color,INK,2.2)

static func line(c,p,color=INK,w=2.5):
 Pen._line(c,p,color,w)

static func oval(c,x,y,rx,ry,color):
 Pen._oval(c,x,y,rx+2,ry+2,INK)
 Pen._oval(c,x,y,rx,ry,color)

static func dot(c,x,y,r,color):
 Pen._dot(c,x,y,r,color)

static func flower(c,x,y,r,petal,center):
 for i in 8:
  var p=Vector2(x,y)+Vector2.from_angle(i*PI/4)*r*.62
  dot(c,p.x,p.y,r*.39,petal)
 dot(c,x,y,r*.45,center)

static func envelope(c,color,flap):
 poly(c,[-36,-23,36,-23,36,24,-36,24],color)
 line(c,[-36,24,0,-6,36,24],INK,1.6)
 poly(c,[-36,-23,36,-23,0,5],flap)

static func letter(g,x,y,k,unread):
 var c=g.ui
 c.draw_set_transform(g.origin+Vector2(x,y),-.14,Vector2.ONE*k)
 Pen._oval(c,0,28,38,6,Color("3a1b4033"))
 envelope(c,BUN if unread else SKY,IVORY)
 oval(c,0,3,10,10,RED if unread else SEA)
 flower(c,0,3,7,IVORY,GOLD)
 if unread:
  for i in 3:
   var p=Vector2(14,-26)
   var d=Vector2.from_angle(-2+i*.62)
   c.draw_line(p+d*6,p+d*15,GOLD,4,true)
 c.draw_set_transform(Vector2.ZERO)

static func landscape(c,poster):
 if poster:
  poly(c,[-29,-39,29,-39,29,39,-29,39],IVORY)
  line(c,[-23,-32,23,-32],RED,4)
  line(c,[-22,29,9,29],BLUE,3)
  dot(c,19,28,6,RED)
 else:poly(c,[-35,-29,35,-29,35,29,-35,29],WOOD)
 poly(c,[-24,-22,24,-22,24,21,-24,21],PINK if poster else SKY)
 dot(c,11,-10,8,SUN)
 Pen._shape(c,[-23,5,-7,-11,23,7,23,20,-23,20],SEA)
 Pen._shape(c,[-23,12,23,-1,23,20,-23,20],LEAF)
 Pen._shape(c,[-12,20,8,4,1,15,6,20],IVORY)

static func stamp(c,leaf):
 oval(c,0,-20,16,15,LEAF if leaf else RED)
 poly(c,[-9,-12,9,-12,16,6,-16,6],BUN)
 poly(c,[-27,4,27,4,27,31,-27,31],IVORY)
 if leaf:
  poly(c,[-12,23,-10,14,-5,10,11,11,8,21,2,25],LEAF)
  line(c,[-12,24,4,15],MINT)
 else:
  for x in [-17,-6,5,16]:line(c,[x,11,x,23],RED,5)

static func jar(c):
 poly(c,[-14,-9,14,-9,14,-1,20,5,20,31,15,36,-15,36,-20,31,-20,5,-14,-1],SKY)
 line(c,[-15,-7,15,-7],IVORY,3)
 line(c,[-14,7,-14,20],IVORY,4)

static func shell(c,x,y):
 poly(c,[x-8,y-2,x-6,y-6,x,y-8,x+6,y-6,x+8,y-2,x+3,y+6,x-3,y+6],PINK)
 for d in [-1,1]:line(c,[x+3*d,y-5,x,y+4],IVORY,1.6)

static func draw(g,id,choice,x,y,k):
 var c=g.ui
 var b=choice==1
 c.draw_set_transform(g.origin+Vector2(x,y),-.09,Vector2.ONE*k)
 Pen._oval(c,0,36,32,5,Color("8951282d"))
 match int(id):
  1:
   if b:stamp(c,true)
   else:
    poly(c,[-24,-18,-9,-32,9,-32,24,-18,24,35,-24,35],SEA)
    oval(c,0,-21,4,4,GOLD)
    line(c,[0,-21,13,-39,21,-33],WOOD,3)
    flower(c,0,8,19,IVORY,GOLD)
  2:
   if b:
    poly(c,[-22,-31,22,-31,27,34,-27,34],BUN)
    line(c,[-21,-22,21,-22])
   else:
    line(c,[0,9,0,-28],LEAF,5)
    poly(c,[-26,3,26,3,20,34,-20,34],RED)
    line(c,[-23,12,23,12],IVORY,4)
   var dy=17 if b else -3
   for d in [-1,1]:
    poly(c,[0,dy,1*d,dy-12,9*d,dy-19,21*d,dy-21,18*d,dy-8,12*d,dy-3],LEAF if d==1 else LIME)
    line(c,[0,dy,13*d,dy-13],INK,1.7)
  3:
   if b:
    for d in [-1,1]:
     oval(c,d*11,-15,8,23,RED)
     Pen._oval(c,d*11,-15,4,16,PINK)
    oval(c,0,10,29,23,IVORY)
    for d in [-1,1]:
     dot(c,d*12,7,3,INK)
     dot(c,d*19,14,4,PINK)
    dot(c,0,12,3,RED)
    line(c,[-5,19,0,16,5,19])
   else:
    oval(c,0,13,29,19,LIME)
    oval(c,14,-14,16,16,LIME)
    line(c,[11,-29,7,-38],WOOD,4)
    dot(c,18,-16,3,INK)
    poly(c,[26,-11,39,-7,27,-3],GOLD)
    oval(c,-6,12,14,8,SUN)
  4,14:
   if b and id==4:envelope(c,SEA,SKY)
   elif b:
    poly(c,[-36,14,15,-23,27,-6,-27,27],BUN)
    poly(c,[-9,-9,23,-32,39,-8,5,12],SEA)
    line(c,[14,-24,28,-4],SUN,5)
    oval(c,31,-20,7,14,SKY)
   else:
    poly(c,[-37,-29,37,-29,37,29,-37,29],IVORY)
    Pen._shape(c,[-32,-24,32,-24,32,24,-32,24],SKY)
    dot(c,18,-12,9,SUN)
    line(c,[-32,18,32,18],SEA,11)
    if id==4:
     poly(c,[-21,18,-15,-15,-5,-15,1,18],IVORY)
     line(c,[-18,3,-3,3],RED,6)
     poly(c,[-20,-11,-10,-22,0,-11],RED)
    else:
     line(c,[-26,-8,-8,-4,1,5,11,-4,25,-7],IVORY,7)
     line(c,[-26,-8,-8,-4,1,5,11,-4,25,-7])
  5:
   if b:
    oval(c,1,19,35,11,BUN)
    oval(c,24,4,12,15,BUN)
    oval(c,-10,-5,22,22,GOLD)
    line(c,[-23,2,-21,-13,-11,-18,-1,-12,1,1,-10,6,-15,-3,-10,-8],WOOD,4)
    dot(c,28,2,2.5,INK)
   else:
    for x1 in [-18,11]:oval(c,x1,19,8,10,BUN)
    oval(c,24,2,13,12,BUN)
    oval(c,-6,-1,25,21,BUN)
    for xx in [-15,0]:line(c,[xx,-18,xx+3,17],WOOD,3)
    for yy in [-8,6]:line(c,[-27,yy,15,yy],WOOD,3)
    dot(c,28,0,2.5,INK)
  6:
   if b:
    var pts=[]
    for i in 10:
     var v=Vector2.from_angle(-PI/2+i*PI/5)*(38 if i%2==0 else 18)
     pts.append_array([v.x,v.y])
    poly(c,pts,GOLD)
    for d in [-1,1]:dot(c,d*8,-1,3,INK)
    line(c,[-6,6,0,9,6,6])
   else:
    oval(c,-3,-27,10,10,BLUE)
    poly(c,[-28,-24,25,-24,25,30,-28,30],BLUE)
    dot(c,20,3,10,IVORY)
    dot(c,-6,3,17,SUN)
    dot(c,2,-2,14,BLUE)
  7:
   if b:
    for d in [-1,1]:
     poly(c,[0,0,16*d,32,20*d,22,32*d,27,9*d,-6],RED)
     poly(c,[0,-3,28*d,-27,35*d,-4,29*d,14,0,4],RED)
     line(c,[9*d,-4,23*d,-10],PINK,4)
    oval(c,0,-3,9,10,PINK)
   else:
    poly(c,[-22,34,-22,-18,7,-18,27,6,23,12,9,9,11,34],MINT)
    for yy in [16,27]:line(c,[-21,yy,9,yy],RED,5)
    oval(c,1,-12,27,13,SEA)
    for xx in [-7,10]:
     oval(c,xx,-23,7,9,IVORY)
     dot(c,xx+2,-23,3,INK)
  8:
   if b:
    line(c,[0,-38,0,34])
    poly(c,[-22,0,-18,-20,0,-29,18,-20,22,0],SKY)
    line(c,[-17,-6,17,-6],IVORY,4)
    dot(c,0,5,5,GOLD)
    poly(c,[-5,14,5,14,5,36,-5,36],RED)
   else:
    poly(c,[5,10,35,-3,39,7,18,16],INK)
    oval(c,0,17,27,10,SEA)
    oval(c,-2,-4,25,23,GOLD)
    line(c,[-19,-8,-15,-15,-7,-19],IVORY,5)
    dot(c,-1,-5,5,WOOD)
  9:
   if b:poly(c,[-30,-31,30,-31,30,31,-30,31],IVORY)
   else:
    oval(c,0,0,32,32,GOLD)
    oval(c,0,0,26,26,SUN)
   poly(c,[-20,-12,0,0,-20,12],SEA if b else WOOD)
   if not b:
    oval(c,7,0,14,10,BUN)
    dot(c,13,-2,2,INK)
   else:line(c,[0,0,17,0],SEA,8)
  10:
   if b:
    poly(c,[-17,-30,17,-30,17,36,0,25,-17,36],RED)
    line(c,[0,-27,4,-39],WOOD,3)
    for d in [-1,1]:
     Pen._oval(c,6*d,10*d,5,7,IVORY)
     dot(c,6*d,10*d-10,3,IVORY)
   else:
    line(c,[-21,26,11,-11],INK,13)
    line(c,[-21,26,11,-11],GOLD,8)
    oval(c,15,-16,16,16,GOLD)
    oval(c,15,-16,8,8,IVORY)
    for i in 2:line(c,[-21+9*i,24-10*i,-11+9*i,33-10*i],GOLD,8)
  11:
   if b:
    for i in 10:
     var pos=Vector2.from_angle(i*TAU/10)*26
     dot(c,pos.x,pos.y,12,LEAF)
     flower(c,pos.x,pos.y,10,GOLD,WOOD)
   else:
    jar(c)
    line(c,[0,25,0,-14],LEAF,4)
    flower(c,0,-17,22,GOLD,WOOD)
  12,19:
   if id==12 and b:
    poly(c,[-22,-26,23,-26,35,25,-35,25],IVORY)
    line(c,[-9,-9,-6,-16,4,-16,9,-11,9,-6,0,1,0,6],RED,5)
    dot(c,0,14,3,RED)
   else:
    line(c,[-10,33,5,-7],INK,13)
    line(c,[-10,33,5,-7],BUN,8)
    oval(c,8,-16,16,20,RED if b else WOOD)
    if b:
     line(c,[-7,-14,23,-14],GOLD,8)
     for xx in [-2,8,18]:dot(c,xx,-14,2,INK)
    else:
     Pen._oval(c,8,-15,11,14,BUN)
     if id==19:
      for xx in [-28,-18]:
       dot(c,xx,-5,5,SEA)
       line(c,[xx+4,-5,xx+4,-23],SEA,3)
      line(c,[-24,-23,-14,-23],SEA,4)
  13:
   if b:
    poly(c,[-35,-19,-12,-29,12,-19,35,-29,35,20,12,30,-12,20,-35,30],MINT)
    for xx in [-12,12]:line(c,[xx,-19,xx,20],LEAF,2)
    line(c,[-30,15,0,-7,13,6,26,-13],SEA,4)
    dot(c,26,-13,6,RED)
   else:
    envelope(c,BUN,IVORY)
    line(c,[0,-15,0,18],WOOD,4)
    poly(c,[-16,-14,12,-14,19,-7,12,0,-16,0],LEAF)
  15:
   if b:stamp(c,false)
   else:
    poly(c,[-36,-22,36,-22,36,22,-36,22],IVORY)
    line(c,[-34,-15,34,-15],RED,8)
    line(c,[13,-11,13,21],WOOD,2)
    line(c,[-29,11,-21,-2,-17,6,-3,0,5,4],BLUE,2)
    dot(c,24,5,7,SEA)
  17:
   if b:
    landscape(c,false)
    for xx in [-28,-9,10,29]:shell(c,xx,25)
   else:
    jar(c)
    poly(c,[-11,-10,-14,-24,14,-24,11,-10],BUN)
    for pos in [[-8,21],[7,25],[6,9]]:shell(c,pos[0],pos[1])
  18:
   if b:
    oval(c,0,4,34,19,SEA)
    oval(c,0,-4,34,19,RED)
    oval(c,0,-4,23,10,IVORY)
    for xx in [-12,0,12]:dot(c,xx,11,3,GOLD)
   else:
    line(c,[-23,-35,-23,34],WOOD,6)
    poly(c,[-23,-30,29,-30,29,6,-23,6],IVORY)
    for i in 12:
     if (i%4+i/4)%2==0:c.draw_rect(Rect2(-22+13*(i%4),-29+12*(i/4),12,11),INK)
    dot(c,-23,-35,5,GOLD)
  20:landscape(c,b)
 c.draw_set_transform(Vector2.ZERO)
