extends "res://tools/bay32/liner/test.gd"

# -- --smoke --coast. Reuse the liner's walking, restaurant and dance taps.
# No preview host is installed. Inputs go through the shipping game, and the
# only disk writes are a freshly named pair of test slots.
const Ledger=preload("res://scripts/features/bay32/yacht/logbook.gd")
const Yard=preload("res://scripts/features/bay32/villa/rules/yard.gd")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 var errors=Errors.new()
 OS.add_logger(errors)
 seed(320678)
 slot="user://qa-bay32-activities-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 g.sim.choose_start("solo")
 g.s=g.sim.s
 g.s.cash=1200
 g.s.pace=false
 # This route exercises the activity after certification. Admission is tested separately.
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("ocean"),3)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 lights=g.venues.lights
 await frame()
 street_views=_views()
 check(g.testing and g.slots==null and g.sim.saved and g.sim.is_solo(),"isolated solo run")
 check(g.sim.valid(g.s) and not g.s.extensions.get("lights",{}).has(Ledger.KEY),"unmodified old save accepted")
 var finished=await _activities()
 check(finished==true,"all three activities returned")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"whole life survives JSON")
 check(not g.s.extensions.lights.has("villa") and g.s.extensions.lights.quay.is_empty(),"no extra keys or race stamps")
 if lights.opened:lights.release(g)
 f.close(g)
 g.sim.local=false
 g.queue_free()
 for i in 3:await process_frame
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 check(not errors.found,"no script or shader errors")
 OS.remove_logger(errors)
 print("Bay 32 activities: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func _activities():
 if not await _cruise():return false
 if not await _sail():return false
 return await _yard()

func _station(id,op,expected):
 f.point=f.guide.goal(f.stage.district,id)
 f.guide.frame_stop(f,id)
 f.stage.update(0.,f.point,f.heading,false,true)
 await frame()
 at_door=_pose()
 await tap(C+"quay:"+str(id))
 await frame()
 if lights.desk.key!="quay":return false
 var hall=lights.desk.game
 check(hall.mode==("lobby" if id==32 else "play"),"keep original station "+str(id))
 g.activate(lights.C+("yacht" if id==32 else "liner"))
 check(lights.desk.game==hall,"reject other station")
 # The trip spans several autosaves. Freeze the actual dock checkpoint
 # before comparing a failed or cancelled transaction with the whole life.
 g.sim.save()
 var pose=g.s.extensions.coast_position.street
 check(g.sim.saved and Vector2(pose[0],pose[1]).is_equal_approx(at_door[0]),"saved the boarding point")
 before=g.s.duplicate(true)
 await tap(lights.C+op)
 await frame()
 if lights.desk.key!=expected:return false
 check(_pose()==at_door and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street suspended "+op)
 check(_views()==street_views+1,"single activity viewport "+op)
 return true

func _land():
 await frame()
 await frame()
 check(g.page==f.PAGE and f.mode=="walk" and not lights.opened and _pose()==at_door,"street location restored")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS and _views()==street_views,"street rendering and view count restored")
 check(lights.finger<0 and g.tap_id<0 and g.held.is_empty(),"no orphan gestures")

func _cruise():
 if not await _station(32,"liner",Voyage.KEY):return false
 ship=lights.desk.game
 await _board(601)
 await _go("cabin")
 await _go("bag")
 await _go("exit")
 await _go("dining")
 await _meal()
 await tap(lights.C+"activity_language")
 check(g.language.chinese,"liner language switch")
 await _ball()
 await _go("exit")
 await _go("return")
 if ship.mode!="postcard":return false
 g.sim.path=slot+"-missing/save.json"
 await _press("confirm")
 check(not g.sim.saved and not ship.voyage.finished and ship.voyage.snapshot().is_empty(),"stamp write failure retryable")
 check(g.s==before and g.page==lights.PAGE,"failed voyage did not mutate life")
 g.sim.path=slot
 await _press("confirm")
 await _land()
 check(g.expires>g.time and g.message.ends_with("1 枚"),"localized stamp receipt")
 var album={"cabin":601,"stamps":1,"day":g.s.day}
 var disk=g.Life.new(true,slot)
 check(disk.source=="primary" and disk.s.extensions.lights.get(Voyage.KEY)==JSON.parse_string(JSON.stringify(album)) and disk.s.cash==before.cash,"one stamp persisted at no cost")
 g.s.extensions.lights[Voyage.KEY]=disk.s.extensions.lights[Voyage.KEY]
 if not await _station(32,"liner",Voyage.KEY):return false
 ship=lights.desk.game
 check(ship.voyage.snapshot()==album,"reread souvenir album")
 await _press("leave")
 await _press("confirm")
 await _land()
 check(g.s==before,"early return without a stamp")
 return true

func _hit(id):
 await frame()
 var game=lights.desk.game
 if not game or not game.hot.has(id):
  check(false,"missing control "+id)
  return
 var offset=0 if lights.desk.key==Ledger.KEY else 50
 var p=game.hot[id].get_center()+lights.origin(g)+Vector2(0,offset)
 check(Rect2(Vector2.ZERO,g.view).has_point(p),"visible "+id)
 touch(3,p,true)
 touch(3,p,false)

func _sail():
 if not await _station(27,"yacht",Ledger.KEY):return false
 var yacht=lights.desk.game
 check(yacht.phase=="chart" and yacht.book.cash==before.cash,"read real wallet")
 await _hit("language")
 check(not g.language.chinese,"chart language switch")
 await _hit("buy")
 g.sim.path=slot+"-missing/save.json"
 await _hit("confirm")
 check(not g.sim.saved and g.s==before and not yacht.book.data.owned and yacht.phase=="offer","failed purchase rolled back")
 g.sim.path=slot
 await _hit("confirm")
 check(g.sim.saved and yacht.book.data.owned and g.s.cash==before.cash-Ledger.PRICE and not yacht.book.purchase(),"one yacht payment")
 var disk=g.Life.new(true,slot)
 check(disk.source=="primary" and disk.s.cash==g.s.cash and disk.s.extensions.lights.get(Ledger.KEY)==JSON.parse_string(JSON.stringify(yacht.book.data)),"yacht ownership on disk")
 # Continue with the exact representation that a cold JSON reload supplies.
 g.s.extensions.lights[Ledger.KEY]=disk.s.extensions.lights[Ledger.KEY]
 await _hit("launch")
 var o=lights.origin(g)
 touch(1,o+Vector2(45,415),true)
 touch(2,o+Vector2(923,285),true)
 check(yacht.steer<-.9 and yacht.throttle>.9,"two independent touch axes")
 g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 var clock=yacht.boat.clock
 _advance(4)
 check(yacht.phase=="paused" and yacht.throttle==0 and yacht.steer==0 and yacht.boat.clock==clock,"sailing paused")
 g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 await _hit("resume")
 # The voyage-specific suite covers navigation. Exercise the actual return
 # checks here from a low-speed aligned approach and a completed survey.
 yacht.boat.pose(yacht.boat.HOME-Vector2(0,12),0.)
 _advance(2)
 yacht.boat.pose(yacht.boat.HOME,0.)
 yacht.mask=3
 await _hit("dock")
 check(yacht.phase=="moored" and yacht.book.data.trips==1 and not yacht.book.land(1,false,3),"one voyage settled")
 await _hit("exit")
 await _land()
 disk=g.Life.new(true,slot)
 var record={"owned":true,"trips":1,"rescues":0,"finds":3}
 check(disk.source=="primary" and disk.s.cash==g.s.cash and disk.s.extensions.lights.get(Ledger.KEY)==JSON.parse_string(JSON.stringify(record)),"voyage and finds on disk")
 g.s.extensions.lights[Ledger.KEY]=disk.s.extensions.lights[Ledger.KEY]
 if not await _station(27,"yacht",Ledger.KEY):return false
 check(lights.desk.game.book.data==record,"reopen yacht log")
 g.back()
 await _land()
 check(not yacht.book.land(2,false,0),"closed desk cannot overwrite newer data")
 var bad=disk.s.duplicate(true)
 bad.extensions.lights[Ledger.KEY].finds=8
 check(not disk.valid(bad),"reject invalid survey bits")
 bad=disk.s.duplicate(true)
 bad.extensions.lights[Voyage.KEY].day+=1
 check(not disk.valid(bad),"reject future stamp")
 return true

func _builder(point):
 var p=lights.origin(g)+Vector2(0,50)+point
 touch(4,p,true)
 touch(4,p,false)

func _yard():
 await tap(C+"menu")
 await tap(C+"daily")
 await tap("screen/daily/lights")
 await tap(lights.C+"build")
 if lights.desk.key!="build":return false
 _builder(Vector2(245,28))
 before=g.s.duplicate(true)
 await tap(lights.C+"villa")
 if lights.desk.key!="villa":return false
 var yard=lights.desk.game
 check(not yard.spec.owned and yard.spec.site==1,"preview selected Garden Villa")
 check(yard.yard.place(lights.desk,47,17)!="" and g.s==before,"unowned lot is read-only")
 await _hit("home")
 await frame()
 check(lights.desk.key=="build" and lights.desk.game.site==1 and lights.desk.data.is_empty(),"retain selection without purchase")
 _builder(Vector2(34,28))
 _builder(Vector2(872,414))
 g.activate(lights.C+"villa")
 check(lights.desk.key=="build" and lights.desk.game.prompt=="buy","purchase prompt blocks courtyard")
 _builder(Vector2(630,305))
 check(lights.desk.data.owned and g.s.cash==before.cash-Yard.P.SITES[0][1],"move in and pay once")
 await tap(lights.C+"hearth")
 if lights.desk.key!="hearth":return false
 var home=lights.desk
 await tap(lights.C+"villa")
 if lights.desk.key!="villa":return false
 yard=lights.desk.game
 check(yard.spec.owned and home.game.suspended,"owned yard via Home Life")
 await tap(lights.C+"activity_language")
 await frame()
 check(g.language.chinese and yard.panel.chinese,"courtyard language switch")
 lights.suspend()
 check(yard.paused and yard.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"courtyard paused")
 yard.pause(false)
 var cash=g.s.cash
 check(yard.yard.place(lights.desk,47,17)=="" and g.s.cash==cash-Yard.cost(17),"place flower bed")
 var disk=g.Life.new(true,slot)
 check(disk.source=="primary" and disk.s.extensions.lights.build.cells[47][1]==17 and disk.s.cash==g.s.cash,"material payment and bed saved")
 await tap(lights.C+"back")
 check(lights.desk==home and not home.game.suspended and home.game.world.plan.cells[47][1]==17,"indoor view refreshed")
 g.back()
 check(lights.desk.key=="build" and lights.desk.game.plan.cells[47][1]==17,"builder refreshed")
 g.back()
 g.back()
 g.back()
 await _land()
 return true
