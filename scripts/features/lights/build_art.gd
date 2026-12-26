extends RefCounted

const P=preload("res://scripts/features/lights/build_plan.gd")
const INK="1b3d48"
const PAPER="fff9e9"
const GOLD="ffcd61"
const WOOD="965332"
const AZURE="67bbce"
const CLAY="dc6851"
const TEAL="267871"
const COCOA="754132"
const EDGE_COL=["","ab6046","754132","a47758","2b855a","936243","91503a","aa4936"]
const SURFACE=["86bd65","f2c990","e8b386","ecdaae","b3deda","da9c79","8799a0","daceb6","9fc56d","86afa9","ce905d","f3cd84"]
const X=25
const Y=76
const W=72
const H=53

static func pos(i):
 return Vector2(X+i%9*W+W*.5,Y+(i/9)*H+H*.5)

static func cell(p):
 return floori((p.x-X)/W)+9*floori((p.y-Y)/H) if Rect2(X,Y,W*9,H*6).has_point(p) else -1

static func tree(h,x,y,s=1.):
 h.oval(x+4,y+14*s,25*s,8*s,"24443543")
 h.box(x-4*s,y-8*s,s*8,s*25,WOOD,2)
 for v in [Vector2(-11,0),Vector2(10,0),Vector2(0,-11)]:
  var p=Vector2(x,y)+v*s
  h.dot(p.x,p.y,14*s,"36835c")
  h.dot(p.x-1*s,p.y-4*s,13*s,"65a446")
  h.oval(p.x-6*s,p.y-10*s,6*s,4*s,"a4cf59")
  h.dot(p.x+4*s,p.y-3*s,4*s,"eb6741")
  h.dot(p.x+3*s,p.y-4*s,1.4*s,"ffe79d")

static func water(h,x,y,w,big):
 h.oval(x,y+6,w,16,"faf0d2")
 h.oval(x,y+3,w-2,14,"338ba6")
 h.oval(x,y+5,w-3,12,"4ec5d6")
 var a=sin(h.time*2.+x*3.+y)
 if big:
  h.oval(x+6*a,y+4,10,8,"f3704b")
  h.oval(x+6*a,y+4,5,4,"4ec5d6")
  h.line(x+6*a-2,y-3,x+6*a+3,y-3,PAPER,3)
  h.line(x+6*a-2,y+11,x+6*a+3,y+11,PAPER,3)
 else:
  h.oval(x-10,y+1,7,5,"2a906e")
  h.oval(x-8,y-4,5,4,"ffe798")
  h.oval(x+6*a,y+8,6,3,"f58144")
  h.dot(x+6*a+3,y+7,1,INK)
 h.line(x+7+a*3,y-2,x+14+a*3,y-2,"deffff",1.7)

static func lamp(h,x,y,night):
 if night:
  h.dot(x,y,27,"ffc25336")
  h.dot(x,y,18,"ffb53742")
 h.oval(x,y+21,12,4,COCOA)
 h.line(x,y,x,y+20,WOOD,5)
 h.dot(x,y+3,8,"fff4b4")
 h.poly([Vector2(x-10,y-11),Vector2(x+10,y-11),Vector2(x+17,y+2),Vector2(x-17,y+2)],GOLD)
 h.oval(x,y-11,10,2,"ffe4a7")
 h.line(x-11,y-6,x-13,y-1,"ffe8b1",4)

