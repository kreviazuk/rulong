extends "res://tools/coast_test.gd"

# This exercises the shipping input dispatch, street, trip ledger and return
# stack. The independent scenario suites cover each vehicle's full course.
const Terminal=preload("res://scripts/features/bay33/terminal/main.gd")
var lights

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 slot="user://qa-airport-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 # This route exercises the activity after certification. Admission is tested separately.
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("wheels"),3)
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("sky"),3)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 lights=g.venues.lights
 await frame()
 if "--zh" in args and not g.language.chinese:g.toggle_language()
 await tour_transport()
 check(checks>40,"all activities visited")
 if lights.opened:lights.release(g)
 f.close(g)
 g.sim.local=false
 g.queue_free()
 f=null
 lights=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Transport 33: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func capture(label):
 if not visual:return
 for i in 3:await frame()
 var img=root.get_texture().get_image()
 check(img.save_jpg("user://transport-"+label+".jpg",.93)==OK,"save "+label)

func tour_transport():
 check(f.motor==f.transport.drive,"new motor attached at startup")
 for op in ["menu","bay32","bay33","more:drive"]:await tap(C+op)
 await frame()
 check(lights.desk.key=="drive","garage from More adventures")
 if lights.desk.key!="drive":return
 var garage=lights.desk.game
 for b in garage.hot:
  if b[1]!="street":continue
  var p=lights.origin(g)+Vector2(0,50)+b[0].get_center()
  touch(3,p,true)
  touch(3,p,false)
  break
 await frame()
 check(f.mode=="motor" and f.transport.drive.driving and not lights.opened,"town driving via garage")
 if not f.transport.drive.driving:return
 await capture("drive")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(f.motor.paused,"drive frozen without focus")
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(not f.motor.paused,"driving resumes after both notifications")
 await tap(C+"park")
 check(f.mode=="walk" and f.stage.can_stand(f.point,f.heading),"park and walk")
 g.activate(C+"airport")
 check(f.mode=="walk" and not lights.opened,"no remote entry")
 await tap(C+"menu")
 await tap(C+"bay32")
 await tap(C+"bay33")
 check(f.mode=="bay33","more adventures")
 g.back()
 check(f.mode=="bay32","back to Bay Life")
 await tap(C+"bay33")
 var start=f.point
 await tap(C+"more:pilot")
 check(f.mode=="walk" and f.point==start and f.guide.destination==19,"airport route without teleport")
 await tap(C+"stop")
 check(f.guide.story=="" and f.guide.destination<0 and not f.transport.pilot,"cancel airport route")
 f.transport.open(g,f,"pilot")
 for i in 1900:
  if f.mode=="pilot" or f.guide.destination<0:break
  g._process(.065)
 check(f.mode=="pilot" and f.transport.pilot!=null,"arrive and board from route")
 if not f.transport.pilot:return
 var stop=f.point
 var before=g.s.cash
 var lesson=f.transport.pilot
 await capture("lesson")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"freeze street")
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_F1
 g._input(key)
 check(lesson.snapshot().help,"handbook via keyboard")
 g.back()
 check(f.mode=="pilot" and not lesson.snapshot().help,"back closes handbook first")
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(lesson.paused and lesson.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background despite focus")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not lesson.paused and lesson.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume lesson")
 g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 await frame()
 check(f.mode=="walk" and f.transport.pilot==null and f.point==stop and g.s.cash==before,"leave lesson at same spot")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS and f.action(g)=="airport","restore street and airport action")
 await tap(C+"airport")
 await capture("chooser")
 await tap(C+"pilot:board")
 check(f.mode=="pilot" and f.transport.pilot!=lesson,"reboard from airport")
 for i in 3:await frame()
 g.back()
 await tap(C+"airport")
 await tap(C+"terminal:enter")
 await frame()
 check(lights.opened and lights.desk.game is Terminal and g.page==lights.PAGE,"airport passenger door")
 if not lights.desk.game is Terminal:return
 var t=lights.desk.game
 await capture("terminal")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 check(t.paused,"suspend hall")
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(t.paused,"hall waits for focus after app resumes")
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(not t.paused,"resume hall")
 await terminal_tap(t,"guide")
 for i in 300:
  if not t.view().moving:break
  g._process(.05)
 check(t.view().near=="desk","walk to counter")
 await terminal_tap(t,"use")
 await terminal_tap(t,"go0")
 var fare=t.flight.Trips.DEST[0].fee
 check(lights.desk.data.p==1 and g.s.cash==before-fare,"pay fare exactly once")
 var saved=g.Life.new(true,slot)
 check(saved.s.cash==g.s.cash and saved.s.extensions.lights.trips.p==1 and saved.valid(saved.s),"ticket saved with original schema")
 await tap(lights.C+"back")
 check(f.mode=="walk" and not lights.opened and g.page==f.PAGE and f.point==stop,"return from terminal")
 for op in ["menu","bay32","bay33","more:terminal"]:await tap(C+op)
 check(lights.opened and lights.desk.game is Terminal and lights.desk.data.p==1 and g.s.cash==before-fare,"resume purchased ticket")
 for i in 3:await frame()
 g.back()
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS and f.point==stop,"restore after second ticket visit")
 for cmd in [C+"menu",C+"daily","screen/daily/lights",lights.C+"explore",lights.C+"city",lights.C+"trips"]:
  await tap(cmd)
 check(lights.desk.key=="trips" and not lights.desk.game is Terminal and lights.desk.data.p==1,"original Sky Tickets sees same trip")
 await tap(lights.C+"terminal")
 check(lights.desk.game is Terminal and lights.desk.data.p==1 and g.s.cash==before-fare,"Sky Tickets can also lead into hall")
 for i in 3:await frame()
 await tap(lights.C+"back")
 check(lights.city and lights.desk.key=="","city return path")
 for i in 5:
  if g.page==f.PAGE:break
  g.back()
 check(g.page==f.PAGE and f.mode=="walk" and f.point==stop,"original street after city entry")
 check(g.sim.valid(g.s) and g.tap_id<0 and lights.finger<0,"valid life and no stale gestures")
 f.transport.open(g,f,"pilot")
 check(f.mode=="pilot","board again after passenger trip")
 for i in 3:await frame()
 f.close(g)
 check(not f.active and f.transport.pilot==null and f.stage==null and f.motor!=f.transport.drive,"unload street during flight")

func terminal_tap(t,key):
 for i in 7:g._process(.05)
 await frame()
 var r=t.hot.get(key,Rect2())
 check(r.has_area(),"terminal action "+key)
 if not r.has_area():return
 var p=lights.origin(g)+Vector2(0,50)+r.get_center()
 check(Rect2(Vector2.ZERO,g.view).has_point(p),"visible "+key)
 touch(4,p,true)
 touch(4,p,false)
 await frame()
