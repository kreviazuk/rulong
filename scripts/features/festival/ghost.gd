extends RefCounted

# The rooms stay connected. Puzzle progress survives backtracking, even mid-haunting.
const Art=preload("res://scripts/features/festival/hide_art.gd")
const ROOMS=["Moonlit Hall","Clock Tower","Old Candles","Echo Loft"]
const GLOW=["ffd88b","98f6dc","ffaeac"]
const GOLD="ffd68c"
const PALE="fff5d2"
const PORTAL=Rect2(389,179,222,156)
const BUTTON=Rect2(379,281,242,62)
const HELP=Rect2(834,384,151,54)
const HOME=Rect2(15,384,154,54)
const DOORS=[Rect2(33,384,284,54),Rect2(358,384,284,54),Rect2(683,384,284,54)]
var rng=RandomNumberGenerator.new()
var room=0
var friend=1
var courage=3
var charms=1
var found=[false,false,false]
var wait=0.
var elapsed=0.
var haunt=0.
var shade=Vector2.ZERO
var banished=0
var hurt=0.
var notice=""
var notice_time=0.
var count=0
var angle=0.
var ticks=0.
var candles=0
var sequence=[]
var replay=0.
var matched=0
var helped=false

static func valid(d)->bool:
 if not d is Dictionary:return false
 if d.is_empty():return true
 var n=d.get("medals")
 return d.size()==1 and (n is int or n is float) and n>=0 and n<8 and n==floor(n)

var live=preload("res://scripts/features/festival/ghost_stage.gd").new()
func mount(_h,g):live.mount(g)
func release():live.release()

func start(_h):
 rng.randomize()
 friend=[1,3,4,7,10,15,18][rng.randi_range(0,6)]
 angle=rng.randf_range(-PI,PI)
 # Each move flips its neighbours. Generate only reachable, nontrivial arrangements.
 while candles==0 or candles==31:
  candles=0
  for i in 5:
   if rng.randf()<.5:_flip(i)
 for i in 5:
  var key=rng.randi_range(0,3)
  if i>0 and sequence.back()==key:key=(key+1)%4
  sequence.append(key)

func _flip(i):
 candles=candles^((7<<i)>>1&31)

func _note(message,duration=1.3):
 notice=message
 notice_time=duration

func _enter(i):
 room=i
 notice_time=0.
 if room==0:return
 wait=rng.randf_range(2.1,4.)
 if room==3 and not found[2]:
  replay=4.7
  matched=0

func _release():
 found[room-1]=true
 count+=1
 _note("Found one! It followed you to the hall.",2.)

func _win(h):
 var medal=1 if courage==3 else (2 if helped else 4)
 h.data.medals=int(h.data.get("medals",0))|medal
 var ending="Night watch" if medal==1 else ("Team effort" if medal==2 else "Solo explorer")
 h.finish(900+courage*150+maxi(0,400-int(elapsed)*5),"%s · All three ghosts are together again!"%ending)

func _scare(h):
 courage-=1
 hurt=.65
 wait=rng.randf_range(5.,8.)
 _note("Boo! Tap the shadow next time.")
 if courage==0:h.finish(count*260,"Out of courage! Retreat with %s."%Art.PEOPLE[friend])

func tick(h,dt):
 notice_time-=dt
 hurt-=dt
 if room==0:return
 elapsed+=dt
 if haunt>0.:
  haunt-=dt
  if haunt<=0.:_scare(h)
  return
 if found[room-1]:return
 if room==1:
  angle+=dt*(2.32+.23*count+.32*ticks)
 elif room==3 and replay>0.:
  replay=maxf(0.,replay-dt)
  return
 wait-=dt
 if wait<=0.:
  haunt=2.4
  shade=Vector2(rng.randf_range(181,819),rng.randf_range(149,278))

func _gong():
 if absf(sin(angle))<.43:
  ticks+=1
  angle=PI/2
  _note("Moonlight!",.6)
  if ticks==3:_release()
 else:_note("Wait for the pendulum to enter the gold ring",.8)