static func appliance(h,id,x,y):
 h.box(x-20,y-17,40,38,"68847d",7)
 h.box(x-20,y-20,40,34,"fff8df",7)
 if id==3:
  h.box(x-17,y-18,34,13,"384854",4)
  for side in [-1,1]:
   h.oval(x+side*9,y-12,5,4,CLAY)
   h.oval(x+side*9,y-12,3,2,INK)
   h.dot(x+side*9,y,2.5,WOOD)
  h.box(x-13,y+4,26,8,INK,3)
 elif id==6:
  h.line(x-19,y-7,x+19,y-7,"a5b5aa",2)
  h.box(x-13,y-4,4,12,"d89159",2)
  h.box(x-13,y-15,4,6,"d89159",2)
  h.box(x+5,y-2,9,11,"ffca78",2)
  h.dot(x+9,y-2,2,CLAY)
 elif id==11:
  h.box(x-17,y-17,34,17,"26354b",4)
  for j in 5:
   h.box(x-13+j*5,y-12+sin(h.time*3+j)*3,4,6,["fd7656","f7dc69","73cbc2"][j%3])
  h.box(x-19,y+2,38,10,"57699a",2)
  h.dot(x-10,y+5,4,CLAY)
  for j in 3:h.dot(x+2+j*5,y+6,2,GOLD)
 elif id==15:
  h.box(x-18,y-16,36,27,"54c2dd",6)
  for j in 3:
   var cx=x+sin(h.time*2+j*4)*10.
   var cy=y-11+j*8
   h.oval(cx,cy,5,3,GOLD if j<2 else CLAY)
   h.dot(cx+2,cy-1,1,INK)
   h.dot(cx-5,cy,2,PAPER)
  h.box(x-16,y-19,32,4,TEAL)
 else:
  for row in 2:
   var ty=y-16+row*16
   h.box(x-17,ty,34,13,COCOA)
   for j in 6:
    var ht=9+(j+row)%3*2
    h.box(x-16+j*5,ty+13-ht,4,ht,[GOLD,CLAY,AZURE,PAPER][(j+row)%4])

