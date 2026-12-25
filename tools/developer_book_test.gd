extends SceneTree

# --headless --audio-driver Dummy -s tools/developer_book_test.gd -- --smoke
# Life.new(false) keeps each career in memory. Only the JSON codec is used.
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/developer_coaching.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Kai=preload("res://scripts/features/cashier_coaching.gd")
const JOB="developer"
const STEPS=["brief","change","edit","review","report"]
const ROSA=10
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL developer book ",label)

func employee():
 var sim=Life.new(false)
 sim.choose_start("solo")
 check(not Book.can_assess(sim),"interview required")
 check(sim.hire(JOB) and Book.can_assess(sim),"new hire may assess")
 return sim

func shift(sim,exam=false,issues=[],help=[false,false,false]):
 var ticket=int(sim.careers.record(JOB).shifts)%8
 var correct=3
 for step in ["brief","edit","report"]:
  if step in issues:correct-=1
 var hook=Book.finish.bind(ticket,issues,help,exam)
 return sim.careers.finish(sim,JOB,correct,3,hook)

func progression():
 var sim=employee()
 var c=sim.careers
 var scores=[3,5,8,10,12,13,16,18,20]
 var ranks=[1,1,2,2,2,2,3,3,3]
 var start=Learning.count_all(sim.s)
 for i in scores.size():
  if sim.s.shift==2:
   var before=sim.s.duplicate(true)
   check(shift(sim).is_empty() and sim.s==before,"third shift leaves ticket and pay unchanged")
   check(sim.sleep_at(3),"new work day")
  var exam=i in [0,2,6]
  check(Book.can_assess(sim)==exam,"eligibility before shift "+str(i+1))
  var cash=sim.s.cash
  var bond=sim.greet(ROSA)
  var correct=2 if i==5 else 3
  var wage=c.base(JOB)+3*correct
  var pay=shift(sim,exam,["edit"] if i==5 else [])
  check(pay.wage==wage and sim.s.cash==cash+wage,"pre-promotion rate")
  check(pay.promoted==exam and pay.level==ranks[i],"promotion included on receipt")
  # At shift seven the assessment and the recovery coincide. Grant only one bonus.
  var extra=1 if exam else 0
  check(pay.coaching.bond==extra and sim.greet(ROSA)==bond+correct+extra,"single extra friendship point")
  check(pay.coaching.fresh==(3 if i<8 else 0) and Learning.count_all(sim.s)==start+3*mini(i+1,8),"24 expressions without duplicates")
  check(pay.coaching.has("review")==(i==5),"review only after an error")
  var state=JSON.parse_string(JSON.stringify(sim.s))
  check(sim.valid(state) and Book.valid(state,c.LEVELS),"valid JSON after shift "+str(i+1))
  sim.s.extensions=state.extensions
  var r=Book.read(sim.s)
  check(r.day==sim.s.day and r.shifts==i+1 and r.ticket==i%8,"ticket rotation survives reload")
  check(r.exam==exam and Book.passed(r)==exam and r.passes==ranks[i],"last assessment and passes")
  check(Book.independent(r)==(i!=5) and Book.recommend(r) in STEPS,"feedback after reload")
  var pair=Book.practice(r)
  check(pair.size()==2 and not pair[0].is_empty() and not pair[1].is_empty(),"bilingual practice")
  var job=c.record(JOB)
  check(job.points==job.shifts+job.perfect and job.points+r.passes==scores[i],"separate ordinary points and merits")
  check(c.score(JOB)==scores[i] and c.level(JOB)==ranks[i] and c.base(JOB)==54+[0,12,28,55][ranks[i]],"restored rank and salary")
 check(not Book.can_assess(sim) and c.base(JOB)==109,"maximum rank")

