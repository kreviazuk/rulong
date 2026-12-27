extends "res://tools/bay32/yacht/play.gd"

# Exercise the same real street, Desk, pointer routing and controls as play.gd.
# --smoke --coast [--visual] stores full-window images in HOME/yacht/WxH.
const Helm=preload("res://scripts/features/bay32/yacht/feedback/helm.gd")
const Labels=preload("res://scripts/features/bay32/yacht/zh.tres")
const Course=preload("res://tools/bay32/yacht/course.gd")
const Boat=preload("res://scripts/features/bay32/yacht/rules/physics.gd")
const Ledger=preload("res://scripts/features/bay32/yacht/logbook.gd")
var checks=0
var failures=0
var visual=false
var output=""
var original=[]
var life={}
var rejected=0
var callbacks=[]
var nested=[]
var frames=0

func check(condition,label):
 checks+=1
 if not condition:
  failures+=1
  printerr("FAIL ",label," / ",game.phase if game!=null else "street")
 return condition

func run():
 visual="--visual" in OS.get_cmdline_user_args()
 if visual and DisplayServer.get_name()=="headless":
  printerr("A graphics device is required for --visual")
  quit(2)
  return
 if not setup(false):return
 if visual:
  output=OS.get_environment("HOME").path_join("yacht/%dx%d"%[root.size.x,root.size.y])
  check(DirAccess.make_dir_recursive_absolute(output)==OK,"create capture directory")
 check(g.testing and not g.sim.local and not g.slots and g.language.path=="" and not voice,"in-memory solo preview")
 check(f.primary(g)=="quay:27" and f.point==Vector2(-29,29),"actual Harbor Dash entrance")
 original=street()
 life=g.s.duplicate(true)
 check(g.sim.valid(life),"old save is valid without a yacht key")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED and not g.ui.visible,"hidden street suspended")
 physics()
 ledger()
 await frame("chart")
 check(game.phase=="chart" and game.boat.pos==Boat.HOME and not g.language.chinese,"English briefing at berth")
 var layout_before=game.hot.duplicate()
 var title=Labels.line(h,"Free sailing")
 key(KEY_L)
 await frame()
 check(g.language.chinese and Labels.line(h,"Free sailing")!=title and game.hot==layout_before and g.s==life,"display-only language change")
 key(KEY_L)
 tap("light")
 step(4)
 check(game.night,"night preview")
 tap("light")
 step(4)
 check(not game.night,"day preview")
 for kind in ["route","pin"]:
  for target in [0,2,1]:
   await frame()
   tap("%s_%d"%[kind,target])
   check(game.target==target and game.target_point()==[Boat.HOME,Boat.RESCUE,Boat.WRECK][target],"set a chart destination")
 await crossing()
 await leave_and_return()
 await controls()
 await survey()
 await leave_and_return()
 await purchase()
 await leave_and_return()
 await abandon()
 check(game==null and g.s==life and h.data.is_empty(),"no game saves, clock, cash, races or marina records changed")
 check(not g.sim.local and not g.slots and g.sim.valid(g.s),"original life still valid")
 await station_choice("race")
 var lights=g.venues.lights
 check(g.page==lights.PAGE and lights.quay_id==27 and lights.desk.game.code=="dash","original race reachable")
 if lights.quay_id==27:lights.street(g)
 check(g.s.extensions.get("lights",{}).get("quay",{})==life.extensions.get("lights",{}).get("quay",{}),"no race score written")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Yacht: ",checks," checks, frames=",frames,", failures=",failures)
 quit(mini(failures,1))

func street():
 return [g.page,f.active,f.mode,f.point,f.heading,f.stage.orbit,f.stage.elevation,f.stage.zoom,f.stage.viewport]

