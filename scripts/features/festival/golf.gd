extends RefCounted
var live=preload("res://scripts/features/festival/golf_course.gd").new()

func mount(_h,g):
 live.mount(g)

func release():
 live.release()

# The ball and the projected line take the same fixed steps, including bank
# shots. Distance to the finger is the stopping distance on unobstructed turf.
const R=9.
const BRAKE=405.
const STEP=1./120.
const COURSES=[
 # title, par, tee, cup, rail pairs, bumpers, pools
 ["Flower Isle",2,Vector2(138,288),Vector2(833,157),
  [],[Vector2(464,136),Vector2(550,294)],[]],
 ["Windmill Lane",3,Vector2(118,313),Vector2(866,312),
  [[Vector2(495,225),Vector2(495,380)]],[Vector2(343,267),Vector2(648,267)],[]],
 ["Twin Ponds",3,Vector2(122,145),Vector2(867,302),
  [],[Vector2(487,225)],[Vector3(352,150,81),Vector3(656,289,81)]],
 ["Mint Bend",4,Vector2(133,162),Vector2(859,300),
  [[Vector2(315,68),Vector2(315,223)],[Vector2(675,235),Vector2(675,380)]],
  [Vector2(483,150),Vector2(505,295)],[]],
 ["Lighthouse Final",4,Vector2(119,225),Vector2(866,225),
  [[Vector2(307,188),Vector2(428,317)],[Vector2(621,66),Vector2(621,223)]],
  [Vector2(281,313),Vector2(748,290)],[Vector3(485,115,61)]]
]
var hole=0
var strokes=0
var total=0
var wins=0
var points=0
var ball=Vector2.ZERO
var vel=Vector2.ZERO
var prev=Vector2.ZERO
var target=Vector2.ZERO
var aim=false
var ended=false
var splash=0.
var flash=0.
var accum=0.
var dots=[]
var rails=[]
var result=""
var best=0

func start(h):
 best=clampi(int(h.data.get("record",0)),0,99)
 _setup()

func _setup():
 strokes=0
 ended=false
 ball=COURSES[hole][2]
 prev=ball
 vel=Vector2.ZERO
 flash=0.
 result=""
 rails=[]
 var edges=[Vector2(52,72),Vector2(948,72),Vector2(948,376),Vector2(52,376)]
 for i in 4:rails.append([edges[i],edges[(i+1)%4]])
 rails.append_array(COURSES[hole][4])

func _kick():
 var d=target-ball
 return d.normalized()*sqrt(2.*BRAKE*d.length())

func input(h,kind,p):
 if ended:
  if kind=="down" and Rect2(748,395,223,51).has_point(p):
   if hole<COURSES.size()-1:
    hole+=1
    _setup()
   else:
    if wins==COURSES.size() and (best==0 or total<best):
     h.data.record=total
     h.save()
    h.finish(points,"%d holes   ·   %d strokes%s"%[wins,total,"   New record!" if h.data.get("record",0)==total and best!=total else ""])
  return
 if kind=="cancel":
  aim=false
  return
 if splash>0 or not vel.is_zero_approx():return
 if kind=="down" and p.y>=46 and p.y<395:aim=true
 if not aim:return
 target=p.clamp(Vector2(18,32),Vector2(982,411))
 if kind=="up":
  aim=false
  if target.distance_to(ball)<17:return
  vel=_kick()
  strokes+=1
  total+=1
  prev=ball
  result=""
 else:_forecast()

func _bounce(at:Vector2,radius:float,elasticity:float):
 var offset=ball-at
 if offset.length_squared()>=(radius+R)*(radius+R):return
 var n=offset.normalized()
 ball=at+n*(radius+R)
 if vel.dot(n)<0:
  vel=vel.bounce(n)*elasticity
  flash=.1

func _roll():
 var course=COURSES[hole]
 var next=vel.move_toward(Vector2.ZERO,BRAKE*STEP)
 ball+=(vel+next)*(.5*STEP)
 vel=next
 for rail in rails:
  _bounce(Geometry2D.get_closest_point_to_segment(ball,rail[0],rail[1]),6.,.84)
 for peg in course[5]:_bounce(peg,25.,.98)
 for lake in course[6]:
  if ball.distance_to(Vector2(lake.x,lake.y))<lake.z-4:return -1
 if ball.distance_to(course[3])<=15 and vel.length()<=370:return 1
 return 0

