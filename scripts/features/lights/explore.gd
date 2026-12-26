extends RefCounted

const KEYS=["ties","childhood","lanes","cinema","cases","islet"]
const CAPTIONS=["Confide, team up or make peace","From first wishes to school days","Bowling, hoops and the mole game","Tickets for one or two","Find clues and question witnesses","Build and run a seaside resort"]
const COLOR=["efa58c","76c1ab","8c97cd","725783","438697","61c7cb"]
const DARK="173c50"
const PAPER="fff5d9"
const SUN="ffcd65"

static func draw(g,h,titles,prefix):
 h.box(0,0,1000,450,"153849")
 for i in KEYS.size():
  var key=KEYS[i]
  var x=15+(i%3)*326
  var y=6+(i/3)*221
  h.box(x,y+5,315,207,"0b2b3a",19)
  h.box(x,y,315,207,"fff9ed",19)
  h.box(x+7,y+7,301,126,COLOR[i],15)
  var u=x+157
  var v=y+73
  for j in 10:
   h.dot(x+27+29*j,v+41*sin(j*6.9+i),1.8+sin(g.time+j),"ffffff80")
  h.oval(u,v+41,88,8,"18263c33")
  icon(h,i,u,v,g.time)
  h.text(titles[key],u,y+155,24,DARK,289)
  h.text(CAPTIONS[i],u,y+184,16,"456862",291)
  g.hit(g.rect(x,y+50,315,207),prefix+key)

static func icon(h,i,x,y,t):
 var rise=sin(t*1.7+i)*3
 match i:
  0:
   for side in [-1,1]:
    h.dot(x+52*side,y+3,43,PAPER)
    h.face(5+side,x+52*side,y+3,87)
   h.box(x-37,y-46+rise,74,51,"fffaf1",19)
   h.poly([Vector2(x+9,y-4+rise),Vector2(x+25,y+8+rise),Vector2(x+24,y-4+rise)],"fffaf1")
   for k in 3:h.dot(x+15*(k-1),y-20+rise,5,"dd6454")
  1:
   h.box(x-82,y-25,164,64,"cc6742",9)
   for side in [-1,1]:
    var left=x-37+38*side
    h.box(left,y-33,74,64,PAPER,6)
    h.box(left+5,y-28,64,53,"fffdf5",5)
    for j in 3:h.box(left+14,y+2+j*7,43-j*6,3,"89b7b0",1)
    h.dot(left+35,y-12,9,SUN if side==-1 else "f28267")
   h.box(x-3,y-28,6,61,"e9c48c",2)
   h.line(x+42,y+12+rise,x+95,y-37+rise,"ef8e49",11)
   h.line(x+89,y-32+rise,x+97,y-39+rise,"fee6a9",12)
  2:
   for k in 3:
    var u=x-5+k*32
    var v=y+(9 if k==1 else -5)
    h.oval(u,v+7,15,26,PAPER)
    h.box(u-7,v-33,14,30,PAPER,6)
    h.dot(u,v-33,9,PAPER)
    for a in 2:h.box(u-8,v-24+a*6,16,4,"e86760",1)
   h.dot(x-35,y+9+rise,34,"293665")
   h.dot(x-41,y+3+rise,25,"465598")
   for k in 3:h.dot(x-50+k*10,y+(0 if k%2 else -10)+rise,4,"21284c")
  3:
   h.box(x-92,y-36,184,76,DARK,9)
   h.box(x-83,y-26,166,56,"fc986a",5)
   h.dot(x+25,y+rise,22,"ffdc7a")
   h.box(x-83,y+7,166,23,"437f8e",4)
   for side in [-1,1]:
    h.box(x+side*78-13,y-41,26,84,"b84751",9)
    h.line(x+side*78,y-35,x+side*78,y+37,"e96862",5)
   for k in range(-5,6):h.dot(x+k*15,y-34,3,PAPER)
  4:
   h.box(x-64,y-43,97,81,"ffc26e",6)
   h.box(x-54,y-35,86,70,PAPER,4)
   for k in 4:h.box(x-43,y-22+k*13,62-k*7,4,"95ada4",2)
   h.line(x+36,y+12+rise,x+73,y+38+rise,DARK,17)
   h.dot(x+20,y-5+rise,34,DARK)
   h.dot(x+20,y-5+rise,27,"b8eeee")
   h.dot(x+27,y-14+rise,8,"ffffff")
  5:
   h.dot(x+62,y-22+rise,23,"ffe899")
   h.oval(x,y+31,103,16,"bdf7ed")
   h.oval(x,y+25,86,16,"f8db9e")
   h.box(x-22,y-10,69,37,PAPER,4)
   h.box(x+3,y+2,17,25,"9b6152",3)
   h.poly([Vector2(x-36,y-6),Vector2(x+12,y-41),Vector2(x+60,y-6)],"dc6451")
   h.line(x-56,y+19,x-49,y-20,"ad7746",8)
   for j in 5:
    var a=TAU*j/5+t*.04
    h.oval(x-49+17*cos(a),y-20+14*sin(a),14,9,"318466" if j%2 else "68b862")
