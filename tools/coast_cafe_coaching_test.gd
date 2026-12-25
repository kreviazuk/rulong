extends "res://tools/first_day_test.gd"

# Reuse the first-day harness for real touch targets and disposable life slots.
const Coach=preload("res://scripts/features/cafe_coaching.gd")
const C="screen/cafe_shift/"
const J="screen/cafe_journal/"
const B="screen/jobs/"
var shift

func capture(label):
 if not visual:return
 await frame()
 await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png("res://output/coaching/"+label+".png")==OK,"save "+label)

func setup_shift():
 launch()
 g.s.pace=false
 # Present each new coast viewport once before switching to the interior.
 if visual:await frame()
 g.enter(0)
 shift=g.venues.cafe_shift

func catalog():
 var sim=Life.new(false)
 sim.choose_start("solo")
 check(sim.valid(sim.s) and Coach.read(sim.s).is_empty() and not sim.s.extensions.has(Coach.KEY),"no migration on read")
 var unique={}
 for i in 3:
  for ticket in shift.CASES[i]:
   var name=ticket.guest
   check(g.FONT.get_multiline_string_size(ticket.en,HORIZONTAL_ALIGNMENT_LEFT,449,17).y<=2*g.FONT.get_height(17)+1,"journal fits two lines for "+name)
   check(name in Coach.GUESTS[i] and Coach.Lines.LESSONS.has(name),"lesson for "+name)
   var lesson=Coach.Lines.LESSONS[name]
   check(lesson.answers.size()==3 and lesson.ask!=ticket.en and not lesson.tip.is_empty(),"new case "+name)
   var key=Coach.Learning.canonical(lesson.answers[0][0])
   check(not unique.has(key) and Coach.Learning.lookup(sim,lesson.answers[0][0])=="","unique phrase "+name)
   unique[key]=true
   for pair in lesson.answers:
    check(pair.size()==2 and not pair[0].is_empty() and not pair[1].is_empty(),"bilingual "+name)
 check(unique.size()==9 and Coach.Lines.LESSONS.size()==9,"all nine tickets")
 var history={"day":1,"shifts":1,"guests":["Sam","Kim","Iris"],"issues":["","tray",""],"hits":[1,0,1],"together":0}
 sim.hire()
 sim.shift(2,3)
 check(not sim.s.extensions.has(Coach.KEY),"latte shifts never record fictitious tickets")
 sim.s.extensions[Coach.KEY]=history
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))) and Coach.recommend(history)==1,"valid JSON and priority")
 for bad in [{"shifts":0},{"shifts":1.5},{"day":2},{"hits":[1,1,1]},{"hits":[1,-1,1]},
             {"issues":["bad","",""]},{"issues":[{}]},{"guests":["Sam","Sam","Iris"]},
             {"guests":["Sam",2,"Iris"]},{"together":1},{"hits":null}]:
  var broken=sim.s.duplicate(true)
  broken.extensions[Coach.KEY].merge(bad,true)
  check(not sim.valid(broken),"reject "+str(bad))
 var alt={"issues":["","",""],"hits":[3,2,4],"shifts":4}
 check(Coach.recommend(alt)==1,"weakest skill after a clean shift")
 alt.issues[2]="reply"
 check(Coach.recommend(alt)==2,"recent repair first")
 repeated_training()

func repeated_training():
 var sim=Life.new(false)
 sim.choose_start("solo")
 sim.hire()
 for n in 4:
  if sim.s.shift==2:sim.sleep_at(3)
  var tickets=[]
  for group in Coach.GUESTS:tickets.append({"guest":group[n%2],"issue":""})
  var hook=Coach.finish.bind(tickets,-1 if n%2==0 else 0)
  var receipt=sim.careers.finish(sim,"barista",3,3,hook)
  check(receipt.coaching.fresh==(n==1) and sim.valid(sim.s),"credit the same phrase once")
 check(Coach.read(sim.s).together==2 and Coach.Learning.count_all(sim.s)==1,"two applications, one expression")

func serve_three(errors,blocked=false,start_at=0):
 var prior=Coach.read(g.s)
 for n in range(start_at,3):
  if not check(shift.number==n and shift.step=="reply","new guest"):return false
  if not prior.is_empty():check(shift.row.guest!=prior.guests[n],"apply to a different guest")
  if errors[n] in ["reply","both"]:
   if not (await tap(C+"say:"+str(shift.choices.find(1)))):return false
   check(shift.step=="reply" and shift.issue=="reply","incorrect reply")
  if not (await tap(C+"say:"+str(shift.choices.find(0)))):return false
  for j in 2:
   if not (await tap(C+"item:"+str(shift.goods.find(shift.row.goal[j])))):return false
  if errors[n] in ["tray","both"]:
   var different=(shift.goods.find(shift.row.goal[0])+1)%3
   if not (await tap(C+"item:"+str(different))) or not (await tap(C+"serve")):return false
   check(shift.step=="tray" and shift.issue==errors[n],"wrong item, retry once")
   if not (await tap(C+"item:"+str(shift.goods.find(shift.row.goal[0])))):return false
  if blocked and n==2:g.s.energy=17
  if not (await tap(C+"serve")):return false
  if n<2 and not (await tap(C+"next")):return false
 if blocked:return check(shift.receipt.is_empty() and shift.step=="","payroll declined")
 if not check(shift.step=="paid" and not shift.receipt.is_empty(),"single payment"):return false
 var r=Coach.read(g.s)
 check(r.issues==errors and g.sim.valid(g.s),"live valid record")
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and disk.s.cash==g.s.cash,"reload wages from primary slot")
 check(Coach.read(disk.s)==JSON.parse_string(JSON.stringify(r)),"reload all ticket and skill fields")
 var snapshot=g.s.duplicate(true)
 for op in ["serve","next","try:0","begin","item:1"]:g.activate(C+op)
 return check(snapshot==g.s,"late commands cannot double pay")

