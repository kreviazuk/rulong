extends RefCounted

# A visit can include one, two or all three stalls. Only the nine souvenirs
# carry over to the next visit. Each booth can award its points just once.
const NAMES=["Bunny Ring Toss","Goldfish Scoop","Fireworks"]
const PRIZES=[["Mochi Bunny","Sunset Bunny","Moon Bunny"],["Orange Fish","Lemon Fish","King Koi"],["Little Comet","Rainbow Flare","Golden Sky"]]
const TARGETS=[[1,3,5],[1,4,8],[2,6,10]]
const PALETTE=["ffa989","ffda66","a4eeff","e3a0ff","70f7ba","ff7194"]
const DARK="202044"
const MILK="fff5d9"
const GOLD="ffce6c"
var mode="street"
var booth=-1
var medals=0
var counts=[-1,-1,-1]
var points=0
var hits=0
var text=""
var timer=0.
var holding=false
var aim=Vector2.ZERO
var clock=0.
var flight=0.
var toys=[]
var rings=0
var fish=[]
var strength=100.
var rockets=[]
var flares=[]
var launched=0
var rng=RandomNumberGenerator.new()

static func valid(d)->bool:
 if not d is Dictionary:return false
 if d.is_empty():return true
 var n=d.get("prizes")
 return d.size()==1 and (n is int or n is float) and n>=0 and n<=511 and n==floor(n)

var live=preload("res://scripts/features/festival/night_stage.gd").new()
func mount(_h,g):live.mount(g)
func release():live.release()

func start(h):
 rng.randomize()
 medals=int(h.data.get("prizes",0))

func _enter(id):
 booth=id
 mode="play"
 hits=0
 text=""
 timer=0.
 clock=0.
 holding=false
 flares.clear()
 if id==0:
  for lane in 2:
   for i in 4:toys.append({"lane":lane,"x":i*201.+lane*55+152,"y":154+135*lane,"gone":false,"tint":(i+lane)%3})
  rings=5
  flight=0.
 elif id==1:
  strength=100.
  for i in 16:
   fish.append({"x":rng.randf_range(125.,875.),"y":100.+i*16.,"speed":(1 if i%2 else -1)*rng.randf_range(28.,89.),"tint":i%3})
 else:launched=0

func _award(h):
 mode="award"
 counts[booth]=hits
 points+=hits*[80,50,40][booth]
 var last=medals
 for tier in 3:
  if hits>=TARGETS[booth][tier]:medals|=1<<(booth*3+tier)
 if last!=medals:
  h.data.prizes=medals
  h.save()

func _say(words):
 text=words
 timer=1.

func _burst(p,c):
 flares.append({"p":p,"age":0.,"tint":c})

func _ring_input(kind,p):
 if flight>0 or rings==0:return
 if kind=="down":holding=true
 if not holding:return
 aim=p.clamp(Vector2(65,87),Vector2(935,328))
 if kind=="up":
  holding=false
  flight=.56
  rings-=1

func _fish_input(kind,p):
 if kind=="down":holding=true
 if not holding:return
 aim=Vector2(p.x,p.y-25).clamp(Vector2(85,89),Vector2(915,352))
 if kind!="up":return
 holding=false
 strength=maxf(0.,strength-8.)
 var caught=0
 for f in fish:
  if aim.distance_to(Vector2(f.x,f.y))<51:
   _burst(Vector2(f.x,f.y),PALETTE[f.tint])
   f.x=80. if f.speed>0 else 920.
   caught+=1
 hits+=caught
 _say("Caught %d!"%caught if caught else "Missed! Follow the fish as they swim.")

func _fire_input(kind,p):
 if kind!="down" or clock==0.:return
 var pick=null
 var distance=70.
 for r in rockets:
  var d=p.distance_to(r.p)
  if d<distance:
   distance=d
   pick=r
 if pick==null:return
 if pick.p.y>=99 and pick.p.y<=195:
  hits+=1
  _burst(pick.p,pick.tint)
  _say("Bloom!   +40")
 else:_say("Too soon! Wait for gold." if pick.p.y>195 else "Just too late")
 rockets.erase(pick)

func input(h,kind,p):
 if kind=="cancel":
  holding=false
  return
 if mode=="street":
  if kind!="down":return
  for i in 3:
   if counts[i]<0 and Rect2(41+310*i,111,296,269).has_point(p):
    _enter(i)
    return
  if counts.count(-1)<3 and Rect2(746,391,235,54).has_point(p):
   h.finish(points,"Visited %d stalls   ·   Prizes %d / 9"%[3-counts.count(-1),_total()])
  return
 if mode=="award":
  if kind=="down" and Rect2(374,319,252,57).has_point(p):mode="street"
  return
 if booth==0:
  _ring_input(kind,p)
 elif booth==1:
  if clock==0. and kind=="down":clock=.001
  _fish_input(kind,p)
 elif clock==0.:
  if kind=="down":clock=.001
 else:_fire_input(kind,p)

