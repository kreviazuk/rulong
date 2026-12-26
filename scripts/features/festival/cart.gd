extends RefCounted

# Obstacles are laid out in metres along a straight hill. All five lanes
# share one projection. The contact plane stays under the front wheels.
const END=420.
const COLORS=["ff694d","f5c64a","4ddbb6","f396be","91baf3"]
const HAIR=["523345","694934","514351","a05634","3c3952"]
var lane=0.
var goal=0.
var road=0.
var speed=9.
var started=false
var jump=0.
var airtime=1.
var tumble=0.
var immune=0.
var friends=0
var cans=0
var hearts=3
var leaps=0
var items=[]
var note=""
var notice=0.
var splash=0.
var rng=RandomNumberGenerator.new()

var live=preload("res://scripts/features/festival/cart_stage.gd").new()
func mount(_h,g):live.mount(g)
func release():live.release()

func start(_h):
 rng.randomize()
 var last=0
 for i in 20:
  var z=19.+i*19.
  var k=clampi(last+rng.randi_range(-2,2),-2,2)
  if i<2:k=i
  if i==2 or i==8 or i==12 or i==17:
   k=rng.randi_range(-1,1)
   _put(k,z,"ramp")
   _put(k,z+7.,"crate")
   _put(k,z+10.,"can")
  else:
   _put(k,z,"friend" if i in [1,5,9,13,18] else "can")
   for j in 1+(1 if i>5 else 0):
    var obstacle=(k+2+1+(i+j*2)%4)%5-2
    _put(obstacle,z,"crate" if j==0 else "barrier")
  last=k

func _put(x,z,type):
 items.append({"x":x,"z":z,"type":type,"passed":false})

func input(_h,kind,p):
 if kind=="cancel" or splash>0 or hearts==0:return
 if kind=="down" and not started:
  started=true
  return
 if started and kind in ["down","move"]:goal=clampf((p.x-500.)/145.,-2.,2.)

func _message(words):
 note=words
 notice=1.1

func _cross(ob):
 ob.passed=true
 if abs(lane-ob.x)>.56 or tumble>0:return
 match ob.type:
  "can":
   cans+=1
   _message("Juice   +35")
  "ramp":
   airtime=clampf(13.5/speed,.71,1.36)
   jump=airtime
   leaps+=1
   _message("Airborne!   +80")
  "friend":
   if jump<=0.:
    friends+=1
    _message("Hop in!   +100")
  _:
   if jump>.1 or immune>0:return
   hearts-=1
   friends=maxi(0,friends-1)
   speed=4.
   tumble=.88
   immune=2.
   _message("Watch the crates!" if ob.type=="crate" else "Hit a barrier!")

func _score():
 return int(road)+35*cans+80*leaps+100*friends

func tick(h,dt):
 if not started:return
 notice=maxf(0.,notice-dt)
 immune=maxf(0.,immune-dt)
 tumble=maxf(0.,tumble-dt)
 if hearts==0:
  if tumble<=0.:h.finish(_score(),"Wipeout! %d m, %d jumps"%[int(road),leaps])
  return
 if road>=END:
  splash+=dt
  if splash>1.48:h.finish(_score()+hearts*90,"Splash! %d riders, %d jumps, %d juices"%[friends,leaps,cans])
  return
 jump=maxf(0.,jump-dt)
 speed=move_toward(speed,12.+road*.016,3.*dt)
 road=minf(END,road+dt*speed)
 if tumble<=0.:lane=move_toward(lane,goal,5.6*dt)
 for ob in items:
  if not ob.passed and ob.z<=road:_cross(ob)

