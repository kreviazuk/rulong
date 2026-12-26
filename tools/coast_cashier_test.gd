extends "res://tools/first_day_test.gd"

const Book=preload("res://scripts/features/cashier_coaching.gd")
const Lines=preload("res://scripts/features/cashier_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const C="screen/shift.cashier/"
const B="screen/jobs/"
const P="screen/payslip/"
const R="screen/cashier_report/"
var board
var till

func capture(label):
 if not visual:return
 await frame()
 await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png("res://output/cashier_coaching/"+label+".png")==OK,"capture "+label)

func setup():
 launch()
 g.s.pace=false
 if visual:await frame()
 g.enter(2)
 board=g.venues.screens.jobs.run.get_object()
 till=board.workers.cashier
 check(g.venues.market.adjust(g,"apple",1)=="","shopper cart prepared")

func catalog():
 var seen={}
 var cases=Lines.COMPLAINTS.values()
 for group in Lines.EXAM:cases.append_array(group)
 check(cases.size()==11 and Lines.COMPLAINTS.keys().all(func(k):return Book.LABELS.has(k)),"five issues and six exam cases")
 for item in cases:
  check(item.answers.size()==3 and not item.ask.is_empty() and not item.tip.is_empty(),"complete case")
  var key=Learning.canonical(item.answers[0][0])
  check(not seen.has(key) and Learning.lookup(g.sim,item.answers[0][0])=="","no collisions or secondary payroll save for "+key)
  seen[key]=true

