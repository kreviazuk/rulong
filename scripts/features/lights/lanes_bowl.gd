extends RefCounted

const Art=preload("res://scripts/features/lights/lanes_art.gd")
const BALL=Vector2(374,365)
const TARGET=820.
const STEP=1./120.
const START=Vector2(0,0)
const RAIL=151.
const WIDTH=170.
const LINE=["Left","Flat","Right"]
var opponent=0
var rival=""
var records=[[0,0,0],[0,0,0]]
var score=0
var their_score=0
var finished=false
var frame=0
var turn=0
var roll=0
var phase="aim"
var pins=[]
var ball=START
var velocity=Vector2.ZERO
var gutter=false
var traces=[]
var pull=Vector2.ZERO
var dragging=false
var spin=0
var power=.83
var line=0.
var wait=0.
var elapsed=0.
var carry=0.
var note=""
var rand=RandomNumberGenerator.new()

func setup(id,person,seed_value):
 opponent=id
 rival=person
 rand.seed=seed_value
 rack()

func rack():
 pins=[]
 for row in 4:
  for column in row+1:
   var pos=Vector2((column-row*.5)*47,TARGET+row*40.7)
   pins.append({"home":pos,"pos":pos,"v":Vector2.ZERO,"down":false,"angle":0.,"fall":0.})
 prepare()

func prepare():
 ball=START
 gutter=false
 velocity=Vector2.ZERO
 traces.clear()
 elapsed=0.
 carry=0.
 line=0.
 power=.83
 spin=0
 dragging=false
 wait=.62
 phase="watch" if turn==1 else "aim"

func aim(p):
 var delta=p-pull
 power=clampf(-delta.y/198.,.08,1.)
 line=clampf(delta.x*1.12,-225.,225.)

func input(kind,p):
 if phase!="aim":return
 if kind=="down":
  for i in 3:
   if Rect2(752+77*i,256,71,51).has_point(p):
    spin=i-1
    return
  if p.distance_to(BALL)<62.:
   pull=p
   dragging=true
 elif kind=="cancel":dragging=false
 elif dragging:
  aim(p)
  if kind=="up":
   dragging=false
   if pull.y-p.y>=34.:launch()

func launch():
 var speed=395.+power*815.
 velocity=Vector2(line/TARGET,1)*speed
 phase="flight"
 note=""

func auto_roll():
 var choices=[]
 for p in pins:
  if not p.down:choices.append(p.home)
 var target=choices[rand.randi_range(0,choices.size()-1)]
 if roll==0:target=choices[0]
 spin=rand.randi_range(-1,1)
 power=rand.randf_range(.56,.97)
 var miss=16.+(opponent%5)*6
 line=target.x*TARGET/target.y+rand.randf_range(-miss,miss)-spin*54.
 launch()

# The trajectory and the fixed-step simulation use the same hook acceleration.
func curve(z):
 return line*z/TARGET+spin*65.*pow(z/TARGET,2.)

func strike(pin,impulse):
 if impulse.length()<30.:return
 if not pin.down:
  pin.down=true
  pin.fall=signf(impulse.x) if absf(impulse.x)>3. else 1.
 pin.v+=impulse

func physics(dt):
 elapsed+=dt
 if not gutter:
  velocity.x+=130.*spin*pow(velocity.y/TARGET,2.)*dt
 ball+=velocity*dt
 if absf(ball.x)>RAIL:
  gutter=true
  ball.x=signf(ball.x)*(WIDTH+9.)
  velocity.x=0.
 for i in pins.size():
  var pin=pins[i]
  if not gutter:
   var diff=pin.pos-ball
   var dist=diff.length()
   if dist<30.:
    var normal=diff/maxf(.001,dist)
    var relative=(velocity-pin.v).dot(normal)
    if relative>0:
     var impact=normal*relative*1.15
     strike(pin,impact)
     velocity-=impact*.09
  if pin.down:
   pin.pos+=pin.v*dt
   pin.v*=exp(-3.2*dt)
   pin.angle=move_toward(pin.angle,pin.fall*1.46,dt*6.8)
  for j in range(i):
   var other=pins[j]
   if not (pin.down or other.down):continue
   var reach=33. if pin.down and other.down else 30.
   var diff=other.pos-pin.pos
   var distance=diff.length()
   if distance>=reach or distance<.001:continue
   var normal=diff/distance
   var relative=(pin.v-other.v).dot(normal)
   if relative<=0:continue
   var impulse=normal*relative*.87
   strike(other,impulse)
   strike(pin,-impulse)
 if phase=="flight" and (ball.y>1110. or elapsed>3.1):
  phase="settle"
  wait=.43

func settle():
 var hits=records[turn][frame]
 for pin in pins:
  if pin.down:hits+=1
 var added=hits-records[turn][frame]
 records[turn][frame]=hits
 if turn==0:score+=added
 else:their_score+=added
 note=("Strike!" if roll==0 else "Spare!") if hits==10 else ("Gutter" if gutter else "+%d pins"%added)
 phase="score"
 wait=.83

func next_roll():
 if records[turn][frame]<10 and roll==0:
  roll=1
  pins=pins.filter(func(pin):return not pin.down)
  prepare()
  return
 roll=0
 if turn==0 and opponent!=0:
  turn=1
 else:
  turn=0
  frame+=1
 if frame==3:
  finished=true
  return
 rack()

