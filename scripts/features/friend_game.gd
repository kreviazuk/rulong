extends RefCounted

const Cases=preload("res://scripts/features/friend_cases.gd")
const Canvas=preload("res://scripts/features/friend_canvas.gd")
const ROWS=[
 [["Main","Main"],["Drink","Drink"]],
 [["Flowers","Flowers"],["Ribbon","Ribbon"]],
 [["Painting","Painting"],["Frame","Frame"]]
]
const FINISH=["Eat together","Tie bouquet","Frame it"]
const ACCENT=[Color("a2442c"),Color("2d7164"),Color("3c5682")]
const PASTEL=[Color("ffdfbe"),Color("ccefdc"),Color("dce8ff")]
const IVORY=Color("fff9e8")
const INK=Color("673e34")
const SHADE=Color("83442234")
const RIBBONS=[Color("4287d1"),Color("ea4659"),Color("eda123")]
const FRAMES=[Color("30333b"),Color("ae663d"),Color("ecad35")]

var kind:int
var goal:Array
var picked=[-1,-1]
var clean=true
var warning=""
var finished=false
var painted=false

func _init(place:int,index:int,task={}):
 kind=place
 if task.is_empty():task=Cases.get_case(place,index)
 goal=task.get("goal",[])
 painted=task.has("palette")

static func option(kind,row,i,painted):
 return Cases.PAINTINGS[i] if row==0 and painted else Cases.OPTIONS[kind][row][i]

func command(op:String)->bool:
 if finished or goal.is_empty():return false
 if op=="submit":
  if -1 in picked:
   warning="Choose from %s first."%ROWS[kind][picked.find(-1)][1]
  elif picked==goal:
   warning=""
   finished=true
  else:
   clean=false
   var a=picked[0]==goal[0]
   var b=picked[1]==goal[1]
   if not a and not b:warning="Listen for the two things your friend wants."
   else:warning="%s is right. Check %s."%[ROWS[kind][0 if a else 1][1],ROWS[kind][1 if a else 0][1]]
  return finished
 var parts=op.split(":")
 if parts.size()==3 and parts[0]=="pick" and parts[1] in ["0","1"] and parts[2] in ["0","1","2"]:
  picked[int(parts[1])]=int(parts[2])
  warning=""
 return false

func draw(g,cn,prefix):
 if goal.is_empty():return
 var ink=ACCENT[kind]
 var tint=PASTEL[kind]
 for row in 2:
  var y=68+row*153
  var heading=ROWS[kind][row]
  g.card(g.rect(382,y,28,26),ink,10,0)
  g.txt(str(row+1),396,y+12,17,g.WHITE,1)
  g.txt(heading[1]+"    /    "+heading[0],421,y+12,17,g.INK)
  if picked[row]>=0:
   g.txt(option(kind,row,picked[row],painted)[1 if cn else 0],901,y+12,16,ink,2,237)
  for i in 3:
   var x=382+i*178
   var chosen=picked[row]==i
   var box=g.rect(x,y+32,167,112)
   g.card(box,tint if chosen else g.PAPER,15,2,ink if chosen else g.PALE,3 if chosen else 1)
   if painted and row==0:Canvas.paint(g,x+22,y+37,i,.238)
   else:_icon(g,kind,row,i,x+83,y+(68 if cn else 73),.52 if cn else .61)
   if chosen:
    var p=g.origin+Vector2(x+147,y+52)
    g.ui.draw_circle(p,12,ink,true,-1,true)
    g.ui.draw_polyline(PackedVector2Array([p+Vector2(-6,0),p+Vector2(-2,4),p+Vector2(6,-5)]),g.WHITE,2.6,true)
   var pair=option(kind,row,i,painted)
   g.txt(pair[0],x+83,y+(111 if cn else 123),17,g.INK,1,151)
   if cn:g.txt(pair[1],x+83,y+131,15,ink,1,151)
   g.hit(box,prefix+"pick:%d:%d"%[row,i])
 var ready=-1 not in picked
 var hint="Pick one from each row and show your friend."
 var tx=388
 if ready:
  g.card(g.rect(382,377,100,63),g.PAPER,13,0)
  art(g,kind,picked[0],picked[1],432,408,.47,painted)
  tx=491
  hint="Check your choices before you confirm."
 elif picked!=[-1,-1]:
  hint="Still need %s. Which one?"%ROWS[kind][picked.find(-1)][1]
 g.txt(hint if warning=="" else warning,tx,408,17,g.SLATE if warning=="" else g.CORAL,0,706-tx)
 g.button(718,378,187,60,FINISH[kind],prefix+"submit",g.TEAL if ready else g.PALE,"",19)

