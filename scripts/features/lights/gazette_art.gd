extends RefCounted
const A=preload("res://scripts/features/lights/visit_art.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const Pets=preload("res://scripts/features/lights/pets.gd")
const FOLIAGE=["639779","749950","549980"]
const PAINT=["ef7b5b","408583","7869a5"]
const FLOWER=["fff7d8","e75858","9274c7"]
var pet=Pets.new()

static func flower(h,x,y,n,size=1.):
 h.line(x,y+2,x,y+22*size,"408558",3)
 h.oval(x+5*size,y+14*size,6*size,3*size,"63a779")
 for i in 6:
  var v=Vector2.from_angle(TAU*i/6.)*7*size
  h.dot(x+v.x,y+v.y,5.8*size,FLOWER[n])
 h.dot(x,y,5.3*size,"f7bf58")

static func lantern(h,x,y,c):
 h.dot(x,y,20,"ffdb9325")
 h.box(x-6,y-15,12,29,"884c3e",3)
 h.oval(x,y,10,12,c)
 h.oval(x,y,4,11,"fff2b880")
 h.line(x,y+14,x,y+19,"ec9736",2)

static func pole(h,x,y):
 h.box(x-10,y-114,20,114,"655350",7)
 h.line(x-32,y-94,x+32,y-94,"61484a",8)
 for i in [-1,1]:
  h.line(x+i*26,y-92,x+i*26,y-72,"745851",3)
  lantern(h,x+i*26,y-60,"fab25e")

static func civic(h,x,y,id):
 h.oval(x,y,91,11,"2d634349")
 if id==3:
  pole(h,x,y)
  for i in 5:flower(h,x+31*(i-2),y-16,i%3,.8)
  h.box(x-75,y-4,150,11,"bb6a52",4)
  return
 var dog=id==1
 var w=59 if dog else 84
 var height=62 if dog else 83
 if dog:
  h.box(x-w,y-height,w*2,height,"ffe3a7",5)
  h.box(x-23,y-49,46,49,"683f39",22)
  h.box(x-23,y-30,46,30,"683f39")
  for sign_ in [-1,1]:h.dot(x+sign_*39,y-36,8,"d2794d")
 else:
  for dx in [-64,64]:h.box(x+dx-5,y-height,10,height,"f5ddbe",4)
  h.box(x-82,y-14,164,18,"965a4e",6)
  h.box(x-70,y-19,140,6,"ffcf78",3)
  for i in 7:h.dot(x-57+i*19,y-height+24+13*sin(i*PI/6),4.8,"fff5a9")
 h.poly([Vector2(x-w-8,y-height),Vector2(x,y-height-43),Vector2(x+w+8,y-height)],PAINT[id-1])
 h.box(x-w-8,y-height-2,w*2+16,9,"fff2d9",4)
 h.dot(x,y-height-15,9,"ffe8ac")
 if not dog:
  h.line(x+8,y-42,x+8,y-65,"326170",4)
  h.oval(x+2,y-42,8,6,"326170")
  h.line(x+8,y-65,x+19,y-61,"326170",4)

func scene(h,event,built=0):
 var t=h.time
 var i=event[0] if event else 0
 var night=i==4
 var ocean=i in [1,3]
 h.box(32,90,367,213,"364765" if night else ("f6baa2" if ocean else "aadee1"),14)
 h.dot(340,125,23,"fff4c0")
 if night:
  h.dot(349,115,19,"364765")
  for k in 17:h.dot(49+k*16,108+(k*83)%55,1.5+sin(t+k)*.5,"fff7ac")
 else:
  for n in 3:
   var x=76+n*91+8*sin(t*.56+n)
   for j in 4:h.dot(x+13*j,128-15*sin(j*.97+n*.24),12,"fffaf0cb")
 for j in 7:
  h.oval(65+j*50,196,31,31+10*sin(4.5*j),"33455a" if night else "74b299")
 h.box(32,199,367,94,"468f9b" if ocean else ("354866" if night else "8dbe80"))
 if ocean:
  for j in 18:h.oval(54+fposmod(j*29+t*8,316.),208+j%5*8,12,1.6,"fffada88")
  h.box(32,246,367,57,"fac98d",10)
 if night:
  for k in 5:
   y_house(h,76+68*k,245,k,not h.sim.Lights.Town.read(h.s).is_empty() and not h.game.blackout(h.s))
  h.box(32,245,367,57,"556580",10)
  pole(h,228,280)
  return
 if built>0:
  civic(h,219,260,built)
  for side in [-1,1]:flower(h,220+side*124,259,built-1)
  return
 if not event:
  A.person(h,0,210,236,"267474",t)
  A.letter(h,291,228)
  return
 match i:
  0:
   A.person(h,event[1],120,234,"367296",t)
   var animal=h.game.animal(h.s,event[1])
   pet.face(h,277,221+4*sin(t*2.1),49,animal[1],Pets.COATS[animal[2]])
   for n in 3:flower(h,174+35*n,267,n,.62)
  1:
   A.person(h,event[1],151,230+3*sin(t*4.),"287d79",t)
   A.person(h,0,277,230+4*sin(t*4.),"ca6651",t)
   for j in 3:
    var x=202+24*j
    var y=126-6*sin(t*3+j)
    h.line(x,y,x,y-16,A.INK,3)
    h.oval(x-4,y,5,4,A.INK)
   h.oval(209,273,33,9,A.INK)
   h.box(188,255,42,18,"4c6086",4)
   h.oval(209,256,22,6,Art.BLUE)
  2,3:
   if i==3:
    for x in [101,334]:h.box(x,140,9,120,"fff5d2",4)
    for j in 12:
     var x=102+21*j
     var y=143-26*sin(j*PI/11)
     h.dot(x,y,15,"589465")
     flower(h,x,y-8,j%3,.83)
   else:
    h.box(122,113,194,40,Art.BLUE,8)
    h.text("BAY STATION",219,133,18,A.PAPER,175)
   for j in 2:A.person(h,event[j+1],149+134*j,240,PAINT[j],t)
   if i==3:Art.heart(h,217,190+sin(t)*3,1.42)
   else:
    h.dot(217,190,21,A.PAPER)
    h.text("?",217,190,24,A.RUST)

static func y_house(h,x,y,i,lit):
 var top=y-54-i%2*17
 h.box(x-31,top,62,y-top,"536982",3)
 h.poly([Vector2(x-32,top),Vector2(x,top-23),Vector2(x+32,top)],"223754")
 for j in 4:
  var cx=x-19+21*(j%2)
  h.box(cx,top+8+19*(j/2),16,13,"ffcf6c" if lit else "273b53",2)
