extends "res://tools/coast_stories_test.gd"
# Drive real mobile hit regions. Never open the normal user profile.
func explore():
 return await enter() and await tap(C+"explore")

func screens():
 if not await enter():return false
 await capture("town")
 if not await tap(C+"explore"):return false
 await capture("explore")
 if not await tap(C+"ties"):return false
 for i in 6:
  for n in 5:g._process(.04)
  if not await press("tab",i):return false
  await capture("ties_%d"%i)
 if not await tap(C+"back") or not await tap(C+"childhood"):return false
 await capture("childless")
 if not await tap(C+"back") or not await tap(C+"lanes"):return false
 await capture("lanes")
 for i in 3:
  click(156+i*322,177)
  await frame()
  if i==0:
   click(267,95)
   await capture("guests")
   click(822,404)
  if i==2:click(590,311)
  for n in 16:g._process(.04)
  await capture("game_%d"%i)
  host.suspend()
  if not check(host.desk.game.mode=="paused","pause on focus loss"):return false
  click(359,308)
  await frame()
  if not check(host.desk.game.mode=="lobby","leave game"):return false
 if not await tap(C+"back") or not await tap(C+"islet"):return false
 await capture("resort")
 if not await press("buy") or not await press("lot",6) or not await press("plan",2):return false
 await capture("islet_build")
 if not await press("confirm") or not await press("tab",1) or not await press("guest",0) or not await press("lot",1):return false
 await capture("islet")
 if not await press("check") or not await press("cancel") or not await press("tab",2):return false
 if not check(g.s.cash==256 and g.s.time==545,"new resort, villa and check-in"):return false
 await capture("ledger")
 return await tap(C+"back")

func movie():
 if not await tap(C+"cinema"):return false
 await capture("cinema")
 if not await press("film",2) or not await press("guest",1) or not await press("corn") or not await press("seat",7):return false
 await capture("seats")
 var cash=g.s.cash
 var time=g.s.time
 if not await press("pay"):return false
 if not check(g.s.cash==cash-20 and g.s.time==time+75 and g.sim.valid(g.s),"two tickets and popcorn"):return false
 await capture("whale")
 coast=null
 host=null
 await unload()
 await setup()
 if not check(g.sim.source=="primary","saved at screening"):return false
 if not await explore() or not await tap(C+"cinema"):return false
 if not check(host.desk.game.mode=="screen" and g.s.cash==cash-20,"no double charge"):return false
 if not await press("next") or not await press("end",1):return false
 await capture("ending")
 var bond=g.sim.greet(1)
 if not await press("leave") or not await press("album") or not await press("review",0) or not await press("next"):return false
 if not check(g.sim.greet(1)==bond and g.s.cash==cash-20 and g.sim.valid(g.s),"replay without a second reward"):return false
 for i in 3:
  if not await tap(C+"back"):return false
 return true

func solve(i):
 if not await press("case",i):return false
 await capture("crime_%d"%i)
 for k in 3:
  if not await press("clue",k):return false
 if not await press("tab",1) or not await press("ask",3) or not await press("ask",4):return false
 await capture("witness_%d"%i)
 if not await press("tab",2):return false
 var f=host.desk.game.FILES[i]
 for k in f.order:
  if not await press("event",k):return false
 if not await press("tab",3) or not await press("answer",f.solution) or not await press("decide",i):return false
 await capture("result_%d"%i)
 if not check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"case round trip"):return false
 return await tap(C+"back")

func family_visit():
 if not await tap(C+"back") or not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 if not family_setup():return false
 if not await explore() or not await tap(C+"childhood"):return false
 await capture("childhood")
 if not await press("open",0):return false
 await capture("socks")
 if not await tap(C+"back") or not await press("tab",1) or not await press("open",21):return false
 await capture("wish")
 if not await press("wish",0):return false
 await capture("cake")
 for k in host.desk.game.ORDERS[0]:
  if not await press("light",k):return false
 if not await press("finish",0):return false
 await capture("birthday")
 if not check(g.sim.valid(g.s),"growing memories"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 for i in 8:
  if (int(g.s.day)-1)%7==5 and g.s.time<=480:break
  if not g.sim.sleep_at(3):return false
 if not await tap(C+"ties"):return false
 if not check(not host.desk.game.letter.is_empty(),"Saturday invitation"):return false
 await capture("weekend")
 if g.s.time<host.desk.game.letter.slot.start and not await press("weekend","wait"):return false
 for n in 5:g._process(.04)
 if not await press("weekend","go"):return false
 await frame()
 return check(g.page==coast.PAGE and not Routes.route(g.s).is_empty() and g.sim.valid(g.s),"actual weekend departure")

func exercise():
 await setup()
 if not await screens() or not await movie():return false
 if not await tap(C+"cases"):return false
 await capture("cases")
 if not await solve(0) or not await solve(1):return false
 if not g.sim.sleep_at(3):return false
 for i in 2:
  if not await press("case",i) or not await press("letter"):return false
  await capture("letter_%d"%i)
  if not await tap(C+"back"):return false
 return await family_visit()

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/bay28_tablet/" if "--tablet" in flags else "res://output/bay28/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"new outings")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast 0.28: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