# Illustration coordinates are centred on the item. The same drawings are used
# at card size, in the live preview and in the album's 200 x 125 space.
static func _icon(g,place,row,i,x,y,k):
 var c=g.ui
 var o=g.origin+Vector2(x,y)
 c.draw_set_transform(o,0,Vector2.ONE*k)
 match place:
  0:
   if row==0:_plate(c,i)
   else:_glass(c,i)
  1:
   if row==0:_bouquet(c,o,k,i,-1)
   else:_bow(c,i)
  2:
   if row==0:_landscape(c,i)
   else:_frame(c,i)
 c.draw_set_transform(Vector2.ZERO)

static func art(g,kind,a,b,x,y,k,painted=false):
 if a not in range(3) or b not in range(3) or k<=0:return
 var c=g.ui
 var o=g.origin+Vector2(x,y)
 c.draw_set_transform(o,0,Vector2.ONE*k)
 match kind:
  0:
   _oval(c,0,39,98,20,Color("dfab814d"))
   c.draw_set_transform(o+Vector2(53,-7)*k,0,Vector2.ONE*k)
   _glass(c,b)
   c.draw_set_transform(o+Vector2(-32,7)*k,0,Vector2.ONE*k)
   _plate(c,a)
  1:_bouquet(c,o,k,a,b)
  2:
   _frame(c,b)
   if painted:Canvas.paint(g,x-70*k,y-35*k,a,k*140./516.)
   else:_landscape(c,a)
 c.draw_set_transform(Vector2.ZERO)

static func _points(coords):
 var p=PackedVector2Array()
 for i in range(0,coords.size(),2):p.append(Vector2(coords[i],coords[i+1]))
 return p

static func _shape(c,coords,fill,stroke=null,width=2.5):
 var p=_points(coords)
 c.draw_colored_polygon(p,fill)
 if stroke!=null:
  p.append(p[0])
  c.draw_polyline(p,stroke,width,true)

static func _line(c,coords,color,width=2.5):
 c.draw_polyline(_points(coords),color,width,true)

static func _dot(c,x,y,r,color):
 c.draw_circle(Vector2(x,y),r,color,true,-1,true)

static func _oval(c,x,y,rx,ry,color):
 var p=PackedVector2Array()
 for i in 32:p.append(Vector2(x,y)+Vector2.from_angle(i*TAU/32.)*Vector2(rx,ry))
 c.draw_colored_polygon(p,color)

