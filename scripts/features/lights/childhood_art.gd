extends RefCounted
const Art=preload("res://scripts/features/lights/family_art.gd")
const GOLD="ffd46e"
const PAPER="fff9e9"
const SEA="216960"
const INK="20394a"
const ROSE="e36c5a"
const MILK="c7ece6"
const WOOD="a55a3e"

# Small keepsakes appear in the play area as well as on the album page.
static func item(h,x,y,key):
 h.oval(x,y+23,28,5,"6c33282b")
 match key:
  "socks","shoes":
   for dx in [-12,11]:
    if key=="socks":
     h.box(x+dx-7,y-18,16,35,"d84943",5)
     h.oval(x+dx-4,y+11,13,9,"d84943")
     h.box(x+dx-9,y-19,20,8,"fbb391",4)
     h.box(x+dx-7,y-8,16,4,PAPER)
    else:
     h.box(x+dx-10,y-16,20,38,"b66049",9)
     h.box(x+dx-10,y-20,20,37,"479eb3",9)
     h.oval(x+dx,y-10,7,6,INK)
     for n in 3:h.line(x+dx-6,y+n*5,x+dx+6,y+n*5,PAPER,2)
  "teddy":
   for side in [-1,1]:
    h.dot(x+side*14,y-16,8,"ac633f")
    h.dot(x+side*14,y-16,5,"f1bc90")
    h.oval(x+side*13,y+9,6,9,"b67049")
   h.oval(x,y+11,13,14,"b97147")
   h.oval(x,y+10,9,11,"f7ca96")
   h.oval(x,y-6,19,16,"ce8252")
   h.oval(x,y,9,7,"f9d29f")
   h.oval(x,y-3,4,3,INK)
   for side in [-1,1]:
    h.dot(x+side*8,y-8,2.7,INK)
    h.dot(x+side*8-1,y-9,.9,PAPER)
    h.dot(x+side*10,y+20,7,"ab6046")
  "hat":
   h.oval(x,y+7,32,12,"d38d39")
   h.oval(x,y+4,32,12,"ffca47")
   h.oval(x,y-3,21,19,"ffdc66")
   h.oval(x,y+2,22,6,ROSE)
   h.dot(x+12,y+1,5,PAPER)
   h.dot(x+12,y+1,2,GOLD)
  "book":
   h.box(x-17,y-20,37,46,WOOD,4)
   h.box(x-15,y-20,34,43,PAPER,3)
   h.box(x-17,y-23,36,42,"438e7c",4)
   h.box(x-14,y-23,3,42,"25515a")
   h.box(x-5,y-14,18,7,PAPER,3)
   h.box(x+7,y+18,6,11,ROSE)
  "bag":
   h.dot(x,y-16,10,WOOD)
   h.dot(x,y-16,6,PAPER)
   h.box(x-23,y-8,46,28,WOOD,9)
   h.box(x-19,y-18,38,40,"b45846",12)
   h.box(x-18,y-19,36,37,ROSE,11)
   h.box(x-14,y+1,28,15,GOLD,5)
   h.dot(x,y-8,4,PAPER)
  "apple":
   h.line(x,y-5,x+2,y-22,WOOD,4)
   h.oval(x+10,y-20,9,5,"47855a")
   h.oval(x-7,y+4,15,18,"bd4144")
   h.oval(x+6,y+4,15,18,"e3484b")
   h.oval(x-6,y+2,14,17,"ef514b")
   h.oval(x-13,y-6,4,6,"ff9886")
  "milk":
   h.box(x-14,y-13,28,37,"5d9bcb",4)
   h.box(x-12,y-12,22,35,"f8f3da",3)
   h.poly([Vector2(x-14,y-12),Vector2(x-8,y-24),Vector2(x+9,y-24),Vector2(x+14,y-12)],"5ca1cf")
   h.box(x-8,y-26,17,4,INK,1)
   h.dot(x,y+3,8,"6fafd7")
   h.box(x-12,y+15,22,3,"6fafd7")
  "ball":
   h.dot(x,y,24,INK)
   h.dot(x,y,22,PAPER)
   for j in 5:
    var d=Vector2.from_angle(TAU*j/5.-1.57)
    h.line(x,y,x+d.x*19,y+d.y*19,INK,2)
    h.dot(x+d.x*18,y+d.y*18,5,INK)
   h.dot(x,y,9,INK)
  "pencil":
   h.line(x-17,y+17,x+19,y-19,WOOD,14)
   h.line(x-17,y+16,x+18,y-19,GOLD,11)
   h.line(x+14,y-15,x+20,y-21,ROSE,13)
   h.line(x+11,y-12,x+14,y-15,"79a9aa",13)
   h.poly([Vector2(x-23,y+12),Vector2(x-12,y+22),Vector2(x-26,y+26)],"e0a66e")
   h.dot(x-24,y+24,3,INK)
  "mail":
   h.box(x-30,y-19,60,41,"d27854",6)
   h.box(x-29,y-21,58,39,"faf2d2",5)
   for side in [-1,1]:h.line(x+side*29,y-16,x,y+4,"daa575",3)
   Art.heart(h,x,y+2,.85)