func _forecast():
 var pos=ball
 var speed=vel
 var f=flash
 vel=_kick()
 dots.clear()
 var last=ball
 for i in 320:
  var outcome=_roll()
  if last.distance_to(ball)>17:
   dots.append(ball)
   last=ball
  if outcome!=0 or vel.is_zero_approx():break
 dots.append(ball)
 ball=pos
 vel=speed
 flash=f

func _complete(won):
 ended=true
 vel=Vector2.ZERO
 if won:
  ball=COURSES[hole][3]
  wins+=1
  var bonus=maxi(100,400+100*(COURSES[hole][1]-strokes))
  points+=bonus
  result=("Hole in one!" if strokes==1 else "Nice shot!")+"   +%d pts"%bonus
 else:result="Seven strokes! Try the next hole."

func tick(_h,dt):
 flash=maxf(flash-dt,0.)
 if ended:return
 if splash>0:
  splash=maxf(0.,splash-dt)
  if splash==0.:
   ball=prev
   if strokes>=7:_complete(false)
  return
 if vel.is_zero_approx():return
 accum+=dt
 while accum>=STEP:
  accum-=STEP
  var code=_roll()
  if code==1:_complete(true)
  elif code==-1:
   vel=Vector2.ZERO
   result="Splash! Back to your last shot."
   splash=.74
  elif vel.is_zero_approx() and strokes>=7:_complete(false)
  if vel.is_zero_approx():
   accum=0.
   break

func _pine(h,x,y,s):
 h.oval(x+5*s,y+2*s,21*s,5*s,"15344242")
 h.box(x-4*s,y-17*s,8*s,18*s,"855131",3*s)
 for i in 3:
  var r=(22-i*3)*s
  var k=y-9*s-i*14*s
  h.poly([Vector2(x-r,k),Vector2(x,k-30*s),Vector2(x+r,k)],["11705c","189372","35ae79"][i])
  h.poly([Vector2(x-r,k),Vector2(x,k-30*s),Vector2(x-2*s,k-4*s)],"feffcf34")

func _landscape(h):
 h.box(0,0,1000,450,"3c9eac")
 for i in 45:
  h.line((i*17)%1010,4+(i*37)%440,(i*17)%1010+19,4+(i*37)%440,"87dad9",2)
 h.box(22,48,956,371,"1c726e",38)
 h.box(22,40,956,369,"ad794b",36)
 h.box(20,33,960,367,"f2d898",38)
 h.box(32,43,936,348,"379762",24)
 h.box(42,62,916,321,"6bbf6c",14)
 for i in 13:h.box(62+i*68,71,34,305,"efffcb1c")
 for i in 16:
  var x=26+i*63
  _pine(h,x,74,.5+(i%3)*.1)
  h.oval(x,394,17,8,"257361")
  h.dot(x,389,9,"3aa26b")
  h.dot(x+7,388,7,"4cbb6b")
  for j in 3:h.dot(x-6+j*6,386+sin(i+j)*3,2.7,"ffea8e" if i%2==0 else "ffadb1")
 for i in 10:
  var x=18 if i%2==0 else 981
  _pine(h,x,120+(i/2)*66,.73)
 for rail in rails:
  var a=rail[0]
  var b=rail[1]
  for layer in [[5,"29644360"],[3,"995533"],[0,"f9b457"],[-3,"ffe7a1"]]:
   h.line(a.x,a.y+layer[0],b.x,b.y+layer[0],layer[1],12 if layer[0]!=-3 else 3)
  for v in rail:
   h.dot(v.x,v.y,7,"d9783c")
   h.dot(v.x,v.y-3,5,"ffde9c")
 for lake in COURSES[hole][6]:
  var x=lake.x
  var y=lake.y
  h.dot(x,y,lake.z+4,"bce886")
  h.dot(x,y,lake.z,"3c9f98")
  h.dot(x,y+4,lake.z-4,"52c7d7")
  for i in 6:
   var at=Vector2(x,y)+Vector2.from_angle(i*1.9+h.time*.08)*(lake.z*.61)
   h.oval(at.x,at.y,11,1.4,"a0eaff")
  h.oval(x-24,y+10,15,10,"198270")
  h.oval(x-24,y+8,15,10,"73d354")
  for j in 5:h.dot(x-22+sin(j*1.26)*4,y+6+cos(j*1.26)*3,3.5,"ffeffb")
  h.dot(x-22,y+6,2.5,"ffc477")
 for peg in COURSES[hole][5]:
  var x=peg.x
  var y=peg.y
  h.oval(x+4,y+10,27,21,"1a604f77")
  h.dot(x,y,25,"ae473c")
  h.dot(x,y-6,25,"ff7259")
  h.dot(x,y-6,20,"fff0cc")
  h.dot(x,y-6,15,"ff8159")
  for i in 4:
   var u=Vector2.from_angle(h.time*1.7+i*PI/2)
   var c=Vector2(x,y-7)
   h.poly([c,c+u*19,c+u*16+u.orthogonal()*8],"fff2bf")
  h.dot(x,y-7,4,"ffd34e")

