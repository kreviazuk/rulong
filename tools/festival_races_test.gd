extends SceneTree

const Stage=preload("res://scripts/features/festival/stage.gd")
const Mini=preload("res://scripts/features/festival/mini.gd")
const Kart=preload("res://scripts/features/festival/kart.gd")
var h=Stage.new()
var checks=0
var failures=0
func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok
func tap(x,y):
 h.event("down",Vector2(x,y))
 h.event("up",Vector2(x,y))

func resume(script):
 var data=JSON.parse_string(JSON.stringify(h.data))
 check(script.valid(data),"valid tuning from disk")
 h.begin(script,data)

func drive_mini(strategy):
 var a=h.game
 tap(846,394)
 check(a.racing,"start race")
 var pressed=false
 for i in 2400:
  var fast=(strategy==1 and not a.warning and a.energy>.08 and a.spin<=0) or strategy==2
  if fast!=pressed:
   h.event("down" if fast else "up",Vector2(824,348))
   pressed=fast
  h.step(.033)
  if h.done:break
 check(h.done and h.score>0 and h.data["time"+str(a.track)]>0,"finish three laps")
 check(a.progress[0]>=a.length*3,"all laps completed")
 if strategy==1:check(a.crashes==0,"release before warning")
 if strategy==0:check(a.crashes==0,"no turbo, no crash")
 var after=h.data.duplicate(true)
 tap(853,393)
 h.step(.05)
 check(h.data==after,"no duplicate gears")
 return a.order.find(0)

func workshop():
 h.begin(Mini,{})
 tap(740,154)
 tap(587,279)
 check(h.game.parts[0]==0 and h.game.owned==0,"insufficient gears")
 for i in 2:
  drive_mini(1)
  resume(Mini)
 var start=h.game.gears
 tap(740,154)
 tap(587,279)
 tap(881,311)
 resume(Mini)
 check(h.game.parts[0]==1 and h.game.gears==start-2 and h.game.paints==1,"own motor and paint")
 tap(744,156)
 tap(404,279)
 check(h.game.parts[0]==0,"restore original")
 tap(744,156)
 check(h.game.parts[0]==1 and h.game.gears==start-2,"reuse purchased part")
 var collisions=0
 for j in 3:
  h.begin(Mini,{"track":j})
  drive_mini(2)
  collisions+=h.game.crashes
  resume(Mini)
  var before=h.data["time"+str(j)]
  drive_mini(0)
  check(h.data["time"+str(j)]<=before,"retain fastest time")
 check(collisions>0,"overboost spinout")
 h.begin(Mini,{"owned":1023,"part0":1,"part1":2,"part2":1,"part3":2,"part4":2})
 for i in 3:
  var rank=drive_mini(1)
  check(rank==0 and h.game.cups&(1<<i),"win tuned track "+str(i))
  resume(Mini)
  tap(591,29)
 check(h.game.cups==7 and h.game.track==0,"three permanent cups")
 check(not Mini.valid({"part0":2}) and not Mini.valid({"cups":8}),"invalid part ownership")

func island(assist):
 var a=h.game
 tap(487,386)
 check(a.racing,"start kart")
 for i in 3600:
  if assist:
   var bend=a.turn(a.distance+2.)
   var steer=clampf(.72*bend-a.lane*.94,-1.,1.)
   var p=Vector2(500+steer*245,320)
   if a.charge>=.85 or absf(steer)<.05:h.event("up",p)
   else:h.event("move" if a.holding else "down",p)
  h.step(1./30.)
  if h.done:break
 check(h.done and a.distance>=a.FINISH and a.rank in [1,2,3,4],"cross finish line")
 check(a.first_lap>0 and a.first_lap<a.elapsed and h.data.fastest<=h.data.best,"record two laps")
 if assist:
  check(a.drifts>0 and a.rank<4,"steering, drifting and passing")
 return a.rank

func garage():
 h.begin(Kart,{})
 tap(834,46)
 tap(826,120)
 tap(492,239)
 check(h.game.garage and h.game.model==0,"locked without tickets")
 tap(842,76)
 check(island(false)==4,"leaving road costs speed")
 resume(Kart)
 check(h.game.dusk and h.game.tokens==1,"retain sunset and finish tickets")
 var old=h.game.best
 for i in 3:
  island(true)
  resume(Kart)
 check(h.game.best<old,"steering beats idle")
 for j in [1,2,0,2]:
  var price=Kart.COST[j] if not h.game.owned&(1<<j) else 0
  var tokens=h.game.tokens
  tap(835,124)
  tap(189+282*j,349)
  resume(Kart)
  check(h.game.model==j and h.game.tokens==tokens-price,"buy and switch cars")
  island(true)
  resume(Kart)
 check(h.game.owned==7 and h.game.medals>0,"all cars and victory")
 check(not Kart.valid({"owned":2}) and not Kart.valid({"model":1}),"reject locked vehicles")
 tap(500,394)
 h.event("down",Vector2(970,390))
 check(h.game.holding and h.game.steering>0,"turn right")
 h.event("cancel",Vector2.ZERO)
 check(not h.game.holding and h.game.steering==0,"lose focus")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 workshop()
 garage()
 print("Festival races: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
