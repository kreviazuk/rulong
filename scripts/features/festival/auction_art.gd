extends RefCounted

const Tickets=preload("res://scripts/features/festival/tickets.gd")
const GOLD="ffcb57"
const PARCHMENT="ffedcd"
const INK="312e40"
static func shelf(j):
 return Rect2(15+j%4*181,62+j/4*123,175,118)
static func crate(p):
 return Rect2(p.x-89,p.y-76,178,134)

static func warehouse(h,f):
 h.box(0,0,741,284,"70554a")
 h.box(0,268,741,119,"b27a51")
 for i in 30:
  var x=i*25
  h.line(x,0,x,267,"533a3a",2)
  h.line(x,269,x+(x-370)*.12,388,"804837",2)
 h.box(0,19,741,25,"483646")
 h.box(0,235,741,16,"493743")
 h.box(9,4,227,45,INK,10)
 h.text(f.SITES[f.site]+"  ·  Entire lot",122,26,18,PARCHMENT)
 for j in 3:
  var lx=272+j*183
  h.poly([Vector2(lx-15,54),Vector2(lx+15,54),Vector2(lx+120,330),Vector2(lx-120,330)],"ffc65422")
  h.dot(lx,50,13,"ffea99")
  h.line(lx,20,lx,48,INK,6)
  h.box(lx-25,44,50,9,"233445",4)
 for i in 5:
  var x=f.BOXES[i].x
  var y=f.BOXES[i].y
  h.oval(x,y+38,88,13,"2f202947")
  var open=i==f.seen if f.mode=="bid" else f.opened(h,i)
  if open:
   h.box(x-83,y-72,166,127,"473442",14)
   h.box(x-79,y-68,158,118,"755448",12)
   var thing=f.ids[i]
   h.oval(x,y-22,64,44,"fff4b51c")
   item(h,thing,x,y-22)
   h.box(x-83,y+17,166,38,INK,10)
   h.text(f.NAMES[thing]+"  %d"%f.VALUES[thing],x,y+36,17,GOLD,153)
   continue
  var k=f.kinds[i]
  var base=["bf7942","a85b36","71413a"][k]
  var trim=["edbc73","d38e4f","d29950"][k]
  h.box(x-77,y-47,154,92,"67382e",5)
  h.box(x-75,y-45,150,83,base,5)
  for j in 4:h.line(x-75+j*39,y-45,x-75+j*39,y+38,"512d314b",3)
  for dy in [-51,24]:h.box(x-82,y+dy,164,18,trim,4)
  for dx in [-68,56]:
   h.box(x+dx,y-48,11,85,trim,3)
   for dy in [-42,33]:h.dot(x+dx+5,dy+y,3,"694238")
  h.box(x-48,y-23,96,37,"ffe3af",5)
  h.text(f.HINT[k],x,y-5,17,INK)
  if k==2:
   h.box(x-13,y+17,26,22,GOLD,4)
   h.dot(x,y+27,4,INK)
  if i==0 and f.seen==-1 and f.mode=="bid":h.text("↓",x,y-69+4*sin(4*h.time),21,GOLD)

static func store(h,f):
 var d=h.data
 h.box(0,0,740,450,"785043")
 h.box(0,0,740,52,INK)
 h.text("Thrift shop   ·   Found %d / 12"%int(String.num_int64(int(d.catalog),2).count("1")),169,27,20,GOLD)
 h.text("Today's top offer  "+f.NAMES[(int(d.won)+3)%12]+"   × 1.5",525,27,18,PARCHMENT)
 for j in 12:
  var r=shelf(j)
  var m=r.get_center()
  h.box(r.position.x,r.position.y,175,112,GOLD if j==f.selected else "b37d56",9)
  h.box(r.position.x+4,r.position.y+4,167,104,"4a3334",8)
  if int(d.catalog)&(1<<j):
   item(h,j,m.x,m.y-15)
   h.text(f.NAMES[j]+" × %d"%d.stock[j],m.x,m.y+33,16,PARCHMENT)
  else:h.text("?",m.x,m.y,30,"e4b188")
 var idx=f.selected
 h.text(f.NAMES[idx] if int(d.catalog)&(1<<idx) else "Undiscovered",870,124,22,PARCHMENT)
 h.text("Stock  %d"%d.stock[idx],870,170,19,PARCHMENT)
 h.text("%d tickets each"%f.resale(h,idx),870,207,17,GOLD)
 h.btn(767,261,203,65,"Sell one",GOLD if d.stock[idx]>0 else "c3ac98")
 h.btn(767,350,203,62,"Back to auction",PARCHMENT)