func draw(h):
 var c=COURSES[hole]
 if live.host:live.render(h,self)
 else:
  _landscape(h)
  var x=c[3].x
  var y=c[3].y
  h.dot(x,y,33,"d2fa9166")
  h.dot(x,y,17,"c6ed8e")
  h.dot(x,y,14,"16433a")
  h.dot(x,y,10,"0c302f")
  h.line(x,y,x,y-56,"fff8ee",3)
  h.poly([Vector2(x,y-57),Vector2(x+33+sin(h.time*3)*2,y-50),Vector2(x,y-38)],"ff4b52")
  h.dot(x,y-57,3,"ffe56e")
  h.dot(c[2].x,c[2].y,5,"e9f2c8")
  if aim and target.distance_to(ball)>=17:
   for d in dots:h.dot(d.x,d.y,3,"ffffffbf")
   h.dot(dots.back().x,dots.back().y,8,"fff3ae")
 if splash>0:
  for i in 9:
   var t=1.-splash/.74
   var p=ball+Vector2.from_angle(i*TAU/9.)*(9+t*31)
   h.dot(p.x,p.y-sin(t*PI)*20,2+4*(1-t),"e7ffff")
 elif ended and ball==c[3]:
  for j in 12:
   var v=ball+Vector2.from_angle(j*PI/6.+h.time)*(25+sin(h.time*4)*9)
   h.dot(v.x,v.y,3,"ffe68c")
 elif not live.host:
  if vel.is_zero_approx() and not ended:h.dot(ball.x,ball.y,16+sin(h.time*4)*2,"fffddd52")
  h.dot(ball.x+2,ball.y+4,R+flash*30,"265b477d")
  h.dot(ball.x,ball.y,R,"accad9")
  h.dot(ball.x-1,ball.y-2,R-1,"ffffff")
 h.box(0,0,1000,43,"114a42")
 h.text("%d / 5     %s"%[hole+1,c[0]],121,21,20,"ffe69c")
 h.text("Par %d     ·     Strokes %d / 7"%[c[1],strokes],509,21,18,"ffffff")
 h.text("Total   %d"%points,891,21,19,"ffe69c")
 h.box(0,399,1000,51,"124338")
 if ended:
  h.text(result,316,423,20,"fff7bc")
  h.btn(748,399,223,48,"Next hole" if hole<4 else "Results")
 else:
  var tip="Hold to aim, release to putt. Bank off the sides and avoid water."
  if aim:tip="Release to putt   ·   Drag back to cancel"
  elif result!="":tip=result
  elif not vel.is_zero_approx():tip="Rolling…"
  h.text(tip,371,423,17,"ffffff")
  h.text("Best round · %d strokes"%best if best else "Play all five holes",850,423,17,"ffe6a0")

static func valid(d)->bool:
 if not d is Dictionary:return false
 if d.is_empty():return true
 var n=d.get("record")
 return d.size()==1 and (n is int or n is float) and n>=5 and n<=35 and n==floor(n)