func _total():
 var n=0
 for i in 9:
  if medals&(1<<i):n+=1
 return n

func _tick_ring(h,dt):
 for t in toys:
  t.x=90.+fposmod(t.x-90.+dt*(72. if t.lane else -96.),820.)
 if flight==0.:
  if rings==0 and timer<=0.:_award(h)
  return
 flight=maxf(0.,flight-dt)
 if flight>0.:return
 for t in toys:
  if t.gone or aim.distance_to(Vector2(t.x,t.y))>51.:continue
  t.gone=true
  hits+=1
  _burst(Vector2(t.x,t.y),PALETTE[t.tint])
  _say("Got it!   +80")
  return
 _say("So close! Aim a little ahead.")

func _tick_fish(h,dt):
 if holding:strength=maxf(0.,strength-6.*dt)
 for i in fish.size():
  var f=fish[i]
  f.x+=f.speed*dt
  if f.x<80. or f.x>920.:f.speed*=-1.
  f.y+=sin(i+clock*2.2)*dt*14.
 if strength<=0. or clock>=25.:
  holding=false
  _award(h)

func _tick_fire(h,dt):
 if clock<=0.:return
 if launched<12 and clock>launched*1.07+.4:
  var x=rng.randf_range(100.,900.)
  rockets.append({"p":Vector2(x,398),"speed":155.+launched*9,"tint":PALETTE[launched%6]})
  launched+=1
 for i in range(rockets.size()-1,-1,-1):
  var r=rockets[i]
  r.p.y-=r.speed*dt
  if r.p.y<60:
   rockets.remove_at(i)
   _say("Missed…")
 if launched==12 and rockets.is_empty() and flares.is_empty() and timer<=.5:_award(h)

func tick(h,dt):
 for i in range(flares.size()-1,-1,-1):
  flares[i].age+=dt
  if flares[i].age>.88:flares.remove_at(i)
 if mode!="play":return
 timer=maxf(0.,timer-dt)
 if clock>0.:clock+=dt
 match booth:
  0:_tick_ring(h,dt)
  1:_tick_fish(h,dt)
  2:_tick_fire(h,dt)

func _sky(h):
 for i in 24:h.box(0,i*14,1000,14,Color("171942").lerp(Color("aa5b91"),i/23.))
 h.dot(826,82,67,"ffe59c18")
 h.dot(826,82,43,"fff1ae")
 for i in 58:h.dot((i*89)%997,8+(i*67)%223,1.25+sin(i+h.time)*.55,"ffebbe")
 for i in 23:
  var x=i*45
  var y=270+sin(i*4)*28
  h.box(x,y,49,332-y,"343063")
  h.poly([Vector2(x-4,y),Vector2(x+25,y-22),Vector2(x+52,y)],"2c2854")
  for j in 3:h.box(x+6+j*13,y+7,7,12,"ffcf94" if (i+j)%2 else "633f72",2)
 h.box(0,320,1000,130,"242e61")
 for i in 51:
  var x=(i*109)%983
  h.box(x+sin(h.time+i)*6,321+i%8*17,11+i%23,2,"fcaa7766" if i%3==0 else "e6bbff40")

func _lantern(h,x,y,r):
 h.dot(x,y,r*1.75,"ff914e24")
 h.line(x,y-r*1.8,x,y+r*1.69,"ffc257",2)
 h.box(x-r*.44,y-r*1.2,r*.88,r*2.45,"742743",2)
 h.oval(x,y,r,r*1.05,"ed474c")
 h.oval(x,y,r*.76,r,"ff763a")
 h.oval(x,y,r*.42,r*.98,"ffca54")
 for i in [-1,1]:h.line(x-r*.9,y+i*r*.4,x+r*.9,y+i*r*.4,"db4c37",1.5)

func _bunny(h,x,y,s,i):
 var c=PALETTE[i]
 for d in [-1,1]:
  h.oval(x+d*13*s,y-34*s,10*s,25*s,c)
  h.oval(x+d*13*s,y-39*s,5*s,15*s,"ee838f")
  h.oval(x+d*13*s,y+27*s,12*s,7*s,c)
 h.oval(x,y+16*s,21*s,16*s,c)
 h.oval(x,y+17*s,13*s,11*s,MILK)
 h.oval(x,y-6*s,30*s,25*s,c)
 for d in [-1,1]:
  h.dot(x+d*10*s,y-6*s,4*s,DARK)
  h.dot(x+(d*10-1)*s,y-8*s,1.4*s,"ffffff")
  h.oval(x+d*17*s,y+1*s,5*s,3*s,"ed8a87")
 h.dot(x,y,2.8*s,"ba5358")

