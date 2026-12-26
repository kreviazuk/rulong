extends RefCounted
var live=preload("res://scripts/features/festival/kart_track.gd").new()

func mount(_h,g):
 live.mount(g)

func release():
 live.release()

const Art=preload("res://scripts/features/festival/kart_art.gd")
const TURN=[0.,0.,.55,1.,.95,.38,0.,-.75,-1.,-.68,-.4,0.,.8,.82,.5,0.,0.,-.92,-.8,0.,.55,.64,0.,0.]
const SECTION=36.
const LAP=SECTION*24
const FINISH=LAP*2
const PADS=[[49.,-.38],[222.,.36],[421.,-.55],[606.,.18],[789.,.52]]
var scene=Art.new()
var racing=false
var countdown=0.
var distance=0.
var speed=0.
var lane=0.
var steering=0.
var holding=false
var charge=0.
var drifts=0
var drifting=false
var nitro=0.
var pads=0
var bump=0.
var elapsed=0.
var lap_time=0.
var first_lap=0.
var best_lap=0.
var rank=4
var rivals=[5.,11.,17.]
var positions=[.48,-.31,.24]
var times=[0.,0.,0.]
var best=0
var fastest=0
var medals=0
var dusk=false
const TYPES=["Coral","Mint","Blue Flame"]
const FEATURES=["Balanced handling","Quick charge, tight turns","Faster straights, longer boost"]
const COST=[0,2,4]
var model=0
var garage=false
var owned=1
var tokens=0

static func valid(d)->bool:
 if not d is Dictionary:return false
 var limits={"best":999999,"fastest":999999,"medals":9999,"dusk":1,"owned":7,"model":2,"tokens":9999}
 for key in d:
  var value=d[key]
  if not limits.has(key) or typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return false
  if not is_finite(float(value)) or value<0 or value>limits[key] or floorf(value)!=value:return false
 var flags=int(d.get("owned",1))
 return (flags&1)!=0 and (flags&(1<<int(d.get("model",0))))!=0

func start(h):
 if valid(h.data):
  best=int(h.data.get("best",0))
  fastest=int(h.data.get("fastest",0))
  medals=int(h.data.get("medals",0))
  dusk=h.data.get("dusk",0)==1
  owned=int(h.data.get("owned",1))
  model=int(h.data.get("model",0))
  tokens=int(h.data.get("tokens",0))
  scene.paint_model(model)

func select(h,i):
 if not owned&(1<<i):
  if tokens<COST[i]:return
  tokens-=COST[i]
  owned|=1<<i
 model=i
 scene.paint_model(i)
 h.data.merge({"owned":owned,"model":model,"tokens":tokens},true)
 h.save()
 garage=false

func turn(d):
 var k=fposmod(d,LAP)/SECTION
 return lerpf(TURN[floori(k)],TURN[(floori(k)+1)%TURN.size()],smoothstep(0.,1.,k-floorf(k)))

func input(h,kind,p):
 if not racing:
  if kind!="down":return
  if garage:
   if Rect2(771,45,158,57).has_point(p):garage=false
   for i in 3:
    if Rect2(90+i*282,135,256,252).has_point(p):select(h,i)
   return
  if Rect2(766,98,198,55).has_point(p):
   garage=true
  elif Rect2(377,354,246,69).has_point(p):
   countdown=2.
   racing=true
  elif Rect2(766,28,198,55).has_point(p):
   dusk=not dusk
   h.data.dusk=int(dusk)
   h.save()
  return
 if kind in ["up","cancel"]:
  holding=false
  steering=0.
  if kind=="cancel":charge=0.
 elif kind in ["down","move"]:
  holding=true
  steering=clampf((p.x-500.)/245.,-1.,1.)
  if absf(steering)<.1:steering=0.

