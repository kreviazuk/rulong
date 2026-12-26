extends "res://tools/first_day_test.gd"

const Book=preload("res://scripts/features/taxi_coaching.gd")
const Lines=preload("res://scripts/features/taxi_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Street=preload("res://scripts/features/taxi_street.gd")
const C="screen/shift.taxi/"
const B="screen/jobs/"
const P="screen/payslip/"
const R="screen/taxi_report/"
const SHOTS="res://output/taxi_coaching/"
var board
var cab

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
 g.enter(14)
 board=g.venues.screens.jobs.run.get_object()
 cab=board.workers.taxi
 check(g.venues.visit.active(),"station interior")

func catalog():
 var seen={}
 for kind in Book.KINDS:
  for item in Lines.CASES[kind]:
   check(item.answers.size()==3 and not item.ask.is_empty() and not item.cn.is_empty() and not item.tip.is_empty(),"complete prompt")
   var key=Learning.canonical(item.answers[0][0])
   check(not seen.has(key) and Learning.lookup(g.sim,item.answers[0][0])=="","unique taxi phrase "+key)
   seen[key]=true
 check(seen.size()==6,"two prompts per request")

func interview():
 await capture("station")
 if not (await tap("visit_job")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs" and board.selected=="taxi" and not g.sim.careers.hired("taxi"),"interview cannot be skipped"):return false
 if not (await tap(B+"go")):return false
 for i in 3:
  if not (await tap("answer:"+str(g.options.find(3)))) or not (await tap("next")):return false
 if not (await tap("resultback")):return false
 check(g.page=="screen/jobs" and Book.can_assess(g.sim),"new hire")
 if not (await tap(B+"journal")) or not (await tap("back")):return false
 return check(Book.read(g.s).is_empty(),"no automatic coaching record")

func drive():
 for n in 18:
  if cab._arrived():return true
  if not (await tap(C+"go")):return false
  cab.tick(g,.2)
  g.activate(C+"stop")
  if not check(cab._driving(),"no early dropoff"):return false
  cab.tick(g,2.)
 return check(false,"not at goal")

func keypress(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._input(e)

func pickup(bad=false):
 if not check(cab.stage=="pickup" and root.get_camera_3d()==cab.street.camera,"3D pickup"):return false
 if not (await drive()) or not (await tap(C+"stop")):return false
 if not check(cab.stage=="request","passenger waiting"):return false
 if bad and not (await tap(C+"pick"+str((cab.answer+1)%3))):return false
 if not (await tap(C+"pick"+str(cab.answer))):return false
 if not (await tap(C+"go")):return false
 cab.tick(g,.22)
 g.activate(C+"go")
 check(cab.stage=="dropoff" and cab.queued>=0,"allow queue while moving")
 cab.tick(g,2.)
 return check(cab.stage=="update" and cab.queued==-1 and cab.coach.trip.steps==1,"pause at the first junction before queued command")

func respond(mode):
 var a=cab.coach
 var t=a.trip
 var before=g.s.duplicate(true)
 var cell=cab.cell
 check("{" not in a.question.ask+a.question.cn and g.Life.ZH[t.stop] in a.question.cn,"spoken and displayed stop names")
 g.activate(C+"go")
 g.activate(C+"pick0")
 g.activate(C+"stop")
 g.activate(C+"continue")
 cab.tick(g,60.)
 check(cab.stage=="update" and cab.cell==cell and t.steps==1 and not a.answered,"no movement or timeout")
 if not (await tap(C+"listen")):return false
 if not (await tap(C+"audio")) or not check(cab.audio_only,"audio on") or not (await tap(C+"audio")):return false
 if not cab.translated and not (await tap(C+"zh")):return false
 if a.exam and not a.trips.any(func(item):return item.help):
  keypress(KEY_H)
  check(a.checking_help,"keyboard help")
  keypress(KEY_ENTER)
  check(not a.checking_help and not t.help,"confirm defaults to safe cancellation")
  if not (await tap(C+"help")):return false
  check(a.checking_help and not t.help,"protect assessment")
  if mode=="help":
   var e=InputEventJoypadButton.new()
   e.button_index=JOY_BUTTON_X
   e.pressed=true
   g._input(e)
   check(t.help,"confirm help")
  else:
   if not (await tap("back")):return false
   check(cab.stage=="update" and not t.help,"cancel help")
 if g.s.day==1 and g.s.shift==0:await capture(t.kind)
 if mode=="retry":
  if not (await tap(C+"reply:"+str(a.options.find(1)))):return false
  check("update" in t.issues and not a.answered,"retry")
 if mode=="key":
  keypress(KEY_1+a.options.find(0))
 else:
  if not (await tap(C+"reply:"+str(a.options.find(0)))):return false
 if not check(a.answered and cab.goal==cab.street.stops[t.original] and g.s==before,"no route change until confirmed"):return false
 if t.kind=="via" and g.s.day==1 and g.s.shift==0:await capture("itinerary")
 if not (await tap(C+"repeat")):return false
 if mode=="key":keypress(KEY_ENTER)
 elif not (await tap(C+"continue")):return false
 return check(cab.target==t.stop and cab.goal==cab.street.stops[t.stop] and cab.route.front()==cell and not cab.street.passenger.node.visible,"new stop and beacon")

func ride(mode):
 if not (await pickup(mode=="wrong")) or not (await respond(mode)):return false
 var t=cab.coach.trip
 if t.kind=="via":
  check(cab.stage=="via" and t.stop!=t.original and cab.destination==t.original,"waypoint keeps original destination")
  if g.s.day==1 and g.s.shift==0:await capture("detour")
  if not (await drive()) or not (await tap(C+"stop")):return false
  if not check(cab.stage=="dropoff" and cab.target==t.original and not cab.street.passenger.node.visible,"continue with same passenger"):return false
 elif t.kind=="train":
  check(cab.destination==14 and t.limit==cab.route.size(),"segment budget includes first block")
  if g.s.day==1 and g.s.shift==0:await capture("rush")
  if mode=="late":
   var d=Street.STEP.find(cab.street.stops[t.pickup]-cab.cell)
   if not (await tap(C+cab.COMPASS[d])):return false
   cab.tick(g,2.)
 else:check(cab.destination==t.stop and t.stop!=t.original,"new destination replaces old")
 if not (await drive()) or not (await tap(C+"stop")):return false
 if not check(cab.stage=="reply" and cab.street.passenger.node.visible,"alight once at final stop"):return false
 if t.kind=="train":check(("late" in t.issues)==(mode=="late") and (t.steps==t.limit)==(mode!="late"),"only excess segments count")
 if mode=="wrong" and not (await tap(C+"pick"+str((cab.answer+1)%3))):return false
 return await tap(C+"pick"+str(cab.answer))

func complete(exam,modes,score):
 var cash=g.s.cash
 var pos=g.pos
 var minutes=g.s.time
 var pay=g.sim.careers.base("taxi")+roundi(9.*(modes.size()-modes.count("wrong"))/modes.size())
 if not (await tap(B+("assess" if exam else "go"))):return false
 if exam and not (await tap(C+"start")):return false
 if not check(cab.rides==modes.size(),"rides for rank"):return false
 for mode in modes:
  if not (await ride(mode)):return false
 if not check(g.page=="screen/payslip" and cab.street==null and cab.coach==null and root.get_camera_3d()==g.cam,"release taxi and camera"):return false
 var r=Book.read(g.s)
 check(g.sim.valid(g.s) and g.s.cash==cash+pay and g.sim.careers.score("taxi")==score and g.s.time==minutes+180,"pay and time")
 check(g.pos==pos and g.room==14,"player still at station")
 var before=g.s.duplicate(true)
 g.activate(C+"pick0")
 board.finish(g,6,6,"taxi",board.contract)
 check(g.s==before,"no duplicate wage")
 var disk=Life.new(true,slot,true)
 return check(disk.source=="primary" and disk.s.cash==g.s.cash and disk.careers.score("taxi")==score and Book.read(disk.s)==JSON.parse_string(JSON.stringify(r)),"restore ride log from primary")

func play_taxi():
 if not (await interview()):return false
 var before=g.s.duplicate(true)
 if not (await tap(B+"assess")):return false
 await capture("brief")
 if not (await tap(C+"start")) or not (await pickup()) or not (await tap("back")):return false
 check(g.s==before and cab.street==null and cab.finish.is_null() and root.get_camera_3d()==g.cam,"cancel at a junction")
 if not (await complete(true,["clean","clean","key"],3)):return false
 check(Book.passed(Book.read(g.s)) and board.receipt.promoted and board.receipt.coaching.fresh==3,"passed first test")
 await capture("paid")
 if not (await tap(P+"listen")) or not (await tap(P+"report")):return false
 await capture("report")
 if not (await tap(R+"listen:1")) or not (await tap("back")) or not (await tap("back")):return false
 g.activate(B+"assess")
 if not check(g.page=="screen/jobs","next assessment not available yet"):return false
 if not (await complete(false,["retry"],5)):return false
 var last=Book.read(g.s)
 check(last.trips[0].issues==["update"] and last.trips[0].kind=="change","ordinary shift with retry")
 check(g.s.extensions.social.inbox.front().en==Book.followup(last.trips[0]).ask[0],"Ben review for language mistake")
 if not (await tap("back")) or not (await tap(B+"go")):return false
 check(g.page=="screen/jobs" and g.s.shift==2,"daily shift cap")
 g.sim.sleep_at(3)
 await unload()
 await setup()
 if not (await tap("visit_job")) or not (await tap(B+"journal")) or not (await tap("back")):return false
 check(Book.read(g.s).day==1 and g.s.day==2,"last trip across days")
 if not (await complete(false,["clean"],7)):return false
 check(Book.read(g.s).trips[0].kind=="via" and board.receipt.coaching.bond==1,"rotate and recover")
 if not (await tap("back")) or not (await complete(true,["help","retry","late"],9)):return false
 last=Book.read(g.s)
 check(not Book.passed(last) and last.passes==1 and board.receipt.promoted and last.trips[0].help and last.trips[2].issues==["late"],"regular promotion after a failed test")
 if not (await tap("back")):return false
 g.sim.sleep_at(3)
 if not (await complete(false,["wrong","clean"],10)):return false
 check(Book.read(g.s).trips[0].issues==["request","reply"],"original two scored questions retained")
 if not (await tap(P+"site")):return false
 return check(g.visit_free() and g.room==14,"back inside the station")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 await setup()
 catalog()
 check(await play_taxi(),"three days at Bay Station")
 await unload()
 cab=null
 board=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Bay Station coaching: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
