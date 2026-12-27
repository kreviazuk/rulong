extends RefCounted

# Local illustrations share a 52 x 42 footprint in the tray and under a finger.
const INK = "173d50"
const IVORY = "fff9e9"
const TEAL = "0d857e"
const AMBER = "ffc451"

static func paint(h,kind,x,y):
 h.oval(x,y+15,20,4,"24383d20")
 match kind:
  "scarf":
   h.box(x+2,y-6,14,22,"af3f42",4)
   h.box(x+1,y+5,14,3,"f7d37a",1)
   for i in 4:
    h.box(x+1+4*i,y+12,3,7,"cb5246",1)
   h.box(x-20,y-13,38,19,"b33d3e",8)
   h.box(x-20,y-15,38,17,"ef6751",7)
   for i in 2:
    h.box(x-14+i*5,y-14,3,16,"ffe7ab",1)
   h.line(x-1,y-11,x+11,y-11,"ffad85",2)
   h.line(x-17,y-2,x+14,y-2,"d14440",2)
  "camera":
   h.box(x-17,y-16,8,8,INK,2)
   h.box(x-5,y-18,19,10,INK,3)
   h.box(x-21,y-12,42,28,INK,6)
   h.box(x-20,y-11,40,24,"dd8950",5)
   h.box(x-20,y-11,40,7,"ece6c8",3)
   h.box(x-19,y-3,9,15,"914d39",3)
   h.dot(x+5,y+2,12,INK)
   h.dot(x+5,y+2,10,"cadad5")
   h.dot(x+5,y+2,8,INK)
   h.dot(x+6,y+3,5,"437b94")
   h.dot(x+2,y-1,2.6,IVORY)
   h.dot(x+15,y-8,2,"e35241")
  "boots":
   for i in 2:
    var bx = x-18+16*i
    var by = y-15+i*5
    h.box(bx,by,16,24,"885039",3)
    h.box(bx,by+14,25,14,"734433",6)
    h.box(bx,by+12,25,11,"cb7947",6)
    h.box(bx+1,by+1,14,18,"c0763d",2)
    h.box(bx-1,by-2,18,6,"ffda89",3)
    h.box(bx,by+23,25,5,INK,2)
    for j in 3:
     h.line(bx+8,by+6+j*4,bx+17,by+7+j*4,IVORY,2)
  "jug":
   h.oval(x+11,y,12,12,INK)
   h.oval(x+11,y,10,10,"8fd5ca")
   h.oval(x+11,y,6,7,INK)
   h.poly([Vector2(x-24,y-8),Vector2(x-16,y-8),Vector2(x-7,y+7),Vector2(x-17,y+5)],TEAL)
   h.box(x-15,y-12,28,28,INK,8)
   h.box(x-14,y-11,26,25,TEAL,7)
   h.box(x-14,y-4,26,9,"9ce1d6",2)
   h.dot(x-1,y,3,IVORY)
   h.box(x-9,y-16,16,5,INK,2)
   h.box(x-6,y-19,10,4,"b26730",2)
   h.box(x-12,y-13,22,4,AMBER,2)
  "case":
   h.box(x-7,y-19,14,12,INK,3)
   h.box(x-4,y-16,8,10,"d4e7e1",2)
   for s in [-1,1]:h.dot(x+s*10,y+16,3,INK)
   h.box(x-16,y-11,32,27,INK,5)
   h.box(x-15,y-10,30,24,"dc733b",5)
   h.box(x-14,y-9,26,20,AMBER,4)
   for s in [-1,1]:h.box(x+s*8-1,y-10,3,24,"a14f34",1)
   h.box(x+4,y-6,10,8,IVORY,2)
   h.dot(x+9,y-2,2,TEAL)
  "jet":
   for s in [-1,1]:
    h.poly([Vector2(x-7,y),Vector2(x+7,y),Vector2(x-5,y+17*s),Vector2(x-11,y+17*s)],TEAL)
    h.poly([Vector2(x-21,y),Vector2(x-13,y),Vector2(x-21,y+8*s),Vector2(x-24,y+8*s)],"ee7342")
   h.box(x-19,y-5,41,11,INK,6)
   h.box(x-18,y-4,39,7,"a7e4d5",4)
   for i in 5:h.dot(x+i*4-7,y,1.2,INK)
   h.box(x+12,y-4,5,4,INK,2)

static func landscape(h,id,x,y):
 var sky = ["f1d8ab","aedbd7","ceddeb"][id]
 h.box(x,y,60,52,sky,10)
 h.dot(x+44,y+11,6,"fff2c9")
 for j in 3:
  var cx = x+2+j*13
  var cy = y+11+absi(j-1)*6
  var color = ["619780","589e84","6685a4"][id]
  h.poly([Vector2(cx,y+39),Vector2(cx+15,cy),Vector2(cx+31,y+39)],color)
  if id==2:h.poly([Vector2(cx+9,cy+11),Vector2(cx+15,cy),Vector2(cx+22,cy+12),Vector2(cx+16,cy+9)],IVORY)
 h.box(x,y+31,60,21,["339e9a","98bd59","f6faf7"][id],10)
 match id:
  0:
   for j in 3:
    var cx = x+16+13*j
    h.oval(cx,y+40,8,3,"a0e0cc")
    h.line(cx,y+36,cx+3,y+29,IVORY,2)
    h.line(cx+3,y+29,cx,y+24,IVORY,2)
  1:
   h.box(x+16,y+26,25,16,"df684b",2)
   h.poly([Vector2(x+12,y+28),Vector2(x+28,y+17),Vector2(x+45,y+28)],"854233")
   h.box(x+23,y+30,10,12,IVORY,1)
   h.box(x+25,y+32,6,10,"a64232",1)
   h.dot(x+49,y+35,5,TEAL)
  2:
   for j in 2:
    var px = x+15+j*25
    h.line(px,y+28,px,y+41,INK,2)
    h.box(px,y+28,9,6,"e75747",1)