func interview():
 if not (await tap("market_job")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs" and not g.sim.careers.hired("cashier"),"interview cannot be skipped"):return false
 if not (await tap(B+"go")):return false
 for n in 3:
  if not (await tap("answer:"+str(g.options.find(3)))) or not (await tap("next")):return false
 if not (await tap("resultback")):return false
 check(g.page=="screen/jobs" and Book.can_assess(g.sim),"hired at market")
 if not (await tap(B+"journal")) or not (await tap("back")):return false
 return check(Book.read(g.s).is_empty(),"old save not migrated on view")

func question(code,miss=false):
 var a=till.coach
 if not check(a.kind==code and not a.question.is_empty(),"open "+code):return false
 var snapshot=g.s.duplicate(true)
 var cash=till.notes.duplicate()
 var items=till.scanned.duplicate()
 g.activate(C+"next")
 g.activate(C+"charge")
 g.activate(C+"continue")
 if not (await tap(C+"listen")):return false
 if code=="missing":
  if not (await tap(C+"audio")):return false
  check(till.audio_only and not till.translated,"listen to complaint without subtitles")
  if not (await tap(C+"audio")):return false
  check(not till.audio_only,"restore question text without leaving the complaint")
 if not till.translated and not (await tap(C+"zh")):return false
 if code in ["missing","short","coupon","exam"]:await capture(code)
 if miss:
  if not (await tap(C+"reply:"+str(a.options.find(1)))):return false
  check(not a.answered and a.wrong>=0,"feedback before retry")
 if not (await tap(C+"reply:"+str(a.options.find(0)))):return false
 if not (await tap(C+"repeat")):return false
 check(a.answered and g.s==snapshot and till.scanned==items and till.notes==cash,"spoken reply never changes till or save")
 return await tap(C+"continue")

func scan(item):
 return await tap(C+"scan:"+str(till.items.find(item)))

func customer(n,scenario):
 if not check(till.guest==n and till.stage=="scan","new basket"):return false
 var assessment=till.coach.exam>=0
 if assessment and n==0:
  if not (await tap(C+"help")):return false
  check(till.coach.checking_help and not till.coach.help.has(true),"first tap protected")
  if scenario=="assisted":
   if not (await tap(C+"ask")):return false
   check(till.coach.help[n],"accepted help")
  else:
   if not (await tap("back")):return false
   check(not till.coach.help.has(true) and till.stage=="scan","keep eligibility")
 if scenario=="repair":
  if not (await scan(till.order[0])) or not (await tap(C+"confirm")):return false
  if not (await question("missing",true)):return false
  if not (await tap(C+"confirm")):return false
  check(till.coach.question.is_empty() and till.coach.issues[n]==["missing"],"same mistake not asked twice")
  for item in till.order.slice(1):
   if not (await scan(item)):return false
  var extra=till.items.filter(func(id):return id not in till.order)[0]
  if not (await scan(extra)) or not (await tap(C+"confirm")) or not (await question("extra")):return false
  if not (await scan(extra)):return false
 else:
  for item in till.order:
   if not (await scan(item)):return false
 if not (await tap(C+"confirm")) or not check(till.stage=="pay","valid receipt"):return false
 if till.coupon:
  if scenario=="coupon":
   if not (await tap(C+"charge")) or not (await question("coupon")):return false
  if not (await tap(C+"coupon")):return false
 elif scenario=="coupon":return check(false,"expected a coupon")
 if scenario=="money":
  if not (await tap(C+"charge")) or not (await question("short")):return false
 var left=till.tender-till.due()
 for note in [10,5,2,1]:
  for k in left/note:
   if not (await tap(C+"note:"+str(note))):return false
  left%=note
 if scenario=="money":
  if not (await tap(C+"note:1")) or not (await tap(C+"charge")) or not (await question("over")):return false
  if not (await tap(C+"help")):return false
  check(till.problem.is_empty() and "Return $1" in till.coach.hint(till),"Kai replaces the error with a live hint")
  await capture("help")
  if not (await tap(C+"undo")):return false
  check(till.coach.help[n] and "Exact change" in till.coach.hint(till),"current cash hint")
 if not (await tap(C+"charge")) or not (await tap(C+"next")):return false
 if assessment:return await question("exam",scenario=="assisted")
 return true

func complete(assess,scenarios,score,good):
 var before=g.s.cash
 var wage=g.sim.careers.base("cashier")+3*good
 var prior=g.sim.careers.record("cashier").shifts
 if not (await tap(B+("assess" if assess else "go"))):return false
 if assess and not (await tap(C+"start")):return false
 for n in 3:
  if not (await customer(n,scenarios[n])):return false
 if not check(g.page=="screen/payslip" and board.receipt.correct==good,"paid once"):return false
 check(g.s.cash==before+wage and g.sim.careers.score("cashier")==score,"wages and score")
 var r=Book.read(g.s)
 check(g.sim.valid(g.s) and g.venues.market.cart=={"apple":1},"valid life and isolated basket")
 var snapshot=g.s.duplicate(true)
 g.activate(C+"continue")
 g.activate(C+"next")
 board.finish(g,3,3,"cashier",board.contract)
 check(g.s==snapshot and g.sim.careers.record("cashier").shifts==prior+1,"stale settlement ignored")
 var disk=Life.new(true,slot,true)
 return check(disk.source=="primary" and disk.s.cash==g.s.cash and Book.read(disk.s)==JSON.parse_string(JSON.stringify(r)) and disk.careers.score("cashier")==score,"restore primary slot")

func play_checkouts():
 if not (await interview()):return false
 await capture("jobs")
 if not (await tap(B+"assess")):return false
 await capture("brief")
 var cash=g.s.cash
 if not (await tap(C+"start")) or not (await customer(0,"clean")) or not (await tap("back")):return false
 check(Book.read(g.s).is_empty() and g.s.cash==cash and g.s.shift==0,"cancel a partially answered assessment")
 var clean=["clean","clean","clean"]
 if not (await complete(true,clean,3,3)):return false
 await capture("passed")
 if not (await tap(P+"listen")):return false
 check(board.receipt.promoted and board.receipt.coaching.fresh==3 and Book.passed(Book.read(g.s)),"promotion from the exam point")
 if not (await tap(P+"report")) or not (await tap("back")) or not (await tap("back")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs","no further exam until near promotion"):return false
 if not (await complete(false,["repair","money","clean"],4,1)):return false
 var r=Book.read(g.s)
 check(r.issues==[["missing","extra"],["short","over"],[]] and r.help==[false,true,false],"four repairs and one assist")
 check(g.s.extensions.social.inbox.front().en==Book.QUESTIONS.missing,"contextual feedback from Kai")
 if not (await tap(P+"report")):return false
 await capture("report")
 if not (await tap(R+"listen:0")) or not (await tap("back")) or not (await tap("back")):return false
 if not (await tap(B+"go")):return false
 check(g.page=="screen/jobs" and g.s.shift==2,"two-shift cap")
 g.sim.sleep_at(3)
 await unload()
 await setup()
 if not (await tap("market_job")) or not (await tap(B+"journal")) or not (await tap("back")):return false
 check(Book.read(g.s).day==1 and g.s.day==2,"Kai remembers through next day")
 if not (await complete(false,clean,6,3)):return false
 check(board.receipt.coaching.bond==1,"independent recovery")
 if not (await tap("back")) or not (await complete(true,["assisted","clean","clean"],8,3)):return false
 var latest=Book.read(g.s)
 check(not Book.passed(latest) and latest.exam==2 and latest.passes==1 and board.receipt.promoted,"normal promotion despite exam retry")
 if not (await tap("back")):return false
 g.sim.sleep_at(3)
 if not (await complete(false,["coupon","clean","clean"],9,2)):return false
 return check(Book.first_issue(Book.read(g.s))=="coupon","mandatory coupon applied after complaint")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/cashier_coaching"))
 await setup()
 catalog()
 check(await play_checkouts(),"three game days")
 await unload()
 till=null
 board=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Fresh Market coaching: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
