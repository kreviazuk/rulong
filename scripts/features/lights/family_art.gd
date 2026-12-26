extends RefCounted

const BLUE="214957"
const WATER="286978"
const GREEN="247962"
const SHELL="fffaec"
const GOLD="ffcc64"
const CORAL="d95746"
const PAPER="f9edd4"
const WOOD="9d593e"
const HAIR=["5e3c39","8e4933","41364b","4a302e","8b5738","694436"]
const SKIN=["f9c598","e6a478","ffcf9f","c58964","ffdbb0"]
const SHIRT=["ef8644","d95763","348d9e","6eb46c","986ebb","eeae3b"]

static func actor(h,x,y,id,size=1.,swing=0.,smile=true):
 var hair=HAIR[id%HAIR.size()]
 var skin=SKIN[id%SKIN.size()]
 var cloth=SHIRT[id%SHIRT.size()]
 var b=sin(h.time*2.8+id*.8)*1.2
 var s=size
 h.oval(x,y+2*s,32*s,6*s,"3d302936")
 for sign_ in [-1,1]:
  h.box(x+sign_*10*s-6*s,y-32*s,12*s,27*s,"4c5066",4)
  h.oval(x+sign_*12*s,y-5*s,10*s,6*s,"503847")
 y+=b*s
 for side in [-1,1]:
  var arm=x+side*(24+swing*6)*s
  var up=y-(37+swing*23)*s
  h.line(x+side*12*s,y-48*s,arm,up,cloth,10*s)
  h.dot(arm,up,6*s,skin)
 h.box(x-18*s,y-59*s,36*s,35*s,cloth,10)
 h.box(x-17*s,y-34*s,34*s,4*s,"ffefcf",2)
 h.oval(x,y-55*s,9*s,6*s,SHELL)
 h.oval(x,y-76*s,31*s,28*s,hair)
 if id%3==1:
  for side in [-1,1]:
   h.dot(x+side*25*s,y-95*s,13*s,hair)
   h.dot(x+side*21*s,y-91*s,4*s,GOLD)
 for side in [-1,1]:
  h.dot(x+side*27*s,y-70*s,6*s,skin)
 h.oval(x,y-72*s,27*s,22*s,skin)
 for i in 5:
  var dx=i*10-20
  h.oval(x+dx*s,y-(91+sin(i*.9+id)*3)*s,8*s,(8+cos(i*2))*s,hair)
 h.oval(x-8*s,y-98*s,10*s,2.3*s,"ffdfb532")
 for side in [-1,1]:
  var eye=x+side*11*s
  h.oval(eye+side*5*s,y-65*s,5*s,2.5*s,"ee8c75")
  if fposmod(h.time+id*.68,3.5)>.15:
   h.oval(eye,y-73*s,4*s,5.6*s,"39283d")
   h.dot(eye-s,y-75*s,1.8*s,SHELL)
  else:h.line(eye-4*s,y-73*s,eye+4*s,y-73*s,hair,2.*s)
  h.line(x,y-60*s,eye*.4+x*.6,y-(63 if smile else 58)*s,"8a493b",2.*s)
 h.dot(x,y-68*s,1.8*s,"df9265")

static func heart(h,x,y,s,paint=CORAL):
 h.dot(x-4*s,y,6*s,paint)
 h.dot(x+4*s,y,6*s,paint)
 h.poly([Vector2(x-9*s,y+3*s),Vector2(x+9*s,y+3*s),Vector2(x,y+13*s)],paint)
 h.dot(x-5*s,y-2*s,s*1.8,SHELL)

