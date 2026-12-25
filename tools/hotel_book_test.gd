extends SceneTree

# --headless --audio-driver Dummy -s tools/hotel_book_test.gd -- --smoke
# Every life lives in memory. JSON reloads use the same numeric types as saves.
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/hotel_coaching.gd")
const Kai=preload("res://scripts/features/cashier_coaching.gd")
const JOB="hotel"
const VISITS=[["arrival","twin","noise"],["early","double","ac"],["checkin","extend","leak"]]
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL hotel book ",label)

func employee():
 var sim=Life.new(false)
 sim.choose_start("solo")
 check(not Book.can_assess(sim),"no exam before hiring")
 check(sim.hire(JOB) and Book.can_assess(sim),"new hire is three points away")
 return sim

func shift(sim,exam=false,issues=["","",""],help=[false,false,false]):
 var cases=VISITS[int(sim.careers.record(JOB).shifts)%VISITS.size()]
 var correct=issues.count("")+issues.count("reply")
 var hook=Book.finish.bind(cases,issues,help,exam)
 return sim.careers.finish(sim,JOB,correct,3,hook)

func progression():
 var sim=employee()
 var c=sim.careers
 # Each assessment starts exactly three points below the next rank.
 var scores=[3,5,8,10,12,13,16,18]
 var ranks=[1,1,2,2,2,2,3,3]
 for i in scores.size():
  if sim.s.shift==2:
   var before=sim.s.duplicate(true)
   check(shift(sim).is_empty() and sim.s==before,"daily limit leaves history unchanged")
   check(sim.sleep_at(3),"next day")
  var exam=i in [0,2,6]
  check(Book.can_assess(sim)==exam,"exam access before shift "+str(i+1))
  var cash=sim.s.cash
  var wage=c.base(JOB)+(6 if i==5 else 9)
  var pay=shift(sim,exam,["","room",""] if i==5 else ["","",""])
  check(pay.wage==wage and sim.s.cash==cash+wage,"pay uses starting rank")
  check(pay.promoted==exam and pay.level==ranks[i],"assessment point included in receipt")
  var snapshot=JSON.parse_string(JSON.stringify(sim.s))
  check(sim.valid(snapshot),"valid JSON after shift "+str(i+1))
  sim.s.extensions=snapshot.extensions
  var r=Book.read(sim.s)
  check(r.day==sim.s.day and r.shifts==i+1 and r.cases==VISITS[i%3],"three guest requests survive reload")
  check(r.exam==exam and Book.passed(r)==exam and r.passes==ranks[i],"last result and accumulated passes")
  var job=c.record(JOB)
  check(job.points==job.shifts+job.perfect and job.points+r.passes==scores[i],"base points stay compatible")
  check(c.score(JOB)==scores[i] and c.level(JOB)==ranks[i],"career after reload")
  check(c.base(JOB)==49+[0,12,28,55][ranks[i]],"updated base pay")
 check(not Book.can_assess(sim) and c.base(JOB)==104,"highest rank")

func unsuccessful():
 # Only room errors affect pay. Language retries or help still prevent exam credit.
 for row in [[["reply","",""],-1,3],[["","room",""],-1,2],[["","","both"],-1,2],
             [["both","room","reply"],-1,1],[["room","room","both"],-1,0],
             [["","",""],0,3],[["","",""],1,3],[["","",""],2,3]]:
  var sim=employee()
  var help=[row[1]==0,row[1]==1,row[1]==2]
  var pay=shift(sim,true,row[0],help)
  var r=Book.read(sim.s)
  check(r.issues==row[0] and r.help==help and r.exam and not Book.passed(r),"reason for missed exam")
  check(pay.correct==row[2] and pay.bonus==3*row[2] and pay.wage==49+pay.bonus,"room accuracy controls wages")
  check(r.passes==0 and not pay.promoted and Book.can_assess(sim) and sim.valid(sim.s),"can retry")
  var next=shift(sim)
  check(next.promoted and Book.read(sim.s).passes==0 and sim.careers.level(JOB)==1,"ordinary promotion remains available")
 var blocked=employee()
 blocked.s.energy=17
 var before=blocked.s.duplicate(true)
 check(shift(blocked,true).is_empty() and blocked.s==before,"no reward when payroll refuses a shift")

func compatibility():
 var family=Life.new(false)
 family.hire(JOB)
 check(not Book.can_assess(family) and family.valid(family.s),"legacy family slot")
 var sim=employee()
 var c=sim.careers
 c.finish(sim,JOB,3,3)
 var old=sim.s.duplicate(true)
 check(sim.valid(sim.s) and Book.read(sim.s).is_empty(),"old employee without coaching")
 check(c.score(JOB)==2 and Book.can_assess(sim) and sim.s==old,"no retroactive credit or migration")
 check(shift(sim,true).promoted and c.score(JOB)==5 and sim.valid(sim.s),"continue existing career")
 var olivia=Book.read(sim.s).duplicate(true)
 sim.sleep_at(3)
 sim.hire("cashier")
 check(c.score("cashier")==0 and Kai.can_assess(sim),"Olivia cannot grant Kai points")
 var hook=Kai.finish.bind([[],[],[]],[false,false,false],3)
 var pay=c.finish(sim,"cashier",3,3,hook)
 check(pay.promoted and c.score("cashier")==3 and c.score(JOB)==5,"independent cashier assessment")
 check(Book.read(sim.s)==olivia and Book.can_assess(sim),"cashier shift preserved hotel record")
 var kai=Kai.read(sim.s).duplicate(true)
 check(shift(sim,true).promoted and c.score(JOB)==8,"second hotel promotion")
 check(Kai.read(sim.s)==kai and c.score("cashier")==3 and sim.valid(sim.s),"hotel shift preserved Kai points and history")
 var before=sim.s.duplicate(true)
 check(shift(sim).is_empty() and sim.s==before,"two shifts shared across jobs")

func damaged():
 var sim=employee()
 shift(sim,true)
 var state=JSON.parse_string(JSON.stringify(sim.s))
 for bad in [{"day":0},{"day":2},{"shifts":0},{"shifts":2},{"shifts":1.5},
             {"cases":["early","extend"]},{"cases":["twin","arrival","noise"]},
             {"cases":["arrival","double","unlisted"]},{"cases":["arrival",null,"noise"]},
             {"issues":["","","unknown"]},{"issues":["",0,""]},{"issues":[]},
             {"help":[false,false]},{"help":[false,1,false]},{"exam":1},
             {"passes":-1},{"passes":0},{"passes":2},{"passes":4},{"passes":0.5}]:
  var corrupted=state.duplicate(true)
  corrupted.extensions[Book.KEY].merge(bad,true)
  check(not sim.valid(corrupted),"reject "+str(bad))
 for field in ["day","shifts","cases","issues","help","exam","passes"]:
  var broken=state.duplicate(true)
  broken.extensions[Book.KEY].erase(field)
  check(not sim.valid(broken),"missing "+field)
 state.extensions.careers.hotel.points+=1
 check(not sim.valid(state),"reject double counting in base points")
 state.extensions.careers.hotel={"shifts":2,"perfect":2,"points":4}
 state.extensions[Book.KEY].merge({"shifts":2,"passes":2},true)
 check(not sim.valid(state),"two passes require at least eight points")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 progression()
 unsuccessful()
 compatibility()
 damaged()
 print("Hotel book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