func _koi(h,x,y,s,i,d):
 var c=["ff7942","ffca50","fff4ee"][i]
 var wave=sin(h.time*8+x*.02)*s*6.
 var b=Vector2(x,y)
 for j in [-1,1]:
  h.poly([b+Vector2(-14*d,0)*s,b+Vector2(-38*d,j*15)*s+Vector2(0,wave),b+Vector2(-29*d,0)*s],"ffac77")
  h.oval(x,y+j*11*s,6*s,7*s,"ffaf66")
 h.oval(x,y,23*s,13*s,c)
 h.oval(x-5*s*d,y-3*s,7*s,8*s,"ff4d28" if i==2 else "fff2c3")
 for j in [-1,1]:
  h.dot(x+14*d*s,y+6*j*s,4*s,DARK)
  h.dot(x+15*d*s,y+(6*j-1)*s,1.6*s,"ffffff")

func _flower(h,x,y,s,c):
 for j in 18:
  var n=Vector2.from_angle(j*TAU/18.)
  var b=Vector2(x,y)
  var off=s*(1 if j%2==0 else .72)
  var a=b+n*off*.3
  var t=b+n*off
  h.line(a.x,a.y,t.x,t.y,c,3)
  h.dot(t.x,t.y,4,MILK)
 h.dot(x,y,s*.16,GOLD)

func _street(h):
 _sky(h)
 var p=Vector2(0,29)
 for i in 17:
  var t=Vector2(i*62.5,24.+sin(i*PI/8.)*16.)
  h.line(p.x,p.y,t.x,t.y,"100e2f",3)
  p=t
  if i>0 and i<16:_lantern(h,t.x,t.y+24+sin(h.time*2+i)*2,12.)
 h.box(0,367,1000,83,"562e4e")
 for i in 3:
  var x=189+i*310
  h.box(x-134,153,268,216,"7e3c4a",12)
  h.box(x-121,155,242,185,DARK,6)
  h.box(x-141,306,282,69,"b35455",9)
  h.box(x-146,296,292,16,"ee9764",7)
  var c=["e44a61","198b97","955ac3"][i]
  h.poly([Vector2(x-149,155),Vector2(x-113,101),Vector2(x+113,101),Vector2(x+149,155)],c)
  for j in 10:h.box(x-149+29.8*j,149,30,26,MILK if j%2 else c,10)
  h.box(x-80,106,160,40,DARK,15)
  h.text(NAMES[i],x,125,22,GOLD)
  if i==0:
   for j in 3:_bunny(h,x-67+j*67,245+sin(h.time*2+j)*4,.97,j)
  elif i==1:
   h.oval(x,243,110,45,"21669a")
   for j in 3:_koi(h,x-60+j*60+sin(h.time*1.9+j)*12,235+cos(h.time*2+j)*18,1.02,j,1 if j!=1 else -1)
  else:
   for j in 3:_flower(h,x-66+j*66,236+cos(j*4)*9,26+sin(h.time*3+j)*8,PALETTE[5-j])
  for d in [-1,1]:_lantern(h,x+d*124,185,14)
  h.btn(x-115,314,230,49,"Play" if counts[i]==-1 else "Hits %d"%counts[i],GOLD if counts[i]==-1 else "5f314b",DARK if counts[i]==-1 else MILK)
 h.text("Prizes   %d / 9"%_total(),104,419,18,GOLD)
 for i in 9:
  var x=223+51*i+int(i/3)*20
  h.dot(x,418,21,"482442")
  if medals&(1<<i):
   if i<3:_bunny(h,x,422,.41,i)
   elif i<6:_koi(h,x+2,418,.57,i%3,1)
   else:_flower(h,x,418,12,PALETTE[i%3])
  else:h.text("?",x,418,17,"b37c96")
 if counts.count(-1)<3:h.btn(746,391,235,51,"Finish   %d pts"%points)
 else:h.text("Pick any stall to start",861,418,19,MILK)

func _ring(h,p,r,c):
 for i in 36:
  var a=p+Vector2.from_angle(TAU*i/36.)*r
  var b=p+Vector2.from_angle(TAU*(i+1)/36.)*r
  h.line(a.x,a.y,b.x,b.y,c,4)

