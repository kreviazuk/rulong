extends SceneTree

# --headless --audio-driver Dummy -s tools/taxi_book_test.gd -- --smoke
# Exercise the career callback and JSON codec without opening a save slot.
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/taxi_coaching.gd")
const Olivia=preload("res://scripts/features/hotel_coaching.gd")
const JOB="taxi"
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL taxi book ",label)

func driver():
 var sim=Life.new(false)
 sim.choose_start("solo")
 check(not Book.can_assess(sim),"interview required")
 check(sim.hire(JOB) and Book.can_assess(sim),"new driver may assess")
 return sim

func trip(kind,issues=[],help=false,variant=0):
 # Pickup, initial destination, new stop and driven segments. The train
 # passenger arrives exactly on the limit unless the driver took a detour.
 var path={"change":[6,0,11,4],"via":[2,9,0,5],"train":[8,14,14,4]}[kind]
 return {"kind":kind,"variant":variant,"pickup":path[0],"original":path[1],"stop":path[2],
         "issues":issues.duplicate(),"help":help,"steps":path[3]+(2 if issues.has("late") else 0),
         "limit":4 if kind=="train" else 0}

func assessment():
 return [trip("change"),trip("via",[],false,1),trip("train")]

func shift(sim,trips,exam=false):
 var total=2*trips.size()
 var correct=total
 for t in trips:
  if t.issues.has("request"):correct-=1
  if t.issues.has("reply"):correct-=1
 return sim.careers.finish(sim,JOB,correct,total,Book.finish.bind(trips,exam))

func progression():
 var sim=driver()
 var c=sim.careers
 var scores=[3,5,8,10,12,13,16,18]
 var ranks=[1,1,2,2,2,2,3,3]
 for i in scores.size():
  if sim.s.shift==2:
   var before=sim.s.duplicate(true)
   check(shift(sim,[trip("change")]).is_empty() and sim.s==before,"third shift blocked without side effects")
   check(sim.sleep_at(3),"advance to next work day")
  var exam=i in [0,2,6]
  check(Book.can_assess(sim)==exam,"eligibility before shift "+str(i+1))
  var trips=assessment()
  if not exam:
   trips=[trip("change",[],false,1)] if i==1 else [trip("via"),trip("train",["reply"] if i==5 else [],false,1)]
  var cash=sim.s.cash
  var wage=c.base(JOB)+(7 if i==5 else 9)
  var pay=shift(sim,trips,exam)
  check(pay.total==trips.size()*2 and pay.wage==wage and sim.s.cash==cash+wage,"wage at previous rank")
  check(pay.promoted==exam and pay.level==ranks[i],"promotion included on receipt")
  var state=JSON.parse_string(JSON.stringify(sim.s))
  check(sim.valid(state),"valid JSON on shift "+str(i+1))
  sim.s.extensions=state.extensions
  var r=Book.read(sim.s)
  check(r.trips==JSON.parse_string(JSON.stringify(trips)) and r.shifts==i+1 and r.day==sim.s.day,"last route log restored")
  check(r.exam==exam and Book.passed(r)==exam and r.passes==ranks[i],"only assessment successes accumulate")
  var job=c.record(JOB)
  check(job.points==job.shifts+job.perfect and job.points+r.passes==scores[i],"keep merits separate from original points")
  check(c.score(JOB)==scores[i] and c.level(JOB)==ranks[i] and c.base(JOB)==52+[0,12,28,55][ranks[i]],"rank and pay after reload")
 check(not Book.can_assess(sim) and c.base(JOB)==107,"maximum rank")

func unsuccessful():
 # Issues by passenger, index needing help, paid answers and rounded bonus.
 for row in [[[["request"],[],[]],-1,5,8],[[[],["reply"],[]],-1,5,8],
             [[[],["update"],[]],-1,6,9],[[[],[],["late"]],-1,6,9],
             [[[],[],[]],0,6,9],[[[],[],[]],1,6,9],[[[],[],[]],2,6,9],
             [[[],[],["request","update","late","reply"]],2,4,6],
             [[["request","reply"],["request","reply"],["request","reply"]],-1,0,0]]:
  var sim=driver()
  var trips=[]
  for i in 3:trips.append(trip(["change","via","train"][i],row[0][i],i==row[1],1))
  var pay=shift(sim,trips,true)
  var r=Book.read(sim.s)
  check(r.trips==trips and r.exam and r.passes==0 and not Book.passed(r),"unsuccessful assessment log")
  check(pay.correct==row[2] and pay.bonus==row[3] and pay.wage==52+row[3],"only request and goodbye affect pay")
  check(sim.careers.score(JOB)==(2 if row[2]==6 else 1) and not pay.promoted,"ordinary points still earned")
  check(sim.valid(sim.s) and Book.can_assess(sim),"can retry after a missed assessment")
  var next=shift(sim,[trip("train",["late"])])
  check(next.promoted and next.wage==61 and Book.read(sim.s).passes==0 and sim.valid(sim.s),"ordinary promotion despite detour")
 var blocked=driver()
 blocked.s.energy=17
 var before=blocked.s.duplicate(true)
 check(shift(blocked,assessment(),true).is_empty() and blocked.s==before,"no changes after refused shift")

