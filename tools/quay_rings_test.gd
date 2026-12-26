extends SceneTree

# -s tools/quay_rings_test.gd -- --smoke --coast [--visual]
# -s tools/quay_rings_test.gd -- --play [--night]  (mouse or touch)
const Desk=preload("res://scripts/features/lights/desk.gd")
const Rings=preload("res://scripts/features/quay/rings.gd")
const Rules=preload("res://scripts/features/quay/rings_rules.gd")
const EMPTY=Vector2(0,Rules.FAR_LEFT.y)
const SEED=250326
var checks=0
var failures=0
var visual=false
var booth
var game
var snapshot

# The renderer invokes _draw separately. A nested script exception can leave
# the caller running, so a valid screenshot alone cannot mark that run green.
class TestLog extends Logger:
 var clean=true
 func _log_error(_fn,_file,_line,_code,_why,_notify,kind,_traces):
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:clean=false

# Local replacement for the outer bar. Only this host offsets the canvas,
# arbitrates fingers, pauses time and consumes each end-of-round signal.
class Booth extends Node2D:
 var h=Desk.new()
 var game=Rings.new()
 var active=false
 var closed=false
 var stopped=false
 var finger=-1
 var rounds=0
 var draws=0

 func open(state,play):
  active=play
  h.game=game
  h.s=state
  game.mount(h,self)
  position=((get_viewport_rect().size-Vector2(1000,500))*.5).round()
  set_process(play)
  set_process_input(play)
  queue_redraw()

 func _draw():
  if closed:return
  h.ui=self
  var size=get_viewport_rect().size
  h.box(-position.x,-position.y,size.x,size.y,"102c3d")
  h.box(0,0,1000,50,"173749")
  h.btn(10,3,110,41,"Back","fff3cf")
  h.text("Ring Toss",232,24,23,"fff3cf")
  h.btn(720,3,128,41,"Resume" if stopped else "Pause","fff3cf")
  h.btn(860,3,128,41,"Restart")
  draw_set_transform(Vector2(0,50))
  game.draw(h)
  if stopped or game.done:
   h.box(0,0,1000,450,"15244370")
   h.box(320,178,360,94,"193146",20)
   h.text("Paused" if stopped else "Final score   %d"%game.score,500,225,29,"ffda64")
  draw_set_transform(Vector2.ZERO)
  draws+=1
  h.ui=null

 func pause(value):
  finger=-1
  game.input(h,"cancel",Vector2.ZERO)
  stopped=value and not game.done

 func restart():
  pause(false)
  game.restart()

 func advance(dt):
  if stopped or closed:return
  var ended=game.done
  game.tick(h,dt)
  if not ended and game.done:rounds+=1

 func leave():
  if closed:return
  closed=true
  pause(false)
  set_process(false)
  set_process_input(false)
  game.release()
  h.game=null
  if active:get_tree().quit()

 func pointer(kind,at,id=0):
  if kind=="down":
   if finger!=-1:return
   if at.y<50:
    if Rect2(10,3,110,41).has_point(at):leave()
    elif Rect2(720,3,128,41).has_point(at):pause(not stopped)
    elif Rect2(860,3,128,41).has_point(at):restart()
    return
   finger=id
  if id!=finger:return
  if kind in ["up","cancel"]:finger=-1
  if not stopped:game.input(h,kind,at-Vector2(0,50))

 func _process(dt):
  advance(dt)
  queue_redraw()

 func _notification(what):
  if active and not closed and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
   pause(true)

 func _input(event):
  if closed or event.device==InputEvent.DEVICE_ID_EMULATION:return
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
   var kind="down" if event.pressed else "up"
   pointer("cancel" if event.canceled else kind,to_local(event.position),-2)
  elif event is InputEventMouseMotion:
   pointer("move",to_local(event.position),-2)
  elif event is InputEventScreenTouch:
   var kind="down" if event.pressed else "up"
   pointer("cancel" if event.canceled else kind,to_local(event.position),event.index)
  elif event is InputEventScreenDrag:
   pointer("move",to_local(event.position),event.index)
  elif event is InputEventKey and event.pressed and not event.echo:
   match event.keycode:
    KEY_R:restart()
    KEY_SPACE:pause(not stopped)
    KEY_ESCAPE:leave()