static func room(h,school=false):
 h.box(0,0,1000,450,PAPER)
 h.box(17,15,452,320,"d3a377",22)
 h.box(22,20,442,306,"efd0a2" if not school else "aedcc9",19)
 for i in 27:h.line(36+i*16,29,36+i*16,229,"ffffff4f",2)
 h.box(24,229,438,93,"bc7854",13)
 for i in 4:h.box(24,231+i*21,438,19,"d8986c",4)
 h.box(25,216,436,13,WOOD)
 h.box(49,47,388,143,WOOD,12)
 h.box(55,53,376,130,SHELL,8)
 h.box(60,58,366,121,"77c7d4",7)
 h.dot(377,94,24,"fff0bc")
 for i in 6:
  var x=88+i*56
  h.oval(x,151,28,22+12*sin(i),"6fab9d")
 h.box(60,148,366,30,"4998ae")
 for j in 9:
  var x=74+j*39+sin(j+h.time)*4
  h.line(x,158+j%4*4,x+17,158+j%4*4,"9fe1dd",2)
 for dx in [97,274]:h.box(60+dx,58,6,121,SHELL)
 h.box(44,177,397,10,"f8dfb4",3)
 if school:
  h.box(96,76,297,107,"f9c279",5)
  h.box(102,81,285,96,"226c5b",3)
  h.text("Maple Bay   ·   Growing Up",245,113,20,"f9f8c5")
  for i in 13:h.dot(142+i*17,143+5*sin(i*.8),3,SHELL)
  h.box(264,164,71,12,"d79c53",4)
 else:
  h.box(109,181,266,84,"928084",20)
  h.box(114,177,256,66,"6fa6a2",17)
  h.box(115,226,254,32,"489793",16)
  for j in [83,351]:
   h.box(j,200,49,62,"5d9996",15)
   h.box(j+9,200,32,10,"80bab0",6)
 plant(h,62,270)
 plant(h,426,276)

static func plant(h,x,y):
 for i in range(-2,3):
  var a=x+6*i
  var b=y-62+8*abs(i)
  h.line(x,y-21,a,b,"326051",3)
  h.oval(a,b,7,13,"487e57" if i%2 else "75ac61")
 h.box(x-12,y-25,24,26,"bc6045",6)
 h.box(x-15,y-27,30,7,"ef9c6a",3)

static func tabs(h,names,idx):
 var w=483./names.size()
 for i in names.size():
  h.btn(487+w*i,20,w-8,49,names[i],BLUE if idx==i else "eddfc6",SHELL if idx==i else BLUE,17)

static func tab(names,p):
 if not Rect2(487,20,483,49).has_point(p):return -1
 return int((p.x-487)*names.size()/483.)

static func sidebar(h):
 h.box(487,86,477,340,SHELL,21)

static func confirm(h,title,description):
 h.box(0,0,1000,450,"142538b9")
 h.box(239,101,522,252,SHELL,21)
 h.text(title,500,156,24,BLUE,488)
 h.text(description,500,214,18,WATER,472)
 h.btn(266,269,218,57,"Never mind",PAPER)
 h.btn(514,269,218,57,"Confirm",GOLD)

static func yes(p):
 return Rect2(514,269,218,57).has_point(p)

