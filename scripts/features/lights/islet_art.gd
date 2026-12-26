extends RefCounted
const B=preload("res://scripts/features/lights/islet_book.gd")
const GREEN="287565"
const TEAL="157c88"
const SKY="80d9d1"
const CREAM="fff6d9"
const CORAL="da5d49"
const GOLD="ffcd68"
const WOOD="a05e42"
const INK="244756"
const SHADOW="15595151"

static func center(i):
 return Vector2(120+126*(i%4),123+98*(i/4))

static func palm(h,x,y,s):
 h.oval(x+3*s,y,17*s,4*s,SHADOW)
 h.line(x,y,x-6*s,y-21*s,WOOD,6*s)
 h.line(x-6*s,y-21*s,x,y-45*s,WOOD,6*s)
 for i in 6:
  var a=TAU*i/6+.08*sin(h.time*1.3+i)
  var v=Vector2(cos(a),sin(a)*.55)*s
  var n=Vector2(-sin(a),cos(a))*s
  var p=Vector2(x,y-42*s)
  h.poly([p,p+v*16+n*7,p+v*26+Vector2(0,7*s),p+v*15-n*6],["16745a","4eaa5e","419956"][i%3])
  h.line(x,y-42*s,x+v.x*19,y-42*s+v.y*19,"94c978",1.3*s)
 h.dot(x-2*s,y-39*s,4*s,"925438")
 h.dot(x+4*s,y-40*s,3*s,"c5813d")

static func boat(h,x,y):
 var bob=sin(h.time*2.6)*2
 y+=bob
 for i in 3:B.wave(h,x-88-i*8,y+i*5,60,h.time+i)
 h.oval(x,y+9,49,9,"285f7955")
 h.poly([Vector2(x-45,y-4),Vector2(x+47,y-4),Vector2(x+32,y+11),Vector2(x-34,y+11)],CREAM)
 h.box(x-38,y+3,76,6,CORAL,2)
 h.box(x-29,y-24,58,21,CREAM,5)
 for i in 4:h.box(x-25+i*13,y-19,10,10,TEAL,2)
 h.box(x-32,y-26,64,6,CORAL,2)
 h.box(x-14,y-35,10,10,INK,1)
 h.dot(x+26,y-4,7,CORAL)
 h.dot(x+26,y-4,4,CREAM)

static func shore(h):
 h.box(0,0,625,450,"298fa7")
 h.oval(310,216,368,237,"44babb")
 h.box(16,36,583,363,SKY,114)
 for i in 39:
  B.wave(h,5+posmod(i*149,561),14+posmod(i*117,422),18+i%4*7,h.time+i)
 h.box(36,52,546,338,"faf5cf",92)
 h.box(39,54,540,333,"e8b464",89)
 h.box(39,52,540,328,"f8d995",89)
 for i in 27:
  var a=TAU*i/27.
  h.dot(308+265*cos(a),218+157*sin(a),3+i%3,"f0b374")
 h.box(55,65,510,301,"b1d278",74)
 for i in 2:h.line(63,167+i*98,550,167+i*98,"ffe7ab",14)
 for i in 3:h.line(183+i*126,75,183+i*126,358,"ffe7ab",14)
 for j in 2:
  var x=179+j*126
  h.line(x,351,x,398,WOOD,6)
 for i in 6:
  h.box(166,358+i*8,155,8,"a25938",2)
  h.box(166,358+i*8,155,6,"d6965d",2)
 for x in [170,315]:
  h.box(x-4,350,8,52,WOOD,3)
  h.dot(x,350,5,"ffe3ad")
 boat(h,242,415)
 palm(h,47,163,.8)
 palm(h,577,299,.78)
 palm(h,87,368,.72)
 palm(h,557,86,.78)
 for i in range(3):
  var x=425+i*43
  var y=383+8*sin(i*1.5)
  h.oval(x,y,26,6,SKY)
  h.oval(x,y-2,18,7,"568685")
  h.oval(x,y-5,14,6,"79a495")

