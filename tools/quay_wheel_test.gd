extends SceneTree
# -s tools/quay_wheel_test.gd -- --smoke --coast
# Add --visual [--tablet] for screenshots or --play [--night] to ride manually.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Wheel=preload("res://scripts/features/quay/wheel.gd")
const Rules=preload("res://scripts/features/quay/wheel_rules.gd")
const Buttons=preload("res://scripts/features/quay/wheel_ui.gd").BUTTONS
const BAR=Vector2(0,50)
const REPLAY=Rect2(12,3,124,44)
const PAUSE=Rect2(864,3,124,44)

var h=Desk.new()
var ride=Wheel.new()
var board:Control
var stopped=false
var visual=false
var level=true
var prefix="user://wheel_"
var passed=0
var failures=0

func _init():run.call_deferred()

func check(ok,label):
 if ok:passed+=1
 else:
  failures+=1
  printerr("FAIL ",label)
 return ok

func origin():
 return ((root.get_visible_rect().size-Vector2(1000,500))*.5).round()

func paint():
 var o=origin()
 h.ui=board
 board.draw_rect(root.get_visible_rect(),Color("153849"))
 board.draw_set_transform(o+BAR)
 ride.draw(h)
 board.draw_set_transform(o)
 h.btn(12,3,124,44,"Restart","fff3d5")
 h.text("Sky Wheel",500,25,21,"fff3d5")
 h.btn(864,3,124,44,"Resume" if stopped else "Pause","fff3d5")
 if stopped or ride.done:
  h.box(335,200,330,90,"153849ef",22)
  h.text("Paused" if stopped else "Ride complete   ·   %d pts"%ride.score,500,245,22,"fff3d5")
 board.draw_set_transform(Vector2.ZERO)
 h.ui=null

func suspend():
 h.event("cancel",Vector2.ZERO)
 stopped=true

func pointer(kind,point):
 var p=point-origin()
 if kind=="down" and REPLAY.has_point(p):
  stopped=false
  ride.restart()
 elif kind=="down" and PAUSE.has_point(p):
  if stopped:stopped=false
  else:suspend()
 elif not stopped:h.event(kind,p-BAR)

func mouse(event):
 if visual and event.device!=31:return # Only test events during captures.
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  pointer("down" if event.pressed else "up",event.position)
 elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
  pointer("move",event.position)

func play():
 if not stopped:h.step(board.get_process_delta_time())
 board.queue_redraw()

func capture(label=""):
 board.queue_redraw()
 await process_frame
 if not visual:return
 RenderingServer.force_draw(false)
 await process_frame
 RenderingServer.force_draw(false)
 if label=="":return
 var img=root.get_texture().get_image()
 check(img and img.get_size()==root.size and img.save_png(prefix+label+".png")==OK,"capture "+label)

func send(kind,key):
 var pos=origin()+BAR+Buttons[key].get_center()
 if visual and kind in ["down","up"]:
  var event=InputEventMouseButton.new()
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=kind=="down"
  event.device=31
  event.position=pos
  root.push_input(event,true)
 else:pointer(kind,pos)

func tap(key):
 send("down",key)
 send("up",key)

func abort_tap(key):
 send("down",key)
 send("cancel",key)
 send("up",key)

func advance(frames):
 if stopped:return
 for i in frames:
  h.step(.05)
  var eye=ride.art.camera.global_basis
  level=level and ride.art.cabin.global_basis.is_equal_approx(Basis.IDENTITY) and absf(eye.x.y)<.0001 and eye.y.y>.9

func reach(phase):
 for i in 500:
  if ride.phase==phase:return true
  advance(1)
 return check(false,"expected "+phase+", got "+ride.phase)

# Aim using the screen-space error and the same buttons a player uses.
func aim(index):
 var camera=ride.art.camera
 for attempt in 14:
  var pixel=camera.unproject_position(Rules.LANDMARKS[index])
  var p=pixel*Vector2(1000,450)/Vector2(ride.art.view.size)
  if absf(p.x-500)<49 and Rules.FRAME.has_point(p):
   return check(p.distance_to(Rules.project(camera,index))<.1 and Rules.target(camera)==index,"projection "+str(index))
  tap("left" if p.x<500 else "right")
  advance(7)
 return check(false,"could not aim at "+Rules.NAMES[index])

func snap():
 if visual:await capture() # Render the newly aimed camera before reading its texture.
 tap("snap")
 if visual:check(ride.ui.preview!=null,"in-game photo preview")

func photograph(index,points):
 if not aim(index):return
 await snap()
 check(ride.score==points and ride.rules.found.has(index) and ride.notice_time>0,"first photo "+str(index))
 await capture(("night_" if h.s.time>=1170 else "")+Rules.NAMES[index])
 tap("snap")
 check(ride.score==points and ride.rules.found.size()*100==points,"no duplicate points")

