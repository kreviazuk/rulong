extends RefCounted

# All three lanes share a centre-line odometer. Lane offset is for drawing only,
# so the inside lane doesn't get a head start at every corner.
const Art=preload("res://scripts/features/festival/mini_art.gd")
const NAMES=["Palm Park","Lemon Pier","Bay Grand Prix"]
const RIDERS=["Me","Kai","Mia"]
const PAINT=["fb644a","48cfbd","ffc24b"]
const PARTS=["Motor","Tires","Rollers","Battery","Weights"]
const TYPES=[["Stock","Gale","Bolt"],["Street","Grip","Light"],["Standard","Wide","Ball"],["Alkaline","Long life","High power"],["Center","Rear","Light"]]
const EFFECTS=[["Balanced","Top speed","Sprint speed"],["Balanced","Cornering","Top speed"],["Balanced","Stability","Acceleration"],["Balanced","Endurance","Sprint speed"],["Balanced","Cornering","Top speed"]]
const INK="193d4d"
const SEA="176570"
const TURNS=[
 [[104,96],[330,96],[544,96],[599,185],[563,315],[338,327],[112,327],[55,207]],
 [[118,87],[300,117],[534,72],[591,174],[560,327],[382,323],[259,256],[102,308],[58,181]],
 [[108,85],[270,73],[387,165],[537,80],[595,170],[562,329],[393,339],[258,227],[103,318],[49,212]]]
const LAPS=3
var track=0
var parts=[0,0,0,0,0]
var paints=0
var owned=0
var cups=0
var gears=0
var times=[0,0,0]
var buying=-1
var art=Art.new()
var circuit=Curve2D.new()
var length=0.
var racing=false
var boost=false
var energy=1.
var skid=0.
var spin=0.
var crashes=0
var boost_wait=0.
var elapsed=0.
var countdown=0.
var progress=[0.,0.,0.]
var speed=[0.,0.,0.]
var order=[0,1,2]
var corner=0.
var warning=false
var max_speed=0.
var safety=0.
var power=0.
var acceleration=0.
var capacity=0.
var personal=0

static func valid(d)->bool:
 if not d is Dictionary:return false
 var limits={"track":2,"paint":2,"owned":1023,"cups":7,"gears":9999}
 for i in 5:limits["part"+str(i)]=2
 for i in 3:limits["time"+str(i)]=999999
 for k in d:
  var n=d[k]
  if not limits.has(k) or typeof(n) not in [TYPE_INT,TYPE_FLOAT]:return false
  if not is_finite(float(n)) or n<0 or n>limits[k] or floorf(n)!=n:return false
 for i in 5:
  var part=int(d.get("part"+str(i),0))
  if part>0 and not int(d.get("owned",0))&(1<<(2*i+part-1)):return false
 return true

var live=preload("res://scripts/features/festival/mini_track.gd").new()
func mount(_h,g):live.mount(g)
func release():live.release()

func start(h):
 var s=h.data
 track=_read(s,"track",2)
 paints=_read(s,"paint",2)
 owned=_read(s,"owned",1023)
 cups=_read(s,"cups",7)
 gears=_read(s,"gears",9999)
 for i in 5:
  var choice=_read(s,"part"+str(i),2)
  if choice==0 or (owned & _bit(i,choice))!=0:parts[i]=choice
 for i in 3:times[i]=_read(s,"time"+str(i),999999)
 _prepare()

func _read(s,key,limit):
 var n=s.get(key,0)
 return clampi(int(n),0,limit) if typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) else 0

func _store(h,write=true):
 h.data.track=track
 h.data.paint=paints
 h.data.owned=owned
 h.data.cups=cups
 h.data.gears=gears
 for i in 5:h.data["part"+str(i)]=parts[i]
 for i in 3:h.data["time"+str(i)]=times[i]
 if write:h.save()

func _bit(i,v):
 return 1<<(2*i+v-1)

func _prepare():
 var route=TURNS[track]
 circuit.clear_points()
 for i in range(route.size()+1):
  var p=route[i%route.size()]
  var prev=route[(i-1)%route.size()]
  var next=route[(i+1)%route.size()]
  var control=Vector2(next[0]-prev[0],next[1]-prev[1])*.165
  circuit.add_point(Vector2(p[0],p[1]),-control,control)
 length=circuit.get_baked_length()
 _tune()
 art.pave(self)

