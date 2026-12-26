extends RefCounted
const A=preload("res://scripts/features/lights/family_art.gd")
const V=preload("res://scripts/features/lights/visit_art.gd")
const Props=preload("res://scripts/features/lights/childhood_art.gd")
const C=preload("res://scripts/features/lights/chapters_book.gd")
const PAPER="fff8df"
const BRICK="c65d46"
const GOLD="ffcb57"
const SHADE="8f503b"
const INK="254258"
const SEA="367476"
const LEAVES="77b863"
const SWATCH=["258681","e7a23f","ce5c72"]

# All scenes share the same framed stage. The picture becomes a keepsake
# after each activity and can still be seen in an earlier generation.
static func tree(h,x,y,tint):
 h.oval(x,y,31,6,"35452e42")
 h.box(x-6,y-71,12,73,SHADE,5)
 for side in [-1,1]:h.line(x,y-30,x+side*14,y-53,SHADE,7)
 for i in 5:
  var a=i*TAU/5
  h.dot(x+sin(a)*19,y-76+cos(a)*20,19,tint if i%2 else "448c58")
 h.dot(x,y-82,23,tint)
 for i in 11:h.oval(x+sin(i*22)*20,y-72+cos(i*22)*24,4,2.6,"fae682")

static func sea(h,sunset):
 h.box(23,87,393,289,"f4ba96" if sunset else "a0deda",15)
 h.dot(350,140,29,"ffecad")
 for j in 2:
  var x=56+177*j+sin(h.time*.4+j)*8
  for i in 6:h.dot(x+i*11,142-j*26-sin(i*.61)*8,10+i%3*3,"fff9e4c9")
 for i in 5:h.oval(71+i*74,216,47,28+12*sin(i*2),"689e92")
 h.box(23,206,393,97,"599da6")
 for i in 16:C.wave(h,35+posmod(87*i,353),217+posmod(i*41,66),20,h.time+i)
 h.box(23,272,393,102,"97bd66",12)
 h.box(23,270,393,19,"80b470")
 for i in 22:h.dot(36+posmod(101*i,369),296+i%3*20,3,GOLD if i%3 else PAPER)

static func college(h):
 h.box(66,161,305,122,BRICK,6)
 h.box(59,152,319,14,INK,5)
 for i in 7:
  var x=86+i*44
  for j in 2:
   var y=178+j*47
   h.box(x-13,y,28,36,"f5d698",4)
   h.box(x-10,y+3,22,29,SEA,3)
   h.line(x+1,y+4,x+1,y+33,PAPER,2)
   h.line(x-10,y+16,x+11,y+16,PAPER,2)
 h.box(149,156,137,130,"f1bd74",3)
 for i in 4:
  var x=163+i*36
  h.box(x-7,161,15,116,PAPER,3)
  h.box(x-10,170,21,9,"e99648",3)
  h.box(x-10,268,21,12,"f8dca1",3)
 h.poly([Vector2(138,157),Vector2(218,99),Vector2(299,157)],INK)
 h.poly([Vector2(148,156),Vector2(218,108),Vector2(288,156)],"328281")
 h.dot(218,135,15,PAPER)
 h.line(218,135,218,125,INK,2.5)
 h.line(218,135,226,138,INK,2.5)
 h.box(140,154,156,11,PAPER,3)
 h.box(179,181,78,25,INK,4)
 h.text("MAPLE",218,194,16,PAPER,75)
 h.box(198,222,39,60,SHADE,5)
 h.dot(218,225,20,SHADE)
 h.dot(218,226,14,"eeaa59")
 h.box(200,231,37,47,"844334")
 for i in 3:h.box(144-i*6,278+i*6,151+i*12,6,"feebbe" if i%2 else "dc9d64",2)
 h.poly([Vector2(167,296),Vector2(265,296),Vector2(316,373),Vector2(100,373)],"e8cb92")
 tree(h,64,307,"99bd4a")
 tree(h,369,315,"df8952")

static func room(h,tint):
 h.box(23,87,393,288,"f3d7ab",15)
 for i in 20:h.line(33+i*19,100,33+i*19,277,"faf0c3",3)
 h.box(23,270,393,104,"be794e",12)
 for i in 5:h.box(25,273+i*20,389,17,"d99260",7)
 h.box(42,108,128,126,SHADE,9)
 h.box(47,113,118,116,PAPER,6)
 h.box(52,118,108,106,"87d1da",5)
 h.dot(133,145,17,"fff1b7")
 h.box(52,190,108,33,"5aa8ad")
 h.box(104,116,5,109,PAPER)
 h.box(49,164,113,6,PAPER)
 h.box(39,229,138,9,SHADE,3)
 h.box(177,126,213,85,INK,10)
 h.box(183,132,201,73,tint,7)
 h.box(179,209,213,8,SHADE,3)
 h.box(60,253,318,45,SHADE,5)
 h.box(54,249,330,12,"f4b253",7)
 V.potted(h,89,230)
 V.gift(h,344,228,0)
 h.oval(215,333,153,29,"a9523c")
 h.oval(215,331,148,25,"ffca78")
 h.oval(215,330,137,19,tint)

static func graduation(h,x,y):
 h.poly([Vector2(x-58,y-1),Vector2(x,y-23),Vector2(x+58,y-1),Vector2(x,y+21)],INK)
 h.line(x+34,y,x+36,y+29,GOLD,3)
 h.dot(x+36,y+30,5,GOLD)