func hunt():
 var cam=ride.art.camera
 advance(200)
 abort_tap("hunt")
 check(ride.phase=="ready" and ride.elapsed==0 and ride.score==0,"ready waits and cancel does not board")
 await capture("ready")
 tap("hunt")
 check(ride.hunt and ride.phase=="boarding","start hunt")
 if not reach("rising"):return
 send("down","snap")
 suspend()
 var frozen=cam.global_transform
 var clock=ride.elapsed
 advance(120)
 await capture("paused")
 pointer("down",origin()+PAUSE.get_center())
 send("up","snap")
 check(ride.elapsed==clock and cam.global_transform==frozen and ride.score==0,"pause freezes and cancels shutter")
 send("down","snap")
 send("move","slow")
 send("up","slow")
 check(not ride.slow and ride.score==0,"sliding off cannot activate another button")
 await photograph(1,100)
 # Between the sailboat and the lighthouse the frame is empty.
 tap("left")
 tap("left")
 advance(14)
 tap("snap")
 check(Rules.target(cam)==-1 and ride.score==100,"miss")
 advance(95)
 await photograph(0,200)
 send("down","left")
 advance(26)
 send("cancel","left")
 var yaw=ride.yaw
 advance(8)
 check(yaw<-.8 and absf(yaw)<=Rules.YAW_LIMIT and ride.yaw==yaw,"cancel stops held look")
 await capture("left")
 if not reach("summit"):return
 aim(1)
 check(is_equal_approx(ride.angle,PI) and is_equal_approx(cam.global_position.y,22.48),"highest stop")
 await capture("summit")
 await photograph(2,300)
 send("down","right")
 advance(22)
 send("up","right")
 check(ride.yaw>.8 and ride.yaw<=Rules.YAW_LIMIT,"right limit")
 await capture("right")
 if not reach("falling"):return
 advance(145)
 await capture("falling")
 if not reach("landing"):return
 check(not ride.done and ride.art.cabin.global_position.distance_to(Vector3.UP)<.001,"settle before completion")
 advance(40)
 tap("ride")
 tap("snap")
 tap("exit")
 advance(40)
 check(ride.done and ride.phase=="done" and ride.score==300 and not ride.ui.confirming,"final score locked")

func scenic():
 var old=ride.art.view
 pointer("down",origin()+REPLAY.get_center())
 check(old==ride.art.view and not ride.done and ride.angle==0 and ride.yaw==0 and ride.score==0 and ride.rules.found.is_empty(),"restart in place")
 check(ride.ui.preview==null,"no previous photo")
 tap("ride")
 var phases=[]
 var smooth=true
 var summit=0
 var previous=0.
 for i in 980:
  advance(1)
  var a=ride.angle
  var cabin=ride.art.cabin.global_transform
  var eye=ride.art.camera.global_transform
  var expected=Vector3(10*sin(a),11-10*cos(a),0)
  smooth=smooth and a>=previous and a-previous<.012 and cabin.origin.distance_to(expected)<.001 and eye.origin.distance_to(expected+Vector3.UP*1.48)<.001
  previous=a
  if phases.is_empty() or phases.back()!=ride.phase:
   phases.append(ride.phase)
   if ride.phase=="landing":await capture("landing")
  if i==203:await capture("rising")
  if ride.phase=="summit":
   summit+=1
   if summit==50:await capture("scenic")
  if ride.done:break
 check(smooth,"continuous circular motion on every step")
 check(phases==["boarding","rising","summit","falling","landing","done"] and summit>=119,"full lap with six second stop")
 check(ride.done and not ride.hunt and ride.score==0 and is_equal_approx(ride.angle,TAU),"scenic completes without input")

func slow_hunt():
 ride.restart()
 tap("motion")
 tap("hunt")
 if not reach("rising"):return
 await snap()
 tap("exit")
 send("down","end")
 ride.restart()
 send("up","end")
 check(ride.low_motion and not ride.ui.confirming and ride.phase=="ready","restart keeps preference and drops pending confirmation")
 check(ride.score==0 and ride.ui.preview==null,"restart clears active photo and score")
 tap("hunt")
 if not reach("rising"):return
 tap("slow")
 var duration=42.0/(.65*.4)
 advance(floori(duration/.05))
 check(ride.phase=="falling" and Rules.target(ride.art.camera)==1,"both speed options reach final shutter opportunity")
 send("down","snap")
 advance(1)
 send("up","snap")
 check(ride.phase=="landing" and not ride.done and ride.score==0,"shutter cannot follow finger into landing")
 advance(30)
 var clock=ride.elapsed
 tap("snap")
 advance(60)
 check(ride.done and ride.score==0 and ride.elapsed==clock and is_equal_approx(clock,duration+2.4),"unfinished hunt ends once with zero points")