func _initialize():
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func open(minutes,play=false):
 booth=Booth.new()
 root.add_child(booth)
 snapshot={"time":minutes,"cash":41,"extensions":{"sample":[1,2]}}
 booth.open(snapshot.duplicate(true),play)
 game=booth.game

func capture(label):
 var draws=booth.draws
 for i in (3 if visual else 1):
  booth.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)
 check(booth.draws>draws and booth.h.ui==null,"canvas draw "+label)
 check(booth.h.s==snapshot,"read-only life state "+label)
 if not visual:return
 var image=root.get_texture().get_image()
 if not check(image!=null and not image.is_empty(),"read pixels "+label):return
 check(image.get_size()==root.size,"native window size "+label)
 var path="user://"+label+".png"
 check(image.save_png(path)==OK,"save "+label)
 print(label," ",image.get_size()," ",ProjectSettings.globalize_path(path))

func release_booth():
 var view=game.stage.view
 var camera=view.get_camera_3d()
 var room=game.stage.room
 booth.set_process_input(true)
 press(Vector2(61,24),true)
 check(booth.closed and view.is_queued_for_deletion(),"Back releases the viewport")
 check(booth.h.ui==null and booth.h.game==null,"Back releases desk references")
 event("up",Vector2(300,200))
 booth.advance(4.)
 check(game.phase=="ready" and game.score==0 and game.rings.is_empty(),"late input after exit")
 await process_frame
 await process_frame
 check(not is_instance_valid(view) and not is_instance_valid(camera) and not is_instance_valid(room),"release 3D resources")
 game.release()
 check(booth.get_child_count()==0,"release host children")
 check(booth.h.s==snapshot,"release keeps state unchanged")
 booth.queue_free()
 await process_frame

func check_rules():
 var random=RandomNumberGenerator.new()
 random.seed=SEED
 for i in 9:
  var lane=Rules.row(i)
  var limit=Rules.INNER-Rules.RADII[lane]
  var t=random.randf_range(0.,8.)
  var pos=Rules.spot(i,t)
  var center=Rules.resolve(pos,t,{},0)
  check(center.target==i and center.outcome=="hit" and center.earned==[80,140,240][lane],"center "+str(i))
  check(Rules.resolve(pos+Vector2.RIGHT*limit,t,{},0).outcome=="hit","inner tangent "+str(i))
  check(Rules.resolve(pos+Vector2.RIGHT*(limit+.001),t,{},0).outcome=="graze","just outside "+str(i))
  check(Rules.resolve(pos+Vector2.RIGHT*(limit+2.*Rules.TUBE+.001),t,{},0).outcome=="bounce","rim bounce "+str(i))
  var seconds=Rules.travel(pos)
  var end=Rules.START+Rules.velocity(pos)*seconds+Vector3.DOWN*Rules.GRAVITY*seconds*seconds*.5
  check(end.distance_to(Rules.contact(pos))<.0001,"ballistic solution "+str(i))
  check(Rules.position_at(pos,seconds*.5).y>Rules.START.y,"arc "+str(i))
  check(Rules.aim(Rules.screen(Rules.contact(pos))).distance_to(pos)<.0001,"inverse projection "+str(i))
 var moving=Rules.spot(5,0.)
 check(Rules.resolve(moving,Rules.travel(moving),{},0).outcome!="hit","rail moves away before contact")
 check(Rules.resolve(EMPTY,0.,{},4).outcome=="miss","outside all nine prizes")
 # Frozen left prize and center slider at their closest separation.
 var t0=PI/2./1.29
 var t1=3.*t0
 var left=Rules.spot(4,t0)
 var slider=Rules.spot(5,t1)
 var frozen={4:left}
 var repeat=Rules.resolve(left,t1,frozen,1)
 var hit=Rules.resolve(slider,t1,frozen,1)
 check(repeat.target==4 and repeat.outcome=="repeat" and repeat.earned==0,"frozen rail prize")
 check(hit.target==5 and hit.outcome=="hit" and hit.earned==160,"adjacent slider still scores")
 for i in [4,5]:
  var p=left.lerp(slider,.49 if i==4 else .51)
  var bounce=Rules.resolve(p,t1,frozen,1)
  check(bounce.target==i and bounce.outcome=="bounce" and bounce.earned==0,"nearest overlapping rim "+str(i))