func _tune():
 max_speed=219.+[0,22,6][parts[0]]+[0,-5,13][parts[1]]+[0,-6,14][parts[4]]
 safety=.50+[0.,.14,-.05][parts[1]]+[0.,.12,0.][parts[2]]+[0.,.15,-.06][parts[4]]
 power=99.+[0,-6,36][parts[0]]+[0,0,28][parts[3]]
 acceleration=230.+[0,0,135][parts[2]]
 capacity=1.6+[0.,1.,0.][parts[3]]

func route_at(d):
 return circuit.sample_baked(fposmod(d,length))

func heading(d):
 return route_at(d-6.).direction_to(route_at(d+6.))

func bend(d):
 return absf(heading(d-22.).angle_to(heading(d+22.)))

func input(h,kind,p):
 if racing:
  if kind in ["up","cancel"]:boost=false
  elif kind in ["down","move"]:boost=Rect2(660,280,340,170).has_point(p)
  return
 if kind!="down":return
 if buying>=0:
  if Rect2(510,250,150,54).has_point(p) and gears>=_price():
   var n=parts[buying]+1
   gears-=_price()
   owned|=_bit(buying,n)
   parts[buying]=n
   _tune()
   _store(h)
  elif parts[buying]>0 and Rect2(340,250,150,54).has_point(p):
   parts[buying]=0
   _tune()
   _store(h)
  buying=-1
  return
 if Rect2(10,4,95,48).has_point(p) or Rect2(545,4,98,48).has_point(p):
  track=posmod(track+(-1 if p.x<105 else 1),3)
  _prepare()
  _store(h)
  return
 if Rect2(672,369,310,64).has_point(p):
  racing=true
  countdown=2.
  return
 for i in 6:
  if not _slot(i).has_point(p):continue
  if i==5:paints=(paints+1)%3
  else:
   var n=(parts[i]+1)%3
   if n!=0 and (owned & _bit(i,n))==0:
    buying=i
    return
   parts[i]=n
   _tune()
  _store(h)
  return

func _price():
 return 2+parts[buying]*2

func _slot(i):
 return Rect2(672+159*(i%2),138+69*floori(i*.5),151,62)

func tick(h,dt):
 if not racing:return
 if countdown>0:
  countdown=maxf(0.,countdown-dt)
  return
 elapsed+=dt
 # Look ahead about a quarter second. A short grace period lets the player
 # release on the warning instead of needing frame-perfect reactions.
 corner=bend(progress[0]+60.)
 warning=maxf(corner,maxf(bend(progress[0]+94.),bend(progress[0]+128.)))>safety
 boost_wait=maxf(0.,boost_wait-dt)
 spin=maxf(0.,spin-dt)
 var active=boost and boost_wait<=0 and spin<=0
 if active:
  energy=maxf(0.,energy-dt/capacity)
  if energy<=0:boost_wait=1.55
 else:energy=minf(1.,energy+dt*.48)
 skid=clampf(skid+dt*(1. if active and corner>safety else -2.5),0.,.14)
 if skid>=.14:
  crashes+=1
  spin=.85
  # Let the car clear the bend under normal power after it lands.
  boost_wait=1.95
  skid=0.
  speed[0]=0.
 var target=max_speed-clampf(corner-.22,0.,.9)*69.+(power if active else 0.)
 speed[0]=move_toward(speed[0],target,acceleration*dt) if spin<=0 else 0.
 for i in [1,2]:
  var rate=[224.,242.,259.][track]-(i-1)*12.
  var curvy=clampf(bend(progress[i]+60.)-.22,0.,.9)
  speed[i]=move_toward(speed[i],rate-curvy*(82. if i==1 else 48.)+sin(elapsed*2.+i)*7.,240.*dt)
 for i in 3:progress[i]+=speed[i]*dt
 order.sort_custom(func(a,b):return progress[a]>progress[b])
 if progress[0]>=length*LAPS:_settle(h)

func _settle(h):
 racing=false
 var rank=order.find(0)
 var reward=3-rank
 if rank==0:cups|=1<<track
 gears=mini(9999,gears+reward)
 personal=roundi(elapsed*100)
 if times[track]==0 or personal<times[track]:times[track]=personal
 _store(h,false)
 var score=roundi(100000./elapsed)+track*400+(2-rank)*500
 h.finish(score,"%s · Rank %d · %.2f s · Gears +%d"%[NAMES[track],rank+1,elapsed,reward])

func draw(h):
 if live.host:live.show(h,self)
 else:art.draw(h,self)
 if racing:_race_panel(h)
 else:_garage(h)
 if buying>=0:_purchase(h)

