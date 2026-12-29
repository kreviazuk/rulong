extends "res://tools/coast_test.gd"

# Exercise the three routes through the real clock menu, including the cut
# back to the original ticket desk and Quay. The individual suites then run
# the entire downhill, all wind patterns and all three towing challenges.
var lights

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 seed(342123)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 # This route exercises the activity after certification. Admission is tested separately.
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("ocean"),3)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 lights=g.venues.lights
 await frame()
 if "--zh" in args and not g.language.chinese:g.toggle_language()
 var before=g.s.cash
 await airport()
 if not failed:await island()
 if not failed:await rescue()
 check(checks>40,"all three routes completed")
 check(g.s.cash==before and g.sim.valid(g.s),"no purchases or corrupt records")
 check(g.tap_id<0 and lights.finger<0 and not f.outings.active() and not lights.outings.active(),"no stranded controls")
 if lights.opened:lights.release(g)
 f.close(g)
 g.queue_free()
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Bay 34 outings checks=",checks," failures=",failed)
 quit(mini(1,failed))

func shot(label):
 if not visual:return
 for i in 3:await frame()
 var result=root.get_texture().get_image().save_jpg("user://outings-"+label+".jpg",.93)
 check(result==OK,"screenshot "+label)

func depart(key):
 var before=f.point
 for op in ["menu","bay32","bay34","holiday:"+key]:await tap(C+op)
 check(before==f.point and f.guide.destination==f.outings.STOPS[key] and f.guide.story=="outing:"+key,"walk to "+key)

func arrive(key):
 await depart(key)
 for i in 2200:
  if f.guide.destination<0:break
  g._process(.065)
 await frame()
 var goal=f.guide.goal(f.stage.district,f.outings.STOPS[key])
 check(f.point.distance_to(goal)<2.25 and f.guide.destination<0 and f.guide.story=="","reached "+key+" at "+str(f.point))
 print("Outing ",key," at ",f.point," page=",g.page," mode=",f.mode)

func airport():
 f.outings.arrive(g,"ski")
 check(not lights.opened,"no remote admission")
 await depart("ski")
 await tap(C+"stop")
 check(f.guide.destination<0 and f.guide.story=="","can cancel before arrival")
 await arrive("ski")
 check(lights.opened and lights.desk.game.get_script()==f.outings.Terminal,"arrived at check-in")
 if not lights.opened:return
 g.activate(lights.C+"ski:enter")
 check(not lights.outings.active() and lights.desk.data.p==0,"no lift or automatic fare")
 await shot("airport")
 for i in 3:await frame()
 g.back()
 check(g.page==f.PAGE and f.mode=="walk" and not lights.opened,"airport return")

func island():
 if not g.language.chinese:g.toggle_language()
 await arrive("balloon")
 check(f.mode==f.outings.PARK,"island launch menu")
 if f.mode!=f.outings.PARK:return
 await shot("island")
 g.back()
 check(f.mode=="walk" and f.action(g)==f.outings.PARK,"unique island action")
 await tap(C+"balloon:park")
 await tap(C+"balloon:board")
 var a=f.outings.balloon
 check(a!=null and f.mode=="balloon","boarded")
 if not a:return
 var stop=f.point
 var wallet=g.s.duplicate(true)
 await shot("balloon")
 await frame()
 check(a.phase=="board" and a.hot.has("start"),"flight deck ready")
 var p=a.hot.start.get_center()
 touch(2,p,true)
 touch(2,p,false)
 await frame()
 check(a.phase=="tether" and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street frozen during inflation")
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(a.paused and a.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background still blocks the balloon")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not a.paused and a.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"both restored")
 var view=a.viewport
 g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(not f.outings.active() and f.mode=="walk" and g.s==wallet,"leave balloon without changing life")
 await frame()
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS and not is_instance_valid(view) and f.point==stop,"restore street")
 var camp=g.venues.camp.Book
 check(camp.plan(g.sim,1,17)=="" and f.action(g)=="camp","existing camp takes precedence")
 g.activate(C+"balloon:park")
 check(f.mode=="walk" and camp.cancel(g.sim)=="","stale offer rejected")
 if g.language.chinese:g.toggle_language()

func rescue():
 await arrive("rescue")
 check(lights.quay_id==27 and lights.outings.berth.available(g),"Harbor Dash pre-race")
 if not lights.outings.berth.available(g):return
 await shot("dash")
 var h=lights.desk
 await tap(lights.C+"rescue:desk")
 check(lights.outings.active() and lights.desk==h and h.game.mode=="paused","race paused for rescue")
 await shot("rescue")
 await frame()
 g.back()
 check(not lights.outings.active() and lights.outings.berth.available(g) and lights.desk==h,"return to same race")
 await tap(lights.C+"back")
 var p=lights.origin(g)+Vector2(0,50)+h.game.LEAVE.get_center()
 touch(4,p,true)
 touch(4,p,false)
 await frame()
 check(g.page==f.PAGE and not lights.opened and f.action(g)=="quay:27","back to harbor")
