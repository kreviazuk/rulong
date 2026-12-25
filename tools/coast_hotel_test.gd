extends "res://tools/first_day_test.gd"

const Book=preload("res://scripts/features/hotel_coaching.gd")
const Lines=preload("res://scripts/features/hotel_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const C="screen/shift.hotel/"
const B="screen/jobs/"
const P="screen/payslip/"
const R="screen/hotel_report/"
const SHOTS="res://output/hotel_coaching/"
var board
var desk

func capture(label):
 if not visual:return
 for n in 12:g._process(.04)
 await frame()
 await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(SHOTS+label+".png")==OK,"capture "+label)

func setup():
 launch()
 g.s.pace=false
 if visual:await frame()
 g.enter(3)
 board=g.venues.screens.jobs.run.get_object()
 desk=board.workers.hotel
 check(g.venues.visit.active(),"inside Harbor Inn")

func catalog():
 var seen={}
 for group in Book.GROUPS:
  for code in group:
   var item=Lines.CASES[code]
   check(item.answers.size()==3 and not item.ask.is_empty() and not item.cn.is_empty() and not item.tip.is_empty(),"complete "+code)
   var key=Learning.canonical(item.answers[0][0])
   check(not seen.has(key) and Learning.lookup(g.sim,item.answers[0][0])=="","new phrase "+code)
   seen[key]=true
 check(seen.size()==9,"nine guest situations")

