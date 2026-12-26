extends "res://tools/lights_visits_test.gd"

const League=preload("res://scripts/features/lights/league.gd")
const Ledger=League.Book
const Lanes=preload("res://scripts/features/lights/lanes.gd")
const Festival=preload("res://scripts/features/festival/festival.gd")

class DartHost:
 const Life=preload("res://scripts/life.gd")
 var sim
 var s

func open(sim):
 h=Desk.new()
 h.ui=NullCanvas.new()
 h.open(sim,"league",League)
 h.action=func(k,id):jump.append([k,id])
 paint()

func paint():
 h.game.draw(h)
 for item in h.game.hot:check(Rect2(0,0,1000,450).encloses(item[0]),"mobile tap bounds")

func press(op,value=null):
 paint()
 for item in h.game.hot:
  if item[1]==op and item[2]==value:
   click(item[0].get_center().x,item[0].get_center().y)
   return true
 check(false,"missing %s %s"%[op,str(value)])
 return false

func resume(sim):
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"save with league data")
 sim.s=copy
 open(sim)

func original_games():
 var sim=fresh()
 open(sim)
 for i in 4:
  press("event",i)
  press("start")
  check(jump.back()==["league_game",Ledger.IDS[i]],"correct external action")
 check(h.data.years[0].events.is_empty(),"no points from opening")
 var host=DartHost.new()
 host.sim=sim
 host.s=sim.s
 sim.extension_state("darts").merge({"asked":sim.s.day,"partner":8,"choice":0})
 Ledger.Darts.finish(host,8,{"score":110,"rival_score":103})
 Ledger.Darts.finish(host,8,{"score":43,"rival_score":39})
 check(h.data.years[0].events.darts==[110,2],"real dart callbacks store annual best")
 Ledger.Pool.finish(sim,{"winner":1,"level":1,"shots":18},0)
 check(h.data.years[0].events.pool==[0,1],"eight-ball completed")
 Ledger.Pool.finish(sim,{"winner":0,"level":2,"shots":14},1)
 check(h.data.years[0].events.pool==[1,2],"pool win recorded")
 var f=Festival.new()
 f.sim=sim
 f.id="kart"
 f.stage.begin(Ledger.Festival.GAMES.kart,{})
 f.commit_round()
 check(not h.data.years[0].events.has("kart"),"garage excluded")
 f.stage.finish(6210,"Race completed")
 f.commit_round()
 f.commit_round()
 check(h.data.years[0].events.kart==[6210,1],"completed kart race only")
 var desk=Desk.new()
 desk.open(sim,"lanes",Lanes)
 desk.game.launch(desk)
 var ball=Lanes.Bowl.BALL
 for i in 6:
  if desk.game.mode=="result":break
  desk.event("down",ball)
  desk.event("up",ball+Vector2(0,-190))
  for j in 100:
   desk.step(.05)
   if desk.game.mode=="result" or desk.game.cabinet.phase=="aim":break
 check(h.data.years[0].events.lanes==[desk.game.cabinet.score,1],"real bowling callback")
 for i in 4:check(Ledger.career(sim.s,i)!="","historical stats")
 resume(sim)
 check(h.data.years[0].events.size()==4 and Ledger.points(h.data.years[0])>280,"four events saved")
 sim.s.time=1436
 var n=jump.size()
 for i in [1,2]:
  press("event",i)
  press("start")
 check(jump.size()==n,"late starts blocked")

func round_start(i):
 press("tab",1)
 press("event",i)
 press("start")
 check(h.game.mode=="play","game launched")
 h.step(.05)
 h.game.suspend()
 var old=h.game.game
 h.step(.05)
 check(h.game.mode=="paused" and h.game.game==old,"paused")
 press("resume")
 check(h.game.mode=="play","resumed")
 return h.game.game