func _echo(i):
 if i!=sequence[matched]:
  matched=0
  replay=4.7
  _note("Watch the lights again",1.)
  return
 matched+=1
 if matched==sequence.size():_release()

func input(h,kind,p):
 if kind!="down":return
 if room==0:
  if count==3 and PORTAL.has_point(p):
   _win(h)
   return
  for i in 3:
   if DOORS[i].has_point(p):_enter(i+1)
  return
 if HELP.has_point(p) and charms>0 and (haunt>0. or courage<3):
  charms-=1
  helped=true
  courage=mini(courage+1,3)
  haunt=0.
  wait=6.
  _note("%s lit a lantern!"%Art.PEOPLE[friend])
  return
 if haunt>0.:
  if p.distance_to(shade)<=86:
   haunt=0.
   banished+=1
   wait=rng.randf_range(4.8,7.2)
   _note("Shadow gone!",.88)
  return
 if HOME.has_point(p):
  _enter(0)
  return
 if found[room-1]:return
 match room:
  1:
   if BUTTON.has_point(p):_gong()
  2:
   for i in 5:
    if Rect2(193+123*i,140,116,200).has_point(p):
     _flip(i)
     if candles==31:_release()
     return
  3:
   if replay>0.:return
   if Rect2(419,302,162,50).has_point(p):
    replay=4.7
    matched=0
    return
   for i in 4:
    if Rect2(236+i*134,130,126,157).has_point(p):
     _echo(i)
     return

func _wall(h):
 h.box(0,0,1000,450,"242038")
 for i in 22:
  h.box(42*i+39,25,39,296,"36304b")
  h.line(42*i+52,38,42*i+52,316,"504060",2)
 for y in [59,313,322]:
  h.box(0,y,1000,8,"513548")
  h.box(0,y,1000,2,"86525b")
 for i in 6:
  h.box(0,330+20*i,1000,18,"463041" if i%2==0 else "3a2a3e")
  for j in 6:h.box(j*180+i%2*90,330+20*i,3,18,"23192e")
 h.oval(500,365,411,36,"251932")
 h.oval(500,363,402,34,"774252")
 h.oval(500,362,380,28,"c07c64")
 h.oval(500,362,376,26,"854151")
 for d in [-1,1]:
  var x=500+d*386
  h.box(x-62,104,124,177,"78515d",14)
  h.box(x-56,110,112,164,"24294d",10)
  h.dot(x-13*d,156,29,"9edee044")
  h.dot(x-13*d,156,22,"c0e3de")
  h.dot(x-21*d,151,20,"252b4c")
  for i in 12:h.dot(x+sin(i*9)*43,167+cos(i*7)*42,1.5,"b7dddb")
  for i in 3:
   var a=x-35+i*35
   h.poly([Vector2(a-25,274),Vector2(a,217+sin(i*5)*19),Vector2(a+25,274)],"131e39")
  for i in 3:h.box(x-36+36*i,110,4,167,"352139")
  h.box(x-56,188,112,6,"422948")
  h.box(x-70,273,140,12,"7f4d52",4)
  for i in 2:
   var a=x-57+112*i
   h.oval(a,136,24,61,"803952")
   h.oval(a,242,20,54,"633049")
   h.line(a,185,a,192,"e2a55c",9)
  for i in 3:h.oval(x-39+i*39,107,34,16,"91465c")
  h.poly([Vector2(x-43,282),Vector2(x+38,282),Vector2(x+143,365),Vector2(x-32,365)],"bdf9fd10")
 if room!=2:
  for d in [-1,1]:
   var x=500+302*d+sin(h.time*1.2+d)*7
   h.line(x,62,x,135,"180f28",4)
   h.box(x-10,132,20,42,"e79650",6)
   h.box(x-7,136,14,32,"fff1be",6)
   for r in [26,45,65]:h.dot(x,151,r,"ffca5010")
 for i in 30:
  var t=sin(h.time*1.6+i)*.5+.5
  h.dot(28+fposmod(i*111+12*t,936),85+fposmod(i*41-h.time*4,265),.6+t,"e8dcab89")

