extends SceneTree

# --headless --audio-driver Dummy -s tools/cafe_special_book_test.gd -- --smoke
const Book=preload("res://scripts/features/cafe_special_book.gd")
const Paths=preload("res://scripts/features/cafe_path_book.gd")
const Coach=preload("res://scripts/features/cafe_coaching.gd")
const JOB="barista"
var checks=0
var failures=0

class MemoryLife extends "res://scripts/life.gd":
 var snapshot={}
 var writes=0
 func _init():super(false)
 func save():
  writes+=1
  snapshot=JSON.parse_string(JSON.stringify(s))

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL cafe special ",label)

func reload_book(sim):
 check(Book.valid(sim.snapshot) and sim.valid(sim.snapshot),"valid JSON snapshot")
 sim.s.extensions=sim.snapshot.extensions.duplicate(true)

func employee():
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 sim.hire(JOB)
 for i in 2:sim.careers.finish(sim,JOB,3,3)
 sim.sleep_at(3)
 Paths.choose(sim,"lab")
 return sim

func research(sim):
 var index=Paths.next_index(sim.s,"lab")
 var hook=Paths.finish.bind("lab",index,[false,true,false])
 check(not sim.careers.finish(sim,JOB,2,3,hook).is_empty(),"complete lab after retry")
 check(Book.unlocked(sim.s,index),"a finished recipe is available even after a retry")

func choose(sim,index):
 var before=sim.s.duplicate(true)
 var writes=sim.writes
 check(Book.select(sim,index) and sim.writes==writes+1,"save menu change immediately")
 check(Book.current(sim.snapshot)==index and Book.sold(sim.snapshot)==0,"selected menu persists")
 before.extensions.erase(Book.KEY)
 var after=sim.s.duplicate(true)
 after.extensions.erase(Book.KEY)
 check(before==after,"no cost or unrelated changes")
 reload_book(sim)

func settle(sim,pay,index,guest,issue):
 var tickets=[{"guest":guest,"issue":issue},{"guest":"Robin","issue":""},{"guest":"Max","issue":""}]
 Coach.finish(sim,pay,tickets,-1)
 if index<0:return
 var prior=sim.s.duplicate(true)
 var receipt=pay.duplicate(true)
 var writes=sim.writes
 var stale=pay.duplicate(true)
 stale.coaching.shift-=1
 check(not Book.finish(sim,stale,index,guest,issue),"stale receipt")
 check(not Book.finish(sim,pay,(index+1)%4,guest,issue),"different drink")
 check(not Book.finish(sim,pay,index,"Kim",issue),"second guest cannot count")
 check(not Book.finish(sim,pay,index,guest,"reply" if issue=="" else ""),"issue must match reception")
 check(sim.s==prior,"invalid attempts leave no side effects")
 check(Book.finish(sim,pay,index,guest,issue),"first ticket records a cup")
 var after=sim.s.duplicate(true)
 check(not Book.finish(sim,pay,index,guest,issue) and sim.s==after,"repeated callback is harmless")
 check(pay==receipt and sim.writes==writes,"one payroll transaction")
 prior.extensions.erase(Book.KEY)
 after.extensions.erase(Book.KEY)
 check(prior==after,"no separate cash, friendship or English reward")

func serve(sim,index,guest,issue):
 var writes=sim.writes
 var hook=settle.bind(index,guest,issue)
 var pay=sim.careers.finish(sim,JOB,3 if issue=="" else 2,3,hook)
 check(not pay.is_empty() and sim.writes==writes+1,"payroll saved once")
 reload_book(sim)
 if index>=0:
  var r=Book.last(sim.s)
  check(r.day==sim.s.day and r.index==index and r.shift==pay.coaching.shift,"restore guest receipt")
  check(r.guest==guest and r.issue==issue,"restore first ticket outcome")
 return pay

