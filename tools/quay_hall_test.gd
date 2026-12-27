extends "res://tools/coast_test.gd"

# Exercise the real clock, map, walker, touch routing and desk with an
# in-memory life. The host suite substitutes its eight games, and supplies
# island geometry only on a development branch that still lacks the quay.
const BayFixture=preload("res://tools/quay_fixture/bay.gd")
const Hall=preload("res://scripts/features/quay/hall.gd")
const Passport=Hall.Passport
const DIR="res://tools/quay_fixture/"
const FINISH=Vector2(674,211)
var lights
var out
var street_views=0
var crossed={}

# An error in a nested GDScript callback can otherwise return to the caller
# and continue to the final print with a zero exit code.
class Errors extends Logger:
 var found=false
 func _log_error(_fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:found=true

func run():
 await run_tour("quay_hall",true)

func run_tour(suite,doubles):
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 var errors=Errors.new()
 OS.add_logger(errors)
 visual="--visual" in flags
 out="res://output/"+suite+"/"+("tablet/" if "--tablet" in flags else "phone/")
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 lights=g.venues.lights
 var original
 if doubles:
  if not f.stage.district.bay.get("quay"):original=BayFixture.install(f)
  lights.quay_directory=DIR
 await frame()
 street_views=views()
 var finished=await quay_tour()
 check(finished==true,"full route completed")
 check(not errors.found,"no script or shader errors")
 OS.remove_logger(errors)
 if lights.opened:lights.release(g)
 if original:BayFixture.restore(f,original)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Quay hall" if doubles else "Quay integration",": ",checks," checks, passed=",checks-failed,", failures=",failed)
 quit(mini(1,failed))

func views():
 var count=0
 for child in g.get_children():
  if child is SubViewport:count+=1
 return count

func snap(label):
 if not visual:return
 for i in 4:await frame()
 check(root.get_texture().get_image().save_png(out+label+".png")==OK,"capture "+label)

func cancel(id,p):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=p
 e.canceled=true
 g._input(e)

func pixel(p):
 return lights.origin(g)+Vector2(0,50)+p

func click(p):
 touch(4,pixel(p),true)
 touch(4,pixel(p),false)

func swipe(p,q):
 touch(4,pixel(p),true)
 drag(4,pixel(q))
 touch(4,pixel(q),false)

func test_stop():
 var start=f.point
 for id in range(25,33):
  g.activate(C+"quay:"+str(id))
  lights.from_quay(g,id)
  g.activate(C+"door:"+str(id))
  f.at_door(id)
  f._enter(g,id)
 check(f.point==start and g.room<0 and f.active,"quay IDs never transfer into legacy rooms")
 check(g.page==f.PAGE and not lights.opened and not g.s.extensions.get("lights",{}).has("quay"),"forged entries do nothing at cafe")
 await tap(C+"menu")
 await tap(C+"guide")
 await snap("town")
 await tap(C+"quay_map")
 g.activate(C+"route:2")
 g.activate(C+"route:33")
 check(f.guide.quay_page and f.guide.destination<0,"foreign and invalid route commands ignored")
 await snap("quay")
 g.back()
 check(f.mode=="guide" and not f.guide.quay_page and f.point==start,"back folds just the inset")
 await tap(C+"quay_map")
 await tap(C+"route:25")
 g.activate(C+"stop")
 check(f.point==start and f.guide.destination<0 and f.mode=="walk","cancel without displacement")
 check(not g.s.extensions.get("lights",{}).has("quay"),"opening a map does not create progress")

func walk_to(id):
 var start=f.point
 await tap(C+"menu")
 await tap(C+"guide")
 if id>=25:await tap(C+"quay_map")
 await tap(C+"route:"+str(id))
 check(f.point==start and f.guide.destination==id and not f.guide.enter_on_arrival,"set walking route "+str(id))
 var d=f.stage.district
 var goal=f.guide.goal(d,id)
 var waited=false
 var used_signal=false
 var safe=true
 for step in 2300:
  if f.guide.destination<0:break
  var previous=f.point
  g._process(.065)
  if f.stage._blocked(f.point) or previous.distance_to(f.point)>.46:safe=false
  if f.mode=="wait":waited=true
  if absf(f.point.x)<6.5:
   used_signal=true
   if not waited or f.mode!="cross" or f.stage.traffic.blocks(f.point):safe=false
  for span in d.bay.quay.SPANS:
   if f.point.distance_to((span[0]+span[1])*.5)<2.5:crossed[span[2]]=true
 check(safe and used_signal==(start.x*goal.x<0.),"safe steps and signal crossing to "+str(id))
 check(f.guide.destination==-1 and f.point.distance_to(goal)<.26 and f.mode=="walk" and g.room<0,"walk to %d at %s, reached %s"%[id,goal,f.point])
 await frame()

func enter_stop(id):
 var cmd="quay:"+str(id)
 g.activate(C+"quay:"+str(26 if id==25 else 25))
 lights.from_quay(g,id+1)
 check(g.page==f.PAGE and g.nearest()==-1 and f.primary(g)==cmd and g.hitboxes.size()==2,"one action, no room or adjacent door "+str(id))
 var pos=Vector2.ZERO
 for hit in g.hitboxes:
  if hit[1]==C+cmd:pos=hit[0].get_center()
 check(pos!=Vector2.ZERO and g.get_hit(pos)==C+cmd,"touchable entrance "+str(id))
 touch(1,pos,true)
 cancel(1,pos)
 check(g.page==f.PAGE and g.tap_id<0,"cancelled street touch")
 touch(2,g.joy_origin(),true)
 drag(2,g.joy_origin()+Vector2(21,0))
 touch(1,pos,true)
 touch(1,pos,false)
 check(lights.opened and lights.quay_id==id and g.page==lights.PAGE,"enter "+str(id))
 check(g.joystick_id<0 and g.tap_id<0 and g.finger_axis==Vector2.ZERO and not f.next_point,"street gestures cleared")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street suspended")

func test_round(hall):
 var game=hall.game
 var p=pixel(FINISH)
 var at=f.point
 var time=g.s.time
 await frame()
 check(game.mounts==1 and is_instance_valid(game.view) and game.view.own_world_3d and game.view.get_camera_3d()!=null,"separate 3D game")
 touch(3,p,true)
 drag(3,p+Vector2(7,0))
 touch(4,p,true)
 touch(4,p,false)
 check(game.dragging and game.last==FINISH+Vector2(7,0) and lights.finger==3,"one active finger and exact field transform")
 cancel(3,p)
 touch(3,p,false)
 check(game.cancels==1 and not game.dragging and not game.done,"stale release cannot finish")
 touch(3,p,true)
 g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 var ticks=game.ticks
 for i in 12:g._process(.05)
 touch(3,p,false)
 check(hall.mode=="paused" and game.ticks==ticks and game.cancels>=2 and not game.dragging and lights.finger<0,"phone interruption cancels and freezes")
 check(f.point==at and g.s.time==time,"street and life clock stay still")
 await snap("paused")
 var resume=pixel(Hall.REPLAY.get_center())
 touch(3,resume,true)
 cancel(3,resume)
 check(hall.mode=="paused","cancelling resume leaves the game paused")
 click(Hall.RETRY.get_center())
 check(hall.mode=="play" and game.restarts==1 and game.mounts==1 and not lights.desk.data.has(hall.code),"discard and restart without a stamp")
 await tap(lights.C+"back")
 check(hall.mode=="paused","toolbar pauses")
 click(Hall.REPLAY.get_center())
 check(hall.mode=="play" and game.restarts==1,"resume without a new round")
 click(FINISH)
 await snap("stamp")
 for i in 6:g._process(.05)
 check(hall.mode=="result" and lights.desk.data[hall.code]=={"best":42,"plays":1},"finish and repeated ticks settle once")
 click(Hall.REPLAY.get_center())
 check(hall.mode=="play" and not game.done and game.mounts==1 and game.restarts==2,"next round on same viewport")
 click(FINISH)
 g._process(.05)
 check(lights.desk.data[hall.code].plays==2 and not hall.first,"one stamp across two rounds")
 click(Hall.LEAVE.get_center())
 check(game.releases==1,"game released exactly once")

func test_hall(hall):
 check(hall.mode=="lobby" and hall.choices==["aquarium","glass","radio","photos"],"only the four indoor choices")
 await snap("hall")
 swipe(hall.card(0).get_center(),hall.card(1).get_center())
 check(hall.mode=="lobby","drag across tiles never enters")
 for i in 4:
  var code=Passport.HALL[i]
  click(hall.card(i).get_center())
  check(hall.mode=="play" and hall.code==code,"select "+code)
  var game=hall.game
  await frame()
  if i==0:
   g.back()
   var paused_time=lights.desk.time
   for step in 12:g._process(.05)
   check(hall.mode=="paused" and lights.desk.time==paused_time,"pause freezes the exhibit desk clock")
   click(Hall.REPLAY.get_center())
  click(FINISH)
  g._process(.05)
  check(hall.mode=="result" and lights.desk.data[code].plays==1,"record "+code)
  if i%2:g.back()
  else:click(Hall.LEAVE.get_center())
  await frame()
  check(hall.mode=="lobby" and game.releases==1,"return to hall from "+code)
 check(Passport.station(g.s,32).stamps==4,"four independent hall stamps")
 await snap("hall_stamps")
 g.back()

func test_lanes(id,lanes):
 var passport=lights.desk.s.extensions.lights.quay.duplicate(true)
 check(lights.desk.key=="lanes" and lanes.game_id==id-28 and lanes.mode==["guests","play","ready"][id-28],"original cabinet screen "+str(id))
 if id==28:
  await snap("guests")
  click(Vector2(282,90))
  click(Vector2(822,407))
  check(lanes.opponent==1,"choose a bowling companion")
 elif id==30:click(lanes.REPLAY.get_center())
 await frame()
 await snap("lanes_"+str(id))
 var current=lanes.cabinet
 if id==29:
  touch(4,pixel(current.START),true)
  g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
  check(lanes.mode=="paused" and not current.drag,"basketball drag cancelled on focus loss")
  var paused_time=lights.desk.time
  for step in 12:g._process(.05)
  check(lanes.mode=="paused" and lights.desk.time==paused_time,"pause freezes the arcade desk clock")
  var leave=lanes.LEAVE.get_center()
  touch(4,pixel(leave),true)
  cancel(4,pixel(leave))
  check(lights.opened and lights.finger<0 and lanes.mode=="paused","cancel on Quit keeps basketball paused")
  swipe(leave,leave-Vector2(0,100))
  check(lights.opened and lights.finger<0 and lanes.mode=="paused","drag off Quit keeps basketball paused")
  click(lanes.REPLAY.get_center())
 for i in 1500:
  if current.finished:break
  if id==28 and current.phase=="aim":swipe(current.BALL,current.BALL+Vector2(8,-191))
  if id==29 and current.phase=="aim":swipe(current.START,current.START+Vector2(197,-173))
  if id==30:
   for hole in current.holes.keys():
    if current.holes[hole].kind!=2:click(current.center(hole))
  g._process(.05)
 check(lanes.mode=="result" and current.score>0,"complete an arcade round "+str(id))
 var record=Passport.station(g.s,id)
 check(record.best==current.score and record.plays==1 and record.stamps==1,"read score directly from lanes "+str(id))
 check(g.s.extensions.lights.quay==passport,"arcade does not duplicate records")
 click(lanes.REPLAY.get_center())
 check(lanes.mode=="play" and lanes.cabinet!=current,"cabinet replay")
 g.back()
 click(lanes.LEAVE.get_center())
 check(Passport.station(g.s,id)==record,"abandon without extra settlement")

func quay_tour():
 await test_stop()
 for id in [27,26,25,18,28,29,30,31,32]:
  await walk_to(id)
  if id==18:continue
  var at=f.point
  var pose=[f.heading,f.stage.orbit,f.stage.zoom,f.stage.elevation]
  if id==27:
   lights.quay_directory=DIR+"partial/"
   lights.from_quay(g,id)
   check(not lights.opened and not f.primary(g).begins_with("quay:"),"missing game hidden from street")
   lights.quay_directory=DIR
  enter_stop(id)
  if not lights.opened:return false
  var host=lights.desk.game
  if id==27:await test_round(host)
  elif id==32:await test_hall(host)
  elif id in [28,29,30]:await test_lanes(id,host)
  else:
   check(host.mode=="play" and host.code==Passport.STOPS[id],"correct game "+str(id))
   click(FINISH)
   g._process(.05)
   check(host.mode=="result" and Passport.station(g.s,id).plays==1,"finish "+str(id))
   g.back()
  check(not lights.opened and lights.quay_id<0 and g.page==f.PAGE and f.point==at and f.mode=="walk","return to same door "+str(id))
  check(pose==[f.heading,f.stage.orbit,f.stage.zoom,f.stage.elevation] and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"lens and rendering restored")
  await frame()
  check(views()==street_views and lights.finger<0 and lights.desk.game==null,"viewport and input released")
  if failed:return false
 check(crossed.size()==2,"walk both test bridges")
 var previous=g.s.extensions.lights.quay.duplicate(true)
 var day=g.s.day
 g.sim.sleep_at(3)
 check(g.s.day==day+1 and g.s.extensions.lights.quay==previous and g.sim.valid(g.s),"passport survives a new day")
 g.s.time=1200
 lights.quay_directory=DIR+"partial/"
 await frame()
 enter_stop(32)
 check(lights.desk.game.choices==["photos"],"skip missing and incomplete modules")
 await snap("hall_partial")
 g.back()
 lights.quay_directory=DIR
 await frame()
 enter_stop(32)
 var hall=lights.desk.game
 check(g.sim.night() and hall.choices.size()==4,"night gallery")
 await snap("hall_night")
 click(hall.card(2).get_center())
 var game=hall.game
 touch(3,pixel(FINISH),true)
 g.display(f.PAGE)
 g._process(.05)
 await frame()
 check(not lights.opened and not game.dragging and game.releases==1 and views()==street_views,"interrupting a drag by changing page releases the view")
 check(g.s.extensions.lights.quay==previous,"interrupted game did not settle")
 await tap(C+"menu")
 await tap(C+"guide")
 await tap(C+"quay_map")
 await snap("passport")
 g.back()
 g.back()
 await walk_to(0)
 check(f.at_cafe() and g.room<0,"walk back across the signal to the cafe")
 return true
