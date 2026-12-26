extends SceneTree

# --smoke --coast [--visual] or --play. No life simulation or save files.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Dash=preload("res://scripts/features/quay/dash.gd")
const START=Vector2(500,382)
const LEFT=Vector2(110,382)
const RIGHT=Vector2(890,382)
# One target X per crossing plane, followed by the finish.
const LINE=[-2.,1.,3.5,2.,-3.,-4.,-5.,1.,4.5,3.,-3.5,0.,3.,4.,5.,0.,-2.5,-5.,1.,4.,-.5,-3.5,0.,0.]
var h=TestDesk.new()
var game=Dash.new()
var r=game.race
var visual=false
var playing=false
var stopped=false
var checks=0
var failures=0
var scores=[]

class TestDesk extends Desk:
 var labels=""
 func text(value,x,y,size=18,color="183a43",width=900):
  labels+=str(value)+" "
  super.text(value,x,y,size,color,width)

class Canvas extends Node2D:
 func _draw():get_tree().paint()
 func _input(event):get_tree().handle(event)
 func _process(dt):
  var host=get_tree()
  if host.playing and not host.stopped:
   host.step(minf(.1,dt))
   queue_redraw()

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func records():
 if scores.is_empty():return ""
 var best="Best %d"%scores.max()
 if game.done and scores.size()>1:best+="   ·   Prev %d"%scores[-2]
 return best

func paint():
 # As in Town Life, fill the space outside the fixed playfield.
 var origin=h.ui.position
 var field=root.get_visible_rect().size
 h.box(-origin.x,-origin.y,field.x,field.y,"153849")
 h.box(0,-50,1000,50,"133645")
 h.text("Esc   Back",72,-25,17,"f8f1de")
 if scores:h.text(records(),271,-25,16,"83efd4",234)
 h.text("Harbor Dash",500,-25,21,"ffe18c")
 h.text("P   Resume" if stopped else "P   Pause",786,-25,17,"f8f1de")
 h.text("R   Restart",926,-25,17,"f8f1de")
 h.labels=""
 game.draw(h)
 if stopped:
  h.box(0,0,1000,450,"0c273790")
  h.text("Paused",500,225,30,"fff9e9")

func step(dt):
 if stopped:return
 var finished=game.done
 game.tick(h,dt)
 if not finished and game.done:scores.append(game.score)

func launch():
 game.input(h,"down",START)
 game.input(h,"up",START)

func pause_run(value):
 game.input(h,"cancel",Vector2.ZERO)
 stopped=value
 h.ui.queue_redraw()

func handle(event):
 if not playing:return
 var key=0
 if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  var p=h.ui.to_local(event.position)
  if Rect2(0,-50,1000,50).has_point(p):
   if p.x<150:key=KEY_ESCAPE
   elif p.x>860:key=KEY_R
   elif p.x>710:key=KEY_P
 if key:
  match key:
   KEY_ESCAPE:
    game.release()
    quit()
   KEY_P:pause_run(not stopped)
   KEY_R:
    pause_run(false)
    game.restart()
   KEY_ENTER,KEY_SPACE:
    if not stopped:launch()
   KEY_N:h.s.time=720 if h.s.time>1000 else 1260
 if stopped:return
 if event is InputEventKey and not event.echo and event.keycode in [KEY_LEFT,KEY_RIGHT]:
  game.input(h,"down" if event.pressed else "up",LEFT if event.keycode==KEY_LEFT else RIGHT)
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  game.input(h,"down" if event.pressed else "up",h.ui.to_local(event.position))
 if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
  game.input(h,"move",h.ui.to_local(event.position))

func frame(label=""):
 for i in 2:
  h.ui.queue_redraw()
  await process_frame
  if visual:RenderingServer.force_draw(false)
 if not visual or label=="":return
 var image=root.get_texture().get_image()
 var path=OS.get_environment("HOME").path_join("dash_%dx%d_%s.png"%[root.size.x,root.size.y,label])
 check(image and image.get_size()==root.size and image.save_png(path)==OK,"capture "+label)
 print(path)

# Exercise the standalone host with window coordinates, including the
# letterbox offset and the toolbar. Game events below use local coordinates.
func host_controls():
 playing=true
 var mouse=InputEventMouseButton.new()
 mouse.button_index=MOUSE_BUTTON_LEFT
 for point in [START,LEFT,Vector2(782,-25)]:
  mouse.position=h.ui.to_global(point)
  mouse.pressed=true
  handle(mouse)
  if point==START:
   mouse.pressed=false
   handle(mouse)
   check(r.racing,"mouse launch")
  elif point==LEFT:
   step(.2)
   check(r.x<0.,"mouse left pad")
 check(stopped and not game.held and r.steering==0.,"toolbar pauses and releases")
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_P
 handle(key)
 key.keycode=KEY_RIGHT
 handle(key)
 step(.5)
 check(not stopped and r.vx>0.,"keyboard resume and right")
 key.keycode=KEY_R
 handle(key)
 check(not r.racing and not game.held and r.distance==0.,"keyboard restart")
 playing=false