func check_scene():
 var view=game.stage.view
 check(view is SubViewport and view.own_world_3d and view.get_parent()==booth,"separate viewport")
 var camera=view.get_camera_3d()
 if not check(is_instance_valid(camera) and camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"active camera"):return
 for i in 9:
  var pos=game.spot(i)
  var node=game.stage.nodes[i]
  check(Vector2(node.position.x,node.position.z).distance_to(pos)<.001,"3D target "+str(i))
  var point=Rules.contact(pos)
  var pixel=camera.unproject_position(point)*Vector2(1000,450)/Vector2(view.size)
  check(pixel.distance_to(Rules.screen(point))<.5,"camera and touch plane "+str(i))
  check(Rect2(100,52,800,308).has_point(pixel-game.FACE_OFFSET),"reachable target "+str(i))

func event(kind,p):
 game.input(booth.h,kind,p)

# Feed native events through the viewport in window-local coordinates.
func press(at,down,mouse=false,canceled=false,device=0):
 var e=InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
 if mouse:e.button_index=MOUSE_BUTTON_LEFT
 else:e.index=4
 e.device=device
 e.position=booth.to_global(at)
 e.pressed=down
 e.canceled=canceled
 root.push_input(e,true)

func native_input():
 booth.set_process_input(true)
 var pause=Vector2(775,25)
 var toy=finger_for(game.spot(0))+Vector2(0,50)
 for down in [true,false]:
  press(pause,down)
  press(pause,down,true,false,InputEvent.DEVICE_ID_EMULATION)
 check(booth.stopped,"touch and emulated mouse must pause only once")
 press(pause,true,true)
 press(pause,false,true)
 check(not booth.stopped,"physical mouse resumes")
 press(toy,true,true)
 check(game.armed,"mouse can aim")
 press(toy,false,true,true)
 check(game.left==6 and game.phase=="ready" and booth.finger==-1,"mouse cancel never fires")
 press(toy,true)
 check(game.armed and booth.finger==4,"native touch can aim")
 press(toy,false,false,true)
 check(game.left==6 and game.phase=="ready" and booth.finger==-1,"touch cancellation releases finger")
 press(toy,true)
 booth.active=true
 booth.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 booth.active=false
 check(booth.stopped and game.phase=="ready" and booth.finger==-1,"window focus loss drops touch")
 booth.pause(false)
 press(toy,false)
 check(game.left==6 and game.phase=="ready","late release on return cannot toss")
 press(toy,true)
 press(toy,false)
 booth.advance(2.)
 check(game.score==80 and game.rings.has(0),"touch and toolbar offset match")
 var offset=Vector2(0,50)
 press(Rules.screen(Rules.START)+offset,true)
 var goal=game.spot(8)
 var end=drag_for(goal)+offset
 var drag=InputEventScreenDrag.new()
 drag.index=4
 drag.position=booth.to_global(end)
 root.push_input(drag,true)
 check(game.armed and game.goal.distance_to(goal)<.001,"drag from launch pad to crown")
 press(end,false)
 check(game.phase=="air" and game.left==4,"native drag spends one ring")
 booth.advance(2.)
 check(game.score==340 and game.rings.has(8),"crown and consecutive bonus")
 press(Vector2(920,25),true)
 press(Vector2(920,25),false)
 check(game.score==0 and game.left==6 and game.rings.is_empty(),"restart from toolbar")
 check(booth.h.ui==null and booth.h.game==game,"restart keeps only the game reference")
 booth.set_process_input(false)

func finger_for(goal):
 return Rules.screen(Rules.contact(goal))-game.FACE_OFFSET

func drag_for(goal):
 var start=Rules.screen(Rules.START)
 return start+(Rules.screen(Rules.contact(goal))-start)/game.GAIN

# Solve for where to aim on the sliding rail. Do not set game state.
func lead(i):
 var goal=game.spot(i)
 for n in 6:goal=Rules.spot(i,game.clock+Rules.travel(goal))
 return goal

