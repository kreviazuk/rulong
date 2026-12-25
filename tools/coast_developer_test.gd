extends "res://tools/first_day_test.gd"

const Book=preload("res://scripts/features/developer_coaching.gd")
const C="screen/shift.developer/"
const B="screen/jobs/"
const P="screen/payslip/"
const R="screen/developer_report/"
const SHOTS="res://output/developer_coaching/"
var board
var worker

func capture(label):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(SHOTS+label+".png")==OK,"render "+label)

func setup():
 launch()
 g.s.pace=false
 if visual:await frame()
 g.enter(9)
 board=g.venues.screens.jobs.run.get_object()
 worker=board.workers.developer
 check(g.venues.visit.active() and g.room==9,"library interior")

func interview():
 await capture("library")
 if not (await tap("visit_job")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs" and board.selected=="developer" and not g.sim.careers.hired("developer"),"no skipping interview"):return false
 if not (await tap(B+"go")):return false
 for i in 3:
  if not (await tap("answer:"+str(g.options.find(3)))) or not (await tap("next")):return false
 if not (await tap("resultback")) or not (await tap(B+"journal")) or not (await tap("back")):return false
 return check(Book.can_assess(g.sim) and Book.read(g.s).is_empty(),"new hire without record")

func start(exam,wrong):
 if not (await tap(B+("assess" if exam else "go"))):return false
 if exam:
  if worker.index==0:await capture("brief")
  if not (await tap(C+"start")):return false
 if not check(worker.stage=="brief" and worker.ticket==Book.Lines.original(worker.index),"start with original ticket"):return false
 if wrong and not (await tap(C+"answer:"+str(worker.answers.find(3)))):return false
 if not (await tap(C+"answer:"+str(worker.answers.find(2)))) or not (await tap(C+"next")):return false
 return check(worker.stage=="change","receive revised requirement")

func shortcut(pad):
 if pad:
  var e=InputEventJoypadButton.new()
  e.pressed=true
  e.button_index=JOY_BUTTON_X
  g._input(e)
 else:
  var e=InputEventKey.new()
  e.pressed=true
  e.keycode=KEY_H
  g._input(e)

func answer(step,wrong):
 var a=worker.coach
 if not check(worker.stage==step and not a.answered and a.question==Book.Lines.question(worker.index,step),"prompt for "+step):return false
 if worker.index==0:
  if not worker.translated and not (await tap(C+"zh")):return false
  await capture(step)
  if not (await tap(C+"audio")) or not (await tap(C+"listen")) or not (await tap(C+"audio")):return false
  if not check(not worker.audio_only and not worker.translated,"leave audio only"):return false
  if not (await tap(C+"zh")):return false
 if wrong:
  if not (await tap(C+"reply:"+str(a.options.find(1)))):return false
  g.activate(C+"continue")
  check(not a.answered and worker.stage==step and step in a.issues,"must correct "+step)
 if not (await tap(C+"reply:"+str(a.options.find(0)))):return false
 if not check(a.answered and (a.wrong>=0)==wrong,"first attempt recorded at "+step):return false
 if worker.index==0:
  if not (await tap(C+"repeat")):return false
  if step=="change":await capture("confirmed")
 return await tap(C+"continue")

func edit(wrong):
 if not check(worker.stage=="edit" and worker.ticket==Book.Lines.revised(worker.index),"actual revised rule"):return false
 if worker.index==2:
  if not (await tap(C+"help")):return false
  check(worker.coach.help[1],"editor help")
 if wrong:
  if not (await tap(C+"run")):return false
  check(worker.tried and not worker.passed and not worker.clean and "edit" in worker.coach.issues,"wrong condition fails")
  if worker.index==4:await capture("retry")
 if not (await tap(C+"op:"+str(worker.SIGNS.find(worker.ticket.op)))):return false
 if not (await tap(C+"limit:"+str(worker.choices.find(int(worker.ticket.value))))):return false
 if not (await tap(C+"run")):return false
 var previous=worker.rows.filter(func(x):return x==worker.ticket.previous)
 if not check(worker.passed and previous.size()==1,"regression includes old cutoff once"):return false
 if worker.index==0:await capture("tested")
 if worker.index==7:await capture("baggage")
 var applied=worker.op
 g.activate(C+"op:"+str(applied^1))
 check(worker.op==applied,"cannot alter an approved patch")
 return await tap(C+"run")

func finish_ticket(id,exam,issues,points):
 var career=g.sim.careers
 var before=g.s.duplicate(true)
 var salary=career.base("developer")
 if not (await start(exam,"brief" in issues)):return false
 if not check(worker.index==id,"ticket follows number of shifts"):return false
 if id==2:
  if not (await tap(C+"help")):return false
  check(worker.coach.checking_help and not worker.coach.help[0],"warn before assistance")
  if not (await tap("back")):return false
  check(not worker.coach.checking_help and not worker.coach.help[0],"cancel assistance")
  shortcut(false)
  shortcut(true)
  check(worker.coach.help[0],"keyboard and gamepad assistance")
 if not (await answer("change","change" in issues)):return false
 if not (await edit("edit" in issues)):return false
 if id==2:
  if not (await tap(C+"help")):return false
  check(worker.coach.help==[true,true,true] and not worker.coach.checking_help,"one warning per assessment")
  await capture("help")
 if not (await answer("review","review" in issues)):return false
 if not check(g.s==before and worker.stage=="report","no pay or writing before release"):return false
 if not (await answer("report","report" in issues)):return false
 if not check(g.page=="screen/payslip" and worker.coach==null and worker.callback.is_null(),"one settlement"):return false
 var r=Book.read(g.s)
 var paid=3
 for step in ["brief","edit","report"]:
  if step in issues:paid-=1
 check(g.s.cash==before.cash+salary+3*paid and g.s.time==before.time+180 and g.s.shift==before.shift+1,"wages and time")
 check(r.ticket==id and r.issues==issues and r.exam==exam and career.score("developer")==points,"record and points "+str(id))
 check(Book.passed(r)==(exam and id!=2) and r.passes==(2 if id==7 else 1),"independent assessment")
 if id==0:
  check(board.receipt.coaching.fresh==3 and board.receipt.promoted,"three new phrases and promotion")
  await capture("paid")
 if id==1:
  check(g.s.extensions.social.inbox.front().en==Book.followup(r).ask[0],"Rosa review even with full pay")
 if id==2:check(r.help==[true,true,true] and board.receipt.coaching.fresh==1,"assisted phrases excluded")
 if id in [3,6]:check(board.receipt.coaching.bond==1,"reward for improvement")
 var saved=g.s.duplicate(true)
 g.activate(C+"continue")
 board.finish(g,3,3,"developer",board.contract)
 check(saved==g.s and g.sim.valid(g.s),"cannot collect twice")
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and Book.read(disk.s)==JSON.parse_string(JSON.stringify(r)) and disk.careers.score("developer")==points,"verified saved record")
 if id in [0,2]:
  if not (await tap(P+"listen")) or not (await tap(P+"report")):return false
  await capture("journal" if id==0 else "assisted")
  for op in ["original","revised","listen"]:
   if not (await tap(R+op)):return false
  if not (await tap("back")):return false
  check(saved==g.s,"report is read only")
 return await tap(P+"site" if id==7 else "back")

