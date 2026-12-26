extends "res://scripts/features/lights/outing_panel.gd"

const COATS=["bd653c","655261","e3b66b"]
const MANES=["773844","352e46","8c5837"]
const NAMES=["Clover","Pepper","Sunny"]
const GATES=[590.,1010.,1490.,1930.,2430.,2930.,3370.,3880.]
const GOAL=4240.
const SCHOOL=1770.
const SPOTS=[Vector2(356,195),Vector2(209,249),Vector2(279,202)]
const CAP=99999
var mode="paddock"
var brushing=0
var lesson=false
var speed=0.
var distance=0.
var jump=0.
var fatigue=0.
var sprint=false
var breath=0.
var delay=0.
var timer=0.
var gate=0
var cleared=0
var place=0
var note=""
var flash=0.
var gained=0
var rivals=[0.,0.]

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=9:return false
 for k in ["meal","groom","training"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not Num.integer(d.get("coat"),0,2) or not Num.integer(d.get("bond"),0,100):return false
 if not Num.integer(d.get("level"),0,10) or (d.level>0)!=(d.training>0):return false
 if d.level>2*s.day:return false
 if not Num.integer(d.get("races"),0,CAP) or not Num.integer(d.get("wins"),0,d.races):return false
 return Num.integer(d.get("best"),0,CAP) and (d.races>0)==(d.best>0)

var stage=preload("res://scripts/features/lights/ranch_stage.gd").new()
func mount(_h,g):stage.mount(g)
func release():stage.release()

func start(h):
 if h.data.is_empty():
  h.data.merge({"meal":0,"groom":0,"training":0,"level":0,"coat":0,"bond":0,"races":0,"wins":0,"best":0})

func suspend():
 hot.clear()
 if mode=="ride":mode="pause"

func back(_h):
 hot.clear()
 if mode=="paddock":return false
 if mode=="ride":suspend()
 elif mode=="pause":mode="ride"
 else:mode="paddock"
 return true

func act(h,op,v):
 hot.clear()
 var d=h.data
 if op=="home" and mode in ["pause","result","brush"]:
  mode="paddock"
  return
 if mode=="pause":
  if op=="resume":mode="ride"
  return
 if mode=="ride":
  if op=="pause":suspend()
  elif op=="jump" and delay<=0 and jump<=0 and fatigue<=0:
   if breath<6:return tell("Ease up to catch your breath")
   jump=.86
   breath-=6.
  elif op=="pace" and (sprint or breath>12):sprint=not sprint
  return
 if mode=="brush":
  if op!="spot" or brushing!=v:return
  brushing+=1
  if brushing==3:
   mode="paddock"
   if d.groom==h.s.day or not ready(h,10):return
   h.sim.advance(10)
   d.groom=h.s.day
   care(h,4,"Groomed")
  return
 if mode!="paddock":return
 match op:
  "coat":
   if d.meal or d.groom or d.races or d.training:return
   if v is int and v in range(3):
    d.coat=v
    h.save()
  "feed":
   if d.meal==h.s.day:return h.toast("Already fed today")
   if not ready(h,5,3):return
   h.sim.pay(3)
   h.sim.advance(5)
   d.meal=h.s.day
   care(h,3,"Fed")
  "brush":
   if d.groom==h.s.day:return h.toast("Already brushed today")
   if not ready(h,10):return
   mode="brush"
   brushing=0
  "train","race":
   var training=op=="train"
   if not ready(h,12 if training else 25,0 if training else 5):return
   if not training:h.sim.pay(5)
   h.sim.advance(12 if training else 25)
   h.save()
   lesson=training
   mode="ride"
   gate=0
   sprint=false
   distance=0.
   delay=1.25
   jump=0.
   fatigue=0.
   breath=100. if d.meal==h.s.day else 72.
   rivals=[0.,0.]
   timer=0.
   flash=0.
   speed=0.
   cleared=0
   gained=0

func care(h,amount,verb):
 var d=h.data
 var old=int(d.bond)
 d.bond=mini(100,old+amount)
 h.sim.event("%s %s at Pony Club."%[verb,NAMES[int(d.coat)]])
 h.save()
 h.toast("%s   /   Bond +%d"%[NAMES[int(d.coat)],d.bond-old])

func tell(label):
 note=label
 flash=.68

func high():
 return 91.*jump*(.86-jump)/(.43*.43)

func length():return SCHOOL if lesson else GOAL
func total():return 3 if lesson else 8

func tick(h,dt):
 if mode!="ride":return
 if delay>0:
  delay=maxf(0.,delay-dt)
  return
 timer+=dt
 jump=maxf(0.,jump-dt)
 fatigue=maxf(0.,fatigue-dt)
 flash=maxf(0.,flash-dt)
 if sprint:
  breath=maxf(0.,breath-dt*12.)
  if breath<=0:
   sprint=false
   tell("Catch your breath")
 else:breath=minf(100.,breath+dt*(7.2+h.data.bond*.055))
 speed=205.+h.data.level*2.+(57. if sprint else 0.)
 if fatigue>0:speed=74.
 distance+=dt*speed
 for i in 2:
  rivals[i]+=dt*(210.+i*17.+sin(timer*2.+i)*9.)
 if gate<total() and distance>=GATES[gate]:
  if high()>39.:
   cleared+=1
   tell("Clear!")
  else:
   fatigue=.75
   sprint=false
   tell("Clipped the rail")
  gate+=1
 if distance>=length():finish(h)

func finish(h):
 if mode!="ride" or distance<length():return
 mode="result"
 hot.clear()
 var d=h.data
 if lesson:
  if d.training<h.s.day and cleared>0 and d.level<10:
   gained=mini(10-int(d.level),2 if cleared==3 else 1)
   d.training=h.s.day
   d.level+=gained
   h.sim.event("Practiced jumps at Pony Club.")
 else:
  d.races=mini(CAP,int(d.races)+1)
  place=1
  for r in rivals:
   if r>distance:place+=1
  var t=roundi(timer*100.)
  if d.best==0 or t<d.best:d.best=t
  if place==1:
   d.wins=mini(int(d.races),int(d.wins)+1)
   h.sim.event("Won the cross-country race with %s!"%NAMES[int(d.coat)])
  Daily.benefit(h.sim,{"fun":9})
 h.save()

func draw(h):
 hot.clear()
 if mode in ["paddock","brush"]:
  paddock(h)
  return
 course(h)
 if mode=="ride":
  button(h,839,7,142,45,"Pause","pause",null,PAPER)
  button(h,26,377,454,61,"Ease up" if sprint else "Gallop","pace",null,MINT if sprint else PAPER,20)
  button(h,512,377,462,61,"Jump    /    6 energy","jump",null,GOLD,20)
  return
 h.box(0,0,1000,450,"173956a0")
 h.box(226,77,548,280,MILK,22)
 var paused=mode=="pause"
 h.text("Paused" if paused else ("Lesson complete" if lesson else "Place   %d / 3"%place),500,127,28,INK)
 h.text("%d / %d fences cleared   ·   %.2f s"%[cleared,total(),timer],500,175,22,TEAL)
 if paused:
  h.text("Going back to the paddock ends this ride.",500,226,18,INK)
  button(h,257,271,221,62,"End ride","home",null,PAPER)
  button(h,513,271,224,62,"Resume","resume",null,GOLD)
 else:
  var info="Best time   %.2f s"%(h.data.best/100.)
  if lesson:info="Skill +%d"%gained if gained else ("Clear a fence to train." if not cleared else "Practice complete")
  h.text(info,500,226,20,INK)
  button(h,344,271,313,60,"Paddock","home",null,MINT)

func sky(h,scroll):
 h.box(0,0,1000,450,"a8e3e1")
 h.dot(126,83,44,"ffefae")
 for i in 9:
  var x=fposmod(i*181.-scroll*.05,1629)-240
  h.oval(x,58+i%3*19,65,15,"ffffffb9")
  h.dot(x-12,53+i%3*19,21,"ffffffb9")
  h.oval(x,165,175,51+sin(i)*19,"75b898")
 h.box(0,145,1000,305,"bdce72")
 for j in 15:
  var x=fposmod(j*94.-scroll*.33,1410)-140
  h.box(x,102+sin(j)*11,10,65,"83503b",4)
  h.dot(x+6,104+sin(j)*11,28,"4b9463")
  h.dot(x-2,93+sin(j)*11,22,"70b862")
 for j in 17:
  var x=fposmod(j*68.-scroll*.62,1156)-77
  h.box(x,132,11,54,"ffebba",5)
 for y in [141,159]:h.box(0,y,1000,10,"fff4d4",3)

func paddock(h):
 var d=h.data
 var coat=int(d.coat)
 if stage.host:stage.show(h,self,false)
 else:
  sky(h,0.)
  h.oval(299,305,215,31,"859e50")
  for i in 27:
   var x=20+i*21
   var y=334+sin(i*1.3)*8
   h.dot(x,y,6,"fffadc")
   h.dot(x,y,2,"e99a39")
  pony(h,267,306,2.45,coat,h.time*2.,false)
 h.box(24,18,470,66,INK,16)
 h.text("%s    /    Bond %d    /    Skill %d"%[NAMES[coat],d.bond,d.level],259,51,23,MILK,445)
 h.box(571,13,410,425,MILK,17)
 if mode=="brush":
  button(h,SPOTS[brushing].x-34,SPOTS[brushing].y-34,68,68,str(brushing+1),"spot",brushing,GOLD,23)
  h.text("Brush your pony",776,89,25,INK)
  h.text("Tap the three golden spots in order.",776,144,18,TEAL)
  h.text("%d of 3    ·    10 minutes when finished"%brushing,776,196,17,INK)
  button(h,609,334,331,62,"Stop brushing","home",null,PAPER)
  return
 h.text("Your stable",775,47,25,INK)
 h.text("%d wins   /   %d races   /   Best %s"%[d.wins,d.races,"%.2f s"%(d.best/100.) if d.best else "--"],775,83,18,TEAL,385)
 h.text("Feed for more energy. Brush for a faster recovery.",775,118,17,INK,365)
 button(h,588,144,181,57,"Fed today" if d.meal==h.s.day else "Feed  $3 / 5m","feed",null,PAPER if d.meal==h.s.day else GOLD)
 button(h,780,144,182,57,"Brushed today" if d.groom==h.s.day else "Brush   /   10m","brush",null,PAPER if d.groom==h.s.day else MINT)
 h.text("Clear all three practice fences for +2 skill.",775,232,17,INK,365)
 h.text("Practice only today" if d.training==h.s.day or d.level>=10 else "One skill gain per day",775,256,16,TEAL)
 button(h,589,280,373,55,"Practice   /   12m","train",null,MINT)
 button(h,589,351,373,66,"Race   /   $5   /   25m","race",null,TEAL,20)
 if not (d.meal or d.groom or d.training or d.races):
  h.text("Pick a pony before your first care or finish.",281,359,17,INK,532)
  for i in 3:button(h,25+i*180,381,165,56,NAMES[i],"coat",i,GOLD if i==coat else PAPER)
 else:
  h.box(20,363,535,68,"225043e8",17)
  h.text("Skill raises your pace. Gallop in short bursts.",288,395,19,MILK,515)

func course(h):
 if stage.host:stage.show(h,self,true)
 else:
  sky(h,distance)
  for row in 3:
   var y=208+row*71
   h.box(0,y-38,1000,67,"e9bb78" if row%2 else "f5d798")
   h.box(0,y+27,1000,5,"a6bd64")
   for j in 14:
    var x=fposmod(j*81.-distance,1134)-82
    h.line(x,y+17,x+23,y+17,"efb565",2)
   for i in total():
    var x=GATES[i]-distance+238.
    if x< -30 or x>1030:continue
    h.box(x-13,y-28,26,31,"995444",4)
    h.box(x-15,y-27,30,10,"fff1d1",3)
    h.box(x-14,y-10,28,6,"f9ab67",2)
   var finish_line=length()-distance+238.
   for i in 4:h.box(finish_line,y-36+i*16,13,16,MILK if i%2 else INK)
   if row<2 and lesson:continue
   var x=238.
   var rise=high()
   var c=int(h.data.coat)
   if row<2:
    x+=rivals[row]-distance
    if x< -50 or x>1050:continue
    c=(c+row+1)%3
    rise=0.
    for j in GATES:
     rise=maxf(rise,53.*(1.-pow((j-rivals[row])/85.,2)))
   h.oval(x,y+6,43,7,"81473762")
   pony(h,x,y+6-rise,.81 if row<2 else 1.,c,timer*14.+row,true)
   if row==2:h.text("YOU",x-1,y-68-rise,14,INK)
 h.box(0,0,1000,60,INK)
 h.text("%d / %d fences"%[cleared,total()],116,30,21,MILK)
 h.text("Energy",274,30,17,MINT)
 h.box(323,22,211,16,"476172",7)
 h.box(323,22,211*breath/100.,16,CORAL if breath<25 else GOLD,7)
 h.text("%.1f s    /    %d%%"%[timer,int(100*distance/length())],685,30,19,MILK)
 var text="Ease up to recover. Jump before the rail."
 if gate<total() and (GATES[gate]-distance)/maxf(1.,speed)<.69:text="Jump now!"
 if flash>0:text=note
 if delay>0:text="Get ready"
 h.box(296,74,408,48,INK,15)
 h.text(text,500,98,19,GOLD,389)

func pony(h,x,y,k,c,t,running):
 var color=COATS[c]
 var hair=MANES[c]
 var bob=sin(t*2.)*k*(2. if running else .8)
 for i in 4:
  var stride=sin(t+i*PI+(i/2)*.54) if running else 0.
  var p=Vector2(x+[-22,-13,12,22][i]*k,y-23*k+bob)
  var knee=p+Vector2(stride*7,12)*k
  var hoof=knee+Vector2(stride*5,9-4*absf(stride))*k
  var fur=color if i%2 else hair
  h.line(p.x,p.y,knee.x,knee.y,fur,8*k)
  h.line(knee.x,knee.y,hoof.x,hoof.y,fur,7*k)
  h.oval(hoof.x,hoof.y,5*k,3*k,"50394c")
 y+=bob
 for i in 5:h.dot(x-(29+i*4)*k,y-(33-i*3+sin(t)*i)*k,(8.-i*.66)*k,hair)
 h.oval(x,y-29*k,35*k,17*k,color)
 h.oval(x-1*k,y-40*k,17*k,8*k,"3b7583")
 h.oval(x-1*k,y-42*k,12*k,5*k,"f5cea1")
 h.line(x+18*k,y-31*k,x+31*k,y-49*k,color,22*k)
 for i in 5:h.dot(x+(17+i*2.1)*k,y-(38+i*4)*k,7*k,hair)
 h.poly([Vector2(x+23*k,y-54*k),Vector2(x+23*k,y-73*k),Vector2(x+36*k,y-52*k)],color)
 h.oval(x+35*k,y-51*k,18*k,16*k,color)
 h.oval(x+46*k,y-45*k,13*k,10*k,"ffca91")
 h.dot(x+51*k,y-46*k,1.9*k,hair)
 h.dot(x+38*k,y-54*k,4.9*k,"302538")
 h.dot(x+39.4*k,y-55.6*k,1.6*k,"fffade")
 h.oval(x+29*k,y-63*k,11*k,5*k,hair)
 h.line(x+21*k,y-33*k,x+46*k,y-39*k,hair,1.8*k)