# Each furnishing casts a contact shadow and has a raised base and a top.
static func thing(h,id,x,y,night=false):
 if id<=0:return
 h.oval(x+2,y+15,25,7,"402f303d")
 match int(id):
  1:
   h.box(x-23,y-18,46,39,WOOD,7)
   h.box(x-23,y-22,46,37,"fac587",5)
   h.box(x-21,y-15,42,33,PAPER,5)
   for sx in [-1,1]:h.box(x-9+sx*10,y-17,18,10,"fffefa",4)
   h.box(x-23,y-6,46,22,"437f92",5)
   h.box(x-23,y-8,46,18,"72bfce",4)
   h.line(x-22,y-5,x+22,y-5,"b6edf2",3)
  2:
   h.box(x-26,y-12,52,31,"ad503f",8)
   h.box(x-25,y-16,50,30,"ed8967",8)
   h.box(x-19,y-1,38,13,"ffad82",4)
   for sign_ in [-1,1]:
    h.box(x+sign_*22-5,y-6,10,22,"f79373",4)
    h.box(x+sign_*10-7,y-10,14,15,GOLD if sign_<0 else PAPER,5)
  3,6,11,15,16:appliance(h,id,x,y)
  4,5:
   var w=24 if id==4 else 15
   h.box(x-w,y-9,w*2,30,"a7b8bc",11)
   h.box(x-w,y-13,w*2,30,PAPER,11)
   h.box(x-w+4,y-9,w*2-8,21,"8cd7e2",10)
   if id==4:
    h.line(x+13,y-11,x+13,y-22,"728884",5)
    h.line(x+10,y-22,x+18,y-22,"728884",4)
    for j in 6:h.dot(x-11+j*4,y+2+sin(h.time+j)*4,4,"ffffffcc")
   else:
    h.box(x-16,y-20,32,14,"fffcf3",5)
    h.dot(x+9,y-13,2,AZURE)
  7:
   for dx in [-19,19]:h.box(x+dx-4,y-1,7,23,WOOD,2)
   h.oval(x,y+1,27,16,WOOD)
   h.oval(x,y-4,27,16,"ffa963")
   for dx in [-14,14]:
    h.oval(x+dx,y-4,8,6,PAPER)
    h.oval(x+dx,y-5,5,3,CLAY)
   h.box(x-4,y-11,8,10,AZURE,2)
   h.dot(x,y-13,6,"fff2c8")
   h.dot(x,y-13,3,GOLD)
  8:lamp(h,x,y-4,night)
  9,14:
   var w=27 if id==9 else 20
   h.box(x-25,y+8,50,13,WOOD,4)
   h.box(x-25,y+7,50,7,"ffc782",3)
   h.box(x-4,y-10,8,19,INK)
   h.box(x-w,y-21,w*2,26,INK,4)
   h.box(x-w+3,y-18,w*2-6,20,"588ea1",4)
   if id==9:
    h.dot(x+9,y-10,6,GOLD)
    h.poly([Vector2(x-20,y+2),Vector2(x-7,y-13),Vector2(x+9,y+2)],TEAL)
   else:
    for j in 3:h.line(x-12,y-14+j*5,x+j*3,y-14+j*5,PAPER,2)
    h.box(x-12,y+7,24,5,PAPER,1)
  10:
   h.box(x-17,y-8,34,29,INK,5)
   h.box(x-12,y-6,24,25,"7e8e8f",4)
   for i in 4:h.line(x-12,y-5+i*6,x+12,y-5+i*6,"566270",2)
   for dx in [-15,15]:h.line(x+dx,y-16,x+dx,y+10,INK,4)
   h.box(x-21,y-18,42,7,INK,2)
   h.box(x-12,y-21,24,11,TEAL,3)
   h.box(x-8,y-19,12,5,"8cf7ce",2)
  12:
   h.box(x-25,y-18,50,36,COCOA,6)
   h.box(x-24,y-8,48,23,INK,5)
   for j in 11:
    h.box(x-21+j*4,y-3,3.7,13,PAPER)
    if j%4:h.box(x-22+j*4,y-3,2,7,INK)
   h.box(x-10,y-20,20,13,PAPER,1)
   h.line(x-8,y-16,x+8,y-16,WOOD)
  13:
   for dx in [-14,14]:h.line(x+dx,y+21,x,y-19,WOOD,5)
   h.box(x-17,y-18,34,27,PAPER,3)
   h.box(x-14,y-15,28,20,AZURE,2)
   h.dot(x+6,y-9,5,GOLD)
   h.line(x-14,y+3,x+14,y+2,TEAL,5)
   h.box(x-21,y+8,42,5,WOOD,2)
  17:
   h.box(x-24,y,48,19,WOOD,6)
   h.box(x-24,y-4,48,19,"d89452",5)
   for j in 7:
    var cx=x-19+j*6
    var cy=y-10+sin(j*4)*6
    h.dot(cx,cy+6,7,"4e9b56")
    h.dot(cx,cy,6,[PAPER,GOLD,CLAY][j%3])
    h.dot(cx,cy,2,"f79e4c")
  18:tree(h,x,y,1.)
  19,20:water(h,x,y,29,id==20)
  21:
   h.box(x-18,y-13,36,33,WOOD,5)
   for j in 6:h.box(x-16+j*5.5,y-16,5.5,33,PAPER if j%2 else CLAY)
   h.box(x-12,y-12,24,10,PAPER,4)
  22:
   h.box(x-19,y-8,38,27,"edab68",4)
   h.box(x-10,y-2,20,22,COCOA,7)
   h.poly([Vector2(x-26,y-6),Vector2(x,y-24),Vector2(x+26,y-6)],CLAY)
   for dx in [-7,7]:h.oval(x+dx,y+7,5,7,WOOD)
   h.dot(x,y+8,7,"ffca84")
   h.dot(x,y+10,2,INK)
  23:
   for dx in [-18,18]:h.dot(x+dx,y+12,8,INK)
   h.box(x-18,y-16,37,26,CLAY,8)
   h.box(x-14,y-13,29,15,"76c6cd",6)
   h.box(x-27,y-3,54,17,"fe8058",6)
   for dx in [-21,21]:h.dot(x+dx,y+4,4,PAPER)
  25,26,27,28,29,30,31,32:
   var colors=["e69057","77b3bc","966850","d5ac82","98bfb5","d79467","586272","c67a57"]
   h.box(x-21,y-12,42,29,colors[int(id)-25],6)
   h.box(x-22,y-15,44,9,"ffdeb1",5)
   if id==26:
    h.dot(x,y+4,10,PAPER)
    h.dot(x,y+4,8,AZURE)
   elif id==29:
    for dx in [-15,1]:h.box(x+dx,y-13,14,10,PAPER,4)
   else:h.text(["Toy","Wash","Wear","Read","Bed","Cat","Bake","Tea"][int(id)-25],x,y+4,16,PAPER,32)
  24:
   h.oval(x,y+11,26,11,"a6a196")
   h.oval(x,y+7,26,11,PAPER)
   h.oval(x,y+7,22,8,AZURE)
   h.box(x-4,y-11,8,18,PAPER,3)
   h.oval(x,y-9,14,6,"fff4d6")
   h.oval(x,y-12,14,5,AZURE)
   for j in 4:h.dot(x+5*sin(h.time*3+j*2),y-11-j*5,2.7,"bbfcff")

