extends SceneTree

# --headless --audio-driver Dummy -s tools/cashier_book_test.gd -- --smoke
# No save slots. Reload just the extension dictionary through the JSON codec.
const Life=preload("res://scripts/life.gd")
const Cashier=preload("res://scripts/features/cashier_coaching.gd")
const JOB="cashier"
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL cashier book ",label)

func employee():
 var sim=Life.new(false)
 sim.choose_start("solo")
 check(not Cashier.can_assess(sim),"interview first")
 check(sim.hire(JOB) and Cashier.can_assess(sim),"first assessment at three points away")
 return sim

func work(sim,exam=-1,issues=[[],[],[]],help=[false,false,false]):
 var correct=0
 for basket in issues:
  if basket.is_empty():correct+=1
 return sim.careers.finish(sim,JOB,correct,3,Cashier.finish.bind(issues,help,exam))

func climb():
 var sim=employee()
 var c=sim.careers
 # score after each shift, rank, eligible before the shift, spoken score.
 var path=[[3,1,true,3],[5,1,false,-1],[8,2,true,3],[10,2,false,-1],
           [12,2,false,-1],[13,2,false,-1],[16,3,true,3],[18,3,false,-1]]
 var passes=0
 for i in path.size():
  if sim.s.shift==2:
   var before=sim.s.duplicate(true)
   check(work(sim).is_empty() and sim.s==before,"third shift rejected without ledger changes")
   check(sim.sleep_at(3),"new work day")
  var row=path[i]
  check(Cashier.can_assess(sim)==row[2],"entry at score "+str(c.score(JOB)))
  var old_rank=c.level(JOB)
  var wage=c.base(JOB)+(6 if i==5 else 9)
  var cash=sim.s.cash
  var pay=work(sim,row[3],[[],["coupon","short"],[]] if i==5 else [[],[],[]])
  if row[3]==3:passes+=1
  check(pay.wage==wage and sim.s.cash==cash+wage,"pre-promotion wages")
  check(pay.promoted==(old_rank!=row[1]) and pay.level==row[1],"single promotion receipt")
  check(c.base(JOB)==46+[0,12,28,55][row[1]],"next shift rate")
  var state=JSON.parse_string(JSON.stringify(sim.s))
  check(sim.valid(state),"valid JSON snapshot "+str(i))
  sim.s.extensions=state.extensions
  var r=Cashier.read(sim.s)
  check(r.day==sim.s.day and r.shifts==i+1 and r.passes==passes,"saved totals")
  if i==5:check(r.issues[1]==["coupon","short"],"coupon and cash repairs survive reload")
  check(Cashier.passed(r)==(row[3]==3) and r.exam==row[3],"latest assessment only")
  check(c.score(JOB)==row[0] and c.level(JOB)==row[1],"rank restored")
  var base=c.record(JOB)
  check(base.points==base.shifts+base.perfect and base.points+passes==row[0],"raw points separate from exam credit")
 check(not Cashier.can_assess(sim) and c.base(JOB)==101,"highest rank")

func assessment():
 for score in [-1,0,1,2,3]:
  var sim=employee()
  var asked=score==3
  var pay=work(sim,score,[[],[],[]],[false,asked,false])
  var r=Cashier.read(sim.s)
  check(pay.wage==55 and pay.bonus==9 and sim.careers.score(JOB)==2,"no pay penalty for help or English")
  check(r.exam==score and r.help[1]==asked and r.passes==0 and not Cashier.passed(r),"no credit for ordinary, assisted or missed answers")
  check(sim.valid(sim.s) and Cashier.can_assess(sim),"retry before ordinary promotion")
  var next=work(sim)
  check(next.promoted and sim.careers.score(JOB)==4 and Cashier.read(sim.s).passes==0,"ordinary promotion still available")

func corrections():
 var sim=employee()
 var issues=[["missing","extra"],[],["short","over"]]
 var pay=work(sim,3,issues)
 var r=Cashier.read(sim.s)
 check(pay.correct==1 and pay.wage==49 and not Cashier.passed(r),"mistakes count once per guest")
 check(r.issues==issues and r.passes==0 and sim.careers.score(JOB)==1,"English alone cannot earn a pass")
 check(sim.valid(sim.s),"multiple issues per guest")
 var before=sim.s.duplicate(true)
 sim.s.energy=17
 check(work(sim,3).is_empty() and Cashier.read(sim.s)==Cashier.read(before),"no update after rejected shift")

func compatibility():
 var family=Life.new(false)
 family.hire(JOB)
 check(not Cashier.can_assess(family) and family.valid(family.s),"old family slot")
 var sim=employee()
 sim.careers.finish(sim,JOB,3,3)
 var before=sim.s.duplicate(true)
 check(Cashier.read(sim.s).is_empty() and sim.valid(sim.s),"pre-coaching save")
 check(sim.careers.score(JOB)==2 and Cashier.can_assess(sim) and before==sim.s,"no retroactive points or migration")
 var pay=work(sim,3)
 check(pay.promoted and sim.careers.score(JOB)==5 and sim.valid(sim.s),"continue from legacy shifts")
 var book=Cashier.read(sim.s).duplicate(true)
 sim.sleep_at(3)
 for key in ["barista","hotel"]:
  sim.hire(key)
  var other=sim.careers.finish(sim,key,3,3)
  check(not other.promoted and sim.careers.score(key)==2 and sim.careers.level(key)==0,"unrelated rank "+key)
 check(Cashier.read(sim.s)==book and sim.valid(sim.s),"other shifts preserve Kai's record")

func damaged():
 var sim=employee()
 work(sim,3)
 var state=JSON.parse_string(JSON.stringify(sim.s))
 for bad in [{"day":0},{"day":2},{"shifts":0},{"shifts":2},{"shifts":1.5},
             {"issues":[]},{"issues":[[],["unknown"],[]]},{"issues":[[],[],["short","short"]]},
             {"issues":[[],null,[]]},{"help":[false,false]},{"help":[false,1,false]},
             {"exam":-2},{"exam":4},{"exam":1.5},{"passes":-1},{"passes":4},{"passes":2}]:
  var snapshot=state.duplicate(true)
  snapshot.extensions[Cashier.KEY].merge(bad,true)
  check(not sim.valid(snapshot),"reject "+str(bad))
 for field in ["day","shifts","issues","help","exam","passes"]:
  var broken=state.duplicate(true)
  broken.extensions[Cashier.KEY].erase(field)
  check(not sim.valid(broken),"missing "+field)
 state.extensions.careers.cashier.points+=1
 check(not sim.valid(state),"no exam credit in raw career points")
 state.extensions.careers.cashier={"shifts":2,"perfect":2,"points":4}
 state.extensions[Cashier.KEY].merge({"shifts":2,"passes":2},true)
 check(not sim.valid(state),"six points cannot include two promotions")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 climb()
 assessment()
 corrections()
 compatibility()
 damaged()
 print("Cashier book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
