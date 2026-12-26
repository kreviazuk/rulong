extends RefCounted

const Art=preload("res://scripts/features/lights/lanes_art.gd")
const START=Vector2(141,352)
const R=22.
const HALF=54.
const GRAVITY=905.
const STEP=1./150.
var score=0
var finished=false
var shots=0
var nets=0
var streak=0
var best_run=0
var phase="aim"
var clock=0.
var wait=0.
var carry=0.
var life=0.
var touched=false
var basket=false
var bounce=0.
var text=""
var drag=false
var pull=Vector2.ZERO
var ball=START
var velocity=Vector2.ZERO
var trail=[]

func ring(t):
 if shots<3:return Vector2(723,187)
 return Vector2(684+sin(t*1.58)*123,188+cos(t*1.58)*23)

func aim(p):
 var delta=p-pull
 velocity=Vector2(clampf(delta.x*3.,85.,970.),clampf(delta.y*3.6,-761.,-155.))

func input(kind,p):
 if phase!="aim":return
 if kind=="down":
  if p.distance_to(START)<60:
   drag=true
   pull=p
 elif kind=="cancel":drag=false
 elif drag:
  aim(p)
  if kind=="up":
   drag=false
   if p.x-pull.x<34 or pull.y-p.y<35:return
   text=""
   phase="shot"
   life=0.
   carry=0.
   touched=false
   basket=false

func physics(dt):
 var rim=ring(clock)
 var last=ball
 var previous=ring(clock-dt)
 var speed=(rim-previous)/dt
 life+=dt
 velocity.y+=GRAVITY*dt
 ball+=velocity*dt
 if not basket:
  # Resolve contacts in the moving rim's frame of reference.
  var board=rim.x+HALF+13.-R
  if last.x<=previous.x+HALF+13.-R and ball.x>=board and ball.y>rim.y-129 and ball.y<rim.y+12:
   ball.x=board
   velocity.x=speed.x-absf(velocity.x-speed.x)*.62
   touched=true
  for side in [-1,1]:
   var delta=ball-(rim+Vector2(HALF*side,0))
   var n=delta.normalized()
   var into=(velocity-speed).dot(n)
   if delta.length()<R+4 and into<0:
    velocity-=n*into*1.62
    ball+=n*(R+4.-delta.length())
    touched=true
  if last.y<previous.y and ball.y>=rim.y and absf(ball.x-rim.x)<=HALF-R+1:
   basket=true
   bounce=.42
   velocity.x*=.19
   nets+=1
   streak+=1
   best_run=maxi(streak,best_run)
   score+=2 if touched else 3
   text="Banked  +2" if touched else "Swish!  +3"
 if ball.y>410 or ball.x>1045 or ball.x< -40 or life>3.:
  phase="result"
  wait=.49
  if not basket:
   streak=0
   text="Try again"

func tick(dt):
 bounce=maxf(0.,bounce-dt)
 if phase=="shot":
  carry+=dt
  while carry>=STEP and phase=="shot":
   clock+=STEP
   carry-=STEP
   physics(STEP)
  trail.append(ball)
  if trail.size()>7:trail.pop_front()
 else:
  clock+=dt
  if phase=="result":
   wait-=dt
   if wait<=0:
    shots+=1
    if shots==10:
     finished=true
     return
    phase="aim"
    ball=START
    trail.clear()

func report():
 return "%d / 10 baskets   ·   Best streak  %d"%[nets,best_run]

func draw(h,stage=null):
 if stage and stage.host:stage.hoops(h,self)
 else:
  h.box(0,0,1000,450,"49386d")
  for j in 16:h.box(0,j*22,1000,22,Color("372f65").lerp(Color("db6f77"),j/15.))
  h.dot(418,213,87,"f5a279")
  h.dot(418,213,72,"ffcf8a")
  for i in 30:
   var y=225+sin(i*.4)*28+cos(i*1.45)*34
   h.box(i*35,y,36,370-y,"3e3864",4)
   for j in 3:
    if (i*j+3*i)%4:h.box(i*35+10,y+13+j*28,10,10,"ffc87b",2)
  for x in [31,951]:
   h.box(x,49,15,306,"212449")
   for i in 6:
    h.box(x-28+23*(i%3),50+i/3*24,21,18,"ffbd67",5)
    h.box(x-24+23*(i%3),53+i/3*24,13,12,"fffade",5)
  h.box(0,325,1000,125,"243358")
  for x in 26:h.line(x*40,325,x*40,349,"74628f",4)
  h.box(0,350,1000,100,"c4573e")
  for x in 33:h.box(x*31,350,29,100,"de7a49" if x%2 else "cf6945")
  h.box(0,346,1000,6,"ffd98b")
  h.box(0,405,1000,4,"ffaa64")
 h.box(84,13,820,45,"212647",15)
 h.text("BALL   %02d / 10"%mini(10,shots+1),173,36,19,"ffd48c")
 h.text("SCORE    %d"%score,371,36,22,"ffffff")
 h.text("IN A ROW    %d"%streak,567,36,19,"a7efd4")
 h.text("Moving rim" if shots>=3 else "Rim moves after 3 shots",790,36,17,"ffc383",217)
 var target=ring(clock)
 var x=target.x
 var y=target.y
 if not stage or not stage.host:
  h.box(x+73,y-51,14,398-y,"261f48",5)
  h.box(x+76,y-22,5,356-y,"9f678c",2)
  h.box(x+67,y-111,19,126,"ffdcb6",5)
  h.box(x+66,y-100,9,78,"ee7553",4)
  h.line(x-HALF,y,x+HALF+18,y,"8e344c",8)
  var nod=sin(bounce*20.)*bounce*22
  for i in 7:
   var dx=i/6.-.5
   var top=x+dx*96
   var bottom=x+dx*61+nod
   h.line(top,y+3,bottom,y+50+nod*.4,"ffeed7",2)
   if i==6:break
   h.line(top,y+3,bottom+10,y+50+nod*.4,"ffeed7",2)
  h.line(x-31+nod,y+50+nod*.4,x+31+nod,y+50+nod*.4,"ffd0b1",3)
 if drag:
  for j in range(1,31):
   var t=j*.045
   var p=START+velocity*t+Vector2(0,GRAVITY*t*t*.5)
   if p.y>390 or p.x>x+65:break
   if p.y>8:h.dot(p.x,p.y,3.3,"ffeb92" if j%2 else "ffffff")
 if phase!="result":
  for j in trail.size():
   var p=trail[j]
   h.dot(p.x,p.y,6.+j*1.65,"ffcc7355")
  h.oval(ball.x,385,24,6,"4122475e")
  if phase=="aim":
   h.dot(ball.x,ball.y,35+sin(clock*4.)*3,"fff4963f")
   h.line(180,323,242,259,"ffedaa",5)
   h.poly([Vector2(249,250),Vector2(226,258),Vector2(242,274)],"ffedaa")
  if not stage or not stage.host:Art.orange(h,ball.x,ball.y,R,ball.x*.017)
 if not stage or not stage.host:
  h.line(x-HALF,y+3,x+HALF,y+3,"ff5834",7)
  h.line(x-HALF,y,x+HALF,y,"ffbc55",3)
 if text!="":
  h.box(345,132,239,52,"382b56",15)
  h.text(text,465,158,25,"fff3b1")
 h.box(117,401,763,43,"27234c",18)
 h.text("Drag the ball up and right, then release.    Swish +3   ·   Bank or rim +2",499,422,19,"ffedd2",723)