static func cake(h,lit,order):
 h.oval(195,314,133,17,"975343")
 h.oval(195,309,131,16,PAPER)
 h.box(79,245,232,60,"bf664a",16)
 h.box(80,249,230,41,"f7b170",11)
 h.box(80,268,230,8,"ffe6b0")
 h.box(78,237,234,21,"ffd8cc",10)
 for i in 13:h.dot(90+i*17.5,252,9,"ffd8cc")
 h.oval(195,239,117,10,"fff3e4")
 for i in 3:
  var x=124+71*i
  var y=199+(i-1)*7
  h.box(x-8,y,16,238-y,[ROSE,SEA,"6f88bd"][i],5)
  for j in 3:h.line(x-8,y+6+j*10,x+8,y+11+j*10,"ffffff99",3)
  h.line(x,y,x,y-8,INK,2)
  if order.find(i)<lit:
   h.dot(x,y-17,23,"ffd45555")
   h.oval(x+sin(h.time*8+i)*2,y-19,8,14,"ffaf38")
   h.oval(x,y-17,5,9,PAPER)
 for x in [96,155,230,290]:
  h.dot(x,237,8,"e54b58")
  h.dot(x-2,234,2.5,"ffc6ac")
 for i in 7:Art.heart(h,105+i*30,286,.6,ROSE)

static func scene(h,child_id,age,view,lit,order,celebrate):
 var night=view=="post"
 h.box(14,17,361,346,"b77e59",23)
 h.box(14,12,361,346,PAPER,23)
 h.box(20,18,349,334,"274866" if night else "a4dfdf",18)
 h.dot(313,73,27,"ffe89c")
 if night:
  h.dot(303,65,23,"274866")
  for i in 16:h.dot(43+(i*71)%220,34+(i*41)%83,1.5+sin(i+h.time)*.6,"ffedc9")
 else:
  for i in 2:
   var x=56+120*i+6*sin(h.time*.45+i)
   for j in 5:h.dot(x+j*12,68+17*i-6*sin(j*.78),8+j%3*3,"ffffffcf")
 for i in 6:h.oval(53+i*54,150,33,24+sin(i*2.)*12,"406779" if night else "6bb99e")
 h.box(20,144,349,107,"345b76" if night else "55afb4")
 for j in 17:
  var x=35+(j*83)%295+sin(h.time*.8+j)*5
  h.line(x,153+j%5*9,x+14+j%4*4,153+j%5*9,"c8f6f577",2)
 # Lighthouse on the far cape.
 h.oval(310,151,56,12,"355d6a")
 h.poly([Vector2(296,149),Vector2(301,91),Vector2(319,91),Vector2(325,149)],PAPER)
 h.box(299,112,22,11,ROSE)
 h.box(296,89,28,6,INK,2)
 h.box(301,77,18,13,GOLD,2)
 h.poly([Vector2(294,78),Vector2(310,66),Vector2(326,78)],ROSE)
 for j in 6:h.box(20,217+j*22,349,22,"c47e52" if j%2 else "d79260",6)
 for j in 8:h.box(29+j*46,179,6,43,PAPER,2)
 h.box(20,178,349,7,PAPER,2)
 h.box(20,210,349,9,WOOD,2)
 for j in 10:
  var x=28+j*33
  var y=26+sin(j*.32)*11
  h.line(x,y,x+33,26+sin((j+1)*.32)*11,INK,1.7)
  h.poly([Vector2(x+4,y),Vector2(x+27,y+1),Vector2(x+16,y+19+sin(h.time*2+j)*2)],[GOLD,ROSE,SEA,PAPER][j%4])
 Art.plant(h,51,255)
 Art.plant(h,335,268)
 if child_id<0:
  for j in 3:Art.actor(h,105+j*89,265-j%2*15,[1,4,2][j],1.18+j%2*.2,.4+.22*sin(h.time*2+j))
 else:
  var feet=213 if view in ["cake","find"] else 275
  Art.actor(h,195,feet,child_id,1.05+minf(age,18)*.018,.55+.27*sin(h.time*2.3))
  if view=="cake":cake(h,lit,order)
  elif view=="post":item(h,196,241,"mail")
  elif view!="find":
   item(h,104,267,"teddy")
   item(h,283,261,"book")
 if celebrate>0:
  for i in 23:
   var x=34+posmod(i*71,305)+sin(i+celebrate*3)*7
   var y=47+fposmod(104*i-celebrate*116,250)
   h.line(x,y,x+6,y+5*cos(i+celebrate*4),[GOLD,ROSE,MILK][i%3],4)
