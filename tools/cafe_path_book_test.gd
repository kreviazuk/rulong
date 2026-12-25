extends SceneTree

# --headless --audio-driver Dummy -s tools/cafe_path_book_test.gd -- --smoke
const Book=preload("res://scripts/features/cafe_path_book.gd")
const Reception=preload("res://scripts/features/cafe_coaching.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const JOB="barista"
var checks=0
var failures=0

# Capture what the real choice and payroll code submit to save(), including
# JSON number conversion, without creating or opening a player slot.
class MemoryLife extends "res://scripts/life.gd":
 var snapshot={}
 func _init():super(false)
 func save():snapshot=JSON.parse_string(JSON.stringify(s))

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL cafe paths ",label)

func service(sim,miss=false):
 var tickets=[{"guest":"Sam","issue":"tray" if miss else ""},
              {"guest":"Kim","issue":""},{"guest":"Iris","issue":""}]
 return sim.careers.finish(sim,JOB,2 if miss else 3,3,Reception.finish.bind(tickets,-1))

func work(sim,path,issues=[false,false,false]):
 var index=Book.next_index(sim.s,path)
 return sim.careers.finish(sim,JOB,3-issues.count(true),3,Book.finish.bind(path,index,issues))

func employee():
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 check(not Book.unlocked(sim) and not Book.choose(sim,"lab"),"interview required")
 sim.hire(JOB)
 check(not Book.unlocked(sim) and Book.read(sim.s).is_empty(),"apprentice has no path")
 service(sim)
 check(sim.careers.score(JOB)==2 and not Book.choose(sim,"lead"),"two points still locked")
 var pay=service(sim,true)
 check(pay.promoted and sim.careers.score(JOB)==3 and Book.unlocked(sim),"unlock at first promotion")
 check(Book.read(sim.s).is_empty() and sim.valid(sim.s),"unlock does not choose a path")
 return sim

func select_path(sim,path):
 var prior=Book.read(sim.s).duplicate(true)
 var before=sim.s.duplicate(true)
 check(Book.choose(sim,path),"choose "+path)
 var r=Book.read(sim.s)
 check(r.active==path and Book.read(sim.snapshot).get("active")==path,"choice saved immediately")
 check(sim.valid(sim.snapshot) and Book.valid(sim.snapshot),"valid choice snapshot")
 for field in ["time","cash","energy","shift","pay","orders","xp","friends"]:
  check(sim.s[field]==before[field],"switch preserves "+field)
 check(sim.s.extensions.careers==before.extensions.careers,"switch preserves job and rank")
 if prior.is_empty():
  check(r.last.is_empty() and Book.next_index(sim.s,"lab")==0 and Book.next_index(sim.s,"lead")==0,"both paths start empty")
 else:
  check(r.lab==prior.lab and r.lead==prior.lead and r.last==prior.last,"switch preserves both counters and last shift")
 sim.s.extensions=sim.snapshot.extensions.duplicate(true)

func progression():
 var sim=employee()
 var c=sim.careers
 var journal=Reception.read(sim.snapshot).duplicate(true)
 var baseline=Learning.count_all(sim.s)
 var counts={"lab":0,"lead":0}
 var perfect={"lab":0,"lead":0}
 var scores=[5,6,7,8,10,12,14,16,18,20,22]
 # Miss the English line in lab #2. On its next appearance it should
 # still be learnable, while already learned lines never count twice.
 for i in scores.size():
  var path="lab" if i%2==0 else "lead"
  select_path(sim,path)
  if sim.s.shift==2:
   var before=sim.s.duplicate(true)
   check(work(sim,path).is_empty() and sim.s==before,"no third shift or branch progress")
   check(sim.sleep_at(3),"advance to next work day")
  var index=counts[path]%4
  check(Book.next_index(sim.s,path)==index,"independent four-shift rotation "+path)
  var issues=[i==1 or i==3,i==2,i==3]
  var correct=3-issues.count(true)
  var cash=sim.s.cash
  var bond=sim.greet(1)
  var old_rank=c.level(JOB)
  var rate=45+[0,12,28,55][old_rank]
  var pay=work(sim,path,issues)
  counts[path]+=1
  if correct==3:perfect[path]+=1
  check(pay.wage==rate+3*correct and sim.s.cash==cash+pay.wage,"ordinary payroll and pre-promotion wage")
  check(pay.promoted==(i in [3,7]) and pay.level==(1 if i<3 else (2 if i<7 else 3)),"promotions at 8 and 16")
  var extra=1 if correct==3 else 0
  check(pay.coaching.bond==extra and sim.greet(1)==bond+correct+extra,"only perfect shifts add a Mia bonus")
  check(pay.coaching.has("review")==(correct!=3),"feedback only after mistakes")
  var fresh=(i<8 and i!=2) or i==10
  check(pay.coaching.fresh is bool and pay.coaching.fresh==fresh,"English learned independently of other steps")
  check(sim.valid(sim.snapshot) and Book.valid(sim.snapshot),"valid payroll snapshot")
  sim.s.extensions=sim.snapshot.extensions.duplicate(true)
  var r=Book.read(sim.s)
  check(r.active==path and r.last.path==path and r.last.index==index,"restore exact path and task")
  check(r.last.day==sim.s.day and r.last.serial==i+3 and r.last.issues==issues,"restore receipts and career serial")
  for key in counts:
   check(r[key].shifts==counts[key] and r[key].perfect==perfect[key],"isolated totals "+key)
  check(c.score(JOB)==scores[i] and c.record(JOB).shifts==i+3 and sim.s.orders==3*(i+3),"shared career without extra points")
  check(Reception.read(sim.s)==journal,"Mia's reception journal remains intact")
 check(Learning.count_all(sim.s)==baseline+8,"eight distinct expressions")
 var last=Book.read(sim.s).duplicate(true)
 service(sim)
 check(Book.read(sim.s)==last and sim.valid(sim.snapshot),"reception leaves last branch receipt intact")
 check(Reception.read(sim.s).shifts==3 and c.record(JOB).shifts==last.last.serial+1,"reception advances only the shared career")
 sim.sleep_at(3)
 c.finish(sim,JOB,3,3)
 check(Book.read(sim.s)==last and sim.valid(sim.snapshot),"ordinary latte shift preserves previous serial")

func legacy():
 var family=MemoryLife.new()
 family.hire(JOB)
 family.careers.finish(family,JOB,3,3)
 family.careers.finish(family,JOB,3,3)
 check(family.careers.level(JOB)==1 and not Book.unlocked(family) and not Book.choose(family,"lead"),"family mode stays locked")
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 sim.s.day=3
 sim.s.employed=true
 for bad in [null,"9",9.5,INF]:
  sim.s.orders=bad
  check(not Book.unlocked(sim),"invalid legacy count cannot unlock a path")
 sim.s.orders=8
 check(not Book.unlocked(sim),"partial historical shift does not unlock")
 sim.s.orders=9
 check(Book.unlocked(sim) and Book.read(sim.s).is_empty() and sim.valid(sim.s),"legacy order-based promotion")
 check(not sim.s.extensions.get("careers",{}).has(JOB),"read does not create a career record")
 check(Book.choose(sim,"lead") and sim.valid(sim.snapshot),"legacy choice before first modern payroll")
 var before=sim.s.duplicate(true)
 check(not Book.choose(sim,"unknown") and sim.s==before,"invalid path leaves choice intact")
 var pay=work(sim,"lead",[true,true,true])
 var r=Book.read(sim.s)
 check(pay.wage==57 and pay.coaching.bond==0 and not pay.coaching.fresh and pay.coaching.has("review"),"all retries retain base pay")
 check(r.last.serial==4 and r.lead.shifts==1 and r.lead.perfect==0 and sim.careers.score(JOB)==4,"continue from three legacy shifts")
 check(Reception.read(sim.s).is_empty() and sim.valid(sim.snapshot),"no invented reception history")

func damaged():
 var sim=employee()
 sim.sleep_at(3)
 select_path(sim,"lab")
 work(sim,"lab")
 var state=sim.snapshot
 check(sim.valid(state),"control snapshot")
 for bad in [{"active":"other"},{"lab":[]},{"lead":null},{"last":{}},{"last":false},
             {"lab":{"shifts":0,"perfect":0}},{"lab":{"shifts":1,"perfect":2}},
             {"lab":{"shifts":1,"perfect":0}},{"lead":{"shifts":-1,"perfect":0}},
             {"lead":{"shifts":0.5,"perfect":0}},{"lead":{"shifts":9,"perfect":0}}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions.cafe_paths.merge(bad,true)
  check(not Book.valid(corrupt) and not sim.valid(corrupt),"invalid totals "+str(bad))
 for bad in [{"day":0},{"day":3},{"path":"lead"},{"path":"other"},{"index":-1},{"index":1},{"index":4},
             {"issues":[true]},{"issues":[0,false,false]},{"issues":[true,false,false]},
             {"serial":0},{"serial":1.5},{"serial":4}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions.cafe_paths.last.merge(bad,true)
  check(not Book.valid(corrupt) and not sim.valid(corrupt),"invalid receipt "+str(bad))
 for key in ["active","lab","lead","last"]:
  var missing=state.duplicate(true)
  missing.extensions.cafe_paths.erase(key)
  check(not sim.valid(missing),"missing "+key)
 for key in ["day","path","index","issues","serial"]:
  var missing=state.duplicate(true)
  missing.extensions.cafe_paths.last.erase(key)
  check(not sim.valid(missing),"missing receipt "+key)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 progression()
 legacy()
 damaged()
 print("Cafe path book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