static func _plate(c,i):
 _oval(c,0,35,64,18,SHADE)
 _oval(c,0,22,64,26,Color("b07858"))
 _oval(c,0,17,64,26,IVORY)
 _oval(c,0,17,56,21,Color("7cbcbc"))
 _oval(c,0,17,53,18,Color("f6e6c6"))
 match i:
  0:
   _oval(c,0,16,43,17,INK)
   _oval(c,0,14,40,15,Color("ea8835"))
   _oval(c,0,5,46,16,Color("602f25"))
   _oval(c,0,2,43,14,Color("934229"))
   _shape(c,[-42,-3,32,-6,39,4,22,16,5,7,-24,11],Color("ffcd3c"),INK)
   _oval(c,0,-6,44,13,Color("d33c2b"))
   for j in 6:_dot(c,j*15-37,-9+(j%2)*2,10,Color("65a13d"))
   _shape(c,[-43,-12,-42,-21,-35,-34,-21,-42,-5,-46,14,-45,30,-38,40,-27,44,-14,35,-9,18,-6,-12,-5,-32,-8],Color("ea8632"),INK,3)
   _oval(c,-4,-27,32,15,Color("ffb953"))
   for p in [[-30,-24],[-17,-33],[-6,-20],[3,-36],[13,-25],[25,-18]]:
    _line(c,[p[0],p[1],p[0]+5,p[1]-3],IVORY,3)
  1:
   _oval(c,0,1,53,36,INK)
   _oval(c,0,-3,52,35,Color("ca622a"))
   _oval(c,0,-6,51,34,Color("ffad48"))
   _oval(c,0,-6,44,28,Color("cc4630"))
   _oval(c,0,-6,41,25,Color("ffe177"))
   for x in [-26,26]:_line(c,[-x,-31,x,19],Color("e18736"),2)
   _line(c,[-43,-6,43,-6],Color("e18736"),2)
   for p in [[0,-21],[-24,-15],[24,-15],[25,4],[-22,4],[0,11]]:
    _oval(c,p[0],p[1],8,6,Color("c8392b"))
    _dot(c,p[0]-2,p[1]-2,2,Color("ff8a57"))
   for p in [[-12,-11],[12,-3],[-9,8]]:_oval(c,p[0],p[1],5,3,Color("66983e"))
  2:
   _shape(c,[-56,3,-50,-10,24,-36,39,-36,48,-30,53,-17,52,-6,44,4,-26,29,-44,27,-54,18],Color("f5a447"),INK,3)
   _line(c,[-47,-6,27,-31,39,-30],Color("ffe08b"),5)
   for pass_i in 2:
    var col=INK if pass_i==0 else Color("d94830")
    var r=13 if pass_i==0 else 10
    _line(c,[-45,9,44,-22],col,2*r)
    _dot(c,-45,9,r,col)
    _dot(c,44,-22,r,col)
   _line(c,[-48,12,-42,2,-31,8,-22,-5,-12,1,-4,-11,9,-5,16,-18,28,-12,37,-25,44,-21],Color("ffe249"),5)
   _shape(c,[-47,22,-43,15,-26,12,48,-14,55,-11,55,-1,49,6,-27,32,-39,30],Color("ffbd5f"),INK)
   _line(c,[-39,21,-25,19,39,-4],Color("ffe29f"),4)

static func _glass(c,i):
 var liquid=[Color("703122"),Color("f48296"),Color("ffd544")][i]
 var rim=Color("47636b")
 _oval(c,0,45,35,8,SHADE)
 _line(c,[3,-6,17,-47,31,-52],rim,7)
 _line(c,[3,-6,17,-47,31,-52],Color("52c3bc"),4)
 _shape(c,[-28,-29,28,-29,20,41,15,45,-15,45,-20,41],Color("d7f6f2"),rim,3)
 _shape(c,[-24,-22,24,-22,17,38,-17,38],liquid)
 _oval(c,0,-22,24,5,liquid.lightened(.25))
 _oval(c,0,37,17,4,liquid.darkened(.1))
 if i==1:
  for p in [[-16,-26,11],[0,-29,14],[16,-26,10],[-6,-38,9],[8,-36,8]]:
   _dot(c,p[0],p[1],p[2],IVORY)
  _line(c,[-2,-45,-8,-52,-15,-54],Color("498751"),3)
  _dot(c,-1,-44,8,Color("c62746"))
  _dot(c,-4,-47,2,Color("ffb6b3"))
  _line(c,[-15,-7,-5,-2,6,-7,15,-4],Color("ffdece"),4)
 else:
  for p in [[-10,-13],[11,-8],[-4,6]]:
   var x=p[0]
   var y=p[1]
   _shape(c,[x-8,y-4,x+4,y-8,x+8,y+4,x-4,y+8],Color("ffffff66"),Color("ffffffe0"),1.5)
  for p in [[9,12],[-3,22],[8,30]]:_dot(c,p[0],p[1],2,IVORY)
  if i==2:
   _dot(c,-22,-26,17,Color("e89014"))
   _dot(c,-22,-26,14,Color("ffe669"))
   for j in 3:
    var d=Vector2.from_angle(j*PI/3.)*13
    _line(c,[-22-d.x,-26-d.y,-22+d.x,-26+d.y],IVORY,2)
 _line(c,[-18,-9,-14,28],Color("ffffff99"),3)