func cancellations():
 var start=Rules.screen(Rules.START)
 var p=finger_for(game.spot(0))
 booth.advance(12.)
 check(game.phase=="ready" and game.left==6 and game.clock==0.,"no idle countdown")
 var low=Vector2(500,449)
 event("down",low)
 event("up",low+drag_for(game.spot(0))-start)
 booth.advance(game.duration+Rules.REST)
 check(game.score==80 and game.phase=="ready","reach near row from bottom on exact frame boundary")
 booth.restart()
 for bad in [start,Vector2(406,400),Vector2(-30,130),Vector2(520,22),Vector2(170,460)]:
  event("down",start)
  event("move",p)
  event("up",bad)
  check(game.left==6 and game.phase=="ready","return or out of bounds "+str(bad))
 event("down",p)
 event("cancel",Vector2.ZERO)
 event("up",p)
 check(game.phase=="ready" and game.left==6,"cancel then late up")
 event("down",p)
 event("up",Vector2(303,361))
 check(game.phase=="ready" and game.left==6,"drag a direct aim down to cancel")
 var at=start+Vector2(0,50)
 booth.pointer("down",at,2)
 booth.pointer("move",p+Vector2(0,50),2)
 var aim=game.goal
 booth.pointer("down",at,1)
 booth.pointer("up",at,1)
 check(game.armed and game.goal==aim and game.left==6,"ignore second finger")
 booth.pause(true)
 booth.advance(4.)
 booth.pause(false)
 booth.pointer("up",p+Vector2(0,50),2)
 check(game.phase=="ready" and game.left==6 and not game.armed,"background pause drops drag")
 event("down",p)
 event("up",p)
 booth.advance(.17)
 var clock=game.clock
 var ring=game.ring_position()
 booth.pause(true)
 booth.advance(10.)
 await capture("paused")
 check(game.clock==clock and game.ring_position()==ring and game.phase=="air","pause holds flight")
 booth.pause(false)
 booth.advance(.1)
 check(game.clock>clock and game.phase=="air","resume flight")
 booth.restart()
 check(game.phase=="ready" and game.clock==0. and game.left==6,"restart during flight")

func timing_and_rails():
 # The same release must score the same on a fast display or a long frame.
 var start=Rules.screen(Rules.START)
 for fps in [1,24,30,60,120]:
  event("down",start)
  booth.advance(.17)
  var point=lead(4)
  event("up",drag_for(point))
  for n in 3*fps:
   booth.advance(1./fps)
   if game.phase=="ready":break
  check(game.score==140 and game.spot(4).distance_to(point)<.001,"contact at %d Hz"%fps)
  booth.restart()
 for goal in [Rules.FAR_LEFT,Rules.NEAR_RIGHT,EMPTY]:
  var p=drag_for(goal)
  event("down",start)
  event("up",p)
  booth.advance(game.duration)
  check(game.phase=="rest" and game.goal.distance_to(goal)<.001,"reach edge "+str(goal))
  var inside=true
  for frame in 20:
   var ring=game.ring_position()
   var pos=Vector2(ring.x,ring.z)
   inside=inside and pos==pos.clamp(Rules.FAR_LEFT,Rules.NEAR_RIGHT)
   booth.advance(Rules.REST/20.)
  check(inside,"deflection stays between rails "+str(goal))
  if goal==EMPTY:check(game.score==0 and game.outcome=="miss","rail cannot award points")
  booth.restart()