func all_sports():
 var sim=fresh()
 open(sim)
 var a=round_start(4)
 for i in 2300:
  h.step(.04)
  if i%25==0:paint()
  if h.game.mode=="result":break
  if a.wait<=0 and a.receive and a.travel>=.74:
   var pos=a.baseline()
   h.event("down",pos)
   h.event("move",pos+Vector2(-115 if a.cpu>0 else 115,-20))
   h.event("up",pos+Vector2(-115 if a.cpu>0 else 115,-20))
 check(a.score==5 and a.finished and h.data.years[0].events.tennis==[5,1],"return down the line")
 press("start")
 for i in 400:h.step(.05)
 check(h.game.game.away==5 and h.data.years[0].events.tennis==[5,2],"tennis loss preserves best")
 press("tab_results")
 a=round_start(5)
 for i in 1250:
  h.step(.034)
  if i%23==0:paint()
  if h.game.mode=="result":break
  if a.phase=="guard" and a.hand<0:
   h.event("down",Vector2(260+a.side*480,395))
  elif a.phase=="counter":
   h.event("up",Vector2.ZERO)
   var p=Vector2(260+a.side*480,395)
   h.event("down",p)
   h.event("up",p)
 check(a.finished and a.blocks==16 and a.strikes==16 and a.score>300,"boxer times guards and counters")
 h.game.back(h)
 a=round_start(6)
 for i in 1200:
  h.step(.05)
  if i%21==0:paint()
  if h.game.mode=="result":break
  var edge=730.+a.step*425.-a.distance-a.DECK.x
  var p=Vector2(760,407)
  if a.order[a.step]==1:
   if not a.crouch:h.event("down",Vector2(124,403))
  elif edge<a.speed*.50 and edge>0 and a.height==0:
   h.event("down",p)
   h.event("up",p)
  elif a.height>88 and not a.caught:
   h.event("down",p)
   h.event("up",p)
 check(a.finished and a.landed==20 and a.tricks>0 and a.score>650,"skate all gates including flips")
 for i in 30:h.step(.05)
 check(h.data.years[0].events.skate[1]==1,"result saved once")
 press("start")
 for i in 750:h.step(.05)
 check(h.game.game.finished and h.game.game.score==0,"missed every obstacle")
 h.game.back(h)
 round_start(6)
 h.game.back(h)
 press("quit")
 check(h.game.mode=="desk" and h.data.years[0].events.skate[1]==2,"discard without entry")
 resume(sim)
 check(h.data.records[0]==5 and h.data.records[1]>300 and h.data.records[2]>650,"three personal records")

func year_roll():
 var sim=fresh()
 open(sim)
 var page=h.data.years[0]
 check(Ledger.points(page)==0 and Ledger.ranking(page)==7,"fresh board")
 var before=sim.s.cash
 for i in 3:League.record(sim,Ledger.IDS[i],Ledger.TARGET[i])
 press("tab",3)
 press("claim")
 check(sim.s.cash==before+24 and Ledger.claim(sim,0)==0,"bronze once")
 League.record(sim,"kart",8300)
 check(Ledger.claim(sim,0)==30,"silver difference")
 for i in range(4,7):League.record(sim,Ledger.IDS[i],Ledger.TARGET[i])
 check(Ledger.points(page)==700 and Ledger.ranking(page)==1,"maximum annual result")
 press("tab",2)
 resume(sim)
 sim.s.day=28
 League.record(sim,"tennis",0)
 check(h.data.years.size()==1,"same calendar year")
 sim.s.day=29
 League.record(sim,"tennis",1)
 open(sim)
 check(h.data.years.size()==2 and h.data.years[0].events.tennis==[1,1],"new calendar year")
 press("tab",3)
 press("year",1)
 press("claim")
 check(sim.s.cash==before+100 and Ledger.claim(sim,1)==0 and Ledger.claim(sim,0)==0,"unclaimed prizes kept")
 press("year",-1)
 for i in range(3,12):
  sim.s.day=i*28
  League.record(sim,"skate",800)
 check(h.data.years.size()==8 and h.data.years.back().year==4,"bounded history")
 var d=JSON.parse_string(JSON.stringify(h.data))
 check(League.valid(d,sim.s),"multi-year JSON")
 for k in ["years","records"]:
  var bad=d.duplicate(true)
  bad.erase(k)
  check(not League.valid(bad,sim.s),"missing key")
 for val in [null,-1,"a",3.4,[],{},false,99999999]:
  for k in ["year","paid","events"]:
   var bad=d.duplicate(true)
   bad.years[0][k]=val
   if k=="events" and val is Dictionary:continue
   check(not League.valid(bad,sim.s),"bad year or prize")
 for k in Ledger.IDS:
  for v in [[],[1,2,3],[null,1],[1,0],[-4,4],[0,0.2],[9999999999,10]]:
   var bad=d.duplicate(true)
   bad.years[0].events[k]=v
   check(not League.valid(bad,sim.s),"bad event")
 var broken=d.duplicate(true)
 broken.years[0].paid=3
 check(not League.valid(broken,sim.s),"future medal")
 broken=d.duplicate(true)
 broken.years[1].year=broken.years[0].year
 check(not League.valid(broken,sim.s),"repeated season")
 check(not League.record(sim,"foo",1) and not League.record(sim,"tennis",6),"bad event input")
 check(League.valid({},sim.s),"pre-league save")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 original_games()
 all_sports()
 year_roll()
 print("Bay League: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)