func tick(h,dt):
 if not racing:return
 if countdown>0:
  countdown=maxf(0.,countdown-dt)
  return
 var old=distance
 elapsed+=dt
 lap_time+=dt
 bump=maxf(0.,bump-dt)
 nitro=maxf(0.,nitro-dt)
 var bend=turn(distance)
 var dirt=absf(lane)>.91
 # Full steer into a bend banks a drift. Lift the finger before leaving
 # the road to launch. Correcting with a slide doesn't discard the charge.
 drifting=steering*bend>.36 and speed>27 and not dirt
 if dirt:charge=0.
 elif drifting:charge=minf(1.,charge+dt*(1.72 if model==1 else 1.3))
 elif not holding:
  if charge>=.85:
   nitro=2.05 if model==2 else 1.7
   drifts+=1
  charge=0.
 var target=(56. if nitro>0. else 41.)-absf(bend)*3.
 if model==2:target+=3.*(1.-absf(bend))
 if dirt:target=18.
 var grip=1.35 if drifting else 1.85
 if model==1:grip+=.14
 lane=clampf(lane+(steering*grip-bend*speed/39.)*dt,-1.25,1.25)
 speed=move_toward(speed,target,dt*(35. if dirt or nitro>0 else 17.))
 distance+=speed*dt
 for pad in PADS:
  var mark=floorf(old/LAP)*LAP+pad[0]
  if old<mark and distance>=mark and absf(lane-pad[1])<.31:
   nitro=1.45
   pads+=1
 _opponents(dt)
 if old<LAP and distance>=LAP:
  first_lap=lap_time-(distance-LAP)/speed
  lap_time=elapsed-first_lap
 if distance>=FINISH:
  elapsed-=(distance-FINISH)/speed
  best_lap=minf(first_lap,elapsed-first_lap)
  rank=1
  for t in times:
   if t>0 and t<elapsed:rank+=1
  _record(h)

func _opponents(dt):
 rank=1
 for i in 3:
  if times[i]==0:
   var pace=34.5+i*1.8+sin(elapsed*1.2+i)*1.4-absf(turn(rivals[i]))*2.
   rivals[i]+=pace*dt
   positions[i]=sin(rivals[i]*.022+i*2.5)*.52+turn(rivals[i]+16.)*.13
   if rivals[i]>=FINISH:times[i]=elapsed-(rivals[i]-FINISH)/pace
   elif bump<=0. and absf(rivals[i]-distance)<1.65 and absf(positions[i]-lane)<.27:
    lane=clampf(lane+(.25 if lane>positions[i] else -.25),-1.25,1.25)
    speed=maxf(12.,speed-9.)
    bump=.68
  if rivals[i]>distance:rank+=1

func _record(h):
 racing=false
 var time_cs=roundi(elapsed*100.)
 var lap_cs=roundi(best_lap*100.)
 if not best or time_cs<best:best=time_cs
 if not fastest or lap_cs<fastest:fastest=lap_cs
 if rank==1:medals=mini(9999,medals+1)
 h.data.best=best
 h.data.fastest=fastest
 h.data.medals=medals
 var bonus=maxi(1,4-rank)
 tokens=mini(9999,tokens+bonus)
 h.data.tokens=tokens
 h.finish(roundi(250000./elapsed)+(4-rank)*700+drifts*15,"Rank %d · %.2f s · Best lap %.2f s · Passes +%d"%[rank,elapsed,best_lap,bonus])