static func product(h,type,x,y,step):
 h.oval(x,y+16,47,8,"32261642")
 match type:
  0:
   h.oval(x,y+10,46,9,PAPER)
   if step>=1:h.box(x-33,y-13,66,24,"b85c38",6)
   if step>=2:
    h.box(x-34,y-16,68,13,"fbbe72",6)
    for j in 6:h.dot(x-28+j*11,y-13,6,PAPER)
   if step>=3:
    h.box(x-30,y-28,60,14,PAPER,7)
    for j in 4:
     h.dot(x-21+j*14,y-28,6,"dc3d45")
     h.dot(x-23+j*14,y-30,2,"ef9b83")
  1:
   h.box(x-37,y-43,74,57,SHADE,5)
   h.box(x-32,y-38,64,47,PAPER,2)
   if step>=1:h.box(x-28,y-33,56,38,"8ccdd3",2)
   if step>=2:
    h.dot(x+13,y-22,8,GOLD)
    h.box(x-28,y-9,56,14,SEA,2)
   if step>=3:h.poly([Vector2(x-23,y-7),Vector2(x-8,y-27),Vector2(x+13,y-7)],PAPER)
  2:
   h.box(x-39,y+10,78,6,"b57a50",3)
   if step>=1:h.poly([Vector2(x-39,y-6),Vector2(x+40,y-6),Vector2(x+25,y+10),Vector2(x-25,y+10)],BRICK)
   if step>=2:h.line(x,y-5,x,y-56,SHADE,4)
   if step>=3:
    h.poly([Vector2(x-3,y-52),Vector2(x-3,y-10),Vector2(x-32,y-10)],PAPER)
    h.poly([Vector2(x+3,y-45),Vector2(x+3,y-10),Vector2(x+28,y-10)],GOLD)

static func studio(h,tint):
 h.box(46,109,348,175,"ffedcd",10)
 h.box(59,123,322,143,"559496",6)
 h.box(67,130,306,128,"b8ddd6",3)
 h.box(207,139,12,120,PAPER)
 for i in 12:
  var x=40+i*30
  var c=PAPER if i%2 else tint
  h.box(x,113,30,32,c)
  h.dot(x+15,145,15,c)
 h.box(60,271,316,80,"b96644",8)
 h.box(55,270,326,12,"ffcb71",5)
 for i in 15:h.box(70+i*20,284,8,61,"ec965a",3)
 h.box(125,295,188,39,tint,10)

static func render(h,f,banner,subtitle):
 var c=h.data.get("school",{})
 var firm=h.data.get("firm",{})
 var tab=f.tab
 var portrait=f.mode=="result"
 var topic=f.scene if portrait else tab
 if tab==4 and not portrait:topic=f.preview_kind(h)
 var id=int(c.get("major",f.major))
 var brand=int(firm.get("brand",f.brand))
 h.box(15,81,409,362,"e0bc82",20)
 h.box(15,77,409,362,PAPER,20)
 sea(h,topic>=2)
 if topic==0:
  if f.mode in ["class","hall"] and not portrait:
   room(h,SEA)
   h.text("Dorm room" if f.mode=="hall" else C.MAJORS[id],283,151,18,PAPER,190)
   h.text(C.ROOMS[f.hall] if f.mode=="hall" else "Class %d of 3"%(c.dates.size()+1),283,181,17,GOLD,190)
   A.actor(h,157,341,0,1.35,.25)
   if f.mode=="class":product(h,id,293,332,int(c.step))
   else:
    Props.item(h,298,316,["bag","book","pencil"][f.hall])
    V.mug(h,253,309,h.time)
  else:
   college(h)
   A.actor(h,216,352,0,1.35,.25+.18*sin(h.time*2))
   if c.get("grad",0) or f.mode=="degree":
    graduation(h,216,218)
    h.box(175,290,83,39,PAPER,6)
    h.text("Diploma",216,309,16,INK,78)
    h.dot(251,324,7,BRICK)
 elif topic==1:
  var tint=SWATCH[brand]
  studio(h,tint)
  A.actor(h,150,304,0,1.22,.4)
  var pieces=3
  if f.mode=="order":pieces=int(firm.order[2])
  product(h,int(firm.get("type",f.major)),297,253,pieces)
  h.box(54,269,327,13,"ffcb71",5)
  h.text(C.THEMES[brand],219,314,19,PAPER,178)
  V.potted(h,70,324)
  V.potted(h,371,324)
 elif topic==2:
  tree(h,84,292,"ed9c4f")
  tree(h,338,303,"ca7352")
  h.box(108,235,224,57,"ac6141",9)
  for i in 3:h.box(100,227+23*i,240,18,"d18a4e",4)
  A.actor(h,214,343,5,1.42,.3)
  V.potted(h,114,326)
  Props.item(h,304,319,"book")
 elif topic==3:
  room(h,"bc655a")
  h.text("Three generations",283,168,19,PAPER,185)
  A.actor(h,130,341,5,1.28,.33)
  A.actor(h,305,343,2,1.22,.12)
  if not h.data.get("kin",{}).is_empty() or portrait or tab==4:
   A.actor(h,219,338,f.child+1,.8,.6+.25*sin(h.time*2.3))
   Props.item(h,248,319,"teddy")
 else:
  tree(h,70,299,"eb8754")
  tree(h,370,303,"99bd4a")
  A.actor(h,157,337,0,1.4,.4)
  A.actor(h,280,337,3,1.37,.4)
  A.heart(h,218,179,1.7+.12*sin(h.time*2))
  V.letter(h,216,304)
 if portrait:
  for i in 25:
   var x=42+posmod(i*91,355)
   var y=107+fposmod(i*79+h.time*38,226)
   h.line(x,y,x+6,y+sin(i+h.time)*4,[BRICK,PAPER,GOLD,SEA][i%4],4)
 h.box(25,366,389,62,PAPER,12)
 h.text(banner,220,385,20,INK,374)
 h.text(subtitle,220,411,16,SEA,370)