func sample_round():
 var outcomes=["hit","hit","graze","bounce","miss","repeat"]
 var points=[80,160,0,0,0,0]
 var start=Rules.screen(Rules.START)
 var caught=Vector2.ZERO
 for i in 6:
  event("down",start)
  booth.advance(.25)
  if i==0:
   await capture("hold")
   check(game.ui.path_dots.visible and game.ui.guide.visible and not game.armed,"hold previews without firing")
  var pos=[game.spot(0),lead(5),game.spot(2)+Vector2(.62,0),game.spot(7)-Vector2(.97,0),EMPTY,game.spot(0)][i]
  var p=drag_for(pos)
  event("move",p)
  check(game.phase=="aim" and game.armed and game.goal.distance_to(pos)<.001,"drag aims "+str(i))
  event("down",Vector2(500,100))
  check(game.goal.distance_to(pos)<.001,"duplicate press "+str(i))
  if i==0:
   await capture("aim")
   check(game.ui.guide.visible,"landing preview while armed")
   var path=game.ui.path_dots.multimesh
   check(path.visible_instance_count>0 and path.visible_instance_count<=path.instance_count,"trajectory batch limits")
   var landing=game.ui.guide.position
   check(Vector2(landing.x,landing.z).distance_to(pos)<.001,"projected landing center")
   # The dummy renderer cannot read back GPU instance transforms.
   if visual:
    for j in path.visible_instance_count:
     var u=float(j+1)/(path.visible_instance_count+1)
     check(path.get_instance_transform(j).origin.distance_to(Rules.position_at(pos,u*game.duration))<.001,"preview matches flight "+str(j))
  if i==1:await capture("moving")
  event("up",p)
  event("up",p)
  event("down",p)
  event("up",p)
  check(game.phase=="air" and game.left==5-i,"spend exactly one "+str(i))
  booth.advance(game.duration*.45)
  check(game.ring_position().distance_to(Rules.position_at(pos,game.duration*.45))<.001,"trajectory "+str(i))
  if i==0:
   await capture("air")
   var hoop=game.stage.nodes["hoop"]
   check(hoop.visible and hoop.position.distance_to(game.ring_position())<.001,"3D hoop follows trajectory")
  booth.advance(game.duration*.55+.18)
  check(game.phase=="rest" and not game.done and game.outcome==outcomes[i],"landing "+str(i)+" got "+game.outcome)
  check(game.earned==points[i] and game.streak==(i+1 if i<2 else 0),"streak and points "+str(i))
  if i==1:
   caught=game.spot(5)
   check(caught.distance_to(pos)<.001,"evaluate moving target on contact")
  await capture("moving_hit" if i==1 else outcomes[i])
  if i>=1:
   check(game.spot(5)==caught and game.stage.nodes["won5"].visible,"caught toy stays on its mark")
  event("down",p)
  event("up",p)
  booth.advance(Rules.REST)
  check(game.done==(i==5) and game.left==5-i,"wait for sixth landing "+str(i))
 check(game.score==240 and game.rings.size()==2 and booth.rounds==1,"sample round, repeats score zero")
 await capture("done")
 var final_clock=game.clock
 for i in 4:
  event("down",start)
  event("up",Vector2(500,150))
  booth.advance(5.)
 check(game.done and game.score==240 and game.left==0 and game.clock==final_clock and booth.rounds==1,"completed once")

func replay():
 var view=game.stage.view
 booth.restart()
 check(game.stage.view==view and game.left==6 and not game.done and game.score==0 and game.streak==0 and game.rings.is_empty(),"restart without remount")
 await capture("restart")
 check(not game.stage.nodes["won5"].visible,"remove caught rings")
 var total=0
 for n in 6:
  var i=[8,7,6,5,4,3][n]
  var point=finger_for(lead(i))
  event("down",point)
  if n==0:await capture("far_aim")
  event("up",point)
  if n==0:
   booth.advance(game.duration+.22)
   await capture("crown")
  # A long frame must still use the true contact time, not the end of the frame.
  booth.advance(3.)
  total+=[240,240,140,140,140,80][n]+20*n
  check(game.score==total and game.streak==n+1 and game.rings.has(i),"perfect run "+str(n))
 check(game.done and game.score==1280 and booth.rounds==2,"highest possible score")
 await capture("perfect")
 booth.restart()
 for i in 6:
  var point=finger_for(EMPTY)
  event("down",point)
  event("up",point)
  booth.advance(3.)
 check(game.done and game.score==0 and game.left==0 and booth.rounds==3,"zero-score round also finishes")

func run():
 var flags=OS.get_cmdline_user_args()
 var headless=DisplayServer.get_name()=="headless"
 if "--play" in flags and not headless:
  open(1240. if "--night" in flags else 630.,true)
  return
 visual="--visual" in flags
 if not ("--smoke" in flags and "--coast" in flags) or (headless and visual):
  printerr("Use --smoke --coast. For --visual or --play provide a graphical display.")
  quit(2)
  return
 var log_guard=TestLog.new()
 OS.add_logger(log_guard)
 check_rules()
 open(630.)
 await capture("ready")
 check_scene()
 native_input()
 await cancellations()
 timing_and_rails()
 await sample_round()
 await replay()
 await release_booth()
 open(1240.)
 await capture("night")
 check_scene()
 event("down",Rules.screen(Rules.START))
 event("up",drag_for(game.spot(7)))
 booth.advance(.42)
 await capture("night_air")
 await release_booth()
 OS.remove_logger(log_guard)
 check(log_guard.clean,"no script or shader errors in game and draw callbacks")
 print("Quay Ring Toss: ",checks-failures," passed, failures=",failures," seed=",SEED)
 quit(mini(1,failures))