func descent():
 ride.restart()
 tap("hunt")
 advance(610)
 if not check(ride.phase=="falling" and ride.score==0,"can start searching on descent"):return
 if not aim(0):return
 await snap()
 check(ride.score==100 and ride.rules.found==[0],"first photo on descent")
 advance(50)
 check(ride.ui.preview==null,"print fades away")
 if not reach("done"):return
 var transform=ride.art.camera.global_transform
 tap("snap")
 tap("right")
 advance(80)
 check(ride.done and ride.score==100 and ride.art.camera.global_transform==transform,"partial score and pose lock at the platform")

func early():
 tap("motion")
 tap("hunt")
 advance(200)
 check(ride.low_motion and ride.phase=="rising" and ride.angle<1.1,"reduced motion")
 tap("slow")
 var angle=ride.angle
 advance(40)
 check(ride.slow and ride.angle>angle and ride.angle-angle<.14,"slow still moves")
 await capture("night")
 tap("slow")
 tap("motion")
 var p=origin()+BAR+Vector2(500,220)
 pointer("down",p)
 pointer("move",p+Vector2(130,0))
 pointer("cancel",p)
 send("up","snap")
 advance(5)
 check(ride.yaw==0 and ride.score==0,"cancel drops buffered swipe and stale release")
 pointer("down",p)
 pointer("move",p+Vector2(130,0))
 advance(10)
 pointer("cancel",p)
 var yaw=ride.yaw
 advance(8)
 check(yaw<-.1 and ride.yaw==yaw and ride.score==0,"drag and cancel")
 await photograph(1,100)
 abort_tap("exit")
 check(not ride.ui.confirming,"cancel early return")
 tap("exit")
 angle=ride.angle
 tap("motion")
 tap("slow")
 check(not ride.slow and not ride.low_motion,"confirmation blocks underlying controls")
 advance(60)
 abort_tap("end")
 check(ride.ui.confirming and ride.angle==angle and not ride.done,"confirmation freezes until accepted")
 await capture("confirm")
 tap("keep")
 advance(5)
 check(not ride.ui.confirming and ride.angle>angle,"keep riding")
 tap("exit")
 tap("end")
 advance(8)
 check(ride.phase=="returning" and ride.fade>0 and not ride.done,"gradual return")
 advance(8)
 check(ride.phase=="landing" and ride.fade>.99 and ride.art.cabin.global_position.distance_to(Vector3.UP)<.001,"covered transition to platform")
 advance(40)
 check(ride.done and ride.score==100 and ride.fade==0,"early finish preserves points")

func unload():
 var view=weakref(ride.art.view)
 var cam=weakref(ride.art.camera)
 ride.release()
 ride.release()
 board.queue_redraw()
 await process_frame
 await process_frame
 check(not ride.low_motion and ride.ui.preview==null,"release clears preference and photo")
 check(not view.get_ref() and not cam.get_ref() and board.get_child_count()==0,"release private world twice")

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if not ("--smoke" in args and "--coast" in args) or ((visual or "--play" in args) and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast and a display for --visual or --play.")
  quit(2)
  return
 if "--tablet" in args:prefix+="tablet_"
 board=Control.new()
 root.add_child(board)
 board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 board.draw.connect(paint)
 h.game=ride
 h.s={"time":1240 if "--play" in args and "--night" in args else 720,"cash":123,"extensions":{}}
 var original=h.s.duplicate(true)
 ride.mount(h,board)
 if visual or "--play" in args:board.gui_input.connect(mouse)
 if "--play" in args:
  process_frame.connect(play)
  root.focus_exited.connect(suspend)
  return
 if visual:print("Screenshots ",ProjectSettings.globalize_path(prefix))
 check(ride.art.view.own_world_3d and ride.art.camera.current,"private viewport with current camera")
 for key in Buttons:
  var r:Rect2=Buttons[key]
  var visible=Rect2(origin()+BAR+r.position,r.size)
  check(Desk.FIELD.encloses(r) and (not visual or root.get_visible_rect().encloses(visible)),"inside field "+key)
 await hunt()
 await scenic()
 await descent()
 await slow_hunt()
 await unload()
 check(h.s==original,"day profile unchanged")
 h.s.time=1240
 original.time=1240
 ride.mount(h,board)
 await early()
 ride.restart()
 tap("ride")
 if reach("summit"):
  await capture("night_scenic")
  await snap()
  check(ride.notice_time>0 and ride.score==0 and ride.rules.found.is_empty(),"scenic photos never score")
  await capture("night_photo")
  send("down","right")
  advance(12)
 await unload()
 check(level,"horizontal cabin and upright camera throughout all rides and side views")
 check(h.s==original,"night profile unchanged after exiting mid-ride")
 board.queue_free()
 await process_frame
 print("Sky Wheel passed=",passed," failures=",failures)
 quit(1 if failures else 0)
