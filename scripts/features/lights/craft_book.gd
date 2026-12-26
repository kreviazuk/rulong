extends "res://scripts/features/lights/outing_panel.gd"

const TABS=["Clay Studio","Coast Rail","Capsule Club","Digger Yard"]
const MINUTES=[25,30,0,20]
const PRICES=[3,0,0,0]
const SHAPES=["Bud vase","Tea bowl","Honey jar"]
const RADII=[[69,57,110,136,82],[152,147,126,97,61],[98,86,140,136,103]]
const START=[106,106,106,106,106]
const GLASS=["Lagoon","Apricot","Plum"]
const COLORS=["38978d","ea865b","996893","c17955"]
const SHINE=["95e1c6","ffcd91","e6aedc","f2ac78"]
const STOPS=["Bay Pier","Maple Park","White Beach","Lighthouse"]
const DIST=[0,145,318,500]
const BOARD=[3,4,2,0]
const PILES=[93,218,149]
const TOYS=["Cider Cat","Moon Pup","Mint Bunny","Berry Bear","Dawn Ferry","Reef Whale","Foam Train","Pearl Beacon","Sun Cup","Cloud Pie","Star Bloom","Pocket Maple"]
const LIMIT=999999999
const V=preload("res://scripts/features/lights/visit_art.gd")
var tab=0
var shape=0
var drag=-1
var paused=false
var result=""
var toy=-1

static func initial():
 return {"tickets":0,"earned":0,"clay":[0,0,0],"last":[],"rail":0,"best":0,"loads":0,
  "shelf":[],"turns":0,"prize":-1,"active":{}}

static func inside(x,a,b):
 return (x is float or x is int) and is_finite(x) and x>=a and x<=b

static func profile(r):
 if not r is Array or r.size()!=5:return false
 for x in r:
  if not Num.integer(x,46,166):return false
 return true