func _sky(h):
 for i in 20:h.box(0,i*5,1000,5,Color("5bc6f1").lerp(Color("ffe9b6"),i/19.))
 h.dot(761,73,64,"ffeda845")
 h.dot(761,73,47,"fff3ad")
 for x in [147,357,609,925]:
  var u=x+sin(h.time*.32+x)*13
  h.oval(u,58,62,8,"fff8e4")
  h.oval(u+5,52,33,12,"fff8e4")
  h.dot(u-13,48,18,"fff8e4")
 for i in 7:
  var x=i*143
  h.oval(x,102,92,19+sin(x)*9,"80bfc1")
 h.box(0,96,1000,354,"2cabc5")
 h.box(0,98,1000,29,"5fd1d5")
 for i in 34:
  var x=(i*191)%939
  var y=102+(i*7)%47
  h.box(x+sin(h.time+i)*8,y,10+i%31,2,"ffffc984" if x>672 and x<837 else "b5eafcaa")
 for i in 2:
  var x=[200,831][i]+sin(h.time*.4)*14
  var y=120+sin(h.time*2+i)*2
  h.poly([Vector2(x,y-24),Vector2(x-14,y-2),Vector2(x,y-2)],"fff5de")
  h.poly([Vector2(x+2,y-22),Vector2(x+13,y-2),Vector2(x+2,y-2)],"fa754c")
  h.box(x-17,y,35,5,"17405b",2)

func _scale(z):
 return 1./(1.+.067*z)

func _edge(h,dx1,dx2,a,b,color):
 h.poly([Vector2(500+dx1*a,80+274*a),Vector2(500+dx2*a,80+274*a),
  Vector2(500+dx2*b,80+274*b),Vector2(500+dx1*b,80+274*b)],color)

func _street(h):
 var shore=clampf(_scale(maxf(END-road,0)),.189,1.)
 if splash>0:shore+=minf(.35,splash)
 if shore>=1.34:return
 _edge(h,-3400,3400,shore,1.35,"8cc875")
 _edge(h,-451,451,shore,1.35,"f9d4aa")
 _edge(h,-373,373,shore,1.35,"677e8d")
 _edge(h,-352,352,shore,1.35,"79909d")
 for i in range(33,-3,-1):
  var z=i*2.5-fposmod(road,2.5)
  if z< -5.:continue
  var a=maxf(shore,_scale(z+2.5))
  var b=minf(1.35,_scale(z))
  if a>=b:continue
  var n=floori(road/2.5)+i
  for side in [-1,1]:
   _edge(h,side*373,side*394,a,b,"fff1de" if n%2 else "fe7b64")
   if n%2:
    for x in [72.5,217.5]:_edge(h,side*(x-3),side*(x+3),a,b,"fff9d6a8")
   if n%4==0:
    var x=500+side*472*b
    var y=80+274*b
    if n%8==0:_palm(h,x,y,b)
    else:_house(h,x+side*61*b,y,b,absi(n/4+side)%5)
 if shore>.19 and shore<1.33:
  for i in 18:
   var u=i*40.-360
   _edge(h,u,u+40,shore,shore+.018,"fffbdd" if i%2 else "223d5c")

func _house(h,x,y,s,id):
 h.box(x-104*s,y-123*s,208*s,123*s,"fff0c6",6*s)
 h.box(x-104*s,y-26*s,208*s,26*s,"d4805d")
 h.box(x-24*s,y-72*s,48*s,72*s,"395570",4*s)
 for side in [-1,1]:
  h.box(x+(side*66-21)*s,y-81*s,42*s,44*s,"5e8898")
  h.line(x+side*66*s,y-81*s,x+side*66*s,y-37*s,"fff0c6",3*s)
 h.poly([Vector2(x-120*s,y-120*s),Vector2(x-85*s,y-175*s),Vector2(x+85*s,y-175*s),Vector2(x+120*s,y-120*s)],COLORS[id])
 for i in 11:h.box(x+(-121+i*22)*s,y-124*s,22*s,26*s,"fff1d6" if i%2 else COLORS[id],7*s)

