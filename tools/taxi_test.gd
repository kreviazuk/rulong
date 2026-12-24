extends SceneTree
const Taxi=preload("res://scripts/features/taxi.gd")
const Street=Taxi.Street
var g
var taxi
var checks=0
var errors=0
var results=[]
var visual=false
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  printerr("FAIL taxi: ",label)
  errors+=1
func settled(game,correct,total):
 results.append([correct,total])
 game.display("site")
func control(key):
 var e=InputEventKey.new()
 e.keycode=key
 e.pressed=true
 g._input(e)
func touch(op):
 if not visual:
  g.activate(Taxi.CMD+op)
  return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 for box in g.hitboxes:
  if box[1]!=Taxi.CMD+op:continue
  var p=box[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(box[0]) and g.get_hit(p)==box[1],"visible "+op)
  g.handle_press(0,p,true)
  g.handle_press(0,p,false)
  return
 check(false,"no button "+op)
func snap(key):
 if not visual:return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://output/taxi_"+key+".png")
func test_routing():
 for x in Street.X.size():
  for y in 3:
   var start=Vector2i(x,y)
   for goal in taxi.street.stops.values():
    var path=Street.route(start,goal)
    check(path.front()==start and path.back()==goal and path.size()<15,"finite route")
    for j in range(1,path.size()):
     var d=Street.STEP.find(path[j]-path[j-1])
     check(Street.open_road(path[j-1],d),"road "+str(path))
func drive():
 for step in 18:
  if taxi._arrived():return
  var d=taxi._next()
  if d<0:break
  var p=taxi.street.cab.position
  if step%3==0:control([KEY_D,KEY_DOWN,KEY_A,KEY_UP][d])
  elif step%3==1:await touch(Taxi.COMPASS[d])
  else:await touch("go")
  taxi.tick(g,.21)
  check(taxi.street.progress<1. and taxi.street.cab.position!=p,"3D driving")
  g.activate(Taxi.CMD+"stop")
  check(taxi._driving(),"cannot deliver in transit")
  taxi.tick(g,2.)
 check(false,"failed to reach stop")
func shift(level):
 taxi.start(g,level,settled)
 check(g.page==Taxi.PAGE and root.get_camera_3d()==taxi.street.camera,"start")
 var trips=1 if level<2 else 2
 for j in trips:
  check(taxi.stage=="pickup","next ride")
  await drive()
  if level==0:await snap("pickup")
  await touch("stop")
  check(taxi.stage=="request","passenger request")
  if level==0:await snap("request")
  if level==3 and j==0:
   await touch("translate")
   await snap("advanced")
  await touch("listen")
  if j==0:
   var wrong=(taxi.answer+1)%3
   control(KEY_1+wrong)
   check(taxi.stage=="request" and taxi.missed==[wrong],"wrong stop retry")
   await touch("audio")
   check(taxi.audio_only,"listening practice")
  control(KEY_1+taxi.answer)
  check(taxi.stage=="dropoff" and not taxi.street.passenger.node.visible,"on board")
  await drive()
  control(KEY_ENTER)
  check(taxi.stage=="reply" and taxi.street.passenger.node.visible,"safe dropoff")
  await touch("pick"+str(taxi.answer))
 check(results.size()==level+1 and results.back()==[trips*2-1,trips*2],"score once")
 g.activate(Taxi.CMD+"pick0")
 check(taxi.finish.is_null() and taxi.street==null and root.get_camera_3d()==g.cam,"cleanup")
 await process_frame
func paid_shift():
 var c=g.sim.careers
 check(c.hire(g.sim,"taxi"),"hired at station")
 g.activate("ext/station/jobs")
 var before=g.s.duplicate(true)
 g.activate("screen/jobs/go")
 check(g.page==Taxi.PAGE,"start from careers")
 await drive()
 await touch("stop")
 g.back()
 check(g.page=="screen/jobs" and g.s==before and root.get_camera_3d()==g.cam,"cancel during speech")
 g.activate("screen/jobs/go")
 for phase in ["pickup","dropoff"]:
  check(taxi.stage==phase,"contract "+phase)
  await drive()
  await touch("stop")
  await touch("pick"+str(taxi.answer))
 check(g.page=="screen/payslip" and g.s.shift==before.shift+1 and g.s.cash==before.cash+c.base("taxi")+9,"full pay once")
 check(g.s.time==before.time+180 and g.s.energy==before.energy-18,"one shift only")
 check(c.record("taxi").perfect==1 and taxi.finish.is_null(),"careers recorded")
func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 if not g.venues.screens.has(Taxi.ID) or not g.venues.actions.station.has("jobs"):
  printerr("FAIL taxi: missing registration")
  quit(1)
  return
 taxi=g.venues.screens[Taxi.ID].run.get_object()
 g.venues.update_clock(g)

 g.enter(14)
 g.activate("ext/station/jobs")
 var saved=g.s.duplicate(true)
 seed(7413)
 var original=g.pos
 taxi.start(g,0,settled)
 test_routing()
 await snap("road")
 var start=taxi.cell
 control(KEY_W)
 check(taxi.cell==start,"blocked by buildings")
 var opposite=(taxi._next()+2)%4
 control([KEY_D,KEY_S,KEY_A,KEY_W][opposite])
 check(taxi.cell!=start and taxi.route.front()==taxi.cell,"detour replans")
 g.back()
 check(taxi.street==null and taxi.finish.is_null() and g.page=="screen/jobs" and root.get_camera_3d()==g.cam,"cancel in motion")
 g.display("site")
 await process_frame
 for i in 4:await shift(i)

 check(g.s==saved and g.pos==original and g.room==14,"unchanged player and save")
 check(results.size()==4,"no duplicate payout")
 await paid_shift()
 print("Taxi tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)
