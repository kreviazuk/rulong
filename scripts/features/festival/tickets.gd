extends RefCounted

# Miniature illustrated admission tickets, drawn at the same resolution as
# play. Counters and game IDs stay out of the artwork.
const INK="183a43"
const WHITE="fffaf0"
const RED="f06146"
const GOLD="ffcc53"
const SKY=["ffd39b","bbe5b4","b6e9f0","95d8ec","69d0d2","edd4a0","f9c4c0","bce8ca","354276","453661"]

static func draw(g,h,catalog,prefix):
 h.box(0,0,1000,500,"154753")
 for i in 2:
  h.oval(250+i*510,495,238,127,"165360")
 for i in 24:
  var x=12+i*42
  var y=12*sin(i*PI/8)-6
  h.line(x-42,12*sin((i-1)*PI/8)-6,x,y,"a6c2b8")
  h.poly([Vector2(x-13,y),Vector2(x+13,y),Vector2(x,y+21)],[RED,GOLD,"6acaae","f8c2ba"][i%4])
 var stamps=0
 var index=0
 for id in catalog.TICKETS:
  var row=catalog.read(g.s,id)
  var item=catalog.TICKETS[id]
  var x=19+(index%5)*194
  var y=83+(index/5)*202
  h.box(x,y+5,184,192,"0b3341",18)
  h.box(x,y,184,192,WHITE,18)
  h.box(x+6,y+6,172,99,SKY[index],14)
  var cx=x+92
  var cy=y+54
  if index<8:
   h.dot(cx+58,cy-23,12,"fff2b7")
   for j in 4:h.dot(cx-63+j*7,cy-24-5*sin(j*1.1),5+j%2*3,"fffdf6c9")
  else:
   for j in 15:h.dot(cx-73+posmod(j*97,146),cy-37+posmod(j*23,71),1+j%2,"ffd681")
  icon(h,id,cx,cy+2*sin(g.time*2+index))
  h.text(item[0],cx,y+123,21,INK,171)
  h.text(item[1],cx,y+150,14,"446367",170)
  h.dot(x,y+161,5,"154753")
  h.dot(x+184,y+161,5,"154753")
  if row.rounds>0:
   stamps+=1
   h.text("★  Best %d"%row.best,cx,y+175,15,item[2],162)
  else:h.text("Play  →",cx,y+175,15,item[2])
  g.hit(g.rect(x,y,184,192),prefix+"play:"+id)
  index+=1
 h.text("Bay Festival",125,47,32,"fff1c8")
 h.btn(265,24,173,45,"My collection","b3ecd9")
 g.hit(g.rect(265,24,173,45),prefix+"cabinet")
 h.text("Cleared  %d / 10"%stamps,631,47,18,GOLD)
 for i in 10:h.dot(716+i*12,48,4,GOLD if i<stamps else "497582")
 h.btn(856,24,124,45,"To the street","fff1d4",INK)
 g.hit(g.rect(856,24,124,45),prefix+"back")