func tick(dt):
 match phase:
  "watch","score":
   wait-=dt
   if wait<=0:
    if phase=="watch":auto_roll()
    else:next_roll()
  "flight","settle":
   carry+=dt
   while carry>=STEP:
    carry-=STEP
    if phase=="settle":
     wait-=STEP
     if wait<=0:
      settle()
      break
     # Keep simulating flying pins until the score is committed.
     physics(STEP)
    else:physics(STEP)
   if ball.y<1070:
    traces.append(ball)
    if traces.size()>9:traces.pop_front()

func report():
 if not opponent:return "%d / 30 pins in three frames"%score
 var status="You won" if score>their_score else ("Tie" if score==their_score else rival+" won")
 return "%s   ·   You %d   /   %s %d"%[status,score,rival,their_score]

func scale_at(z):
 return 1.76-.00079*z

func project(p):
 return Vector2(BALL.x+p.x*scale_at(p.y),BALL.y+21.-p.y*.272)

func plank(h,left,right,c):
 h.poly([project(Vector2(left,-232)),project(Vector2(right,-232)),project(Vector2(right,1080)),project(Vector2(left,1080))],c)

func draw(h,stage=null):
 if stage and stage.host:stage.bowl(h,self)
 else:
  h.box(0,0,1000,450,"211e46")
  h.box(0,0,739,450,"422854")
  for i in 38:
   var x=10+i*19
   h.box(x,0,10,158,"4e335e")
  h.box(0,10,739,4,"f29485")
  h.box(0,20,739,2,"91619a")
  for side in [-1,1]:
   for j in 3:
    var x=374+side*(225+j*51)
    h.line(x-16*side,34,x+2*side,62,"ef9167",8)
    h.line(x+2*side,62,x-16*side,90,"ef9167",8)
   h.dot(374+side*219,110,6,"99efe4")
  h.box(187,32,374,107,"29213c",19)
  Art.bulbs(h,213,45,17,20,h.time)
  h.text("P I N    B R E A K",374,68,25,"ffdb82")
  plank(h,-202,202,"ea6774")
  plank(h,-193,193,"303259")
  plank(h,-159,159,"a05a43")
  for i in 15:
   var x=-156+i*20.8
   plank(h,x,x+20.,["f6b85c","f6ca78","ffda92","f2b96a"][i%4])
  for i in 11:
   var x=(i-5)*23
   var p=project(Vector2(x,303-absf(x)*.6))
   h.poly([p+Vector2(-5,3),p+Vector2(5,3),p+Vector2(0,-7)],"9f5c48")
  h.line(76,390,672,390,"a45b43",3)
  if phase=="aim" or phase=="watch":
   for i in 14:
    var z=i*50+40
    var x=curve(z)
    if absf(x)>RAIL:break
    var q=project(Vector2(x,z))
    h.dot(q.x,q.y,3.5,"603a77")
   if absf(curve(TARGET))<=RAIL:
    var cross=project(Vector2(curve(TARGET),TARGET))
    h.dot(cross.x,cross.y,10,"8e3279")
    h.dot(cross.x,cross.y,6,"ffdfa1")
  for i in range(pins.size()-1,-1,-1):
   var pin=pins[i]
   if pin.down and (phase not in ["flight","settle"] or pin.pos.y>1110 or absf(pin.pos.x)>222):continue
   var q=project(pin.pos)
   var k=scale_at(pin.pos.y)*1.19
   h.oval(q.x,q.y,k*14,k*4,"7e4a4955")
   Art.pin(h,q.x,q.y,k,pin.angle)
  for j in traces.size():
   var q=project(traces[j])
   h.dot(q.x,q.y-12,5.+j,"a14ab235")
  if ball.y<1080 and phase not in ["score","settle"]:
   var q=project(ball)
   var r=scale_at(ball.y)*19
   h.oval(q.x,q.y,r*1.13,r*.32,"68354455")
   Art.marble(h,q.x,q.y-r*.70,r,ball.y*.032)
 h.box(93,401,559,40,"412756",18)
 var help="Drag the ball up. Slide sideways to aim. Release to roll."
 if turn==1:help=rival+" is bowling"
 if phase=="score":help=("You" if not turn else rival)+"    "+note
 if phase=="flight":help="Rolling..."
 h.text(help,372,422,18,"fffad9",530)
 h.box(739,0,261,450,"212544")
 h.text("FRAME   %d / 3    ·    ROLL   %d"%[mini(3,frame+1),roll+1],868,26,18,"f7d482",222)
 for i in 2:
  var y=51+i*74
  if i==1 and not opponent:
   h.text("Solo round",864,157,20,"b9acd1")
   continue
  h.box(752,y,233,64,"5a407c" if i==turn else "30375e",15)
  h.face(0 if not i else opponent,782,y+32,49)
  h.text("You" if not i else rival,858,y+16,17,"fff1d2",98)
  for j in 3:
   h.box(810+j*35,y+30,32,26,"1e223b",5)
   h.text(records[i][j] if j<=frame else "-",826+j*35,y+43,16,"fee498")
  h.text(score if i==0 else their_score,950,y+31,33,"ffffff")
 h.text("Spin",868,229,21,"ebd9ed")
 for i in 3:h.btn(752+i*77,256,71,51,LINE[i],"ffcc6f" if spin==i-1 else "c7b9e1")
 h.text("Power    %d%%"%roundi(power*100),868,336,18,"efeaea")
 h.box(763,355,207,16,"514165",7)
 h.box(763,355,207*power,16,"74e4c1",7)
 h.text("Two rolls per frame",868,400,17,"c9bfeb")
 h.text("One point per pin",868,423,17,"c9bfeb")