func controls():
 step(60.)
 check(r.elapsed==0. and r.distance==0. and not game.done,"no automatic start")
 for kind in ["cancel","move","focus"]:
  game.input(h,"down",START)
  if kind=="focus":root.focus_exited.emit()
  else:game.input(h,kind,LEFT)
  game.input(h,"up",START)
  check(not r.racing,"disarmed launch "+kind)
 launch()
 game.input(h,"move",RIGHT)
 check(r.racing and not game.held and r.steering==0.,"move needs a touch")
 game.input(h,"down",LEFT)
 step(.23)
 check(game.held and r.x<0. and r.vx<0.,"hold left")
 game.input(h,"move",Vector2(650,382))
 check(r.steering>0. and r.steering<1.,"partial turn")
 game.input(h,"move",RIGHT)
 step(.5)
 check(r.vx>0. and r.steering==1.,"reverse")
 game.input(h,"up",RIGHT)
 step(.3)
 check(not game.held and r.steering==0. and r.vx==0.,"release straightens")
 for kind in ["cancel","move","focus"]:
  game.input(h,"down",RIGHT)
  if kind=="focus":root.focus_exited.emit()
  else:game.input(h,kind,Vector2(-1,50))
  game.input(h,"move",RIGHT)
  check(not game.held and r.steering==0.,"lost touch "+kind)
 game.input(h,"down",LEFT)
 pause_run(true)
 var snap=state()
 step(80.)
 await frame()
 check(state()==snap and not game.held and r.steering==0.,"pause freezes clock and cancels touch")
 pause_run(false)
 step(.2)
 check(r.elapsed>snap[1] and r.vx==0.,"resume straight")

func state():
 return [game.score,r.elapsed,r.distance,r.x,r.gates,r.jumps,r.bumps,r.cursor]

func locked():
 var snap=state()
 var count=scores.size()
 launch()
 game.input(h,"down",LEFT)
 step(90.)
 check(game.done and not r.racing and not game.held and state()==snap and count==scores.size(),"locked once")

func restart():
 game.restart()
 check(state()==[0,0.,0.,0.,0,0,0,0] and not game.done and not r.racing and not r.timed_out and r.result.count(0)==23,"fresh race")

func visible_mark(label):
 var scene=game.scene
 var mark=scene.nodes[r.cursor]
 var projected=scene.camera.unproject_position(mark.global_position)*scene.rect.size/Vector2(scene.view.size)
 check(mark.visible and Rect2(0,92,1000,235).has_point(projected),"approach in view "+label)
 check(h.labels.contains(str(game.score)) and h.labels.contains("km/h"),"instruments "+label)

func straight():
 restart()
 launch()
 for i in 450:
  step(.1)
  if r.bumps>0:break
 check(r.bumps==1 and r.speed<11. and r.hit>0. and r.combo==0,"collision slows and breaks streak")
 await frame("impact")
 step(.25)
 check(r.bumps==1 and r.hit>0.,"impact grace")
 step(45.)
 check(game.done and r.distance==600. and r.bumps==9 and r.gates==2 and r.jumps==2,"straight run")
 print("Straight ",state())
 locked()

func steer(side):
 if side!=0:
  game.input(h,"move" if game.held else "down",LEFT if side<0 else RIGHT)
 elif game.held:game.input(h,"up",START)

func follow_cues():
 restart()
 launch()
 # Check the on-screen direction five times a second, with no route data.
 for i in 280:
  steer(Dash.UI.cue(r))
  for j in 12:step(1./60.)
  if game.done:break
 check(game.done and r.distance==600. and not r.timed_out,"follow the guide to the finish")
 check(r.gates==12 and r.jumps==3 and r.bumps==0,"guide clears every mark")
 print("Guide 200ms ",state())
 locked()

func route(n):
 restart()
 launch()
 var shots={16:"gate",35:"boom",81:"ramp",105:"jump",119:"landing",242:"night",582:"finish_line"}
 var samples=shots.keys()
 for i in 560:
  var error=LINE[r.cursor]-r.x-r.vx*.105
  steer(signf(error) if absf(error)>.55 else 0.)
  # Same tenth-second steering samples, multiple display step sizes.
  for j in n:step(.1/n)
  if n==3 and samples and r.distance>=samples[0]:
   var label=shots[samples.pop_front()]
   if label=="night":h.s.time=1260
   await frame(label)
   if label in ["gate","boom","ramp"]:visible_mark(label)
   if label=="jump":
    check(r.height()>2. and game.scene.nodes.boat.position.y>2. and r.boost>0.,"ramp lifts boat")
   if label=="landing":
    check(r.height()==0. and game.scene.nodes.spray.visible and r.boost>0.,"splash down at speed")
   if label=="night":
    check(game.scene.scene_key==true,"night harbor")
    h.s.time=720
  if game.done:break
 check(game.done and r.distance==600. and r.elapsed>=30. and r.elapsed<=40.,"finish time")
 check(r.gates==12 and r.jumps==3 and r.bumps==0 and r.cursor==23,"all gates, ramps, no hits")
 check(game.score==25933 and r.result.count(1450)==3 and r.result.count(-1)==8,"points and route")
 if n==3:
  await frame("finish")
  check(h.labels.contains(str(game.score)) and h.labels.contains("Finish"),"visible finish score")
  check(game.scene.nodes.burst1.visible,"paper burst on arrival")
 print("Route ",n," steps/100ms ",state())
 locked()
 return state()