func _spirit(h,x,y,i,s):
 var ink=GLOW[i]
 var bob=y+sin(h.time*2.8+2*i)*7
 h.oval(x,bob,48*s,50*s,"f4eed614")
 h.oval(x,bob,36*s,37*s,"f4eed62f")
 h.oval(x,bob,26*s,28*s,ink)
 for j in 3:h.dot(x+(j-1)*17*s,bob+19*s+sin(j+h.time*4.)*4*s,9*s,ink)
 for d in [-1,1]:
  h.dot(x+d*9*s,bob-4*s,4*s,"362940")
  h.dot(x+d*8*s,bob-5*s,1.4*s,"ffffff")
  h.oval(x+d*15*s,bob+3*s,4*s,2*s,"ed7d69")
 h.dot(x,bob+6*s,3*s,"ac5d61")

func _door(h):
 h.oval(500,345,163,11,"21152c")
 for i in 4:
  var col=["1d1528","764253","df9d66","54314c"][i]
  var w=130-i*8
  h.dot(500,201,w,col)
  h.box(500-w,201,2*w,141,col)
 if count==3:
  h.dot(500,201,101,"f7c881")
  h.box(399,200,202,142,"ffde99")
  h.btn(401,213,198,58,"Open moon gate","763f54","fff9da",21)
 else:
  for i in 9:h.box(403+i*23,188,3,150,"35223d")
  h.dot(500,170,46,"26192f")
  h.dot(500,169,39,"f2c378")
  h.dot(516,153,35,"26192f")
  for i in 3:
   h.dot(432+i*68,255,25,"301f36")
   h.dot(432+i*68,255,18,GLOW[i] if found[i] else "614052")
   if found[i]:_spirit(h,432+68*i,253,i,.48)
 for i in 3:
  var x=215+i*45 if i!=2 else 744
  if found[i]:_spirit(h,x,239+sin(i*3)*51,i,.85)
 Art.doll(h,308,349,0,1.85)
 Art.doll(h,693,349,friend,1.85)
 h.oval(588,346,40,11,"422838")
 for i in 4:h.box(558+15*i,320-i*8,13,21+i*8,"ad7243",3)
 h.box(547,312,77,13,"cd9047",4)
 h.dot(585,324,6,GOLD)

func _clock(h):
 h.dot(500,143,75,"191831")
 h.dot(500,143,68,"b77553")
 h.dot(500,143,61,"ffe0a4")
 for i in 12:
  h.dot(500+sin(i*PI/6)*51,143+cos(i*PI/6)*51,3,"764051")
 h.line(500,143,531,122,"453050",4)
 h.line(500,143,480,119,"453050",6)
 for i in 3:h.dot(635,119+i*34,10,GOLD if ticks>i else "21182b")
 var v=sin(angle)
 var x=500+163*v
 var y=244-45*v*v
 h.oval(500,238,78,33,"ffd3494f")
 h.oval(500,238,70,29,"fab455")
 h.oval(500,238,65,24,"6d4246")
 h.line(500,143,x,y,"9c5b37",6)
 h.dot(500,143,9,"764051")
 h.dot(x,y,23,"643549")
 h.dot(x,y,20,"ffebaf" if absf(v)<.43 else "d78c4e")
 h.dot(x-4,y-5,8,"fff5c9")
 h.btn(379,281,242,62,"Ring bell   %d / 3"%ticks)

func _flames(h):
 h.box(190,314,620,21,"613849",4)
 h.box(192,314,616,5,"b46f47",4)
 for i in 5:
  var x=251+i*123
  var lit=candles&(1<<i)
  h.oval(x,314,46,9,"321828")
  h.oval(x,307,39,10,"cf8c51")
  h.box(x-28,217,56,90,"b99888" if not lit else "ffe7af",7)
  h.oval(x,218,28,7,"dec7ae" if not lit else "fff4d7")
  h.line(x,198,x,218,"473044",4)
  if lit:
   for r in [31,47,67]:h.dot(x,186,r,"ffbe5c24")
   h.oval(x,186,18,24,"ffa037")
   h.poly([Vector2(x-17,184),Vector2(x+sin(h.time*6+i)*9,142),Vector2(x+17,184)],"ffa037")
   h.oval(x,192,10,17,"fff6bf")
  else:
   for j in 4:h.dot(x+sin(i+j+h.time)*6,190-j*11,5+j,"aba0bb48")
  h.line(x-18,237,x-18,280,"fff4da52",5)
 h.text("Each tap toggles a light and its neighbors",500,102,19,GOLD)

