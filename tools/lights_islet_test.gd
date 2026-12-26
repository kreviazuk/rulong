extends "res://tools/lights_family_test.gd"
const Resort=preload("res://scripts/features/lights/islet.gd")
const Plans=preload("res://scripts/features/lights/build_plan.gd")

func press(action,value=null):
 for b in h.game.hot:
  if b[1]==action and b[2]==value:
   check(Rect2(0,0,1000,450).encloses(b[0]),"button on screen")
   var point=b[0].get_center()
   tap(point.x,point.y)
   return true
 return check(false,"missing "+str([action,value,h.game.mode,h.game.tab,h.game.lot]))

func show_island():
 h.open(sim,"islet",Resort)
 h.game.draw(h)
 check(sim.valid(sim.s),"save on entry")

func new_game():
 sim=Life.new(false)
 h.ui=NullCanvas.new()
 check(sim.choose_start("solo"),"new single life")
 show_island()

func restart():
 var state=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(state),"whole save roundtrip")
 sim.s=state
 show_island()

func owner():
 new_game()
 sim.s.cash=119
 press("buy")
 check(h.data.is_empty() and sim.s.cash==119,"insufficient cash")
 var house=Plans.create(7)
 sim.s.extensions.lights.build=house
 check(Resort.fee(sim.s)==160,"preview is not ownership")
 house.owned=true
 house.clean=1
 var before=JSON.stringify(house)
 check(Resort.fee(sim.s)==120,"private island owner discount")
 sim.s.cash=120
 sim.s.time=1411
 press("buy")
 check(h.data.is_empty() and sim.s.cash==120,"late opening refused")
 sim.s.time=1200
 press("buy")
 check(not h.data.is_empty() and sim.s.cash==0 and sim.s.time==1230,"paid once")
 check(before==JSON.stringify(house),"land and furniture preserved")
 var snapshot=JSON.stringify(sim.s)
 check(not h.game.buy(h) and not h.game.construct(h,0,4) and not h.game.construct(h,1,0),"cannot buy twice or clear last room")
 check(snapshot==JSON.stringify(sim.s),"refusal side effect free")
 restart()

func build():
 new_game()
 check(h.data.is_empty(),"old save opens unchanged")
 sim.s.cash=10000
 press("buy")
 check(sim.s.cash==9840 and h.data.lots==Resort.START,"normal opening")
 press("lot",6)
 press("plan",2)
 press("confirm")
 check(sim.s.cash==9715 and h.data.lots[6]==12,"villa at B3")
 press("tab",1)
 press("guest",0)
 press("lot",1)
 var offer=Resort.prices(Resort.receipt(sim.s,h.data,0,1))
 check(offer.tip==10 and offer.sum==41,"tea house next door and clear weather")
 press("check")
 check(h.data.sales.size()==1 and sim.s.cash==9756,"first guest")
 press("cancel")
 press("tab",2)
 restart()
 var snapshot=JSON.stringify(sim.s)
 check(not h.game.welcome(h,0,6) and not h.game.welcome(h,1,1),"guest and room blocked after restart")
 check(not h.game.swap(h,1,2) and not h.game.construct(h,1,1) and not h.game.construct(h,1,0),"occupied hut protected")
 check(snapshot==JSON.stringify(sim.s),"no extra settlement")
 press("lot",6)
 press("upgrade")
 press("confirm")
 check(h.data.lots[6]==22,"villa upgraded")
 press("move")
 press("lot",2)
 check(h.data.lots[2]==22 and h.data.lots[6]==13,"swap")
 press("move")
 press("lot",8)
 check(h.data.lots[8]==22 and not h.data.lots[2],"move to sand")
 press("remove")
 press("cancel")
 check(h.data.lots[8]==22,"cancel clearing")
 press("remove")
 press("confirm")
 check(not h.data.lots[8],"clear room")
 for i in 8:
  var pos=[0,2,3,4,7,8,9,10][i]
  press("lot",pos)
  press("plan",i+1)
  press("confirm")
  check(h.data.lots[pos]==11+i,"all building types")
  for j in 2:
   press("upgrade")
   press("confirm")
   check(h.data.lots[pos]==21+i+10*j,"rank")
  check(not h.game.construct(h,pos,i+1),"level cap")
 check(sim.s.cash+h.data.spent==10041,"construction budget")
 restart()
 press("tab",1)
 press("rate",2)
 press("guest",1)
 press("lot",2)
 check(not Resort.prices(Resort.receipt(sim.s,h.data,1,2)).accept,"peak suite exceeds budget")
 snapshot=JSON.stringify(sim.s)
 check(not h.game.welcome(h,1,2) and snapshot==JSON.stringify(sim.s),"no charge if too expensive")
 press("rate",0)
 press("check")
 check(h.data.sales.size()==2,"discount accepted")
 press("cancel")
 press("guest",2)
 press("lot",0)
 press("check")
 check(Resort.totals(h.data,1)[0]==3,"three separate guests")
 press("tab",2)
 press("page",1)
 press("page",-1)
 restart()

func full_season():
 var earned=Resort.totals(h.data)[1]
 var weather_seen={}
 var accepted=3
 for i in 28:
  day()
  var today=sim.s.day
  check(Resort.totals(h.data,today)[0]==0,"vacancies on new day")
  press("tab",1)
  press("rate",0)
  for j in 3:
   var slot=[1,0,2][j]
   var quote=Resort.prices(Resort.receipt(sim.s,h.data,j,slot))
   weather_seen[quote.sky]=true
   var before=sim.s.cash
   var t=sim.s.time
   press("guest",j)
   press("lot",slot)
   press("check")
   check(before+quote.sum==sim.s.cash and sim.s.time==t+15,"quoted amount")
   earned+=quote.sum
   accepted+=1
   press("cancel")
   check(Resort.valid(h.data,sim.s),"valid sale")
  if i%3==0:restart()
  var results=Resort.totals(h.data)
  check(results[0]==accepted and results[1]==earned and h.data.sales.size()<=Resort.KEEP,"bounded history and total")
 check(weather_seen.size()==5,"all five weather types")
 sim.s.time=1435
 var unchanged=JSON.stringify(sim.s)
 check(not h.game.swap(h,4,10) and not h.game.construct(h,11,4) and unchanged==JSON.stringify(sim.s),"late changes refused")
 restart()
 for f in ["spent","rate","opened","lots","past","sales"]:
  var d=h.data.duplicate(true)
  d[f]=null
  check(not Resort.valid(d,sim.s),"missing field")
 for i in 8:
  var d=h.data.duplicate(true)
  d.sales.back()[i]=-1
  check(not Resort.valid(d,sim.s),"invalid receipt")
 var altered=h.data.duplicate(true)
 altered.sales.back()[2]=altered.sales[-2][2]
 check(not Resort.valid(altered,sim.s),"duplicate guest")
 altered=h.data.duplicate(true)
 altered.lots[2]=0
 check(not Resort.valid(altered,sim.s),"missing occupied room")
 sim.s.day+=150
 var original=JSON.stringify(h.data)
 if check(Legacy.inherit_home(sim),"inheritance accepted"):
  check(original==JSON.stringify(sim.s.extensions.lights.islet) and sim.valid(sim.s),"resort stays in family")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 owner()
 build()
 if not failures:full_season()
 print("Pearl Island: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