static func house(h,x,y,kind,rank):
 var hue=[CORAL,"329688","e89d38"][kind-1]
 var high=10 if rank==3 else 0
 if kind==2:
  h.box(x-44,y-10,88,31,"379299",9)
  h.box(x-41,y-8,82,25,"79ded7",8)
  B.wave(h,x+10,y+10,24,h.time)
 h.box(x-34,y-7,68,20,WOOD,4)
 h.box(x-27,y-27-high,54,33+high,"d38d52",4)
 h.box(x-26,y-28-high,51,30+high,"fff1c1",3)
 h.box(x-7,y-14,14,18,WOOD,3)
 h.dot(x+3,y-6,1.4,GOLD)
 for side in [-1,1]:
  h.box(x+16*side-6,y-18,11,13,"986343",2)
  h.box(x+16*side-5,y-17,9,10,SKY,2)
  h.line(x+16*side,y-18,x+16*side,y-6,CREAM,1.4)
  h.box(x+16*side-7,y-6,14,3,hue,1)
 var base=y-21-high
 h.poly([Vector2(x-36,base+1),Vector2(x-16,base-20),Vector2(x+16,base-20),Vector2(x+36,base+1)],hue)
 h.line(x-34,base+2,x+34,base+2,WOOD,4)
 for i in range(-3,4):
  h.line(x+5*i,base-18,x+10*i,base-1,"ffffff5c",2)
 if kind==3:
  for j in 9:h.box(x-31+j*7,y-21,7,11,[CREAM,CORAL][j%2],3)
  h.box(x-13,y-38,26,15,CREAM,4)
  h.text("Tea",x,y-31,11,WOOD,24)
 if rank>1:
  for dx in [-24,24]:
   h.box(x+dx-5,y,10,8,CORAL,3)
   h.dot(x+dx,y-2,6,"4f9c60")
   h.dot(x+dx+1,y-4,3,"f9a091")
 if rank==3:
  h.line(x,y-46,x,y-61,WOOD,2)
  h.poly([Vector2(x,y-61),Vector2(x+13,y-57),Vector2(x,y-53)],CORAL)

static func garden(h,x,y,kind,rank):
 match kind:
  4:
   for i in rank+1:palm(h,x+[-18,13,25,-31][i],y+[2,-3,8,12][i],[.9,1.04,.68,.63][i])
  5:
   h.oval(x,y-10,44,24,"3896a2")
   h.oval(x,y-13,42,22,"63d4cb")
   for i in rank+1:
    var cy=y-29+i*10
    h.oval(x,cy,27,5,[CORAL,GOLD,CREAM,TEAL][i])
    h.oval(x,cy,9,3,INK)
    h.line(x-7,cy-5,x+9,cy+4,WOOD,2)
  6:
   h.oval(x,y-7,43,21,"e3b674")
   h.oval(x,y-10,42,21,CREAM)
   h.oval(x,y-11,37,18,TEAL)
   h.oval(x,y-9,36,16,SKY)
   for j in rank+1:
    var dx=x-20+j*13
    h.oval(dx,y-9+sin(j*3.9)*7,8,5,GREEN)
    h.dot(dx,y-12+sin(j*3.9)*7,3,"f4839f")
   palm(h,x+20,y-18,.56)
  7:
   for j in rank+1:
    var cy=y-25+10*j
    h.oval(x,cy,38,9,GREEN)
    for i in 6:
     h.dot(x-28+i*11,cy-3+sin(i*1.8)*2,5,[CORAL,"ff95c1",CREAM][(i+j)%3])
     h.dot(x-28+i*11,cy-3+sin(i*1.8)*2,2,GOLD)
  8:
   h.oval(x,y+3,32,9,GREEN)
   h.box(x-12,y-35,24,41,CREAM,4)
   for j in rank:h.box(x-12,y-3-j*10,24,6,CORAL)
   h.box(x-19,y-34,38,5,WOOD,2)
   h.box(x-10,y-49,20,15,INK,3)
   h.box(x-7,y-46,14,10,GOLD,2)
   h.poly([Vector2(x-17,y-48),Vector2(x,y-59),Vector2(x+17,y-48)],CORAL)
   h.dot(x,y-41,14+sin(h.time*2)*3,"ffdc6555")

static func tile(h,i,code,selected,guest,choose_room,highlight):
 var p=center(i)
 var x=p.x
 var y=p.y
 var rank=B.level(code)
 var kind=B.kind(code)
 var free=choose_room and B.room(code) and guest<0
 var tint=GOLD if selected else (CREAM if free else "8ec476")
 h.box(x-56,y-45,112,86,tint,24)
 h.box(x-52,y-41,104,78,"f8e3a6" if kind else "c7dc8e",21)
 if highlight:h.oval(x,y-2,54,34,"ffffff33")
 if not kind:
  h.dot(x,y-9,16,"faf8d388")
  h.line(x-7,y-9,x+7,y-9,GREEN,3)
  h.line(x,y-16,x,y-2,GREEN,3)
 else:
  h.oval(x,y+6,42,12,SHADOW)
  if kind<=3:house(h,x,y,kind,rank)
  else:garden(h,x,y,kind,rank)
 h.box(x-44,y+14,88,22,INK if guest>=0 else (GOLD if selected else CREAM),10)
 if guest>=0:
  h.text(B.label(i)+"  "+B.visitor(h.s.day,guest),x,y+25,14,CREAM,80)
 else:
  h.text(B.label(i),x-(14 if rank else 0),y+25,15,INK,29)
  for j in rank:h.dot(x+4+j*10,y+25,3.6,WOOD if selected else CORAL)