func journal(source):
 if not (await tap(source+"journal")):return false
 var snapshot=g.s.duplicate(true)
 for i in 3:
  if not (await tap(J+"view:"+str(i))):return false
  check(shift.journal_ticket(g).guest==Coach.read(g.s).guests[i],"ticket for skill")
  if not (await tap(J+"order")) or not (await tap(J+"listen")):return false
  if i==1:await capture("journal")
 if not (await tap("back")):return false
 return check(g.page+"/"==source and g.s==snapshot,"journal returns without rewards")

func training():
 var snapshot=g.s.duplicate(true)
 if not (await tap(C+"cn")) or not (await tap(C+"listen")):return false
 if not (await tap(C+"try:"+str(shift.choices.find(1)))):return false
 check(shift.trained<0 and shift.missed>=0 and shift.step=="practice","retry")
 if not (await tap(C+"try:"+str(shift.choices.find(0)))):return false
 if not (await tap(C+"repeat")):return false
 await capture("answer")
 return check(shift.trained==shift.skill and shift.step=="ready" and snapshot==g.s,"practice alone gives no reward")

func play_shifts():
 if not check(g.sim.hire() and g.cafe_free(),"employed at cafe"):return false
 if not (await tap("cafe_job")) or not (await serve_three(["reply","tray","both"])):return false
 var first=Coach.read(g.s).duplicate(true)
 check(first.hits==[0,0,0] and first.shifts==1 and first.together==0 and g.s.cash==545,"first shift with repairs")
 var message=g.s.extensions.social.inbox.front()
 check(message.sender=="Mia" and message.has("exercise") and first.guests[0] in message.en,"Mia's actual follow-up")
 if not (await journal(C)) or not (await tap(C+"done")):return false
 if not (await tap("cafe_job")):return false
 check(shift.skill==0 and shift.step=="practice","suggest the first repair")
 g.activate(C+"skill:2")
 check(shift.skill==0,"choice locked until promotion")
 if not (await training()) or not (await tap(C+"begin")) or not (await tap("back")):return false
 check(first==Coach.read(g.s) and g.s.shift==1 and g.s.cash==545,"abandoned shift")
 await unload()
 await setup_shift()
 if not check(g.sim.source=="primary" and Coach.read(g.s)==JSON.parse_string(JSON.stringify(first)),"relaunch"):return false
 if not (await tap("cafe_job")) or not (await training()) or not (await tap(C+"begin")):return false
 var bond=g.sim.greet(1)
 var learned=Coach.Learning.count_all(g.s)
 if not (await serve_three(["","",""])):return false
 var second=Coach.read(g.s).duplicate(true)
 check(second.hits==[1.0,1.0,1.0] and second.together==1 and g.sim.greet(1)==bond+4,"applied skill and Mia bond")
 check(Coach.Learning.count_all(g.s)==learned+1 and shift.receipt.coaching.fresh,"new expression")
 check(shift.receipt.promoted and g.sim.careers.level("barista")==1 and g.s.cash==599,"existing points and wages")
 await capture("pay")
 if not (await tap(C+"done")) or not (await tap("cafe_job")):return false
 check(g.cafe_free() and second==Coach.read(g.s),"no third shift")
 if not check(g.sim.sleep_at(3),"next day"):return false
 g.venues.screens.jobs.run.get_object().open_at(g,"barista")
 await capture("jobs")
 if not (await journal(B)) or not (await tap(B+"service")):return false
 if not (await tap(C+"skill:2")):return false
 check(shift.skill==2 and g.s.day==2,"choose specialty across days")
 await capture("practice")
 if not (await training()) or not (await tap(C+"begin")):return false
 if not (await serve_three(["","","tray"])):return false
 var third=Coach.read(g.s).duplicate(true)
 check(third.hits==[2.0,2.0,1.0] and third.together==1 and not shift.receipt.coaching.applied,"no training credit on repair")
 check(Coach.Learning.count_all(g.s)==learned+1 and shift.receipt.wage==63,"promoted wage independent of practice")
 if not (await tap(C+"done")) or not (await tap(B+"service")) or not (await tap(C+"begin")):return false
 check(shift.trained==-1,"optional practice")
 var energy=g.s.energy
 if not (await serve_three(["","",""],true)):return false
 check(third==Coach.read(g.s) and g.s.cash==662 and g.s.shift==1,"rejected payment leaves book unchanged")
 g.s.energy=energy
 if not (await tap(B+"service")) or not (await tap(C+"begin")) or not (await serve_three(["reply","",""])):return false
 var fourth=Coach.read(g.s)
 check(fourth.together==1 and g.s.cash==725,"normal shift after skip")
 var inbox=g.s.extensions.social.inbox
 var reviews=inbox.filter(func(item):return item.day==2 and item.has("exercise") and item.sender=="Mia")
 check(reviews.size()==2 and fourth.guests[0] in reviews[0].en and third.guests[2] in reviews[1].en,"distinct same-day feedback")
 var count=inbox.size()
 g.venues.emit_event(g,"shift_completed",shift.receipt)
 check(inbox.size()==count,"same receipt cannot send another note")
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/coaching"))
 await setup_shift()
 catalog()
 check(await play_shifts(),"two days of service")
 await unload()
 shift=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Cafe coaching: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