func _palm(h,x,y,s):
 h.oval(x,y,48*s,11*s,"2b624943")
 for i in 8:h.dot(x+sin(i*.34)*11*s,y-(i*16+8)*s,(13.-i*.6)*s,"975632" if i%2==0 else "bd7146")
 var c=Vector2(x+5*s,y-126*s)
 for i in 7:
  var u=Vector2.from_angle(i*.84-3.9+h.time*.01)
  var v=c+u*71*s
  h.poly([c,v-u*25*s+u.orthogonal()*19*s,v+Vector2.DOWN*20*s,v-u*35*s-u.orthogonal()*16*s],"0c8267" if i%2==0 else "39ad6f")
 for i in 3:h.dot(c.x+(i-1)*11*s,c.y+sin(i*2)*6*s,9*s,"ffb751")

func _passenger(h,x,y,s,id):
 h.box(x-17*s,y-2*s,34*s,40*s,COLORS[id],13*s)
 h.dot(x,y-10*s,24*s,HAIR[id])
 h.dot(x,y-6*s,21*s,"ffcd9e")
 for i in [-1,1]:
  h.dot(x+i*8*s,y-7*s,3*s,"292844")
  h.dot(x+i*8*s-1*s,y-8*s,s,"ffffff")
  h.dot(x+i*13*s,y,3*s,"ed8e73")
  h.line(x+i*11*s,y+16*s,x+i*31*s,y+sin(h.time*12+i)*7*s-5*s,"ffe1b3",7*s)
 h.oval(x-6*s,y-25*s,17*s,8*s,HAIR[id])
 h.oval(x,y+2*s,4*s,3*s,"87354a")

func _thing(h,ob):
 var z=ob.z-road
 if ob.passed or z>63:return
 var s=_scale(z)
 var x=500+145*ob.x*s
 var y=80+274*s
 h.oval(x,y,52*s,11*s,"1731415c")
 match ob.type:
  "friend":
   _passenger(h,x,y-40*s,s,(friends+1)%5)
   h.dot(x,y-97*s,12*s,"fff7c1")
   h.line(x,y-103*s,x,y-91*s,"139c8a",4*s)
   h.line(x-6*s,y-97*s,x+6*s,y-97*s,"139c8a",4*s)
  "can":
   y-=sin(h.time*4.)*5*s+9*s
   h.dot(x,y-25*s,34*s,"ffec9355")
   h.box(x-14*s,y-51*s,28*s,47*s,"fc8941",6*s)
   h.oval(x,y-50*s,13*s,4*s,"ffffff")
   h.dot(x,y-25*s,10*s,"fff6cf")
   h.dot(x,y-25*s,7*s,"ffba39")
  "crate":
   h.box(x-42*s,y-74*s,84*s,74*s,"8f5338",6*s)
   h.box(x-38*s,y-72*s,76*s,66*s,"dda060",3*s)
   for d in [-1,1]:h.line(x-d*34*s,y-10*s,x+d*34*s,y-68*s,"995541",7*s)
   h.line(x-38*s,y-69*s,x+38*s,y-69*s,"ffe49d",5*s)
  "barrier":
   for d in [-1,1]:h.box(x+d*36*s-6*s,y-53*s,12*s,53*s,"2f4959",4*s)
   h.box(x-56*s,y-65*s,112*s,38*s,"fff1d7",4*s)
   for i in 5:h.line(x+(-49+i*21)*s,y-28*s,x+(-36+i*21)*s,y-63*s,"ea5244",10*s)
  "ramp":
   h.poly([Vector2(x-65*s,y),Vector2(x-51*s,y-63*s),Vector2(x+51*s,y-63*s),Vector2(x+65*s,y)],"28d1c4")
   for i in 2:
    for d in [-1,1]:h.line(x+d*29*s,y-(31+i*22)*s,x,y-(47+i*22)*s,"fffac2",8*s)
   h.box(x-65*s,y-8*s,130*s,8*s,"177984")