func compatibility():
 var family=MemoryLife.new()
 check(Book.valid(family.s) and not Book.select(family,0),"family slot untouched")
 var sim=employee()
 var before=sim.s.duplicate(true)
 check(Book.read(sim.s).is_empty() and Book.last(sim.s).is_empty() and Book.valid(sim.s),"pre-special save")
 check(Book.current(sim.s)==-1 and Book.sold(sim.s)==0 and Book.sales(sim.s,0)==0 and Book.perfect(sim.s,0)==0,"empty counts")
 for i in [-2,-1,0,1,2,3,4,0.5,true,"0",null]:
  check(not Book.select(sim,i),"reject unavailable choice "+str(i))
 check(sim.s==before,"reading a legacy career never creates a record")
 research(sim)
 check(not Book.unlocked(sim.s,1) and not Book.select(sim,1),"cannot offer an unfinished recipe")
 var pay=serve(sim,-1,"Sam","")
 choose(sim,0)
 check(not Book.finish(sim,pay,0,"Sam",""),"cannot attach an earlier order to a new menu")
 check(Book.PRICE==7 and sim.pay(Book.PRICE) and Book.sales(sim.s,0)==0,"personal purchase is not a guest sale")
 choose(sim,-1)
 choose(sim,0)
 sim.sleep_at(3)
 check(Book.current(sim.s)==-1 and Book.sold(sim.s)==0 and Book.last(sim.s).is_empty(),"unsold menu expires")
 check(sim.valid(sim.snapshot) and not Book.finish(sim,pay,0,"Sam",""),"old receipt cannot settle tomorrow")

func orders():
 var sim=employee()
 for i in 4:
  if sim.s.shift==2:sim.sleep_at(3)
  research(sim)
  for j in 4:check(Book.unlocked(sim.s,j)==(j<=i),"unlock in lab order")
 Paths.choose(sim,"lead")
 sim.sleep_at(3)
 choose(sim,1)
 choose(sim,0)
 var pay=serve(sim,0,"Sam","")
 var before=sim.s.duplicate(true)
 check(not Book.select(sim,1) and not Book.select(sim,-1) and sim.s==before,"first guest locks the daily menu")
 check(Book.sold(sim.s)==1 and Book.sales(sim.s,0)==1 and Book.perfect(sim.s,0)==1,"first cup")
 serve(sim,0,"Lena","tray")
 check(Book.sold(sim.s)==2 and Book.sales(sim.s,0)==2 and Book.perfect(sim.s,0)==1,"two shifts, two cups")
 check(not Book.finish(sim,pay,0,"Sam",""),"old receipt cannot replace second guest")
 var last=Book.last(sim.s).duplicate(true)
 sim.sleep_at(3)
 check(Book.current(sim.s)==-1 and Book.sold(sim.s)==0 and Book.last(sim.s)==last,"new day retains history")
 serve(sim,-1,"Dev","")
 choose(sim,3)
 choose(sim,-1)
 check(Book.last(sim.s)==last and Book.sales(sim.s,0)==2,"ordinary shift and withdrawal retain history")
 choose(sim,1)
 serve(sim,1,"Sam","reply")
 check(Book.last(sim.s).shift==4 and Book.sales(sim.s,1)==1 and Book.perfect(sim.s,1)==0,"ordinary shift advances reception serial")
 sim.sleep_at(3)
 choose(sim,2)
 serve(sim,2,"Dev","both")
 sim.sleep_at(3)
 choose(sim,3)
 serve(sim,3,"Lena","")
 for i in 4:
  check(Book.sales(sim.s,i)==[2,1,1,1][i] and Book.perfect(sim.s,i)==[1,0,0,1][i],"independent recipe totals")

func damaged():
 var sim=employee()
 research(sim)
 choose(sim,0)
 serve(sim,0,"Sam","")
 var state=sim.snapshot
 for bad in [{"index":1},{"index":-1},{"index":0.5},{"day":0},{"day":3},{"start":-1},{"start":1},
             {"sold":0},{"sold":2},{"sold":3},{"sales":[]},{"sales":[1,1,0,0]},{"sales":[0.5,0,0,0]},
             {"perfect":[0,0,0,0]},{"perfect":[2,0,0,0]},{"perfect":[1,true,0,0]},{"last":{}},{"last":null}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].merge(bad,true)
  check(not Book.valid(corrupt) and not sim.valid(corrupt),"invalid menu "+str(bad))
 for bad in [{"day":1},{"index":1},{"index":-1},{"shift":0},{"shift":2},{"guest":"Lena"},
             {"guest":"Kim"},{"issue":"both"},{"issue":"unknown"}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].last.merge(bad,true)
  check(not Book.valid(corrupt),"invalid receipt "+str(bad))
 for field in state.extensions[Book.KEY]:
  var missing=state.duplicate(true)
  missing.extensions[Book.KEY].erase(field)
  check(not Book.valid(missing),"missing "+field)
 for field in Book.last(state):
  var missing=state.duplicate(true)
  missing.extensions[Book.KEY].last.erase(field)
  check(not Book.valid(missing),"missing receipt "+field)
 for key in [Coach.KEY,Paths.KEY,"life_path"]:
  var orphan=state.duplicate(true)
  orphan.extensions.erase(key)
  check(not Book.valid(orphan),"missing supporting history "+key)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 compatibility()
 orders()
 damaged()
 print("Cafe special book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
