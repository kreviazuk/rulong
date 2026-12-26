extends RefCounted

const Catalog=preload("res://scripts/features/festival/catalog.gd")
const Mini=preload("res://scripts/features/festival/mini.gd")
const Night=preload("res://scripts/features/festival/night.gd")
const Ocean=preload("res://scripts/features/festival/tide_art.gd")
const PAPER="fff4d9"
const DARK="312f3a"
const GOLD="ffcf67"

static func cup(h,x,y,earned):
 var gold=GOLD if earned else "866e66"
 var shade="bc6933" if earned else "564f51"
 for side in [-1,1]:
  h.dot(x+side*25,y-10,16,gold)
  h.dot(x+side*25,y-10,10,"4d3a3b")
 h.box(x-7,y+16,14,25,shade)
 h.box(x-26,y+36,52,10,shade,5)
 h.box(x-30,y-28,60,51,gold,21)
 h.box(x-33,y-31,66,10,gold,4)
 h.text("★" if earned else "?",x,y-4,23,shade)

static func draw(g,h,prefix,home):
 var garage=Catalog.read(g.s,"mini").data
 var fish=Catalog.read(g.s,"tide").data.get("counts",[0,0,0,0,0,0,0,0])
 var gifts=int(Catalog.read(g.s,"night").data.get("prizes",0))
 var cups=int(garage.get("cups",0))
 h.box(0,0,1000,500,"794b3b")
 for i in 26:h.line(i*40,0,i*40,500,"6b4235",3)
 h.box(0,0,1000,72,"322b36")
 h.text("My collection",125,35,27,PAPER)
 h.text("Bay Festival   ·   Trophies, racers & souvenirs",520,36,19,"f3c88a")
 h.btn(831,12,152,48,"Apartment" if home else "Festival",PAPER)
 g.hit(g.rect(831,12,152,48),prefix+"back")
 h.box(19,92,599,211,"493438",14)
 h.box(19,317,599,166,"493438",14)
 h.text("Mini 4WD garage",120,120,20,GOLD)
 Mini.Art.new().car(h,Vector2(123,201),-.38,4.3,Mini.PAINT[int(garage.get("paint",0))])
 h.text("Current body  ·  Gears %d"%garage.get("gears",0),122,273,16,PAPER)
 for i in 3:
  var x=292+i*125
  cup(h,x,176,cups&(1<<i))
  var record=int(garage.get("time"+str(i),0))
  h.text(Mini.NAMES[i],x,249,18,PAPER)
  h.text("%.2f s"%(record*.01) if record>0 else "Race to enter",x,276,15,"ddb995")
 h.text("Night market prizes",121,349,19,GOLD)
 for i in 9:
  var owned=gifts&(1<<i)
  var x=123+(i%3)*196
  var y=383+(i/3)*35
  h.text(("★  " if owned else "☆  ")+Night.PRIZES[i/3][i%3],x,y,17,PAPER if owned else "ac8f82")
 h.box(636,92,344,391,"153b4a",14)
 h.box(647,105,322,286,"22768a",14)
 for j in 20:h.dot(659+j*15,374-fposmod(h.time*20+j*67,230),j%4+2,"a8edeb70")
 var total=0
 for i in 8:
  if fish[i]<1:continue
  total+=1
  Ocean.animal(h,i,696+(i%3)*106+10*sin(i+h.time),196+(i/3)*78+5*cos(h.time+i),.97,1 if i%2 else -1,false)
 h.text("My aquarium   %d / 8"%total,808,135,21,"dcfdf7")
 if total==0:h.text("Find your first friend at White Beach",808,248,17,"c7fafa")
 h.btn(660,407,297,57,"Visit aquarium",GOLD)
 g.hit(g.rect(660,407,297,57),prefix+"tank")