static func valid(d,_s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=initial().size() or not d.has_all(initial().keys()):return false
 for k in ["tickets","earned","rail","loads"]:
  if not Num.integer(d[k],0,LIMIT):return false
 if not Num.integer(d.best,0,3) or (d.best>0 and not d.rail):return false
 if not d.clay is Array or d.clay.size()!=3:return false
 var plays=int(d.rail+d.loads)
 var pots=0
 for n in d.clay:
  if not Num.integer(n,0,LIMIT):return false
  pots+=int(n)
 if not d.last is Array or (pots==0)!=d.last.is_empty():return false
 if d.last:
  if d.last.size()!=3 or not Num.integer(d.last[0],0,2) or not d.clay[d.last[0]]:return false
  if not Num.integer(d.last[1],0,2) or not profile(d.last[2]):return false
 if d.earned<plays+pots or d.earned>plays*3+pots*3:return false
 if not d.shelf is Array or d.shelf.size()>TOYS.size():return false
 var kept={}
 for n in d.shelf:
  if not Num.integer(n,0,TOYS.size()-1) or kept.has(int(n)):return false
  kept[int(n)]=true
 if not Num.integer(d.turns,0,2) or not Num.integer(d.prize,-1,TOYS.size()-1):return false
 if d.prize>=0 and (d.shelf.is_empty() or d.shelf.back()!=d.prize or d.turns):return false
 if d.turns and d.shelf.size()>=TOYS.size():return false
 if d.earned!=d.tickets+2*(d.shelf.size()+int(d.turns>0)):return false
 var a=d.active
 if not a is Dictionary:return false
 if not a:return true
 if not Num.integer(a.get("tab"),0,3):return false
 match int(a.tab):
  0:
   if a.size()!=6 or not profile(a.get("r")) or not Num.integer(a.get("shape"),0,2):return false
   if not Num.integer(a.get("glaze"),-1,2) or not Num.integer(a.get("stage"),0,2):return false
   if not inside(a.get("heat"),0.,TAU):return false
   if a.stage==0:return a.glaze==-1 and a.heat==0
   if precision(a)<3:return false
   return a.glaze>=0 if a.stage==2 else a.heat==0
  1:
   if a.size()!=6 or not Num.integer(a.get("stop"),1,3) or not Num.integer(a.get("perfect"),0,int(a.stop)-1):return false
   return Num.integer(a.get("gear"),-1,1) and inside(a.get("speed"),-17.,33.) and inside(a.get("x"),0.,DIST[a.stop]+75.)
  3:
   if a.size()!=6 or not Num.integer(a.get("load"),0,2) or not a.get("full") is bool:return false
   return inside(a.get("x"),65.,554.) and inside(a.get("y"),143.,335.) and Num.integer(a.get("miss"),0,3)
 return false

static func precision(a):
 var count=0
 for i in 5:
  if absf(a.r[i]-RADII[a.shape][i])<=9:count+=1
 return count

static func in_zone(a):
 return absf(a.x-DIST[a.stop])<=15 and absf(a.speed)<.01

static func target(a):
 return Vector2(504,189) if a.full else Vector2(PILES[a.load],319)

static func at_target(a):
 var v=Vector2(a.x,a.y)-target(a)
 return absf(v.x)<=40 and absf(v.y)<=33

func start(h):
 if not h.data:h.data.merge(initial())
 for i in h.data.shelf.size():h.data.shelf[i]=int(h.data.shelf[i])
 var a=h.data.active
 if a:
  tab=int(a.tab)
  for k in ["tab","stage","shape","glaze","gear","stop","perfect","miss","load"]:
   if a.has(k):a[k]=int(a[k])
  paused=true
 elif h.data.prize>=0:tab=2

func suspend():
 drag=-1
 hot.clear()
 paused=true

func back(h):
 hot.clear()
 drag=-1
 if toy>=0:
  toy=-1
  return true
 if result:
  result=""
  return true
 if h.data.active and tab==h.data.active.tab:
  if not paused:
   suspend()
   return true
  h.save()
 return false

func begin(h):
 var d=h.data
 if tab==2 or d.active or d.earned>LIMIT-3:return
 if not ready(h,MINUTES[tab],PRICES[tab]) or not h.sim.pay(PRICES[tab]):return
 match tab:
  0:d.active={"tab":0,"shape":shape,"glaze":-1,"r":START.duplicate(),"stage":0,"heat":0.}
  1:d.active={"tab":1,"x":0.,"stop":1,"gear":0,"speed":0.,"perfect":0}
  3:d.active={"tab":3,"load":0,"full":false,"x":217.,"y":213.,"miss":0}
 h.sim.advance(MINUTES[tab])
 paused=false
 result=""
 h.save()

func finish(h,reward,summary):
 var d=h.data
 if paused or d.active.is_empty() or tab!=d.active.tab:return
 d.active={}
 d.earned+=reward
 d.tickets+=reward
 Daily.benefit(h.sim,{"fun":4+reward})
 result=summary
 h.sim.event(summary+" Earned %d workshop tickets."%reward)
 h.toast("+%d ticket%s    ·    %d on hand"%[reward,"" if reward==1 else "s",d.tickets])
 h.save()

func spin(h):
 var d=h.data
 if toy>=0 or d.prize>=0 or d.shelf.size()>=TOYS.size():return
 if not d.turns:
  if d.tickets<2:return h.toast("Earn two tickets at the workshop first.")
  d.tickets-=2
 d.turns+=1
 if d.turns>=3:
  d.turns=0
  var pool=[]
  for i in TOYS.size():
   if not d.shelf.has(i):pool.append(i)
  d.prize=pool[posmod(hash("capsule-%d-%d-%d"%[d.earned,d.shelf.size(),h.s.day]),pool.size())]
  d.shelf.append(d.prize)
  h.sim.event("Added "+TOYS[d.prize]+" to my capsule shelf.")
 h.save()

# Polishing the profile and the kiln timing are independent skills.
func pottery(h,op,v):
 var a=h.data.active
 match op:
  "trim":
   if a.stage!=0:return
   if precision(a)<3:return h.toast("Line up at least three gold rings.")
   a.stage=1
  "reshape":
   if a.stage!=1:return
   a.glaze=-1
   a.stage=0
  "glaze":
   if a.stage!=1 or not Num.integer(v,0,2):return
   a.glaze=v
  "fire":
   if a.stage!=1 or a.glaze<0:return h.toast("Choose a glaze.")
   a.stage=2
  "lift":
   if a.stage!=2:return
   var timed=absf(sin(a.heat)-.36)<.24
   var prize=1+int(precision(a)==5)+int(timed)
   h.data.clay[a.shape]+=1
   h.data.last=[a.shape,a.glaze,a.r]
   finish(h,prize,"%s %s   ·   %d/5 rings   ·   %s"%[GLASS[a.glaze],SHAPES[a.shape].to_lower(),precision(a),"Even heat" if timed else "Uneven heat"])
   return
  _:return
 h.save()

func rail(h,op,v):
 var a=h.data.active
 if op=="gear" and Num.integer(v,-1,1):
  a.gear=int(v)
  h.sim.dirty=true
 if op!="doors":return
 if not in_zone(a):return h.toast("Brake to a stop inside the platform band.")
 if absf(a.x-DIST[a.stop])<=6:a.perfect+=1
 if a.stop==3:
  h.data.rail+=1
  h.data.best=maxi(h.data.best,a.perfect)
  finish(h,1+int(a.perfect>0)+int(a.perfect==3),"9 riders delivered   ·   %d/3 precise stops"%a.perfect)
 else:
  h.toast("%d riders off, %d on. Next stop · %s"%[BOARD[a.stop-1],BOARD[a.stop],STOPS[a.stop+1]])
  a.stop+=1
  a.gear=0
  h.save()

func dig(h,op,v):
 var a=h.data.active
 if op=="nudge" and Num.integer(v,0,3):
  var shift=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][v]*54
  move_arm(a,Vector2(a.x,a.y)+shift)
  h.sim.dirty=true
 if op!="scoop" or v!=a.full:return
 if not at_target(a):
  a.miss=mini(3,a.miss+1)
  h.toast("Move the bucket inside the gold ring.")
 elif not a.full:a.full=true
 else:
  a.full=false
  a.load+=1
  if a.load==3:
   h.data.loads+=1
   finish(h,maxi(1,3-a.miss),"Three loads delivered   ·   %d retries"%a.miss)
   return
 h.save()