func interview():
 await capture("lobby")
 if not (await tap("visit_job")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs" and board.selected=="hotel" and not g.sim.careers.hired("hotel"),"cannot skip interview"):return false
 if not (await tap(B+"go")):return false
 for n in 3:
  if not (await tap("answer:"+str(g.options.find(3)))) or not (await tap("next")):return false
 if not (await tap("resultback")):return false
 check(g.page=="screen/jobs" and Book.can_assess(g.sim),"new hire")
 if not (await tap(B+"journal")) or not (await tap("back")):return false
 return check(Book.read(g.s).is_empty(),"no synthetic record")

func respond(i,retry):
 var a=desk.coach
 if not check(desk.guest==i and desk.stage=="book" and a.cases[i] in Book.GROUPS[i] and not a.question.is_empty(),"prompt for "+str(i)):return false
 var before=g.s.duplicate(true)
 var form=[desk.selected,desk.nights,desk.keys,desk.breakfast]
 g.activate(C+"checkin")
 g.activate(C+"next")
 g.activate(C+"continue")
 g.activate(C+"room:0")
 if not (await tap(C+"listen")):return false
 if i==0:
  if not (await tap(C+"audio")):return false
  check(desk.audio_only and not desk.translated,"listening mode")
  if not (await tap(C+"audio")):return false
 if not desk.translated and not (await tap(C+"zh")):return false
 if g.s.shift==0 and g.s.day==1 and i>0:await capture("change" if i==1 else "complaint")
 if retry:
  if not (await tap(C+"reply:"+str(a.options.find(1)))):return false
  check(not a.answered and a.wrong>=0,"second attempt available")
 if not (await tap(C+"reply:"+str(a.options.find(0)))) or not (await tap(C+"repeat")):return false
 check(a.answered and g.s==before and [desk.selected,desk.nights,desk.keys,desk.breakfast]==form,"question does not change the room or save")
 return await tap(C+"continue")

func guest(i,scenario):
 if not (await respond(i,scenario in ["retry","both"])):return false
 var a=desk.coach
 var target=desk.best_room()
 var old=a.original.duplicate(true)
 if i==1:
  check(a.source==desk.selected and old.nights==desk.nights,"reservation already filled in")
  if a.cases[i]=="extend":
   check(old.nights+1==desk.wanted.nights and target==a.source,"one extra night")
  else:check(old.bed!=desk.wanted.bed and old.view==desk.wanted.view and target!=a.source,"only change bed")
 if i==2:
  g.activate(C+"room:"+str(a.source))
  check(desk.selected==-1 and desk.rooms[a.source].occupied,"cannot issue original room")
  check(old.rate==desk.rooms[target].rate and old.bed==desk.wanted.bed and old.view==desk.wanted.view,"same rate and type")
  if g.s.day==1 and g.s.shift==0:await capture("move")
 if scenario=="both":
  if not (await tap(C+"checkin")):return false
  check(desk.stage=="book" and not desk.clean and a.issues[i]=="both","must fix form after language retry")
 if a.exam and i==0 or scenario=="assist":
  if not (await tap(C+"help")):return false
  if a.exam:
   check(a.checking_help and not a.help.has(true),"protect eligibility")
   if scenario=="assist":
    if not (await tap(C+"ask")):return false
   else:
    if not (await tap("back")):return false
  check(a.help[i]==(scenario=="assist"),"help confirmed or canceled")
 if not (await tap(C+"room:"+str(target))):return false
 for n in desk.wanted.nights-desk.nights:
  if not (await tap(C+"night+")):return false
 if desk.keys!=desk.wanted.keys and not (await tap(C+"key+")):return false
 if desk.breakfast!=desk.wanted.breakfast and not (await tap(C+"meal")):return false
 if not (await tap(C+"checkin")):return false
 if not check(desk.stage=="review" and desk.selected==target and old==a.original,"issue key without mutating original"):return false
 if i==2 and g.s.day==1 and g.s.shift==0:await capture("key")
 if not (await tap(C+"listen")):return false
 return await tap(C+"next")

func complete(exam,scenarios,score,correct):
 var cash=g.s.cash
 var rent=g.s.rent
 var wage=g.sim.careers.base("hotel")+3*correct
 var prior=Book.read(g.s)
 if not (await tap(B+("assess" if exam else "go"))):return false
 if exam and not (await tap(C+"start")):return false
 var cases=desk.coach.cases.duplicate()
 for i in 3:
  if not prior.is_empty():check(cases[i]!=prior.cases[i],"rotate guest situation")
  if not (await guest(i,scenarios[i])):return false
 if not check(g.page=="screen/payslip" and board.receipt.correct==correct,"full shift settled"):return false
 var r=Book.read(g.s)
 check(g.sim.valid(g.s) and g.s.rent==rent and g.s.cash==cash+wage and g.sim.careers.score("hotel")==score,"housing unaffected and wages correct")
 check(r.cases==cases and r.exam==exam,"record last shift")
 var snapshot=g.s.duplicate(true)
 g.activate(C+"next")
 board.finish(g,3,3,"hotel",board.contract)
 check(g.s==snapshot,"duplicate receipt rejected")
 var disk=Life.new(true,slot,true)
 return check(disk.source=="primary" and disk.s.cash==g.s.cash and Book.read(disk.s)==JSON.parse_string(JSON.stringify(r)) and disk.careers.score("hotel")==score,"primary save restored")

func play_desk():
 if not (await interview()):return false
 var before=g.s.duplicate(true)
 if not (await tap(B+"assess")):return false
 await capture("brief")
 if not (await tap(C+"start")) or not (await guest(0,"clean")) or not (await tap("back")):return false
 check(g.s==before and desk.coach==null and desk.finish.is_null(),"close incomplete shift without effects")
 var clean=["clean","clean","clean"]
 if not (await complete(true,clean,3,3)):return false
 check(board.receipt.promoted and board.receipt.coaching.fresh==3 and Book.passed(Book.read(g.s)),"first promotion")
 await capture("passed")
 if not (await tap(P+"listen")) or not (await tap(P+"report")) or not (await tap("back")) or not (await tap("back")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs","must be near promotion"):return false
 if not (await complete(false,["clean","both","assist"],4,2)):return false
 var r=Book.read(g.s)
 check(r.issues==["","both",""] and r.help==[false,false,true] and r.passes==1,"separate language and form errors")
 check(g.s.extensions.social.inbox.front().en==Book.followup(r).ask[0],"Olivia follow-up")
 if not (await tap(P+"report")):return false
 await capture("report")
 if not (await tap(R+"listen:1")) or not (await tap("back")) or not (await tap("back")):return false
 if not (await tap(B+"go")):return false
 check(g.page=="screen/jobs" and g.s.shift==2,"two shifts per day")
 g.sim.sleep_at(3)
 await unload()
 await setup()
 if not (await tap("visit_job")) or not (await tap(B+"journal")) or not (await tap("back")):return false
 check(Book.read(g.s).day==1 and g.s.day==2,"memory after overnight stay")
 if not (await complete(false,clean,6,3)):return false
 check(board.receipt.coaching.bond==1,"independent recovery")
 if not (await tap("back")) or not (await complete(true,["assist","clean","retry"],8,3)):return false
 r=Book.read(g.s)
 check(not Book.passed(r) and r.passes==1 and r.issues[2]=="reply" and board.receipt.promoted,"ordinary promotion despite missed exam")
 check(g.s.extensions.social.inbox.any(func(msg):return msg.en==Book.followup(r).ask[0]),"reply-only review")
 if not (await tap(P+"site")):return false
 return check(g.visit_free() and g.room==3,"return to the lobby")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 await setup()
 catalog()
 check(await play_desk(),"two days at the desk")
 await unload()
 desk=null
 board=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Harbor Inn coaching: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