static func _bouquet(c,o,k,a,b):
 var leaf=Color("448563")
 _oval(c,0,54,37,6,SHADE)
 _shape(c,[-54,-7,-28,-35,0,-43,36,-31,54,-8,8,44,-11,39],Color("ecc48d"),Color("a06e47"))
 for d in [-1,1]:
  _shape(c,[d*7,28,d*37,5,d*61,-1,d*55,9,d*31,19],leaf)
  _shape(c,[d*23,4,d*43,-24,d*63,-33,d*58,-17,d*45,-5],Color("73ae60"))
  _shape(c,[d*16,-6,d*15,-37,d*32,-53,d*33,-36],leaf)
  _line(c,[0,20,d*53,-14],Color("365f4d"),3)
  for p in [[55,-17],[49,-9],[59,-10]]:_dot(c,d*p[0],p[1],4,Color("ff9e7a"))
 for p in [Vector2(0,-34),Vector2(-25,-11),Vector2(25,-11)]:
  c.draw_set_transform(o+p*k,p.x*.016,Vector2.ONE*k)
  _flower(c,a)
 c.draw_set_transform(o,0,Vector2.ONE*k)
 _shape(c,[-48,4,-22,8,18,33,10,56,-9,51],Color("fff0cf"),Color("b87a4b"))
 _shape(c,[-16,28,20,10,46,6,8,54,-13,57,-7,42],Color("e8b678"),Color("ac7347"))
 _line(c,[-9,31,23,15],IVORY,3)
 if b>=0:
  c.draw_set_transform(o+Vector2(0,34)*k,0,Vector2.ONE*k*.5)
  _bow(c,b)
 else:_line(c,[-15,34,13,37],Color("9d6d43"),4)

static func _flower(c,a):
 if a==0:
  _shape(c,[-19,-18,-9,-11,0,-22,9,-11,19,-18,18,1,13,13,3,20,-6,19,-16,10,-19,1],Color("f797aa"),Color("ac365d"))
  _shape(c,[-17,-11,-3,-4,8,6,10,14,1,19,-8,16,-15,7],Color("e7486b"))
  _shape(c,[17,-12,14,7,6,16,-3,18,-8,13,0,1],Color("f3688c"))
  _line(c,[-13,-5,-11,3,-7,8],Color("ffd5d5"),3)
  return
 var daisy=a==1
 var count=10 if daisy else 13
 var edge=Color("c58d4a") if daisy else Color("d27a16")
 for i in count:
  var d=Vector2.from_angle(i*TAU/count)
  var p=d*14.
  _dot(c,p.x,p.y,7 if daisy else 6,edge)
 for i in count:
  var d=Vector2.from_angle(i*TAU/count)
  var color=IVORY if daisy else Color("ffd22f")
  _line(c,[d.x*5,d.y*5,d.x*14,d.y*14],color,10)
  _dot(c,d.x*14,d.y*14,5,color)
 _dot(c,0,0,9 if daisy else 12,Color("e58b1b") if daisy else Color("6d382a"))
 if daisy:_dot(c,-1,-1,6,Color("ffd73f"))
 else:
  for i in 7:
   var p=Vector2.from_angle(i*TAU/7.)*7
   _dot(c,p.x,p.y,1.8,Color("c3803c"))

static func _bow(c,i):
 var fabric=RIBBONS[i]
 var seam=fabric.darkened(.37)
 var sheen=fabric.lightened(.45)
 for d in [-1,1]:
  _shape(c,[0,-6,d*15,-4,d*25,21,d*43,34,d*25,36,d*19,49,d*7,28],fabric,seam,3)
  _line(c,[d*9,8,d*14,23,d*21,34],sheen,3)
  _shape(c,[0,-9,d*24,-29,d*44,-35,d*53,-30,d*57,-13,d*51,3,d*40,9,d*17,5,d*4,0],fabric,seam,3)
  _shape(c,[d*5,-7,d*35,-10,d*49,-4,d*40,4,d*19,2],seam)
  _line(c,[d*18,-18,d*34,-26,d*43,-27],sheen,4)
 _shape(c,[-12,-16,-7,-19,7,-19,12,-15,10,4,5,8,-6,8,-11,4],fabric,seam,3)
 _line(c,[-6,-12,5,-13],sheen,4)