func play_developer():
 if not (await interview()):return false
 var before=g.s.duplicate(true)
 if not (await start(true,false)) or not (await answer("change",false)) or not (await edit(false)):return false
 if not (await tap("back")):return false
 check(g.page=="screen/jobs" and g.s==before and worker.coach==null and worker.callback.is_null(),"cancel after tests without writing")
 var errors=[[],["change"],["review"],[],["edit"],["brief","report"],[],[]]
 var scores=[3,5,7,9,10,11,13,16]
 for i in 8:
  if i>0 and i%2==0:
   g.activate(B+"go")
   check(g.page=="screen/jobs" and g.s.shift==2,"daily limit")
   g.sim.sleep_at(3)
   g.venues.emit_event(g,"day_started",{"day":g.s.day})
   if i==2:
    await unload()
    await setup()
    if not (await tap("visit_job")) or not (await tap(B+"journal")) or not (await tap("back")):return false
    check(Book.read(g.s).ticket==1 and g.s.day==2,"resume across days")
  if i==1:
   g.activate(B+"assess")
   check(g.page=="screen/jobs","ineligible assessment blocked")
  if not (await finish_ticket(i,i in [0,2,7],errors[i],scores[i])):return false
 return check(g.visit_free() and g.room==9 and g.s.day==4 and not Book.can_assess(g.sim),"four days and back to library")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 await setup()
 check(await play_developer(),"all eight tickets at the library")
 await unload()
 worker=null
 board=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Public Library coaching: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