func frame(label=""):
 for i in 3:
  if game==null:g.ui.queue_redraw()
  else:h.ui.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)
 if game!=null:
  check(is_instance_valid(game.stage.view) and game.stage.view.own_world_3d,"independent world "+label)
  check(h.ui.position.x>=-.001 and h.ui.position.y>=-.001,"safe canvas "+label)
  var screen=Rect2(-h.ui.position,root.get_visible_rect().size)
  check(game.stage.rect.is_equal_approx(screen),"full-screen 3D viewport "+label)
  var pixels=Vector2(game.stage.view.size)
  check(absf(pixels.aspect()-screen.size.aspect())<.02,"undistorted aspect ratio "+label)
  for id in game.hot:
   var r=game.hot[id]
   check(r is Rect2 and r.has_area() and Rect2(Vector2.ZERO,SIZE).encloses(r),"target fits "+id)
 if not visual or label=="":return
 var image=root.get_texture().get_image()
 var path=output.path_join(label+".jpg")
 check(image!=null and image.get_size()==root.size and image.save_jpg(path,.95)==OK,"capture "+label)
 if game==null:return
 var v=game.stage.view
 var calls=v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var primitives=v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 print("SHOT ",path," quality=",game.quality," pixels=",v.size," draws=",calls," primitives=",primitives," nodes=",v.find_children("*","Node",true,false).size())
 check(calls>0 and primitives>0,"visible geometry "+label)

func key(code,pressed=true):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=pressed
 handle(event)

func finger(id,kind,p):
 var event
 if kind=="move":event=InputEventScreenDrag.new()
 else:
  event=InputEventScreenTouch.new()
  event.pressed=kind=="down"
  event.canceled=kind=="cancel"
 event.index=id
 event.position=h.ui.position+p
 handle(event)

func tap(id):
 if not check(game.hot.has(id),"available "+id):return
 var p=game.hot[id].get_center()
 finger(5,"down",p)
 finger(5,"up",p)

func step(count):
 for i in count:
  advance(Course.STEP)
  frames+=1

func physics():
 var passage=Course.wreck()
 print("SURVEY ",passage)
 check(passage.onsite,"wreck reached on power")
 check(passage.docked and passage.speed_min>=-.0001,"forward-only southbound return")
 check(passage.hits==0 and passage.gap>0.,"no contact with markers, wreck or jetty")
 var b=Boat.new()
 var y=b.height
 b.step(.65,0.,0.)
 check(not is_equal_approx(b.height,y) and absf(b.pitch)+absf(b.roll)>.001,"wave heave, pitch and roll at anchor")
 b.reset()
 b.step(.5,1.,0.)
 check(b.speed>0. and b.speed<b.MAX_SPEED*.5,"propeller spools up")
 b.step(.35,1.,1.)
 var yaw=b.heading
 var speed=b.speed
 var peak=0.
 for i in 11:
  b.step(Boat.STEP,0.,0.)
  peak=maxf(peak,b.speed)
 check(peak>speed and peak>b.speed,"thrust fades through a brief speed peak")
 check(yaw>0 and b.heading>yaw and b.rudder<1. and b.yaw_rate>0.,"helm and hull retain angular momentum")
 b.step(.5,0.,0.)
 check(b.speed>0. and b.speed<speed,"drag, no instant stop")
 print("COAST initial=",speed," peak=",peak," after=",b.speed)
 b.pose(Vector2.ZERO,0.)
 b.step(.8,-1.,1.)
 check(b.speed<0. and b.heading<0. and b.pos.y>0.,"astern flow reverses the helm")
 for heading in [0.,PI]:
  for speed_ in [-1.,0.,1.]:
   b.pose(Boat.HOME,heading,speed_)
   check(b.can_dock(),"low-speed docking in both directions")
 for bad in [[Boat.HOME,PI*.5,0.],[Boat.HOME,0.,1.5],[Boat.HOME,PI,-2.],[Boat.HOME+Vector2(3.,0.),0.,0.]]:
  b.pose(bad[0],bad[1],bad[2])
  check(not b.can_dock(),"invalid approach "+str(bad))
 b.pose(Boat.HOME,0.)
 b.yaw_rate=.7
 check(not b.can_dock(),"unsafe yaw")
 for wall in [[Vector2(56,0),PI*.5],[Vector2(-56,0),-PI*.5],[Vector2(0,-46),0.],[Vector2(0,39),PI],[Vector2(-11,18),PI]]:
  b.reset()
  b.pose(wall[0],wall[1],b.MAX_SPEED)
  b.step(.45,1.,0.)
  check(b.hits==1 and b.impact>0. and absf(b.speed)<4.,"full-speed impact "+str(wall))
  check(absf(b.pos.x)<=60.71 and b.pos.y>=-50.71 and b.pos.y<=(22.71 if wall[0].x==-11 else 43.71),"no shore tunnelling")
 for obstacle in [[Boat.BUOYS[0],Boat.BUOY_RADIUS],[Boat.WRECK,Boat.WRECK_RADIUS],[Boat.RESCUE,Boat.RESCUE_RADIUS],[Vector2(42,-24),8.]]:
  b.reset()
  b.pose(obstacle[0]+Vector2(0.,obstacle[1]+7.),0.,b.MAX_SPEED)
  b.step(.5,1.,0.)
  check(b.hits>0 and b.pos.y-obstacle[0].y>=obstacle[1]+3.29,"swept bow "+str(obstacle))
 b.recover()
 check(b.pos.distance_to(b.HOME)>10. and b.velocity==Vector2.ZERO and not b.can_dock(),"tow stops short of berth")
 var open=Boat.new()
 b.pose(Vector2(-34,13),PI*.5,11.)
 open.pose(Vector2.ZERO,PI*.5,11.)
 for hull in [b,open]:hull.step(.5,1.,0.)
 check(b.shallow and not open.shallow and b.speed<open.speed*.75,"shallow sand slows the yacht")
 var reference=Boat.new()
 for i in 60:reference.step(1./60.,.75,.38)
 for hz in [15,20,30,60,120]:
  b.reset()
  for i in hz:b.step(1./hz,.75,.38)
  check(b.pos.distance_to(reference.pos)<.001 and is_equal_approx(b.heading,reference.heading),"fixed physics at %d Hz"%hz)