func missed():
 # Errors, assisted step, paid answers, newly learned lines, recommended step.
 for row in [[["brief"],-1,2,3,"brief"],[["change"],-1,3,2,"change"],
             [["edit"],-1,2,3,"edit"],[["review"],-1,3,2,"review"],
             [["report"],-1,2,2,"report"],[[],0,3,2,"change"],
             [[],1,3,3,"edit"],[[],2,3,2,"review"],
             [["report"],0,2,1,"report"],[["brief","edit"],-1,1,3,"brief"],
             [STEPS,-1,0,0,"brief"]]:
  var sim=employee()
  var help=[row[1]==0,row[1]==1,row[1]==2]
  var start=Learning.count_all(sim.s)
  var pay=shift(sim,true,row[0],help)
  var r=Book.read(sim.s)
  check(r.exam and r.issues==row[0] and r.help==help and r.passes==0,"store help and mistakes")
  check(not Book.independent(r) and not Book.passed(r) and Book.recommend(r)==row[4],"prioritize mistakes over help")
  check(pay.correct==row[2] and pay.wage==54+3*row[2],"only brief, edit and report affect wages")
  check(pay.coaching.bond==0 and pay.coaching.has("review")==(not row[0].is_empty()),"help alone does not trigger a review")
  check(pay.coaching.fresh==row[3] and Learning.count_all(sim.s)==start+row[3],"per-stage learning credit")
  if not r.issues.is_empty():
   check(pay.coaching.review.options[0]==Book.practice(r),"review practices the failed step")
  for step in ["change","review","report"]:
   var assisted=(step=="change" and help[0]) or (step=="review" and help[2])
   var expected=step not in row[0] and not assisted
   var pair=Book.Lines.question(0,step).answers[0]
   var id=Learning.lookup(sim,pair[0])
   if id=="":id="developer-ticket-0-"+step
   check(Learning.has(sim.s,id)==expected,"independent English credit for "+step)
  check(sim.careers.score(JOB)==(2 if row[2]==3 else 1) and Book.can_assess(sim) and sim.valid(sim.s),"retry before regular promotion")
  var bond=sim.greet(ROSA)
  var next=shift(sim)
  check(next.promoted and Book.read(sim.s).passes==0 and next.wage==63,"ordinary promotion after a missed exam")
  check(next.coaching.bond==1 and sim.greet(ROSA)==bond+4,"independent recovery earns one bonus")

func compatibility():
 var family=Life.new(false)
 family.hire(JOB)
 check(not Book.can_assess(family) and family.valid(family.s),"legacy family slot")
 var sim=employee()
 var c=sim.careers
 c.finish(sim,JOB,3,3)
 var old=sim.s.duplicate(true)
 check(Book.read(sim.s).is_empty() and sim.valid(sim.s),"old career without coaching")
 check(c.score(JOB)==2 and Book.can_assess(sim) and sim.s==old,"no read-time migration or bonus")
 check(shift(sim,true).promoted and c.score(JOB)==5 and sim.valid(sim.s),"continue legacy career")
 var rosa=Book.read(sim.s).duplicate(true)
 check(rosa.shifts==1 and rosa.ticket==1,"ticket follows all career shifts, including legacy shifts")
 sim.sleep_at(3)
 sim.hire("cashier")
 check(c.score("cashier")==0 and Kai.can_assess(sim),"no developer credit transferred")
 var hook=Kai.finish.bind([[],[],[]],[false,false,false],3)
 c.finish(sim,"cashier",3,3,hook)
 var kai=Kai.read(sim.s).duplicate(true)
 check(c.score("cashier")==3 and c.score(JOB)==5 and Book.read(sim.s)==rosa,"cashier preserves developer record")
 check(shift(sim,true).promoted and c.score(JOB)==8 and Book.read(sim.s).ticket==2,"second developer promotion")
 check(Kai.read(sim.s)==kai and c.score("cashier")==3 and sim.valid(sim.s),"developer preserves cashier record")
 var blocked=employee()
 blocked.s.energy=17
 var before=blocked.s.duplicate(true)
 check(shift(blocked,true).is_empty() and blocked.s==before,"no progress when payroll refuses a shift")

func damaged():
 var sim=employee()
 # A missed assessment keeps pass-count validation from masking malformed data.
 shift(sim,true,["edit"])
 var state=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(state),"control snapshot")
 var orphan=state.duplicate(true)
 orphan.extensions.careers.erase(JOB)
 check(not sim.valid(orphan),"coaching without a developer career")
 for bad in [{"day":0},{"day":2},{"shifts":0},{"shifts":2},{"shifts":1.5},
             {"passes":-1},{"passes":1},{"passes":4},{"passes":0.5},{"exam":1},
             {"ticket":-1},{"ticket":8},{"ticket":1},{"ticket":0.5},
             {"issues":["unknown"]},{"issues":["edit","edit"]},{"issues":[0]},{"issues":"brief"},
             {"help":[false,false]},{"help":[true,false,true,true]},{"help":[0,false,false]},{"help":null}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions.developer_coaching.merge(bad,true)
  check(not sim.valid(corrupt) and not Book.valid(corrupt,sim.careers.LEVELS),"invalid record "+str(bad))
 for key in ["day","shifts","passes","exam","ticket","issues","help"]:
  var missing=state.duplicate(true)
  missing.extensions.developer_coaching.erase(key)
  check(not sim.valid(missing),"missing "+key)
 state.extensions.careers.developer={"shifts":1,"perfect":1,"points":2}
 state.extensions.developer_coaching.issues=[]
 check(not sim.valid(state),"passing assessment requires a merit")
 state.extensions.careers.developer={"shifts":2,"perfect":2,"points":4}
 state.extensions.developer_coaching.merge({"ticket":1,"shifts":2,"passes":2},true)
 check(not sim.valid(state),"two merits need at least eight points")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 progression()
 missed()
 compatibility()
 damaged()
 print("Developer book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
