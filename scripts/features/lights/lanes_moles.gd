extends RefCounted

const Art=preload("res://scripts/features/lights/lanes_art.gd")
const ROUND=25.
var score=0
var finished=false
var clock=0.
var holes={}
var pops=[]
var combo=0
var best_run=0
var hits=0
var ducks=0
var next=0.
var count=0
var rand=RandomNumberGenerator.new()

func setup(seed_value):
 rand.seed=seed_value

func center(i):
 return Vector2(124+(i%4)*176+(i/4%2)*35,119+(i/4)*124)

func spawn():
 var free=[]
 for i in 12:
  if not holes.has(i):free.append(i)
 if free.is_empty():return
 var id=free[rand.randi_range(0,free.size()-1)]
 var type=0
 if count%7==4:type=1
 elif count%5==2:type=2
 holes[id]={"kind":type,"age":0.,"stay":lerpf(1.64,.85,clock/ROUND)}
 count+=1
 next=lerpf(.87,.42,clock/ROUND)

func input(kind,p):
 if kind!="down" or finished:return
 var chosen=-1
 for id in holes:
  if Rect2(center(id)-Vector2(71,62),Vector2(142,112)).has_point(p):
   chosen=id
   break
 if chosen<0:
  combo=0
  return
 var type=holes[chosen].kind
 holes.erase(chosen)
 var points=0
 if type==2:
  ducks+=1
  combo=0
  points=-3
 else:
  hits+=1
  combo+=1
  best_run=maxi(combo,best_run)
  points=(5 if type==1 else 2)+mini(3,combo/4)
 score=maxi(0,score+points)
 pops.append({"at":center(chosen),"life":.45,"label":"Duck!  -3" if type==2 else "+%d"%points,"kind":type})

func tick(dt):
 clock+=dt
 if clock>=ROUND:
  finished=true
  return
 for id in holes.keys():
  var hole=holes[id]
  hole.age+=dt
  if hole.age>=hole.stay:
   if hole.kind!=2:combo=0
   holes.erase(id)
 next-=dt
 if next<=0.:spawn()
 for i in range(pops.size()-1,-1,-1):
  pops[i].life-=dt
  if pops[i].life<=0:pops.remove_at(i)

func report():
 return "%d moles   ·   Best streak  %d   ·   %d ducks tapped"%[hits,best_run,ducks]

func draw(h,stage=null):
 if stage and stage.host:stage.meadow(h,self)
 else:
  h.box(0,0,1000,450,"a8e6dc")
  for i in 7:h.oval(i*140,80,125,45+sin(i*4.)*19,"80b68a")
  for i in 21:
   var x=7+i*39
   h.box(x,55+7*sin(i*1.2),31,75,"ffe2a0",13)
  h.box(0,83,765,15,"db975e",4)
  h.box(0,91,765,359,"95cd77")
  for i in 9:
   var y=102+i*39
   for j in 11:
    var x=16+j*70+cos(i+2.*j)*10
    h.oval(x,y,9,4,"77ba71")
    if (j*27+i*5)%7==1:
     for k in 5:h.dot(x+5*sin(1.257*k),y+5*cos(1.257*k),4,"fff9d9")
     h.dot(x,y,4,"ffa63b")
  for i in 12:
   var p=center(i)
   var x=p.x
   var y=p.y+18
   h.oval(x,y+6,71,24,"70ac68")
   h.oval(x,y,71,24,"daa262")
   h.oval(x,y-3,61,17,"604047")
   h.oval(x,y+2,53,12,"89503b")
   if not holes.has(i):continue
   var a=holes[i]
   var f=clampf(minf(a.age,a.stay-a.age)*7.,0.,1.)
   Art.critter(h,x,y-5-24*f,.48+.66*f,a.kind,a.age<.07)
 h.box(0,0,762,43,"244853")
 h.text("MOLE MEADOW",120,22,20,"ffebac")
 h.box(232,14,421,15,"142f3c",7)
 h.box(232,14,421*(1.-clock/ROUND),15,"ff9e62" if clock>20 else "ffdd72",7)
 h.text("%d s"%ceili(ROUND-clock),700,22,22,"ffffff")
 h.box(762,0,238,450,"245055")
 h.box(776,12,210,426,"fff4d8",17)
 h.text("SCORE",881,45,19,"75404a")
 h.text(score,881,86,45,"24665d")
 h.box(790,120,181,44,"ffd475",13)
 h.text("Streak   %d"%combo,881,143,22,"744042")
 for j in 3:
  var y=204+j*70
  Art.critter(h,824,y,.72,j)
  h.text(["Tap  +2","Gold  +5","Avoid  -3"][j],925,y,18,"4e3e48",103)
 h.text("Every 4 hits adds 1",881,396,16,"4e3e48")
 h.text("Up to +3 each!",881,418,16,"4e3e48")
 for effect in pops:
  var rise=(.45-effect.life)*67.
  var p=effect.at-Vector2(0,rise)
  for i in 6:Art.star(h,p.x+(35+rise)*cos(i*PI/3),p.y+22*sin(i*PI/3),6,"fff49b")
  h.box(p.x-55,p.y-20,110,40,"ac4953" if effect.kind==2 else "226764",14)
  h.text(effect.label,p.x,p.y,23,"fff5c3")