func refuse(before,after,_cost):
 rejected+=1
 before.clear()
 after.clear()
 return false

func untyped(_before,_after,_cost,value):
 return value

func accept(before,after,cost,ledger_):
 callbacks.append([before.duplicate(),after.duplicate(),cost])
 # Bound the probe even if the guard under test is accidentally removed.
 if callbacks.size()>2:return false
 nested.append([ledger_.purchase(),ledger_.land(1,true,7),ledger_.open({},500)])
 before.clear()
 after.clear()
 return true

func adapter():
 var d=Ledger.new()
 d.open({},500)
 for value in [null,1,"ok"]:
  d.commit=untyped.bind(value)
  check(not d.purchase() and not d.land(1,true,7) and d.cash==500 and d.data==game.initial(),"non-boolean callback rejected")
 var old=Node.new()
 d.commit=old.get_name
 old.free()
 check(not d.commit.is_valid() and not d.purchase() and d.cash==500 and not d.data.owned,"expired adapter cannot debit")
 d.commit=accept.bind(d)
 check(d.purchase() and d.land(1,true,7),"explicitly accepted writes")
 d.commit=Callable()
 check(callbacks.size()==2 and callbacks[0][2]==Ledger.PRICE and callbacks[1][2]==0,"one call per transaction")
 check(nested==[[false,false,false],[false,false,false]],"cannot spend, deliver or reopen during publication")
 check(d.cash==180 and d.data=={"owned":true,"trips":1,"rescues":1,"finds":7},"exactly one charge and one delivery")
 check(callbacks[0][0]==game.initial() and callbacks[0][1]==callbacks[1][0] and callbacks[1][1]==d.data,"adapter receives isolated snapshots")

func ledger():
 adapter()
 check(game.initial()==book.data and game.valid({},g.s),"old game default")
 var d=Ledger.new()
 check(d.open({},319) and not d.purchase() and d.cash==319,"insufficient funds")
 check(d.open({},500),"start purchase")
 d.commit=refuse
 check(not d.purchase() and not d.data.owned and d.cash==500,"checkout rejected atomically")
 check(not d.land(1,true,7) and d.data==game.initial(),"delivery rejected atomically")
 d.commit=Callable()
 check(d.purchase() and not d.purchase() and d.cash==180,"one charge")
 check(d.land(1,true,3) and not d.land(1,true,3) and not d.land(3,false,4),"exactly once and no skipped voyage")
 check(d.land(2,false,6) and d.data.finds==7 and d.data.rescues==1,"discovery union")
 var prior=d.data.duplicate()
 var parsed=JSON.parse_string(JSON.stringify(prior))
 check(game.valid(parsed,g.s) and d.open(parsed,180) and d.data==prior,"JSON and reload")
 parsed.clear()
 check(d.data==prior and d.data.trips is int,"detached from parsed floats")
 for pair in [["owned",1],["rescues",3],["trips",-1],["trips",1.5],["trips",INF],["finds",8],["finds",-1],["x",0]]:
  var invalid=prior.duplicate()
  invalid[pair[0]]=pair[1]
  check(not game.valid(invalid,g.s) and not d.open(invalid,0) and d.data==prior and d.cash==180,"reject "+str(pair))
 for invalid in [null,[],{"owned":true},42,"yacht"]:
  check(not game.valid(invalid,g.s),"reject partial or mistyped state")