func draw(h):
 if live.host:live.render(h,self)
 else:scene.draw(h,self)
 if not racing:
  if garage:_garage(h)
  else:_intro(h)
  return
 var ink="163547e8"
 h.box(17,14,190,79,ink,18)
 h.text("Rank %d    Lap %d / 2"%[rank,1+int(distance>=LAP)],112,38,20,"ffdc80")
 h.text("%.2f s    %d km/h"%[elapsed,roundi(speed*3.6)],112,69,17,"fffef4")
 h.box(771,14,210,79,ink,18)
 h.text("Drifts %d    Boosts %d"%[drifts,pads],876,38,17,"ffefde")
 h.box(789,60,174,12,"34526a",6)
 h.box(789,60,174*charge,12,"65e4e9" if charge<.85 else "ffde71",6)
 h.box(350,16,300,28,ink,14)
 h.line(370,30,630,30,"83a0ab",4)
 for i in 3:h.dot(370+260*minf(1.,rivals[i]/FINISH),30,6,scene.PAINT[i+1])
 h.dot(370+260*distance/FINISH,30,8,"fff5ce")
 h.dot(370+260*distance/FINISH,30,5,scene.player_color)
 var hint=""
 if absf(lane)>.91:hint="Back on track!"
 elif bump>0:hint="Bump!"
 elif charge>=.85:hint="Release to boost!"
 elif nitro>0:hint="Top speed!"
 elif drifting:hint="Charging drift"
 elif first_lap>0 and elapsed-first_lap<1.4:hint="Final lap"
 elif absf(turn(distance+22.))>.38:hint="Left turn" if turn(distance+22.)<0 else "Right turn"
 if hint!="":
  h.box(393,53,214,43,ink,21)
  h.text(hint,500,74,21,"ffeda1")
 for i in 2:
  var x=22+i*788
  var active=steering*(-1 if i==0 else 1)>0.
  h.box(x,338,168,91,"ffcd65ec" if active else "14344cba",24)
  h.text("Left" if i==0 else "Right",x+84,383,24,"18374e" if active else "fff8db")
 if countdown>0:
  h.dot(500,180,48,ink)
  h.text(str(ceili(countdown)),500,180,44,"ffdd75")

func _garage(h):
 if not live.host:h.box(0,0,1000,450,"123341df")
 h.text("Kart garage",168,73,30,"fff6df")
 h.text("Passes %d    ·    Win 1–3 per race"%tokens,496,74,20,"ffe28b")
 h.btn(771,45,158,57,"To the track","fff6df")
 for i in 3:
  var x=90+i*282
  if live.host:
   h.box(x+22,137,212,47,"ffda84" if model==i else "fff8e8",15)
   h.box(x,283,256,106,"ffda84" if model==i else "fff8e8",19)
  else:h.box(x,135,256,252,"ffda84" if model==i else "fff8e8",21)
  h.text(TYPES[i],x+128,167,22)
  if not live.host:scene._kart(h,x+128,274,.69,0,0.,false,0.,scene.MODELS[i])
  h.text(FEATURES[i],x+128,301,16,"183a43",239)
  var label="Selected" if i==model else ("Select" if owned&(1<<i) else "%d passes"%COST[i])
  h.btn(x+25,327,206,48,label,"347467" if owned&(1<<i) or COST[i]<=tokens else "716b71","fffced")

func _intro(h):
 h.btn(766,98,198,55,"Garage  ·  "+TYPES[model],"c2f2ea")
 h.btn(766,28,198,55,"Daylight" if dusk else "Sunset","ffedb8")
 h.box(29,26,309,107,"102f45de",18)
 h.text("Wins %d"%medals,183,52,22,"ffce77")
 h.text("Best  %.2f s"%(best/100.) if best else "Two laps  ·  Four racers",183,83,18,"fff8da")
 h.text("Best lap  %.2f s"%(fastest/100.) if fastest else "Cross the finish line first",183,111,17,"9cecd7")
 h.box(23,302,305,126,"102f45e8",22)
 h.box(672,302,305,126,"102f45e8",22)
 h.text("Steering",175,330,21,"ffda77")
 h.text("Tap left or right to steer.",175,365,18,"fff5e5")
 h.text("Tap near center for small turns.",175,397,17,"9cecd7",282)
 h.text("Drift boost",824,330,21,"ffda77")
 h.text("Hold into a turn. Lift at full charge.",824,365,18,"fff5e5",284)
 h.text("Hit blue arrows for a boost.",824,397,17,"9cecd7",282)
 h.btn(377,354,246,69,"Race","ffd065","1d3f49",25)
