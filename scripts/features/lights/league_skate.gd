extends RefCounted

# Distances are in boardwalk pixels, independent of rendering resolution.
const DECK=Vector2(188,326)
const PLAN=[0,0,1,0,2,1,0,0,1,2,0,1,0,2,1,0,2,0,1,0]
const WIDTH=[46,99,138]
var score=0
var finished=false
var step=0
var speed=255.
var distance=0.
var height=0.
var lift=0.
var crouch=false
var flip=0.
var tricks=0
var landed=0
var chain=0
var clock=0.
var lock=0.
var text=""
var flash=0.
var bonus=false
var caught=false
var order=[]

func setup(seed_value):
 var off=seed_value%PLAN.size()
 for i in PLAN.size():order.append(PLAN[(i+off)%PLAN.size()])

func result():return "%d clear   /   %d flips landed"%[landed,tricks]

func input(kind,p):
 if kind in ["cancel","up"]:
  crouch=false
  return
 if kind!="down" or lock>0 or finished:return
 if p.x<500:
  if height==0:crouch=true
 elif height==0:
  crouch=false
  lift=559.
  height=.01
  bonus=false
  caught=false
 elif height>=56. and flip==0. and not caught:
  flip=.36
  caught=true

func penalty():
 chain=0
 text="Stumble"
 flash=.55
 lock=.4
 height=0.
 lift=0.
 flip=0.
 bonus=false
 crouch=false

func tick(dt):
 clock+=dt
 flash=maxf(0.,flash-dt)
 lock=maxf(0.,lock-dt)
 speed=250.+4.25*step
 distance+=speed*dt
 if height>0:
  lift-=1150.*dt
  height+=lift*dt
  flip=maxf(0.,flip-dt)
  if height<=0:
   height=0.
   if flip>0:
    penalty()
    step+=1
    if step>=PLAN.size():finished=true
    return
   elif caught:
    bonus=true
    tricks+=1
 var edge=730.+step*425.-distance-DECK.x
 var obstacle=order[step]
 if edge<WIDTH[obstacle]*.5+12:
  var clear=crouch and height==0 if obstacle==1 else height>[45,0,28][obstacle]
  if not clear and edge> -WIDTH[obstacle]*.5-12.:
   penalty()
   step+=1
  elif edge<=-WIDTH[obstacle]*.5+2. and (height==0 or edge< -255):
   landed+=1
   chain+=1
   var points=20+mini(chain,5)*4
   if bonus:points+=15
   score+=points
   text="Clear!  +%d"%points
   flash=.49
   bonus=false
   caught=false
   step+=1
 if step>=PLAN.size():finished=true

func draw(h):
 h.box(0,0,1000,450,"ffd9a3")
 h.dot(751,119,66,"fff6bc")
 for i in 18:
  var x=fposmod(i*71-distance*.13,1278)-100
  var y=112+49*sin(i*6.75)
  h.box(x,y,65,241-y,"bb878d" if i%2 else "ae7686",8)
  for j in 4:
   for k in 3:h.box(x+10+17*k,y+13+23*j,8,12,"ffdb95" if j==k else "845f78",3)
 h.box(0,213,1000,89,"649ca7")
 for i in 32:
  var x=fposmod(i*117-distance*.26,1050)-50
  h.line(x,226+i%7*9,x+23,226+i%7*9,"bcdfc9",2)
 for j in 13:
  var x=fposmod(j*95-distance*.6,1235)-80
  h.box(x,246,13,80,"653e54",4)
 h.box(0,257,1000,6,"77495a")
 h.box(0,326,1000,124,"7b4854")
 for j in 27:h.box(fposmod(j*42-distance,1134)-42,326,39,26,"ebaf76")
 h.box(0,351,1000,10,"cf704e")
 for i in range(step,mini(step+3,order.size())):
  var x=730.+i*425.-distance
  if x>1100:continue
  match order[i]:
   0:
    h.poly([Vector2(x-23,326),Vector2(x+23,326),Vector2(x,268)],"ef6e38")
    h.box(x-12,294,24,10,"fff2ba")
    h.box(x-29,321,58,7,"924446")
   1:
    h.box(x-45,0,6,200,"513652")
    h.box(x+39,0,6,200,"513652")
    h.box(x-54,189,108,67,"723652",9)
    h.box(x-49,194,98,57,"ffd25e",7)
    h.text("LOW",x,214,18,"60264a")
    h.poly([Vector2(x-13,231),Vector2(x+13,231),Vector2(x,245)],"733454")
   2:
    h.oval(x,329,69,8,"315e79")
    h.oval(x,328,56,6,"7ce2e4")
    h.line(x-38,326,x-4,326,"e0fff8",3)
 var x=DECK.x
 var y=DECK.y-height
 var bend=31 if crouch else 0
 h.oval(x,326,58,9,"452b5366")
 var angle=TAU*flip/.36
 var dx=47*cos(angle)
 h.line(x-dx,y-12,x+dx,y-12,"31324d",10)
 h.line(x-dx,y-15,x+dx,y-15,"ffcc4e",4)
 for s in [-1,1]:
  h.dot(x+dx*s*.78,y-6,6,"4e3156")
  h.dot(x+dx*s*.78,y-6,3,"f5d9a2")
  h.line(x,y-45+bend*.6,x+s*22,y-20,"333759",10)
  h.line(x,y-61+bend,x+s*39,y-47+bend*.52,"8a3850",8)
 h.box(x-20,y-78+bend,40,36 if not crouch else 15,"e9594b",12)
 h.face(0,x,y-97+bend*.95,60 if not crouch else 52)
 h.oval(x,y-118+bend*1.1,27,10,"325578")
 h.box(x-22,y-118+bend*1.1,58,7,"183958",4)
 overlay(h)

func overlay(h):
 for i in range(step,mini(step+3,order.size())):
  var x=730.+i*425.-distance
  if order[i]==1 and x>0 and x<1000:h.text("LOW",x,213,18,"562943")
 h.box(0,0,1000,46,"303354")
 h.text("GATE   %d / 20"%mini(20,step+1),122,23,19,"fff2ac")
 h.text("SCORE   %d"%score,500,23,21,"ffffff")
 h.text("CHAIN   %d"%chain,881,23,19,"fff2ac")
 if flash>0 or lock>0:
  h.box(294,74,180,44,"45354f",14)
  h.text(text,384,96,21,"ffecb3")
 h.btn(17,365,475,70,"Hold to duck under LOW signs","a8e5db","313351",20)
 h.btn(508,365,475,70,"Jump cones and water   /   Tap twice to flip","ffcf74","313351",19)