func _cart(h):
 var x=500+145*lane
 var y=354
 var lift=sin(PI*jump/airtime)*103
 y-=lift+sin(PI*tumble/.88)*47
 if splash>0:
  x=lerpf(x,500,splash*.25)
  y+=minf(splash*110.,168.)-sin(minf(splash,1.)*PI)*138
 elif road<END:h.oval(x,358,94-lift*.34,16,"17334958")
 if immune>0 and tumble<=0 and int(h.time*12)%2==0:return
 if tumble>0:
  var u=Vector2.from_angle(PI*2*tumble/.88)
  for i in 11:
   var crack=Vector2(x,y-40)+Vector2.from_angle(i*.57)*((1.-tumble)*109.+25.)
   h.dot(crack.x,crack.y,4,"fff8ba")
  for side in [-1,1]:
   var w=Vector2(x,y-52)+u*51*side
   h.dot(w.x,w.y,17,"253551")
   h.line(x,y-49,w.x,w.y,"a1ddf3",14)
  _passenger(h,x-49*u.y,y-50+49*u.x,.95,0)
  return
 for i in [-1,1]:
  h.box(x+i*48-10,y-22,20,28,"273853",6)
  h.box(x+i*48-5,y-21,6,25,"495773",2)
 for j in friends:
  _passenger(h,x+(j%3-1)*42,y-86-j/3*42,.87,(j+1)%5)
 _passenger(h,x,y-71+sin(h.time*16)*2,1.08,0)
 h.poly([Vector2(x-66,y-68),Vector2(x+66,y-68),Vector2(x+55,y-20),Vector2(x-55,y-20)],"298bb5")
 for i in range(-4,5):h.line(x+i*15,y-65,x+i*13,y-23,"8cc9e3",3)
 for i in 4:h.line(x-57-i*3,y-20-i*15,x+57+i*3,y-20-i*15,"d3f4fc",4)
 h.box(x-77,y-74,154,12,"fc6748",5)
 h.box(x-32,y-60,64,32,"ffcc51",10)
 h.text("Maple",x,y-45,16,"873428")

func draw(h):
 if live.host:live.show(h,self)
 else:
  _sky(h)
  _street(h)
  for i in range(items.size()-1,-1,-1):_thing(h,items[i])
  _cart(h)
 if splash>0:
  for i in 40:
   var p=Vector2(500+lane*122,380)+Vector2.from_angle(i*2.4)*splash*128
   h.dot(p.x,p.y-sin(splash*2+i*.08)*50,6.+i%9,"efffffa5")
 h.box(20,12,241,48,"173453e8",22)
 h.text("Juice  %d    Riders  %d    Jumps  %d"%[cans,friends,leaps],140,35,16,"fff1be")
 h.box(285,12,418,48,"173453e8",22)
 h.box(310,32,250,8,"ffffff38",4)
 h.box(310,32,maxf(2.,250.*road/END),8,"ffcb4f",4)
 h.text("%d / 420 m"%int(road),623,35,17,"ffffff")
 h.box(724,12,254,48,"173453e8",22)
 h.text("Cart",770,35,17,"ffefc2")
 for i in 3:h.box(803+i*51,29,42,14,"ff7657" if i<hearts else "ffffff38",6)
 if not started:
  h.box(233,101,534,134,"12344eee",26)
  h.text("Roll from the store to the sea",500,132,26,"ffdb82")
  h.text("Drag sideways to dodge crates, hit green ramps and pick up riders",500,171,18,"ffffff")
  h.text("Three hits flip the cart",500,205,16,"a8ece9")
  h.btn(383,381,234,51,"Go!")
 elif splash<=0.:
  h.box(106,392,788,39,"183652d9",19)
  for i in range(-2,3):h.dot(500+i*145,411,5,"90b5c5")
  h.box(500+goal*145-33,399,66,25,"ffc95a",12)
  if notice>0.:
   h.box(349,76,302,40,"143249df",20)
   h.text(note,500,96,19,"ffdb86")

static func valid(d)->bool:
 return d is Dictionary and d.is_empty()
