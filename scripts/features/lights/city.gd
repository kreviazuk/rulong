extends RefCounted

const INK="233f48"
const CREAM="fff7da"
const GOLD="ffba3e"
const MINT="7ad7ca"
const RED="f46d4d"
const ICONS={
 "gazette":preload("res://assets/planner.svg"),"phone":preload("res://assets/phone.png"),
 "chapters":preload("res://assets/briefcase.svg"),"parcels":preload("res://assets/house.png"),
 "drive":preload("res://assets/cab.svg"),"letters":preload("res://assets/envelope.svg"),
 "craft":preload("res://assets/parcel.svg")
}
const HINTS=["Headlines, events & votes","Friends, orders & photos","Campus to retirement","Renovate, rent & sell",
 "Shops and subway stops","Free drive & time trial","Pack and fly away","Choose how each tale ends",
 "Seven sports, one cup","Care, train & race","Cast, reel & collect","Clay, trains & toys"]
const SKY=["6bb6b3","ed9870","97a2cd","91be84","daa264","71aac5","8ecfc7","e59798","7995b2","8dbb99","5ba9bb","df9d68"]

static func draw(g,h,titles,prefix,keys):
 h.box(0,0,1000,450,"153849")
 for i in keys.size():
  var x=15+i%4*245
  var y=4+i/4*149
  var key=keys[i]
  h.box(x,y+4,233,139,"0b293b",17)
  h.box(x,y,233,139,"fff8ea",17)
  h.box(x+6,y+6,221,72,SKY[i],14)
  for j in 10:
   var u=x+21+j*21
   var v=y+41+20*sin(i+j*4.1)
   h.dot(u,v,2.+sin(g.time+j),"fff4d794")
  h.oval(x+116,y+69,47,5,"183a4826")
  var up=sin(i+g.time*1.6)*2.
  h.dot(x+116,y+42+up,31,"fff7da")
  if ICONS.has(key):h.ui.draw_texture_rect(ICONS[key],Rect2(x+88,y+14+up,56,56),false)
  else:badge(h,key,x+116,y+42+up)
  h.text(titles[key],x+116,y+96,21,"173c50",213)
  h.text(HINTS[i],x+116,y+121,16,"436761",212)
  g.hit(g.rect(x,y+50,233,139),prefix+key)

# Rounded 2.6-pixel ink edges match the existing 64-unit shop signs at 56 px.
static func shape(h,x,y,coords,fill):
 var pts=PackedVector2Array()
 for i in range(0,coords.size(),2):pts.append(Vector2(x+coords[i],y+coords[i+1]))
 h.poly(pts,fill)
 for i in pts.size():
  var a=pts[i-1]
  var b=pts[i]
  h.line(a.x,a.y,b.x,b.y,INK,2.6)
  h.dot(b.x,b.y,1.3,INK)

static func badge(h,key,x,y):
 match key:
  "trips":
   # Swept wings, a cream fuselage, coral tail and blue cockpit.
   shape(h,x,y,[-23,-7,-17,-12,3,-9,9,-3,12,17,7,22,0,4,-5,0],MINT)
   shape(h,x,y,[-22,10,-18,6,-12,9,12,-15,18,-18,22,-18,21,-12,17,-6,-7,13,-6,21,-10,24,-14,15],RED)
   h.line(x-11,y+11,x+16,y-12,CREAM,5)
   h.dot(x+16,y-12,3,CREAM)
   h.line(x+10,y-12,x+14,y-8,"317f96",3)
   for i in 3:h.dot(x+5-i*4,y-5+i*4,1.4,INK)
  "league":
   for side in [-1,1]:
    h.dot(x+side*14,y-8,10,INK)
    h.dot(x+side*14,y-8,7.4,GOLD)
    h.dot(x+side*14,y-8,5,INK)
    h.dot(x+side*14,y-8,2.6,CREAM)
   h.box(x-5,y+4,10,14,INK,3)
   h.box(x-2,y+5,4,11,GOLD,1)
   shape(h,x,y,[-15,-18,15,-18,14,-5,10,3,5,7,0,8,-5,7,-10,3,-14,-5],GOLD)
   h.box(x-18,y-22,36,8,INK,4)
   h.box(x-15,y-19.5,30,3,"ffe799",1)
   var star=[]
   for i in 10:
    var a=Vector2.from_angle(i*PI/5-PI*.5)*(7.1 if i%2==0 else 3.3)
    star.append(Vector2(x,y-5)+a)
   h.poly(star,CREAM)
   h.box(x-14,y+13,28,10,INK,3)
   h.box(x-11,y+15.5,22,5,"419989",1)
  "ranch":
   # Pony in profile. The dark mane runs down behind the halter.
   shape(h,x,y,[-16,16,-20,9,-17,2,-22,1,-17,-7,-19,-11,-10,-16,-6,-16,-6,-23,3,-17,8,-17,15,-10,21,-2,21,6,16,11,10,11,3,6,-1,7,4,20,-11,20],"de8648")
   shape(h,x,y,[-16,16,-20,9,-17,2,-22,1,-17,-7,-19,-11,-10,-16,-6,-16,-1,-11,-8,-4,-10,7,-10,17],"93543c")
   h.oval(x+14,y+3,6,5,"ffcf8d")
   h.dot(x+17,y+2,1.5,INK)
   h.dot(x+6,y-8,3.1,INK)
   h.dot(x+7,y-9,1,"ffffff")
   h.line(x+15,y-6,x+6,y+7,INK,4)
   h.line(x+15,y-6,x+6,y+7,MINT,2)
   h.line(x-6,y+3,x+7,y+5,INK,3)
   h.dot(x+7,y+5,2.7,GOLD)
  "marina":
   shape(h,x,y,[8,0,22,-11,20,0,22,12],GOLD)
   shape(h,x,y,[-8,-9,1,-18,10,-8,8,0],RED)
   h.oval(x-4,y+1,18,14,INK)
   h.oval(x-4,y+1,15.5,11.5,MINT)
   h.dot(x-13,y-1,2.5,INK)
   h.line(x-6,y-8,x-4,y+1,"34938f",3)
   h.line(x-4,y+1,x-6,y+10,"34938f",3)
   shape(h,x,y,[-1,4,9,0,5,9],GOLD)
   for i in 2:
    h.dot(x-15+i*6,y-13-i*6,3+i,INK)
    h.dot(x-15+i*6,y-13-i*6,1.3+i,"87d6ec")
   h.line(x-11,y+20,x+11,y+20,"4a99af",2.5)
  "metro":
   for side in [-1,1]:h.line(x+side*8,y+13,x+side*16,y+22,INK,3)
   h.line(x-12,y+19,x+12,y+19,INK,2)
   h.box(x-18,y-22,36,38,INK,7)
   h.box(x-15,y-19,30,32,MINT,5)
   h.box(x-13,y-13,26,15,INK,3)
   h.box(x-11,y-11,22,11,CREAM,2)
   h.box(x-1,y-11,2,12,INK)
   h.box(x-7,y-18,14,3,INK,1)
   for side in [-1,1]:
    h.dot(x+side*9,y+7,4,INK)
    h.dot(x+side*9,y+7,2.2,GOLD)