# Draw only the part of the field that changes during an outing.
static func outing(h,where,done):
 if where==2:
  h.box(106,181,265,90,"e8bc89",11)
  for i in 7:
   h.box(110+i*37,190,34,66,"c88856",6)
   h.dot(128+i*37,202,3,SHELL)
  h.box(97,174,285,13,"fef2dc",4)
  for i in 3:
   var x=116+i*123
   h.oval(x,170,24,8,SHELL)
   if i<done:
    h.oval(x,165,21,10,"ab633a")
    h.oval(x,161,21,10,GOLD)
    for j in 5:h.dot(x+sin(j*2)*12,161+cos(j*2)*5,2,"8d482a")
  return
 var sunset=where==0
 h.box(22,20,442,306,"f59886" if sunset else "78cddf",18)
 var sky=["f99582","ffa97d","ffba75","ffcd83","ffdc92","ffebae"] if sunset else ["79cde2","82d5e8","8ddcea","96dfee","a4e3eb","baedef"]
 for i in sky.size():h.box(22,40+i*22,442,23,sky[i])
 for j in 5:
  var x=75+j*79+sin(h.time*.4+j)*17
  var y=53+sin(j*3)*45
  h.oval(x,maxf(y,48),29,9,"ffffff72")
  h.oval(x+9,maxf(y,48)-4,15,12,"ffffff84")
 h.dot(246,162,45,"ffda9499")
 h.dot(246,162,34,"fff2b8")
 for i in 10:
  h.oval(47+i*43,169,23,20+sin(i*.8)*14,"9d7490" if sunset else "599987")
 h.box(22,166,442,60,"8b83aa" if sunset else "48adbd")
 for i in 14:
  var x=245+sin(h.time*.6+i)*15
  h.oval(x,169+i*3,32-i*2,1.7,"ffecadaa")
 h.box(22,224,442,102,"f8c88b" if sunset else "9bca5c",18)
 h.box(22,213,442,36,"f8c88b" if sunset else "9bca5c")
 for i in 17:
  var x=43+24*i
  var y=242+sin(i*3.7)*22
  if sunset:h.oval(x,y,5+i%3,2,"d38e55")
  else:
   h.line(x,y,x,y+9,"558a45",3)
   h.dot(x,y,5,"fffdf2")
   h.dot(x,y,2,"ed8835")
 if sunset:
  for sign_ in [-1,1]:
   h.line(237,189,237+sign_*38,280,WOOD,6)
  h.box(199,194,78,59,SHELL,2)
  if done>0:h.box(204,198,68,50,"fdae85")
  if done>1:
   h.dot(238,224,11,"ffe5a1")
   h.box(204,225,68,23,"7887a5")
  if done>2:
   h.line(234,232,234,243,SHELL,2)
   h.line(240,236,244,236,SHELL,2)
   h.poly([Vector2(247,207),Vector2(247,227),Vector2(259,227)],SHELL)
   h.line(244,229,261,229,WOOD,3)
 else:
  for i in 8:
   for j in 3:h.box(184+i*14,255+j*10,15,11,"fff5dd" if (i+j)%2 else "df6855")
  h.dot(240,237,27,WOOD)
  h.dot(240,237,21,"d9bb65")
  h.box(201,234,78,32,WOOD,8)
  for i in 4:h.box(203,235+i*7,74,4,"d29153",2)
  for i in done:
   h.dot(222+i*30,234,11,CORAL)
   h.oval(226+i*30,222,5,3,GREEN)

static func board(h,lesson,step):
 h.box(102,81,285,96,"226c5b",3)
 if lesson==0:
  h.box(183,89,125,80,"e2deb3",3)
  if step>0:h.box(189,95,113,68,"82d6e7",2)
  if step>1:
   h.box(189,139,113,24,"3888ab")
   h.dot(213,117,12,GOLD)
   h.line(211,153,235,153,SHELL,2)
   h.line(250,147,281,147,SHELL,2)
  if step>2:
   h.poly([Vector2(250,106),Vector2(250,138),Vector2(271,138)],SHELL)
   h.line(244,140,272,140,WOOD,4)
 elif lesson==1:
  h.box(124,143,236,14,"ce7653",3)
  for i in 19:h.box(134+i*12,143,4,5,SHELL)
  h.line(338,94,338,143,SHELL,4)
  h.poly([Vector2(339,92),Vector2(363,102),Vector2(339,112)],GOLD)
  var x=150+step*66
  h.dot(x,105,9,"fac692")
  h.line(x,117,x,128,CORAL,11)
  var swing=7*sin(h.time*9)
  for i in [-1,1]:
   h.line(x,115,x+i*13,121+i*swing,"fac692",4)
   h.line(x,129,x+i*(10+swing*.5),142,"a1daeb",5)
 else:
  if step>0:
   h.box(164,117,164,26,"f38359",7)
   h.box(176,137,141,6,CORAL)
  if step>1:
   h.box(225,94,51,35,"97b4bd",8)
   for i in 4:h.box(229+i*12,100,5,18,"4b6270",2)
  for i in 2:
   var x=209+i*77 if step==3 else 139+i*213
   h.dot(x,149,18,"283849")
   h.dot(x,149,8,GOLD)