func move_arm(a,p):
 a.x=clampf(p.x,65.,554.)
 a.y=clampf(p.y,143.,335.)

func input(h,kind,p):
 var a=h.data.active
 if kind in ["up","cancel"]:
  if drag>=0:h.save()
  drag=-1
  return
 if a and tab==a.tab and not paused and kind in ["down","move"]:
  if kind=="down" and Rect2(32,127,545,226).has_point(p):
   if tab==0 and a.stage==0:drag=clampi(roundi((p.y-153)/44.),0,4)
   if tab==3:drag=5
  if drag>=0:
   if tab==0:a.r[drag]=clampi(roundi(absf(p.x-304)),46,166)
   elif tab==3:move_arm(a,p)
   h.sim.dirty=true
   return
 super.input(h,kind,p)

func act(h,op,v=null):
 var a=h.data.active
 if op=="tab" and Num.integer(v,0,3):
  if tab!=v:
   paused=not a.is_empty()
   tab=int(v)
   drag=-1
   result=""
   toy=-1
  return
 if tab==2:
  if op=="spin":spin(h)
  if op=="inspect" and h.data.prize<0 and h.data.shelf.has(v):toy=int(v)
  if op=="shelf":
   toy=-1
   if h.data.prize>=0:
    h.data.prize=-1
    h.save()
  return
 if a and a.tab!=tab:return
 if not a:
  if op=="shape" and tab==0 and Num.integer(v,0,2):
   shape=int(v)
   result=""
  if op=="begin":begin(h)
  return
 if paused:
  if op=="resume":paused=false
  if op=="quit":
   h.data.active={}
   paused=false
   h.save()
   h.toast("Left the workshop. Time and fees were used.")
  return
 match tab:
  0:pottery(h,op,v)
  1:rail(h,op,v)
  3:dig(h,op,v)

func tick(h,dt):
 var a=h.data.active
 if paused or not a or tab!=a.tab:return
 if tab==0 and a.stage==2:
  a.heat=fposmod(a.heat+dt*1.58,TAU)
  h.sim.dirty=true
 if tab==1 and (a.speed or a.gear):
  var goal=[0.,33.,-17.][(a.gear+3)%3]
  var speed=move_toward(a.speed,goal,dt*(14. if a.gear else 26.))
  var x=a.x+dt*(speed+a.speed)*.5
  a.x=clampf(x,0.,DIST[a.stop]+75.)
  if x!=a.x:
   speed=0.
   a.gear=0
  a.speed=speed
  h.sim.dirty=true