static func item(h,i,x,y):
 match int(i):
  0,8:
   if i==8:h.box(x-29,y-31,58,64,"8c5024",12)
   else:
    for side in [-1,1]:h.dot(x+side*19,y-23,11,"e66240")
   h.dot(x,y,28,GOLD)
   h.dot(x,y,23,PARCHMENT)
   h.line(x,y,x+11,y-7,INK,3)
   h.line(x,y,x-3,y-18,INK,3)
  1:
   h.box(x-4,y-9,8,35,GOLD)
   h.oval(x,y+27,22,6,GOLD)
   h.dot(x,y+3,9,"fffbd9")
   h.poly([Vector2(x-19,y-30),Vector2(x+19,y-30),Vector2(x+32,y+2),Vector2(x-32,y+2)],"fa855b")
  2,6:
   var tint="72cbc4" if i==2 else "fb935d"
   if i==2:
    h.dot(x+23,y-1,17,tint)
    h.dot(x+23,y-1,11,"775247")
    h.line(x-15,y+13,x-37,y-11,tint,10)
   h.box(x-10,y-26,20,25,tint)
   h.oval(x,y+6,23,24,tint)
   h.box(x-16,y-28,32,6,PARCHMENT,3)
   h.line(x-21,y+3,x+21,y+3,PARCHMENT,5)
   h.line(x-21,y+11,x+21,y+11,GOLD,3)
  3:
   h.line(x,y-31,x,y+15,PARCHMENT,3)
   h.poly([Vector2(x+4,y-29),Vector2(x+29,y+8),Vector2(x+4,y+8)],PARCHMENT)
   h.poly([Vector2(x-4,y-25),Vector2(x-28,y+8),Vector2(x-4,y+8)],"f68c49")
   h.poly([Vector2(x-37,y+12),Vector2(x+37,y+12),Vector2(x+19,y+27),Vector2(x-21,y+27)],"ad6a35")
  4,5:
   h.box(x-34,y-20,68,43,INK,8)
   h.box(x-34,y-20,68,12,"e8b580",5)
   h.box(x+13,y-28,12,9,"f57149",3)
   h.dot(x,y,21,"97a8ac")
   h.dot(x,y,17,INK)
   h.dot(x,y,10,"377e8f" if i==4 else RED)
   h.dot(x-3,y-4,4,PARCHMENT)
   if i==5:h.line(x+24,y-9,x+5,y+12,GOLD,4)
  7:Tickets.icon(h,"mini",x,y-3)
  9:
   h.dot(x,y+6,22,GOLD)
   h.dot(x,y+6,15,"604640")
   h.poly([Vector2(x-20,y-25),Vector2(x+20,y-25),Vector2(x,y-2)],"42d4ef")
   h.box(x-17,y-31,34,7,"b4edfe",2)
  10:
   for j in [-1,1]:
    h.poly([Vector2(x+j*27,y),Vector2(x+j*24,y-32),Vector2(x,y-14)],GOLD)
   h.dot(x,y,27,GOLD)
   for j in [-1,1]:h.dot(x+j*11,y-2,4,INK)
   h.oval(x,y+9,9,6,PARCHMENT)
   h.dot(x,y+5,3,INK)
  11:
   h.poly([Vector2(x-34,y-23),Vector2(x-16,y),Vector2(x,y-30),Vector2(x+16,y),Vector2(x+34,y-23),Vector2(x+26,y+21),Vector2(x-26,y+21)],GOLD)
   h.box(x-29,y+17,58,8,"f69540",3)
   h.dot(x,y+3,7,"e95050")
const RED="ee5938"
