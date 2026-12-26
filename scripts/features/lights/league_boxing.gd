extends RefCounted

# Sixteen rounds on a pair of spring-loaded training pads.
var score=0
var finished=false
var set_index=0
var combo=0
var best=0
var blocks=0
var strikes=0
var beat=0.
var length=1.
var phase="ready"
var pattern=0
var side=0
var hand=-1
var mark=""
var flash=0.
var correct=false

func setup(seed_value):
 pattern=seed_value%53
 beat=.95

func result():return "%d guards   /   %d counters   /   Best chain  %d"%[blocks,strikes,best]

func cue():
 side=posmod(hash("%d pad %d"%[pattern,set_index]),2)
 phase="guard"
 length=1.04-set_index*.027
 beat=length
 correct=false
 hand=-1

func counter():
 phase="counter"
 side=posmod(pattern+set_index*7+side,2)
 beat=.86-set_index*.021
 length=beat
 hand=-1

func feedback(text):
 mark=text
 flash=.36

func input(kind,p):
 if kind=="cancel":
  hand=-1
  return
 if kind=="up":
  if phase=="guard":hand=-1
  return
 if kind!="down" or phase not in ["guard","counter"]:return
 var index=-1
 for i in 2:
  if Rect2(67+i*480,346,386,83).has_point(p) or p.distance_to(Vector2(258+i*484,198))<95:index=i
 if index<0:return
 hand=index
 if phase!="counter":return
 if index==side:
  strikes+=1
  combo+=1
  best=maxi(combo,best)
  var reward=(10 if correct else 5)+mini(5,combo)
  score+=reward
  feedback("Counter +%d"%reward)
 else:
  combo=0
  feedback("Wrong pad")
 phase="reset"
 beat=.35

func tick(dt):
 flash=maxf(0.,flash-dt)
 beat-=dt
 if beat>0:return
 match phase:
  "ready":cue()
  "guard":
   correct=hand==side
   if correct:
    score+=10
    blocks+=1
    feedback("Blocked  +10")
   else:
    combo=0
    feedback("Missed guard")
   counter()
  "counter":
   combo=0
   feedback("Too slow")
   phase="reset"
   beat=.35
  "reset":
   set_index+=1
   if set_index>=16:finished=true
   else:cue()

func glove(h,x,y,s,active):
 var bg="e95351" if active else "4674bc"
 var shade="812e49" if active else "2c4176"
 h.box(x-38,y+28,76,48,shade,10)
 h.box(x-37,y+42,74,11,"f4e8ae",4)
 h.oval(x,y,59,58,shade)
 h.oval(x,y-7,54,48,bg)
 h.oval(x+41*s,y+9,23,29,bg)
 h.oval(x-10*s,y-31,22,9,"ffffff4a")

func draw(h):
 h.box(0,0,1000,450,"29254b")
 for i in 20:
  var x=i*55
  h.box(x,57,48,239,"353356")
  h.box(x,57,48,6,"f4975e")
 h.poly([Vector2(112,62),Vector2(212,62),Vector2(482,310),Vector2(18,310)],"ffaf5721")
 h.poly([Vector2(798,62),Vector2(898,62),Vector2(982,310),Vector2(518,310)],"ffaf5721")
 for i in 3:
  h.box(0,128+i*60,1000,12,["d34e54","f9dfba","477ac3"][i])
  h.box(0,129+i*60,1000,3,"ffffff4a")
 h.box(0,281,1000,169,"403968")
 for i in 2:
  var x=258+i*484
  var lit=i==side and phase in ["guard","counter"]
  var color=("ffbb5e" if phase=="guard" else "8af4c8") if lit else "936b9b"
  var y=196
  var r=76.+(1.-beat/length)*19. if lit and phase=="guard" else 76.
  h.oval(x,273,73,11,"20182a55")
  h.dot(x,y,r+9,"191b36")
  h.dot(x,y,r+5,color)
  h.dot(x,y,r-2,"423357")
  h.dot(x,y,r-10,color)
  h.dot(x,y,r-22,"39294a")
  h.text("HOLD" if lit and phase=="guard" else ("TAP!" if lit else ["L","R"][i]),x,y,32,color,119)
  if hand==i:glove(h,x+24*(1-i*2),y+16,1-i*2,true)
  else:glove(h,x+77*(1-i*2),257,1-i*2,false)
 overlay(h)

func overlay(h):
 for i in 2:
  var active=side==i and phase in ["guard","counter"]
  var status=("HOLD" if phase=="guard" else "TAP!") if active else ["L","R"][i]
  h.text(status,258+i*484,195,27,"ffcb61" if active and phase=="guard" else ("92ffce" if active else "fff8eb"),94)
  h.btn(67+i*480,346,386,83,["LEFT","RIGHT"][i],"ffda82" if hand==i else "e9e2e1","36325c",23)
 h.box(0,0,1000,53,"151832")
 h.text("ROUND   %d / 16"%mini(16,set_index+1),132,26,20,"ffe3b1")
 h.text("SCORE    %d"%score,500,26,24,"ffffff")
 h.text("CHAIN   %d"%combo,865,26,20,"ffe3b1")
 h.box(282,70,436,32,"211c3d",13)
 h.text("Hold amber until it lands. Then tap green.",500,86,17,"ffdc9b",417)
 h.box(383,146,234,109,"191933",15)
 var label={"ready":"Get ready","guard":"Block","counter":"Counter","reset":"Recover"}[phase]
 h.text(label,500,176,23,"fff3c7")
 h.box(404,202,192,16,"544873",7)
 h.box(404,202,192*clampf(beat/length,0.,1.),16,"9bf8c2" if phase=="counter" else "ffca61",7)
 h.text(mark if flash>0 else "Pads  /  2",500,237,16,"dfdaff")
