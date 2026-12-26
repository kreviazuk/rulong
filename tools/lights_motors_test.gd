extends "res://tools/lights_visits_test.gd"

const Drive=preload("res://scripts/features/lights/drive.gd")
const Ranch=preload("res://scripts/features/lights/ranch.gd")

func open(sim,id="drive"):
 h=Desk.new()
 h.ui=NullCanvas.new()
 h.open(sim,id,Drive if id=="drive" else Ranch)
 paint()

func paint():
 h.game.draw(h)
 for item in h.game.hot:
  check(Rect2(0,0,1000,450).encloses(item[0]),"tap in viewport")
  check(item[0].size.y>=40,"adequate tap target")

func press(op,v=null):
 paint()
 for item in h.game.hot:
  if item[1]==op and item[2]==v:
   var p=item[0].get_center()
   h.event("down",p)
   h.event("up",p)
   return true
 check(false,"missing "+str([op,v,h.game.mode]))
 return false

func load_state(sim,id="drive"):
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"JSON save for "+id)
 sim.s=copy
 open(sim,id)

func drive_lap(a):
 # Keep the accelerator on. Hold right for a quarter turn at each corner.
 var before=a.run_laps
 var turn=0
 var start=a.ang
 var dt=1./60.
 var rate=2.45+h.data.grip*.34
 var radius=(140.+18*h.data.eng)/rate
 h.event("down",Vector2(140,397))
 for i in 1500:
  var at_corner=[a.cx>=780-radius,a.cy>=315-radius,a.cx<=76+radius,a.cy<=85+radius]
  if turn<4 and at_corner[turn] and a.ang>=start+turn*PI*.5-.004:turn+=1
  var diff=start+turn*PI*.5-a.ang
  if diff<dt*rate*.12:diff=0.
  h.event("move",Vector2(140+64*clampf(diff/(dt*rate),0.,1.),398))
  h.step(dt)
  if i%180==0:paint()
  if a.run_laps>before:break
 h.event("up",Vector2.ZERO)
 check(a.run_laps==before+1 and a.cp==0,"all gates with real steering")
 check(a.last_lap>6 and a.last_lap<22,"lap time")