static func _frame(c,i):
 var rail=FRAMES[i]
 var dark=rail.darkened(.44)
 var light=rail.lightened(.37)
 c.draw_rect(Rect2(-90,-58,180,116),dark)
 c.draw_rect(Rect2(-88,-56,176,112),rail)
 _line(c,[-86,54,-86,-54,86,-54],light,3)
 _line(c,[-84,53,85,53,85,-52],dark,3)
 for sx in [-1,1]:
  for sy in [-1,1]:
   _line(c,[sx*89,sy*57,sx*75,sy*45],dark,2)
   if i==2:_dot(c,sx*81,sy*51,3,IVORY)
 if i==1:
  for d in [-1,1]:
   _line(c,[-68,d*49,-37,d*51,2,d*49,42,d*51,68,d*48],Color("81452b"),2)
 c.draw_rect(Rect2(-78,-47,156,94),dark)
 c.draw_rect(Rect2(-75,-45,150,90),IVORY)
 c.draw_rect(Rect2(-70,-41,140,82),Color("e9dec9"))

static func _landscape(c,i):
 var sky=[Color("76c9e5"),Color("ffa788"),Color("8c9fd4")][i]
 c.draw_rect(Rect2(-70,-41,140,82),sky)
 _dot(c,-39,-18,14,Color("ffe295") if i!=2 else IVORY)
 _line(c,[-58,-10,-24,-10],Color("fff7d4a0"),4)
 if i==2:
  _shape(c,[-70,11,-46,-3,-26,8,9,-37,32,-4,47,-19,70,9,70,41,-70,41],Color("50609d"))
  _shape(c,[9,-37,20,15,52,23,28,-10],Color("35437b"))
  _shape(c,[-14,-7,9,-37,29,-8,15,-15,10,-6,1,-16],IVORY)
  _shape(c,[34,-6,47,-19,63,0,48,-7,44,-3,41,-8],IVORY)
  _shape(c,[-70,2,-39,10,-6,29,32,21,70,6,70,41,-70,41],Color("c7e0f9"))
  _shape(c,[-70,24,-8,34,49,23,70,25,70,41,-70,41],IVORY)
  for p in [[-56,13],[-40,19],[-30,27],[55,22]]:
   var x=p[0]
   var y=p[1]
   _shape(c,[x,y-23,x+8,y-5,x+5,y-5,x+11,y+6,x-11,y+6,x-5,y-5,x-8,y-5],Color("224e60"))
 else:
  var sunset=i==1
  _shape(c,[-70,-4,-54,1,-32,11,15,9,46,-2,70,-10,70,19,-70,19],Color("b27180") if sunset else Color("6a9e9e"))
  c.draw_rect(Rect2(-70,11,140,30),Color("756c94") if sunset else Color("2797af"))
  for j in 4:
   var w=15-j*3
   _line(c,[-39-w,16+j*6,-39+w,16+j*6],Color("ffda93") if sunset else Color("97e0e4"),3)
  _line(c,[35,32,59,32],Color("fff9e4a1"),3)
  if sunset:
   _shape(c,[0,21,13,8,43,6,70,-3,70,24],Color("4e4c6b"))
   _shape(c,[15,12,21,-21,34,-21,40,12],IVORY,Color("603a4c"))
   _shape(c,[17,4,18,-6,37,-6,39,4],Color("e73d36"))
   c.draw_rect(Rect2(19,-28,17,12),Color("653444"))
   c.draw_rect(Rect2(22,-25,11,7),Color("ffef91"))
   _shape(c,[13,-27,28,-38,42,-27],Color("c93233"))
   _line(c,[14,-16,41,-16],Color("a43137"),5)
   _line(c,[-5,-10,1,-14,7,-10],Color("713f50"),2)
  else:
   _line(c,[8,-32,8,18],Color("704236"),3)
   _shape(c,[10,-32,28,-27,10,-22],Color("ef5945"))
   _shape(c,[4,-23,4,12,-21,12],IVORY)
   _shape(c,[12,-19,29,1,34,12,12,12],Color("ffffff"))
   _shape(c,[-26,16,40,16,31,27,-14,27],Color("de5244"),Color("723c3b"))
   _line(c,[-17,28,35,28],IVORY,3)
 c.draw_rect(Rect2(-70,-41,140,82),Color("462c3655"),false,2)