# Invert the physical lever curve to drive with real paired touch events.
func throw_for(value):
 var fraction=(sqrt(.52*.52+4.*.48*absf(value))-.52)/.96
 return signf(value)*(.08+.92*fraction)

func drive(returning):
 var b=game.boat
 finger(11,"down",Helm.LEVER)
 finger(12,"down",Helm.WHEEL)
 for i in 1200:
  var axes=Course.pilot(b,returning)
  finger(11,"move",Helm.LEVER+Vector2.UP*Helm.TRAVEL*throw_for(axes.x))
  finger(12,"move",Helm.WHEEL+Vector2.RIGHT*Helm.LOCK*throw_for(axes.y))
  step(1)
  if not returning and i==125:await frame("wake")
  if Course.arrived(b,returning) or game.phase!="sail":break
 finger(11,"up",Helm.LEVER)
 finger(12,"up",Helm.WHEEL)
 print("DRIVE returning=",returning," seconds=",b.clock," at=",b.pos," heading=",rad_to_deg(b.heading)," m/s=",b.speed," hits=",b.hits)
 check(game.phase=="sail" and Course.arrived(b,returning) and b.hits==0,"powered passage "+str(returning))

func crossing():
 var b=game.boat
 await frame()
 var launch_at=game.hot.launch.get_center()
 finger(4,"down",launch_at)
 finger(4,"cancel",launch_at)
 finger(4,"up",launch_at)
 check(game.phase=="chart","cancel before launch")
 await frame()
 tap("launch")
 check(game.phase=="sail" and not book.data.owned and book.cash==500,"free trial")
 step(1)
 game.command(h,"dock")
 game.command(h,"rescue")
 game.command(h,"wreck")
 check(game.phase=="sail" and book.data.trips==0,"no dock before departure or remote interaction")
 await frame()
 tap("radio")
 step(1)
 await frame("radio")
 check(game.phase=="radio" and not game.acknowledged,"radio challenge")
 tap("answer_0")
 check(game.phase=="radio" and not game.acknowledged,"wrong reply is retryable")
 await frame()
 var n=spoken.size()
 tap("repeat")
 check(spoken.size()==n+1 and spoken.back()!="","radio replay without audio driver")
 await frame()
 tap("answer_1")
 check(game.phase=="sail" and game.acknowledged,"English radio reply")
 await drive(false)
 check(game.stage.nodes.swimmer.visible and not game.stage.nodes.guest.visible,"swimmer still in water")
 await frame()
 tap("rescue")
 step(14)
 check(game.phase=="rescue" and not game.rescued,"line takes time")
 game.input(h,"cancel",Vector2.ZERO)
 step(3)
 check(game.phase=="sail" and not game.rescued,"touch cancellation interrupts pickup")
 game.command(h,"rescue")
 step(9)
 root.focus_exited.emit()
 step(30)
 check(game.phase=="paused" and not game.rescued,"focus interrupts pickup")
 game.command(h,"resume")
 check(game.phase=="sail" and not game.rescued,"manual retry after suspension")
 game.command(h,"rescue")
 step(32)
 await frame("rescue")
 step(43)
 check(game.rescued and not game.delivered and book.data.rescues==0,"rescued, no credit offshore")
 check(not game.stage.nodes.swimmer.visible and game.stage.nodes.guest.visible,"passenger aboard")
 game.command(h,"rescue")
 check(game.phase=="sail","cannot duplicate pickup")
 await drive(true)
 await frame("dock")
 check(b.speed<0. and b.can_dock(),"stern-first approach under reverse power")
 book.commit=refuse
 game.command(h,"dock")
 check(game.phase=="sail" and game.rescued and not game.delivered and book.data.trips==0 and book.data.rescues==0 and rejected==3,"rejected landing retains passenger")
 book.commit=Callable()
 await frame()
 tap("dock")
 check(game.phase=="moored" and game.delivered and book.data.trips==1 and book.data.rescues==1,"one delivered passenger")
 game.command(h,"dock")
 step(4)
 check(game.phase=="moored" and book.data.trips==1 and book.data.rescues==1,"duplicate delivery ignored")
 await frame("landed")