func _echoes(h):
 var light=-1
 if replay>0.:
  var pos=(4.7-replay-.38)/.85
  if pos>=0 and pos<5 and fposmod(pos,1.)<.72:light=sequence[int(pos)]
 for i in 4:
  var x=299+134*i
  var lit=i==light
  var col=["ff9764","84decc","cb9ffe","f4ce66"][i]
  h.box(x-58,140,116,142,"21182e",15)
  h.box(x-54,140,108,133,col if lit else "613c55",12)
  h.box(x-46,149,92,112,"fffbd6" if lit else "302642",10)
  if lit:h.dot(x,205,66,"ffffcc28")
  h.text(str(i+1),x,204,43,"77465b" if lit else col)
 for i in 5:h.dot(412+i*44,106,9,GOLD if matched>i else "1b1731")
 if replay>0.:h.text("Watch the lights",500,328,19,GOLD)
 else:h.btn(419,302,162,50,"Replay","704559",PALE)

func _shadow(h):
 h.box(0,0,1000,373,"090c20ae")
 var s=1.4-haunt*.23
 var x=shade.x
 var y=shade.y
 h.dot(x,y,86*s,"e55e8c24")
 h.dot(x,y,70*s,"b451791f")
 for i in 3:h.oval(x+(i-1)*38*s,y+36*s,24*s,27*s,"1e162c")
 h.dot(x,y,61*s,"1e162c")
 for d in [-1,1]:
  h.oval(x+d*23*s,y-10*s,10*s,16*s,"ffa591")
  h.dot(x+d*23*s,y-12*s,4*s,"fff8b8")
 h.oval(x,y+23*s,12*s,16*s,"653456")
 h.box(x-79,y+72,158,9,"2c1833",4)
 h.box(x-79,y+72,158*haunt/2.4,9,"ff736f",4)

func draw(h):
 if live.host:live.show(h,self)
 else:_wall(h)
 var tip="Find three ghosts and return to the moon gate"
 if room==0:
  if not live.host:_door(h)
  if count==3:tip="They're home! Tap the moon gate to see them off."
  for i in 3:
   h.btn(DOORS[i].position.x,384,284,54,ROOMS[i+1]+(" · Found" if found[i] else ""),"9be7d4" if found[i] else GOLD)
 else:
  if found[room-1]:
   if not live.host:_spirit(h,500,196,room-1,2.45)
   tip="Ghost rescued! Head back to the hall."
  else:
   match room:
    1:
     if not live.host:_clock(h)
     tip="Ring the bell three times inside the gold ring"
    2:
     if not live.host:_flames(h)
     tip="Tap the candles to light all five at once"
    3:
     if not live.host:_echoes(h)
     tip="Watch the lights, then repeat the pattern"
  if haunt>0.:
   if not live.host:_shadow(h)
   tip="Quick! Tap the shadow before it scares you!"
  h.btn(15,384,154,54,"Hall","64435a",PALE)
  h.btn(834,384,151,54,"Lantern × %d"%charms,GOLD if charms else "938196")
  h.text("With %s  ·  Use a lantern to gain courage or banish a shadow"%Art.PEOPLE[friend],500,410,18,PALE,630)
 if hurt>0.:h.box(0,0,1000,450,Color(1.,.17,.31,hurt*.45))
 h.box(13,9,974,48,"171329f0",16)
 h.text(ROOMS[room]+"   %d / 3"%count,130,32,19,GOLD)
 h.text(notice if notice_time>0. and haunt<=0 else tip,508,32,20,PALE,535)
 h.text("Courage",824,32,18,PALE)
 for i in 3:h.dot(870+i*35,32,11,"ff897a" if courage>i else "56354c")