func _table(h):
 if live.host:live.show(h,self)
 else:
  h.box(0,0,1000,450,"643349")
  for i in 13:h.box(i*78,0,74,395,"803850")
  for i in 2:
   h.box(36,80+i*135,928,117,"442644",19)
   h.box(24,186+i*135,952,23,"c66151",8)
   h.box(24,183+i*135,952,7,"ffa960",3)
  for t in toys:
   h.oval(t.x,t.y+25,42,9,"1f1835")
   if not t.gone:_bunny(h,t.x,t.y-1+t.lane,.96,t.tint)
 if flight>0:
  var fraction=1.-flight/.56
  var q=Vector2(500,374).lerp(aim,fraction)
  _ring(h,q-Vector2(0,71*sin(fraction*PI)),48,GOLD)
 elif holding:
  h.dot(aim.x,aim.y,49,"ffce6c26")
  _ring(h,aim,49,GOLD)
 _hud(h,"%d rings left"%rings,"Hold to aim, release to throw. Lead the bunny by half a second.")
 if not holding and flight==0.:
  for i in rings:
   _ring(h,Vector2(92+i*40,367),18,GOLD)

func _pool(h):
 if live.host:live.show(h,self)
 else:
  h.box(0,0,1000,450,"894348")
  h.box(42,50,916,340,"ffd48b",36)
  h.box(53,59,894,322,"19647b",30)
  h.box(56,70,888,306,"328fa2",27)
  for i in 46:
   var x=86+(i*151)%822
   var y=88+(i*81)%263
   h.oval(x+sin(h.time+i)*5,y,6+i%15,2,"9be6e266")
  for f in fish:
   h.oval(f.x+5,f.y+7,22,12,"22597766")
   _koi(h,f.x,f.y,1.,f.tint,sign(f.speed))
 if holding:
  var p=aim
  h.line(p.x,p.y+46,p.x+37,p.y+104,"f8bd69",11)
  h.dot(p.x,p.y,51,Color(1,1,1,.18+.24*strength/100.))
  _ring(h,p,51,MILK if strength>30 else "ff8053")
 _hud(h,"%d s left   Net %d%%"%[ceili(25.-clock),ceili(strength)],"Drag the net, release to scoop. Soaking and lifting wear it out.")

func _rockets(h):
 if live.host:live.show(h,self)
 else:_sky(h)
 h.box(0,99,1000,96,"ffd36528")
 for y in [99,195]:h.line(0,y,1000,y,GOLD,2)
 for r in rockets:
  var x=r.p.x
  var y=r.p.y
  for i in 7:
   h.dot(x+sin(i+h.time*15)*5,y+i*7+18,7.-i,r.tint)
  h.dot(x,y,34,"fffcd132")
  if live.host:continue
  h.box(x-10,y-12,20,30,r.tint,6)
  h.poly([Vector2(x-15,y-8),Vector2(x,y-29),Vector2(x+15,y-8)],MILK)
  h.box(x-10,y,20,7,MILK)
 if clock==0.:h.btn(353,238,294,58,"Light the sky")
 _hud(h,"Launched %d / 12"%launched,"Tap a rocket in the gold zone to set it off")

func _hud(h,status,hint):
 h.box(0,0,1000,49,"251c40")
 h.text(NAMES[booth],98,24,21,GOLD)
 h.text(status,500,24,18,MILK)
 h.text("Hits  %d"%hits,892,24,20,GOLD)
 h.box(0,393,1000,57,"251c40")
 h.text(text if timer>0. else hint,500,421,18,GOLD if timer>0. else MILK)

func _award_panel(h):
 h.box(0,0,1000,450,"100a24ca")
 h.box(222,59,556,335,"552b52",24)
 h.box(231,67,538,319,"282041",20)
 h.text("%s    ·    %d hits"%[NAMES[booth],hits],500,109,23,GOLD)
 for i in 3:
  var x=346+i*154
  var got=hits>=TARGETS[booth][i]
  h.dot(x,201,55,"653a55" if got else "3a3151")
  match booth:
   0:_bunny(h,x,211,.95,i)
   1:_koi(h,x+8,201,1.5,i,1)
   2:_flower(h,x,201,37,PALETTE[i])
  if not got:h.dot(x,201,55,"221b41a3")
  h.text(PRIZES[booth][i],x,272,19,MILK)
  h.text("Collected" if got else "%d hits"%TARGETS[booth][i],x,299,16,GOLD if got else "bea2cc")
 h.btn(374,319,252,55,"Market")

func draw(h):
 if mode=="street":
  _street(h)
  return
 match booth:
  0:_table(h)
  1:_pool(h)
  2:_rockets(h)
 for f in flares:
  for i in 27:
   var v=Vector2.from_angle(i*TAU/27.)
   var r=(1.-pow(1.-f.age,3.))*(98 if booth==2 else 48)*(1 if i%2==0 else .67)
   var p=f.p+v*r+Vector2.DOWN*f.age*f.age*40
   h.line(p.x,p.y,p.x-v.x*8,p.y-v.y*8,f.tint,3.-f.age*3)
   h.dot(p.x,p.y,4.-f.age*4,MILK)
 if mode=="award":_award_panel(h)