static func edge(h,x,y,id,west,night):
 if id==0:return
 var color=EDGE_COL[id]
 if west:
  h.box(x-4,y-12,8,H+11,color,3)
  h.box(x-4,y-13,4,H+7,"ffe3b1",2)
  if id==2:h.box(x-4,y+6,9,29,"fec778",2)
  if id in [3,6]:h.box(x-5,y-1,9,H-16,GOLD if id==6 or night else "98deeb",2)
  if id==4:
   for j in 5:h.dot(x,y+5+j*10,7,"459553")
  return
 if id==4:
  for j in 7:h.dot(x+5+j*10,y-5+sin(j*2)*3,10,"428955")
  for j in 7:h.dot(x+3+j*10,y-10+sin(j*2)*3,7,"8dbd58")
  return
 if id==5:
  for j in 4:h.box(x+4+j*19,y-12,6,17,WOOD,2)
  h.box(x,y-10,W,5,"feb872",2)
  return
 h.box(x,y-16,W,22,color,2)
 h.box(x,y-19,W,5,"ffda95",2)
 if id in [3,6]:
  h.box(x+7,y-17,W-14,19,PAPER,3)
  h.box(x+10,y-15,W-20,15,"ffcd61" if night or id==6 else "94deef",1)
  h.line(x+W*.5,y-16,x+W*.5,y+1,PAPER,3)
  h.line(x+15,y-13,x+21,y-5,"ffffd6",2)
 elif id==2:
  h.box(x+18,y-20,36,26,"ffc789",4)
  h.box(x+20,y-17,32,24,"b37546",3)
  h.dot(x+45,y-3,3,GOLD)
 elif id==7:
  for i in 3:h.line(x+6+i*21,y-12,x+6+i*21,y-6,"ffac8f",2)
  h.line(x,y-5,x+W,y-5,"f39f7c",2)