func station_choice(id,shot=""):
 for pair in g.hitboxes:
  if pair[1]!=COUNTER:continue
  var p=pair[0].get_center()-h.ui.position
  finger(0,"down",p)
  finger(0,"up",p)
  await frame(shot)
  if not check(choosing and hot.has(id),"single 27 action opens sailing and race"):return
  var q=hot[id].get_center()
  finger(1,"down",q)
  finger(1,"up",q)
  check(not choosing,"counter choice "+id)
  return
 check(false,"station action present")

func leave_and_return():
 var before=book.data.duplicate()
 var view=game.stage.view
 var old=game
 await frame()
 tap("exit")
 step(1)
 check(game==null and street()==original and g.ui.visible,"returned to exact original street camera and position")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street rendering restored")
 await frame("street" if before.trips==1 else "")
 check(not is_instance_valid(view),"viewport freed after exit")
 old.release()
 old.tick(h,.5)
 root.focus_exited.emit()
 check(street()==original and g.s==life and before==book.data,"release idempotent, no save mutation")
 if before.trips==1:
  await station_choice("back")
  check(game==null and street()==original,"cancel station menu")
  await station_choice("board","counter")
 else:key(KEY_ENTER)
 await frame()
 check(game!=null and game!=old and game.phase=="chart" and game.boat.pos==Boat.HOME,"clean re-entry")
 check(book.data==before and not game.rescued and not game.delivered,"log persists without transient passenger")

func controls():
 key(KEY_L)
 key(KEY_3)
 key(KEY_ENTER)
 step(4)
 check(game.quality==2 and game.phase=="sail" and g.language.chinese,"high quality and Chinese")
 var b=game.boat
 var wheel=game.stage.nodes.wheel
 var rest=wheel.transform
 var left=Vector2(44,415)
 var right=Vector2(196,415)
 var throttle=Vector2(923,302)
 finger(2,"down",throttle)
 finger(3,"down",right)
 step(15)
 check(game.steer>.95 and game.throttle>.95 and b.speed>0. and b.rudder>0.,"two independent fingers")
 check(wheel.transform!=rest,"helm rotates with rudder")
 key(KEY_V)
 step(6)
 await frame("wheel_zh")
 check(game.view==1,"helm view")
 finger(8,"move",left)
 check(game.steer>.95,"unowned drag ignored")
 finger(3,"move",left)
 check(game.steer<-.95 and game.throttle>.95,"one pointer traverses steering range")
 finger(2,"up",throttle)
 check(game.throttle==0. and game.steer<-.95,"throttle release independent")
 finger(3,"move",Vector2(-1,415))
 check(game.steer==0.,"drag out releases finger")
 finger(2,"down",throttle)
 finger(3,"down",right)
 finger(2,"cancel",throttle)
 check(game.throttle==0. and game.steer==0.,"touch cancel resets both axes")
 key(KEY_W)
 key(KEY_A)
 step(6)
 check(game.steer<0 and game.throttle>0,"keyboard axes")
 background()
 var frozen=[b.pos,b.heading,b.clock,b.height]
 step(60)
 check(game.phase=="paused" and keys.is_empty() and game.steer==0. and game.throttle==0.,"background clears controls")
 check(frozen==[b.pos,b.heading,b.clock,b.height],"paused simulation is stationary")
 await frame()
 tap("resume")
 step(5)
 check(game.phase=="sail" and game.throttle==0. and game.steer==0. and b.clock>frozen[2],"resume neutral")
 key(KEY_P)
 await frame()
 tap("recover")
 step(4)
 check(game.phase=="sail" and b.pos.distance_to(Boat.HOME)>10. and not b.can_dock(),"recover in channel")
 key(KEY_N)
 key(KEY_1)
 key(KEY_V)
 step(14)
 await frame("night_low_zh")
 check(game.night and game.quality==0 and game.view==2,"low-quality night overhead")
 key(KEY_2)
 key(KEY_V)
 b.pose(Vector2(8.,5.),3.52,9.)
 key(KEY_W)
 step(32)
 key(KEY_W,false)
 await frame("harbor_zh")
 key(KEY_N)