static func icon(h,id,x,y):
 h.oval(x,y+31,52,7,"152c4636")
 match id:
  "mini","kart":
   var paint=RED if id=="mini" else "217ca3"
   h.box(x-42,y-19,16,31,paint,5)
   h.box(x-57,y-23,36,9,INK,4)
   h.box(x-21,y-21,41,34,INK,12)
   h.box(x-16,y-17,31,19,"7acede",8)
   if id=="kart":
    h.dot(x-5,y-17,20,"ffac26")
    h.box(x-10,y-23,26,12,INK,6)
    h.line(x-7,y-20,x+9,y-20,"68ccdd",3)
   h.box(x-48,y-4,99,26,paint,9)
   h.box(x-49,y+7,100,6,WHITE,3)
   h.box(x+44,y+2,9,9,GOLD,3)
   for dx in [-29,31]:
    h.dot(x+dx,y+19,15,INK)
    h.dot(x+dx,y+19,8,"93afb6")
    h.dot(x+dx,y+19,4,WHITE)
  "hide":
   h.dot(x,y,29,"673f35")
   h.oval(x,y+2,24,22,"ffcf9e")
   h.oval(x-11,y-9,17,9,"673f35")
   for dx in [-10,10]:
    h.dot(x+dx,y+4,4,INK)
    h.dot(x+dx-1,y+3,1.5,WHITE)
   for j in 9:
    var cx=x-54+j*13
    var cy=y+9+20*sin(j*PI/8)
    h.dot(cx,cy,16,"2b7857")
    h.dot(cx,cy-6,13,"6bb85d" if j%2 else "58a664")
    if j%3==0:h.dot(cx-5,cy-7,4,"fdec8a")
  "gull":
   h.oval(x-7,y+11,33,16,WHITE)
   h.poly([Vector2(x-4,y+17),Vector2(x-54,y-24),Vector2(x-14,y-12),Vector2(x+4,y+8)],"e1edf1")
   h.dot(x+16,y-6,19,WHITE)
   h.dot(x+22,y-9,4,INK)
   h.poly([Vector2(x+31,y-5),Vector2(x+56,y+1),Vector2(x+30,y+6)],"f79631")
   for j in 4:h.box(x+35+j*5,y-2+abs(j-1)*3,4,25,GOLD,2)
   h.box(x+33,y+12,24,20,RED,5)
  "tide":
   for i in 6:h.dot(x+36+i%2*12,y+12-i*8,3+i%3,"d2fff2")
   h.poly([Vector2(x-15,y),Vector2(x-57,y-23),Vector2(x-57,y+23)],"ed693c")
   h.oval(x,y,39,27,"ed7235")
   for dx in [-15,11]:h.oval(x+dx,y,7,25,WHITE)
   h.dot(x+23,y-5,6,INK)
   h.dot(x+22,y-7,2,WHITE)
  "auction":
   h.box(x-43,y-34,86,40,"965335",12)
   h.box(x-43,y-25,86,14,"bd7040",6)
   h.box(x-45,y-8,90,41,"814831",6)
   for dx in [-29,20]:h.box(x+dx,y-32,9,65,"e9aa4b",4)
   h.box(x-45,y-6,90,8,GOLD,3)
   h.box(x-11,y-7,22,23,GOLD,4)
   h.dot(x,y+3,4,INK)
   h.line(x,y+4,x,y+11,INK,4)
  "cart":
   for j in 4:h.dot(x-20+j*14,y-11-j%2*6,12,[RED,GOLD,"529f59",RED][j])
   h.box(x-26,y-13,68,31,"fcfaf2",6)
   for j in 7:h.box(x-21+j*9,y-9,5,22,"709ba3",2)
   h.line(x-33,y-24,x-28,y+24,INK,5)
   h.line(x-50,y-26,x-33,y-24,RED,7)
   h.line(x-28,y+23,x+37,y+23,INK,4)
   for dx in [-20,29]:h.dot(x+dx,y+29,7,INK)
  "golf":
   h.oval(x,y+19,67,19,"7fbb47")
   h.oval(x+15,y+22,15,6,INK)
   h.line(x+15,y-36,x+15,y+20,INK,4)
   h.poly([Vector2(x+15,y-37),Vector2(x+56,y-26),Vector2(x+15,y-14)],RED)
   h.dot(x-25,y+5,18,WHITE)
   for i in 5:h.dot(x-34+i*4,y+10+i%2*4,2,"c9ded6")
  "night":
   for j in 3:
    var cx=x-44+j*44
    var cy=y-9+j%2*17
    h.line(cx,cy-26,cx,cy+33,GOLD,3)
    h.oval(cx,cy,19,23,RED)
    h.oval(cx,cy,12,22,"ff9846")
    h.oval(cx,cy,6,21,"ffcc69")
    for dy in [-22,20]:h.box(cx-10,cy+dy,20,6,"73313c",2)
  "ghost":
   h.dot(x,y-6,30,"cef5ed")
   h.box(x-30,y-5,60,29,"cef5ed")
   for i in 3:h.dot(x-20+i*20,y+22,10,"cef5ed")
   for dx in [-11,11]:h.oval(x+dx,y-7,5,8,"43375e")
   h.oval(x,y+6,4,6,"43375e")