func _garage(h):
 h.btn(10,4,95,48,"Prev track","fffcdf",INK,17)
 h.btn(545,4,98,48,"Next track","fffcdf",INK,17)
 h.box(147,5,358,45,INK,21)
 h.text("%s  ·  %s"%[NAMES[track],"Won" if cups&(1<<track) else ["Rookie","Advanced","Expert"][track]],326,27,21,"fff5d1")
 h.text("Tuning shop",886,27,22,INK)
 h.box(823,47,130,34,"ffdc84",15)
 h.text("Gears  %d"%gears,888,64,17,INK)
 art.car(h,Vector2(744,54),-.34,2.75,PAINT[paints])
 h.text("Speed %d   ·   Grip %d   ·   Boost %.1f s"%[max_speed,roundi(safety*100),capacity],826,111,16,SEA)
 for i in 6:
  var box=_slot(i)
  var x=box.position.x
  var y=box.position.y
  h.box(x,y+3,151,62,"b9d9cb",13)
  h.box(x,y,151,62,"fffdf1",13)
  var title="Body" if i==5 else PARTS[i]
  var value=["Coral","Mint","Lemon"][paints] if i==5 else TYPES[i][parts[i]]
  h.text(title+"  ·  "+value,x+75,y+19,17,INK)
  var tip="Tap for color"
  if i<5:
   var n=(parts[i]+1)%3
   tip="Switch "+TYPES[i][n] if n==0 or owned&_bit(i,n) else "Unlock "+TYPES[i][n]
  h.text(tip,x+75,y+43,15,SEA)
 h.btn(672,369,310,64,"Race   ·   3 laps","ffbc50",INK,22)
 h.box(30,394,590,44,INK,20)
 var best="No time yet" if times[track]==0 else "Best %.2f s"%(times[track]/100.)
 h.text("%s     Wins %d / 3     Earn 1–3 gears per race"%[best,(cups&1)+((cups>>1)&1)+((cups>>2)&1)],325,416,17,"fff7cf")

func _purchase(h):
 h.box(0,0,1000,450,"142139ad")
 h.box(282,116,436,220,"fffbea",24)
 var n=parts[buying]+1
 h.text("Tune %s  ·  %s"%( [PARTS[buying],TYPES[buying][n]] ),500,156,24,INK)
 h.text("%s. Swap freely after unlocking."%EFFECTS[buying][n],500,196,17,SEA)
 h.text("Cost %d gears    Owned %d"%[_price(),gears],500,224,17,INK)
 h.btn(340,250,150,54,"Use stock" if parts[buying]>0 else "Back","c9e9de",INK)
 var enough=gears>=_price()
 h.btn(510,250,150,54,"Equip" if enough else "Need gears","ffcc64" if enough else "e5e2d1",INK)

func _race_panel(h):
 h.box(117,6,420,45,INK,19)
 h.text("%s    %.2f s    Off track %d"%[NAMES[track],elapsed,crashes],327,28,20,"fff9d4")
 h.text("Lap %d / %d     %.0f cm/s"%[mini(3,1+floori(progress[0]/length)),LAPS,speed[0]],827,32,20,INK)
 for j in 3:
  var i=order[j]
  var y=61+51*j
  h.box(672,y,310,44,"fffdf3" if i else "ffe8bc",12)
  h.text("%d   %s"%[j+1,RIDERS[i]],719,y+21,17,INK)
  h.box(769,y+16,196,11,"d6e8dc",5)
  h.box(769,y+16,clampf(196*progress[i]/(length*LAPS),2.,196.),11,PAINT[(i+paints)%3],5)
 var caution=warning or spin>0.
 var msg="Boost now" if not caution else "Turn! Release"
 if spin>0:msg="Off track! Resetting…"
 elif boost_wait>0.:msg="Charging…"
 h.text(msg,827,242,23,"bc4136" if caution else SEA)
 h.box(684,268,285,15,"b8dace",7)
 h.box(684,268,maxf(1.,285*energy),15,"ea6a42" if caution else "1bab92",7)
 h.btn(672,309,310,107,"Hold to boost" if not boost else "Release to charge","ff9c80" if caution else "ffcb5b",INK,25)
 h.box(30,394,590,44,INK,20)
 h.text("Auto race   ·   Hold on straights. Release before turns to stay on track.",325,416,18,"fff6c6")
 if countdown>0:
  h.dot(325,207,58,INK)
  h.text(str(ceili(countdown)),325,205,54,"ffdd74")
