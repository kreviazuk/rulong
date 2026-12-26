extends "res://tools/lights_visits_test.gd"

const F=preload("res://scripts/features/lights/commons.gd")

func fairs():
 for site in 3:
  for mix in 8:
   var sim=fresh()
   sim.Lights.Town.open(sim)
   var s=sim.s
   var desk=Desk.new()
   desk.open(sim,F.KEY,F)
   desk.ui=NullCanvas.new()
   desk.game.draw(desk)
   check(F.enroll(sim,site),"enroll")
   var d=desk.data
   var crew=d.team.duplicate()
   check(not F.enroll(sim,(site+1)%3) and d.team==crew,"no reroll")
   var time=s.time
   var cash=s.cash
   var members={}
   var score=0
   for i in [1,0,2]:
    var id=int(d.team[i])
    var choice=(mix>>i)&1
    if choice==((int(d.want)>>i)&1):score+=1
    members[id]=true
    check(not F.put(sim) and F.finish(sim,0)=="","empty hands")
    check(F.choose(sim,i,choice),"collect from neighbor")
    valid(sim,"carrying")
    check(not F.choose(sim,(i+1)%3,choice),"one basket at a time")
    check(F.put(sim) and not F.put(sim) and not F.choose(sim,i,0),"deliver once")
    valid(sim,"delivered")
   check(F.score(d)==score and members.size()==3,"unique participants and exact matches")
   var opening=mix%2
   var a=int(crew[0])
   var b=int(crew[1])
   var friendship=sim.Lights.Circles.strength(s,a,b)
   var trust=Visits.profile(s,a).trust
   check(not F.finish(sim,opening).is_empty(),"hold the fair")
   check(s.time==time+33 and s.cash==cash+opening*(12+score*5),"time and cash")
   check(d.design[site]==mix and d.levels[site]==1 and d.end==opening+1,"chosen design persisted")
   check(sim.Lights.Circles.strength(s,a,b)>friendship and Visits.profile(s,a).trust>trust,"everyone made friends")
   var closed=s.duplicate(true)
   check(F.finish(sim,1)=="" and not F.enroll(sim,site) and s==closed,"no duplicate payout")
   desk.game.draw(desk)
   valid(sim,"completed")

func reruns():
 var sim=fresh()
 var s=sim.s
 check(not F.enroll(sim,-1) and not F.enroll(sim,3),"unknown places")
 check(sim.Lights.Walk.begin(sim,2,14,"") and not F.enroll(sim,0),"existing walk protected")
 sim.Lights.Walk.cancel(sim)
 sim.reward(2,12)
 sim.rent()
 Visits.interact(sim,2,"invite")
 for i in 3:check(2 not in F.crew(s,i),"do not double book guest")
 check(F.enroll(sim,1),"enroll after walk")
 var d=F.read(s)
 check(not F.choose(sim,3,0) and not F.choose(sim,0,2) and not F.choose(sim,-1,1),"bound choices")
 check(F.choose(sim,0,1),"partial assembly")
 sim.advance(1260-s.time)
 check(not F.put(sim) and not F.enroll(sim,1) and d.carry==1,"closed for night")
 for day in 5:
  sim.sleep_at(3)
  check(F.enroll(sim,1),"reopen")
  for i in 3:
   if d.carry<0:check(F.choose(sim,i,1),"collect")
   check(F.put(sim),"deliver")
  check(F.finish(sim,0)!="" and d.levels[1]==mini(day+1,3),"bounded upgrades")
  valid(sim,"cross day")
 sim.sleep_at(3)
 check(F.enroll(sim,2) and F.choose(sim,0,1),"a new site")
 var desk=Desk.new()
 desk.open(sim,F.KEY,F)
 desk.ui=NullCanvas.new()
 desk.game.draw(desk)
 desk.event("down",Vector2(485,375))
 desk.game.draw(desk)
 check(desk.game.confirm and d.carry==1,"ask before ending")
 desk.event("down",Vector2(731,375))
 check(d.end==3 and d.levels[1]==3 and d.carry<0 and not F.cancel(sim),"save upgrades after cancel")
 valid(sim,"cancel")
 check(F.enroll(sim,0),"change site after cancel")

func malformed():
 var sim=fresh()
 check(F.read(sim.s).is_empty() and sim.valid(sim.s),"legacy")
 F.enroll(sim,0)
 var d=F.read(sim.s)
 for k in d:
  var bad=d.duplicate(true)
  bad.erase(k)
  check(not F.valid(bad,sim.s),"missing "+k)
  for v in [null,"bad",{},-2,8.5,999999]:
   bad[k]=v
   check(not F.valid(bad,sim.s),"invalid "+k)
 for pair in [["parts",[0,-1]],["parts",[-1,-1,2]],["team",[2,2,3]],["team",[3,16,6]],["carry",6],["end",1],["design",[0,0,8]],["levels",[3,4,4]]]:
  var bad=d.duplicate(true)
  bad[pair[0]]=pair[1]
  check(not F.valid(bad,sim.s),"invalid "+pair[0])
 var duplicate=d.duplicate(true)
 duplicate.parts[0]=0
 duplicate.carry=0
 check(not F.valid(duplicate,sim.s),"cannot carry a delivered part")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 fairs()
 reruns()
 malformed()
 print("Bay Commons: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)