func driving():
 var sim=fresh()
 open(sim)
 var a=h.game
 check(Drive.valid({},sim.s) and sim.valid(sim.s),"garage on old save")
 var cash=sim.s.cash
 var time=sim.s.time
 press("paint",2)
 check(h.data.paint==2 and sim.s.cash==cash-8 and sim.s.time==time+10,"paint receipt")
 press("paint",2)
 check(sim.s.cash==cash-8,"identical paint is free")
 press("drive",0)
 check(a.mode=="drive" and not a.trial and sim.s.cash==cash-14,"cruise")
 a.act(h,"drive",1)
 check(sim.s.cash==cash-14 and not a.trial,"no double charge")
 drive_lap(a)
 check(h.data.laps==1 and h.data.best==0 and a.ghost.is_empty(),"cruise does not set time record")
 h.event("down",Vector2(90,380))
 h.step(.05)
 check(a.steer<0,"left")
 h.event("move",Vector2(913,402))
 for i in 30:h.step(.05)
 check(a.spd<0 and a.braking,"brake then reverse")
 h.event("cancel",Vector2.ZERO)
 check(a.steer==0. and not a.braking and not a.touch_on,"cancel")
 a.suspend()
 var old=[a.cx,a.cy,a.spd,a.lap_t]
 for i in 40:h.step(.05)
 check(a.mode=="pause" and old==[a.cx,a.cy,a.spd,a.lap_t],"pause freezes motion")
 press("resume")
 press("pause")
 press("restart")
 check(a.lap_t==0. and a.cp==0 and a.cx==240. and a.run_laps==1,"restart lap")
 a.back(h)
 press("garage")
 for key in ["eng","grip"]:
  for i in 3:
   cash=sim.s.cash
   time=sim.s.time
   press("tune",key)
   check(h.data[key]==i+1 and sim.s.cash==cash-(18+i*14) and sim.s.time==time+15,"tune receipt")
  cash=sim.s.cash
  press("tune",key)
  check(h.data[key]==3 and sim.s.cash==cash,"tuning cap")
 load_state(sim)
 check(h.data.eng==3 and h.data.grip==3 and h.data.paint==2,"restored mods")
 a=h.game
 press("drive",1)
 drive_lap(a)
 check(h.data.best==roundi(a.last_lap*10.) and not a.ghost.is_empty(),"trial records and ghost")
 var record=h.data.best
 a.suspend()
 press("restart")
 drive_lap(a)
 check(h.data.laps==3 and h.data.best<=record,"save fastest lap")
 a.cx=850.
 a.cy=190.
 a.spd=185.
 a.ang=0.
 for i in 15:h.step(.05)
 check(a.cx<=866 and a.bump_t>0,"sea edge")
 a.cx=154.
 a.cy=106.
 a.spd=160.
 a.ang=PI/2
 h.step(.05)
 check(a.cy<113 and a.bump_t>0,"shop collision")
 load_state(sim)
 check(h.data.best==record and h.data.laps==3 and h.game.mode=="garage","no running car on reload")
 for key in ["eng","grip","paint","best","laps","day"]:
  for bad in [-1,null,1.5,[],{},10000]:
   var d=h.data.duplicate(true)
   d[key]=bad
   check(not Drive.valid(d,sim.s),"invalid "+key)
 sim.s.cash=0
 press("drive",1)
 press("paint",0)
 check(h.game.mode=="garage" and h.data.paint==2,"insufficient funds")
 sim.s.cash=100
 sim.s.time=1437
 press("drive",0)
 check(sim.s.cash==100 and h.game.mode=="garage","late session blocked")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 driving()
 riding()
 print("Motors and pony club: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

func jump_ride(a,skill):
 for i in 1050:
  h.step(.033)
  if a.mode!="ride":break
  if i%60==0:paint()
  if a.delay>0 or not skill:continue
  if a.sprint and a.breath<18:press("pace")
  elif not a.sprint and a.breath>49:press("pace")
  if a.gate<a.total() and a.jump<=0. and a.speed>0 and (a.GATES[a.gate]-a.distance)/a.speed<.44:
   press("jump")
   var breath=a.breath
   press("jump")
   check(a.breath==breath,"do not double jump")
 check(a.mode=="result" and a.gate==a.total(),"crossed finish")
 if skill:check(a.cleared==a.total(),"timed each jump")
 else:check(a.cleared==0,"idle runner clips fences")
 paint()

func riding():
 var sim=fresh()
 open(sim,"ranch")
 var a=h.game
 var old=sim.s.cash
 var t=sim.s.time
 check(Ranch.valid({},sim.s) and Ranch.valid(h.data,sim.s),"old save")
 press("coat",2)
 check(h.data.coat==2,"choose Sunny")
 press("feed")
 press("feed")
 check(sim.s.cash==old-3 and sim.s.time==t+5 and h.data.bond==3,"one meal a day")
 a.act(h,"coat",1)
 check(h.data.coat==2,"chosen companion kept")
 press("brush")
 press("spot",0)
 press("home")
 check(sim.s.time==t+5 and h.data.groom==0,"interrupted care")
 press("brush")
 a.act(h,"spot",2)
 check(a.brushing==0,"touch marked spot first")
 for i in 3:press("spot",i)
 check(h.data.groom==sim.s.day and h.data.bond==7 and sim.s.time==t+15,"finished care")
 press("train")
 check(a.lesson and a.breath==100,"fed pony")
 jump_ride(a,true)
 check(h.data.level==2 and h.data.training==sim.s.day,"perfect practice earns two skills")
 press("home")
 press("train")
 jump_ride(a,true)
 check(h.data.level==2,"only one skill gain per day")
 press("home")
 press("race")
 check(not a.lesson and h.data.races==0 and sim.s.cash==old-8,"race entry")
 for i in 50:h.step(.05)
 press("pace")
 a.suspend()
 var state=[a.timer,a.breath,a.distance,a.rivals.duplicate()]
 for i in 15:h.step(.04)
 check(state==[a.timer,a.breath,a.distance,a.rivals] and a.mode=="pause","freeze rival positions")
 press("resume")
 press("pause")
 press("home")
 check(a.mode=="paddock" and not h.data.races,"quit without score")
 press("race")
 jump_ride(a,false)
 var slow=h.data.best
 check(a.place==3 and h.data.races==1 and h.data.wins==0,"lost due to clipping")
 press("home")
 press("race")
 jump_ride(a,true)
 check(a.place==1 and h.data.races==2 and h.data.wins==1 and h.data.best<slow,"well paced race wins")
 a.finish(h)
 check(h.data.races==2,"race saved once")
 load_state(sim,"ranch")
 check(h.data.level==2 and h.data.races==2 and h.data.bond==7 and h.data.coat==2,"pony history survives reload")
 for k in h.data:
  for val in [-1,1.5,[],{},null,"4",1000000]:
   var bad=h.data.duplicate(true)
   bad[k]=val
   check(not Ranch.valid(bad,sim.s),"invalid pony "+k)
 var broken=h.data.duplicate(true)
 broken.wins=broken.races+1
 check(not Ranch.valid(broken,sim.s),"excess wins")
 sim.sleep_at(3)
 open(sim,"ranch")
 check(h.data.groom!=sim.s.day,"new day")
 t=sim.s.time
 old=sim.s.cash
 press("feed")
 check(sim.s.time==t+5 and sim.s.cash==old-3 and h.data.bond==10,"feed again tomorrow")
 sim.s.cash=0
 press("race")
 check(h.game.mode=="paddock","no entry without funds")
 sim.s.time=1436
 press("brush")
 press("train")
 check(h.game.mode=="paddock","not enough time")