static func house(h,b):
 var style=P.SITES[b.site]
 var night=h.s.time>=1140 or h.s.time<360
 var base=b.level*P.SIZE
 var floor_rows=b.plan.cells.slice(base,base+P.SIZE)
 if b.workshop and not b.workshop.draft.is_empty():floor_rows=b.workshop.draft.rows
 h.box(0,0,698,450,"25465f" if night else style[2])
 for j in 18:
  var x=fposmod(j*79.3+h.time*6,650.)
  var y=54+fposmod(j*97,353)
  h.line(x,y,x+25,y,"ffffff8a",2)
 h.box(15,71,668,333,"43312c50",17)
 h.box(16,69,666,332,"a4724c",14)
 h.box(17,65,664,332,style[3],14)
 for i in P.SIZE:
  var v=pos(i)
  var x=v.x-W*.5
  var y=v.y-H*.5
  var t=int(floor_rows[i][0])
  h.box(x,y,W,H,SURFACE[t])
  if t in [1,2,5,10]:
   for j in 3:
    h.line(x,y+17+j*17,x+W,y+17+j*17,"82543525",1.4)
    var q=x+12+(i*17+j*9)%47
    h.line(q,y+j*17,q,y+17+j*17,"82543522",1.)
  elif t==0:
   for j in 4:h.oval(x+8+(i*23+j*17)%54,y+7+(i*11+j*21)%39,3,2,"ffffff50")
  elif t==8:
   for j in 6:
    var xx=x+8+(i*27+j*17)%54
    var yy=y+7+(i*17+j*21)%39
    h.oval(xx,yy+2,5,2,"78ad68")
    h.dot(xx,yy,2.7,["fffadd","ffc68f","fff9ac"][j%3])
  elif t==9:
   for j in 6:
    var cx=x+13+(j%3)*23
    var cy=y+14+(j/3)*25
    h.oval(cx,cy,11,10,"669995")
    h.oval(cx,cy-2,11,10,["dee5da","acd0c2","b7cfc7"][(i+j)%3])
  elif t==11:
   for j in 3:
    var xx=x+6+(i*47+j*17)%42
    var yy=y+7+j*16
    h.line(xx,yy,xx+15,yy-3,"ffebb8",2)
    h.dot(xx+20,yy,2,"dc9c64")
  else:
   h.line(x+W*.5,y,x+W*.5,y+H,"ffffff50",1.6)
   h.line(x,y+H*.5,x+W,y+H*.5,"ffffff50",1.6)
  if b.design:
   h.line(x,y,x,y+H,"433c3f38",1.)
   h.line(x,y,x+W,y,"433c3f38",1.)
  if i==b.pick:h.box(x+2,y+2,W-4,H-4,"fff8b5db",8)
  if i==P.ENTRY:
   h.box(x+10,y+6,52,39,WOOD,6)
   h.box(x+13,y+9,46,33,"b87752",5)
   h.text("Entry",v.x,v.y,15,PAPER)
 for i in P.SIZE:
  var v=pos(i)
  var c=floor_rows[i]
  for j in 2:edge(h,v.x-W*.5,v.y-H*.5,c[2+j],j==1,night)
  if c.size()==6:
   edge(h,v.x+W*.5,v.y-H*.5,c[4],true,night)
   edge(h,v.x-W*.5,v.y+H*.5,c[5],false,night)
  var id=int(c[1])
  if id>0:
   thing(h,id,v.x,v.y+3,night)
   var wear=P.USE[id][5]
   if wear and b.plan.wear[wear]>=4:
    h.dot(v.x+21,v.y-14,10,CLAY)
    h.text("!",v.x+21,v.y-14,15,PAPER)
   elif id==18 and b.ripe(h):
    h.dot(v.x+21,v.y-14,9,GOLD)
    h.text("★",v.x+21,v.y-14,12,INK)
 if night:h.box(25,76,648,318,"19254f23")
 selection(h,b)
 if not b.design:
  if b.visiting(h):
   avatar(h,b.plan.host,b.guest_pos,"c46544")
  avatar(h,0,b.walk,"286d7b")

static func selection(h,b):
 if b.pick!=-1:
  var p=pos(b.pick)
  for s in [-1,1]:
   for t in [-1,1]:
    var x=p.x+s*33
    var y=p.y+t*23
    h.line(x,y,x-s*13,y,"ffe889",4)
    h.line(x,y,x,y-t*12,"ffe889",4)

static func avatar(h,id,p,tint):
 var y=p.y+sin(h.time*3.7+id)*1.2
 h.oval(p.x,y+18,17,6,"3c423555")
 for dx in [-6,6]:h.oval(p.x+dx,y+16,5,4,INK)
 h.box(p.x-11,y,22,15,tint,6)
 h.dot(p.x,y-10,20,PAPER)
 h.face(int(id),p.x,y-10,39)