func ordinary():
 # One trip has two paid answers. Two trips share the same $9 maximum.
 for row in [[[trip("via",["request"])],1,5],
             [[trip("change",["reply"]),trip("via",["request","reply"])],1,2],
             [[trip("via",["request","reply"]),trip("train",["update"],true)],2,5]]:
  var sim=driver()
  var pay=shift(sim,row[0])
  var r=Book.read(sim.s)
  check(pay.total==2*row[0].size() and pay.correct==row[1] and pay.wage==52+row[2],"ordinary bonus rounding")
  check(not r.exam and not Book.passed(r) and r.passes==0 and sim.valid(sim.s),"ordinary shift has no exam credit")

func compatibility():
 var family=Life.new(false)
 family.hire(JOB)
 check(not Book.can_assess(family) and family.valid(family.s),"legacy family slot")
 var sim=driver()
 var c=sim.careers
 c.finish(sim,JOB,2,2)
 var old=sim.s.duplicate(true)
 check(Book.read(sim.s).is_empty() and sim.valid(sim.s),"legacy career without route log")
 check(c.score(JOB)==2 and Book.can_assess(sim) and old==sim.s,"no migration or retroactive merit")
 check(shift(sim,assessment(),true).promoted and c.score(JOB)==5 and sim.valid(sim.s),"continue legacy driving career")
 var ben=Book.read(sim.s).duplicate(true)
 sim.sleep_at(3)
 sim.hire("hotel")
 check(c.score("hotel")==0 and Olivia.can_assess(sim),"no transfer of taxi credit")
 var hook=Olivia.finish.bind(["arrival","twin","noise"],["","",""],[false,false,false],true)
 c.finish(sim,"hotel",3,3,hook)
 var hotel=Olivia.read(sim.s).duplicate(true)
 check(c.score("hotel")==3 and c.score(JOB)==5 and Book.read(sim.s)==ben,"hotel preserves taxi log")
 check(shift(sim,assessment(),true).promoted and c.score(JOB)==8,"second taxi promotion")
 check(Olivia.read(sim.s)==hotel and c.score("hotel")==3 and sim.valid(sim.s),"taxi preserves hotel log")
 var before=sim.s.duplicate(true)
 check(shift(sim,[trip("via")]).is_empty() and sim.s==before,"daily cap shared across jobs")

func damaged():
 var sim=driver()
 var trips=assessment()
 # Keep the exam unsuccessful so malformed issues are tested independently
 # of the consistency check between a passed assessment and the pass count.
 trips[1].help=true
 shift(sim,trips,true)
 var state=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(state),"valid control for corruption cases")
 for bad in [{"day":0},{"day":2},{"shifts":0},{"shifts":2},{"shifts":1.5},{"passes":-1},{"passes":1},
             {"passes":4},{"passes":0.5},{"exam":1},{"exam":false},{"trips":null},{"trips":[]},
             {"trips":trips.slice(0,2)},{"trips":[trips[1],trips[0],trips[2]]},{"trips":[trips[0],null,trips[2]]}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].merge(bad,true)
  check(not sim.valid(corrupt),"invalid log "+str(bad))
 for key in state.extensions[Book.KEY]:
  var missing=state.duplicate(true)
  missing.extensions[Book.KEY].erase(key)
  check(not sim.valid(missing),"missing log field "+key)
 for key in trips[0]:
  var missing=state.duplicate(true)
  missing.extensions[Book.KEY].trips[0].erase(key)
  check(not sim.valid(missing),"missing ride field "+key)
 for bad in [{"kind":"express"},{"variant":2},{"variant":0.5},{"pickup":-1},{"original":15},{"stop":1.5},
             {"pickup":0},{"stop":0},{"stop":6},{"issues":["late"]},{"issues":["unknown"]},
             {"issues":["update","update"]},{"issues":[0]},{"issues":"request"},{"help":0},
             {"steps":0},{"steps":1.5},{"limit":1}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].trips[0].merge(bad,true)
  check(not sim.valid(corrupt),"invalid change "+str(bad))
 for bad in [{"stop":13},{"original":13},{"pickup":14},{"limit":0},{"steps":5},{"issues":["late"]}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].trips[2].merge(bad,true)
  check(not sim.valid(corrupt),"invalid train "+str(bad))
 for bad in [{"stop":9},{"pickup":0},{"original":2},{"limit":3},{"issues":["late"]}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].trips[1].merge(bad,true)
  check(not sim.valid(corrupt),"invalid intermediate stop "+str(bad))
 state.extensions[Book.KEY].trips[1].help=false
 check(not sim.valid(state),"passing exam requires a merit")
 state.extensions.careers.taxi={"shifts":2,"perfect":2,"points":4}
 state.extensions[Book.KEY].merge({"shifts":2,"passes":2},true)
 check(not sim.valid(state),"six points cannot include two passes")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 progression()
 unsuccessful()
 ordinary()
 compatibility()
 damaged()
 print("Taxi book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