func survey():
 var b=game.boat
 var mark=Boat.WRECK+Vector2(0,8)
 b.pose(mark,0.,5.)
 step(1)
 game.command(h,"wreck")
 check(game.phase=="sail","passing at speed cannot inspect")
 b.pose(mark,0.)
 step(5)
 await frame()
 tap("wreck")
 step(14)
 check(game.phase=="wreck" and game.mask==0,"wreck reached")
 await frame()
 tap("scan")
 step(5)
 game.command(h,"right")
 step(30)
 check(game.mask==0,"looking away interrupts scan")
 game.command(h,"left")
 step(8)
 var eye=game.stage.camera.global_position
 var rest=Vector2(game.orbit,game.lift)
 finger(8,"down",Vector2(500,250))
 finger(8,"move",Vector2(585,210))
 finger(8,"up",Vector2(585,210))
 step(12)
 check(game.orbit!=rest.x and game.lift!=rest.y,"drag around a physical wreck detail")
 var motion=eye.distance_to(game.stage.camera.global_position)
 print("INSPECTION camera travel=",motion)
 check(motion>.3,"drag moves the 3D wreck camera")
 game.command(h,"right")
 check(Vector2(game.orbit,game.lift)==rest,"changing object resets inspection angle")
 game.command(h,"left")
 for i in 3:
  await frame()
  tap("scan")
  step(32)
  check(game.found()==i+1 and book.data.finds==0,"each find remains local at sea")
  game.command(h,"scan")
  step(3)
  check(game.found()==i+1,"no duplicate find")
  await frame(["wreck_zh","scroll_zh","lantern_zh"][i])
  if i<2:game.command(h,"right")
 check(game.mask==7,"all three relics")
 game.command(h,"close")
 b.pose(Boat.HOME,PI,-.5)
 step(2)
 game.command(h,"dock")
 check(game.phase=="moored" and book.data.finds==7 and book.data.trips==2 and book.data.rescues==1,"survey safely logged facing south")
 game.command(h,"again")
 check(game.phase=="chart","one more outing")
 step(9)
 await frame()
 tap("log")
 step(1)
 check(game.phase=="archive" and book.data.finds==7,"inspect the delivered archive")
 await frame("archive_zh")
 tap("close")
 check(game.phase=="chart","leave archive")
 key(KEY_L)

func purchase():
 var before=book.cash
 await frame()
 tap("buy")
 check(game.phase=="offer" and book.cash==before,"no charge on offer")
 game.command(h,"close")
 check(game.phase=="chart" and book.cash==before,"cancel purchase")
 game.command(h,"buy")
 step(18)
 await frame("offer")
 tap("confirm")
 check(game.phase=="chart" and book.cash==before-Ledger.PRICE and book.data.owned,"optional ownership")
 game.command(h,"buy")
 game.command(h,"confirm")
 check(book.cash==before-Ledger.PRICE and g.s.cash==life.cash,"idempotent session debit")

func abandon():
 var prior=book.data.duplicate()
 check(book.data.owned and book.cash==180 and not game.hot.has("buy"),"ownership persists across re-entry")
 key(KEY_ENTER)
 key(KEY_W)
 step(62)
 key(KEY_W,false)
 check(game.boat.pos.distance_to(Boat.HOME)>10.,"owner can sail")
 key(KEY_ESCAPE)
 check(game.phase=="paused","back pauses underway")
 var view=game.stage.view
 key(KEY_ESCAPE)
 check(game.phase=="sail","back resumes from pause")
 key(KEY_ESCAPE)
 await frame()
 tap("exit")
 step(1)
 await frame()
 check(game==null and street()==original and not is_instance_valid(view),"abandon and restore")
 check(prior==book.data,"no record on abandon")