func edges():
 restart()
 launch()
 game.input(h,"down",RIGHT)
 step(1.4)
 check(r.bumps==1 and r.hit>0.,"pier impact")
 step(.65)
 check(r.bumps==1 and is_equal_approx(r.x,r.EDGE),"holding pier does not spam hits")
 step(80.)
 check(game.done and r.timed_out and r.elapsed==55. and r.distance<600. and r.bumps>1,"timeout after repeated impacts")
 locked()
 await frame()
 check(h.labels.contains("Time up") and h.labels.contains(str(game.score)),"visible timeout score")
 # A marginal crossing enters the post by the end of this step.
 restart()
 launch()
 r.distance=24.98
 r.speed=19.7
 r.x=-2.+r.CLEAR-.03
 r.vx=10.7
 step(r.STEP)
 check(r.gates==1 and r.x+2.>r.CLEAR and r.bumps==0,"crossing uses interpolated X")
 # At the fourth gate the left post sits only 10 cm from the course edge.
 # Touching both in one step must not apply the penalty twice.
 restart()
 launch()
 r.cursor=6
 r.distance=r.COURSE[r.cursor][0]-.05
 r.speed=19.7
 r.x=-r.EDGE+.01
 game.input(h,"down",LEFT)
 r.vx=-4.
 step(r.STEP)
 check(r.cursor==7 and r.bumps==1 and r.speed>8. and r.hit>0.,"one impact at pier and post")
 # Skim the lip just outside the scoring width. The boat settles back
 # without a jump award or a sudden metre-high drop.
 restart()
 launch()
 r.cursor=3
 r.distance=90.
 r.speed=19.7
 r.x=r.COURSE[r.cursor][1]+r.RAMP+.1
 var peak=0.
 var change=0.
 for i in 60:
  var prev=r.height()
  step(r.STEP)
  peak=maxf(peak,r.height())
  change=maxf(change,absf(r.height()-prev))
 check(peak>.8 and change<.06 and r.height()==0. and r.jumps==0 and r.boost==0.,"graze without launch")

func center_field():
 h.ui.position=((root.get_visible_rect().size-Vector2(1000,500))*.5).round()+Vector2(0,50)

func run():
 var args=OS.get_cmdline_user_args()
 playing="--play" in args
 visual="--visual" in args
 if (not playing and not ("--smoke" in args and "--coast" in args)) or ((playing or visual) and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 h.s={"time":720,"cash":123}
 h.ui=Canvas.new()
 root.add_child(h.ui)
 center_field()
 game.mount(h,root)
 if playing:
  root.size_changed.connect(center_field)
  root.focus_exited.connect(pause_run.bind(true))
  return
 await frame("dock")
 var stage=game.scene
 var view=stage.view
 if check(is_instance_valid(view) and view.own_world_3d and stage.camera and stage.rect==Desk.FIELD,"mounted harbor"):
  check(h.labels.contains("Launch") and h.labels.contains("600"),"visible instructions")
  host_controls()
  await controls()
  await straight()
  check(view==stage.view,"replay reuses viewport")
  var easy=game.score
  var reference=await route(3)
  check(game.score>easy and scores.size()==2 and scores[0]==easy,"two separate scores")
  check(records().contains("Best %d"%game.score) and records().contains("Prev %d"%easy),"best and previous scores")
  for n in [1,6,12]:check(reference==await route(n),"step independence "+str(n))
  follow_cues()
  await edges()
  restart()
  await frame("restart")
  check(stage.nodes.boat.position.z==0. and stage.camera and not game.done,"restart at dock")
  check(not stage.nodes.burst1.visible and not stage.nodes.spray.visible,"restart clears finish and wake")
  check(h.s=={"time":720,"cash":123},"state untouched")
 var old=stage.view
 var camera=stage.camera
 game.release()
 game.release()
 launch()
 step(4.)
 check(not stage.host and not stage.view and not stage.camera and not root.focus_exited.is_connected(game.suspend) and not r.racing,"release and detach")
 await process_frame
 check(not is_instance_valid(old) and not is_instance_valid(camera),"viewport and camera deleted")
 game.mount(h,root)
 await frame()
 old=stage.view
 launch()
 step(.25)
 check(is_instance_valid(old) and stage.camera and r.distance>0. and game.score==0,"remount and relaunch")
 game.release()
 h.ui.queue_free()
 await process_frame
 check(not is_instance_valid(old) and not stage.host and not root.focus_exited.is_connected(game.suspend),"release after remount")
 print("Harbor Dash: ",checks-failures," passed, failures=",failures)
 quit(1 if failures else 0)
