extends SceneTree

# Standalone host. No Life, player files, map, rewards or shared records.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Studio=preload("res://scripts/features/quay/glass.gd")
const NEXT=Vector2(870,383)
const BACK=Vector2(870,309)
const HOLD=Vector2(870,353)
const SLIDE=Vector2(780,353)
const TURN=Vector2(500,215)
const SAVE={"cash":57,"day":3,"time":904,"extensions":{"sample":[1,2,3]}}
var h=Desk.new()
var game=Studio.new()
var surface=Surface.new()
var checks=0
var failures=0
var visual=false
var folder=""
var lit_sample

class Surface extends Node2D:
 var desk
 var play=false
 var stopped=false
 var draws=0

 func recenter():
  position=(get_viewport_rect().size-Vector2(1000,500))*.5+Vector2(0,50)
  queue_redraw()

 func _draw():
  var extent=get_viewport_rect().size
  desk.box(-position.x,-position.y,extent.x,extent.y,"153849")
  desk.box(0,-50,1000,50,"183a43")
  desk.text("Glass Studio",500,-25,23,"fff4df")
  if play:
   desk.text("Esc   Exit",79,-25,18,"fff4df")
   desk.text("P   Resume" if stopped else "P   Pause",751,-25,18,"fff4df")
   desk.text("R   Restart",897,-25,18,"fff4df")
  desk.game.draw(desk)
  draws+=1

 func pause_round():
  desk.event("cancel",Vector2.ZERO)
  stopped=true
  queue_redraw()

 func step(dt):
  if not stopped:desk.step(dt)

 func _process(dt):
  if play and not stopped:
   step(dt)
   queue_redraw()

 func _input(event):
  if not play:return
  if event is InputEventKey and event.pressed and not event.echo:
   if event.keycode==KEY_P:
    if stopped:stopped=false
    else:pause_round()
   if event.keycode==KEY_R:
    stopped=false
    desk.game.restart()
   if event.keycode==KEY_ESCAPE:
    desk.game.release()
    get_tree().quit()
  elif stopped:return
  elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
   desk.event("down" if event.pressed else "up",to_local(event.position))
  elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
   desk.event("move",to_local(event.position))

func _initialize():
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAILED order ",game.order_id," / ",game.phase," / ",label)
 return ok

func tap(p):
 h.event("down",p)
 h.event("up",p)

func color_at(id):
 return Vector2(810+112*(id%2),110+74*int(id/2))

func base_at(id):
 return Vector2(810+112*id,275)

func advance(seconds):
 # Use the same bounded steps as the Desk, including the fractional last frame.
 var count=maxi(1,ceili(seconds/.05))
 for i in count:surface.step(seconds/count)

func frame():
 surface.queue_redraw()
 await process_frame
 if visual:RenderingServer.force_draw(false)

func capture(label):
 var before=surface.draws
 for i in 2:await frame()
 check(surface.draws>before,"draw "+label)
 check(h.s==SAVE and h.data.is_empty(),"read-only "+label)
 if not visual:return
 var shot=root.get_texture().get_image()
 if not check(shot!=null and shot.get_size()==root.size and shot.save_png(folder+label+".png")==OK,"capture "+label):return
 # Compare pixels inside the actual viewport, excluding the host and HUD.
 var lamp=game.art.view.get_texture().get_image()
 if not check(lamp!=null and not lamp.is_empty(),"rendered lamp "+label):return
 var mid=lamp.get_size()/2
 var light=lamp.get_region(Rect2i(mid-Vector2i(56,28),Vector2i(112,116)))
 light.resize(1,1,Image.INTERPOLATE_LANCZOS)
 var brightness=light.get_pixel(0,0).get_luminance()
 if label=="tint":lit_sample=brightness
 if label=="preview0":check(brightness>lit_sample+.025,"lighting visibly brightens the same shade")

func craft(phase,photo=false):
 var shaping=phase=="shape"
 var point=SLIDE if shaping else HOLD
 var end=point+Vector2(180*game.rules.target,0) if shaping else point
 var nodes=game.art.nodes
 var width=nodes.vessel.scale.x
 var mesh=nodes.vessel.mesh
 h.event("down",point)
 var duration=game.rules.ideal_seconds()
 for i in 10:
  advance(duration*.1)
  if shaping:h.event("move",point.lerp(end,(i+1)*.1))
 if photo:await capture(phase)
 h.event("up",end)
 check(game.review and game.rules.quality==100 and game.phase==phase,"on target "+phase)
 if phase=="blow":check(nodes.vessel.scale.x>width,"glass inflated")
 if shaping:check(mesh!=nodes.vessel.mesh,"new mesh under the jaws")
 if photo and shaping:
  advance(1.)
  await capture("cool")
  var prior=nodes.turn.basis
  h.event("down",TURN)
  h.event("move",TURN+Vector2(85,0))
  check(not prior.is_equal_approx(nodes.turn.basis),"turn the cooled glass in review")
  h.event("cancel",TURN)
 tap(NEXT)

func finish(color_id,base_id):
 tap(color_at(color_id))
 tap(base_at(base_id))
 check(game.color_id==color_id and game.base_id==base_id,"set finish")
 tap(NEXT)
 check(game.phase=="preview" and not game.done and game.score==0,"light without delivering")
 tap(NEXT)
 check(game.phase=="preview" and not game.done and game.score==0,"double tap cannot deliver while lighting")
 advance(.65)
 check(game.art.nodes.wick.visible and game.art.nodes.glow.light_energy>0.,"lit wick")
 check(h.s==SAVE and h.data.is_empty(),"no preview progress")

func deliver(expected):
 tap(NEXT)
 check(game.score==expected and game.done and game.phase=="done","deliver "+str(expected))
 var end=game.elapsed
 tap(NEXT)
 tap(BACK)
 h.event("cancel",NEXT)
 advance(.25)
 check(game.done and game.score==expected and game.elapsed==end,"locked result")

func all_orders():
 var seen=[]
 var first=game.order_id
 var view=game.art.view
 for index in 24:
  var order=[game.shape_id,game.want_color,game.want_base]
  check(order not in seen and order[0] in range(3) and order[1] in range(4) and order[2] in range(2),"distinct order")
  seen.append(order)
  check(game.phase=="intro" and game.elapsed==0. and not game.done and game.score==0 and game.retry_left,"fresh start")
  check(game.color_id==-1 and game.base_id==-1 and game.angle==0. and game.rules.points(false,false)==0,"cleared work")
  var sample=game.order_id==first
  tap(NEXT)
  for phase in ["heat","blow","shape"]:await craft(phase,sample)
  check(game.phase=="finish" and not game.art.nodes.wick.visible,"finish before lighting")
  if sample:
   tap(NEXT)
   check(game.phase=="finish","empty choices")
   tap(color_at(3))
   tap(NEXT)
   check(game.phase=="finish","missing base")
   finish(3,1)
   await capture("mismatch")
   tap(BACK)
   check(game.phase=="finish" and game.lit_time==0. and not game.art.nodes.wick.visible,"edit before delivery")
   tap(color_at(order[1]))
   tap(base_at(order[2]))
   await capture("tint")
  finish(order[1],order[2])
  if game.order_id in [0,10,17,19]:await capture("preview"+str(game.order_id))
  if sample:
   h.event("down",TURN)
   h.event("move",TURN+Vector2(121,0))
   h.event("cancel",TURN)
   check(game.angle==0.,"cancel rotation")
   h.event("down",TURN)
   h.event("up",TURN+Vector2(121,0))
   check(absf(game.angle)>1. and is_equal_approx(game.angle,game.art.nodes.turn.rotation.y),"turn lit lamp")
   await capture("turned")
   h.event("down",NEXT)
   h.event("cancel",NEXT)
   h.event("up",NEXT)
   check(not game.done and game.score==0,"cancel delivery")
  deliver(1000)
  game.restart()
  check(game.art.view==view,"reuse viewport")
 check(game.order_id==first,"24-order cycle")

func extremes():
 # Same brief and finish. Only the gestures change.
 var small
 var low_score
 for over in [false,true]:
  game.restart()
  game.set_order(0)
  tap(NEXT)
  for phase in ["heat","blow","shape"]:
   var point=SLIDE if phase=="shape" else HOLD
   h.event("down",point)
   advance(5. if over else .12)
   if phase=="shape":
    point.x+=190 if over else 10
    h.event("move",point)
   h.event("up",point)
   check(game.review and game.rules.quality<100,"off target "+phase)
   tap(NEXT)
  finish(game.want_color,game.want_base)
  await capture("overblown" if over else "underblown")
  var size=game.art.nodes.vessel.scale
  tap(NEXT)
  check(game.done and game.score>=250 and game.score<1000,"craft errors reduce score")
  if over:
   check(size.x>small.x and size.y>small.y,"different finished proportions")
   check(game.score!=low_score,"graded gestures")
  else:
   small=size
   low_score=game.score

func interruptions():
 tap(NEXT)
 tap(HOLD)
 check(not game.review and game.pressed=="","ignore stray tap")
 h.event("down",HOLD)
 for dt in [-1.,0.,NAN,INF]:game.tick(h,dt)
 check(game.held==0. and game.elapsed==0.,"invalid delta")
 game.tick(h,1e8)
 check(game.rules.heat==1. and not game.review,"overheat stays bounded")
 surface.pause_round()
 var stamp=game.elapsed
 await capture("paused")
 surface.stopped=false
 h.event("up",HOLD)
 check(game.elapsed==stamp and game.rules.heat==0. and not game.review and game.retry_left,"cancel on pause")
 for outside in [Vector2(-1,200),Vector2(1000,300),Vector2(0,450),Vector2(INF,NAN)]:
  h.event("down",HOLD)
  advance(.12)
  h.event("move",outside)
  h.event("move",HOLD)
  h.event("up",HOLD)
  check(game.pressed=="" and not game.review and game.rules.heat==0.,"outside cancels")
 h.event("down",HOLD)
 advance(.3)
 h.event("down",HOLD)
 h.event("up",HOLD)
 h.event("up",HOLD)
 check(game.pressed=="" and not game.review and game.rules.heat==0.,"second finger cancels")
 # The host can also suspend ticks without ending an active press.
 h.event("down",HOLD)
 var half_time=game.rules.ideal_seconds()*.5
 advance(half_time)
 var held=game.held
 surface.stopped=true
 advance(4.)
 await frame()
 check(game.held==held and game.pressed=="hold","frozen hold")
 surface.stopped=false
 advance(half_time)
 h.event("up",HOLD)
 check(game.review and game.rules.quality==100,"resume hold without a time jump")
 tap(NEXT)
 var heat=game.rules.heat
 h.event("down",HOLD)
 advance(7.)
 h.event("cancel",HOLD)
 h.event("up",HOLD)
 check(game.rules.air==0. and game.rules.heat==heat and not game.review,"cancel long breath")
 h.event("down",HOLD)
 advance(.15)
 h.event("up",HOLD)
 check(game.review and game.rules.quality<100,"short breath")
 await capture("retry")
 tap(BACK)
 check(not game.review and not game.retry_left and game.rules.air==0. and game.rules.heat==heat,"retry just this step")
 await craft("blow")
 h.event("down",SLIDE)
 h.event("move",Vector2(991,353))
 check(game.rules.pinch==1.,"clamp drag")
 h.event("cancel",SLIDE)
 h.event("up",SLIDE)
 check(game.rules.pinch==0. and not game.review,"cancel neck")
 h.event("down",SLIDE)
 h.event("up",SLIDE+Vector2(180*game.rules.target,0))
 var rushed=game.rules.quality
 tap(BACK)
 check(rushed<100 and game.review and not game.retry_left,"fast drag and spent retry")
 tap(NEXT)
 finish(game.want_color,game.want_base)
 deliver(700+3*rushed)
 game.restart()
 tap(NEXT)
 await craft("heat")
 await craft("blow")
 h.event("down",SLIDE)
 advance(5.)
 h.event("up",SLIDE+Vector2(180*game.rules.target,0))
 check(game.rules.quality<100 and game.rules.quality!=rushed,"slow drag")
 tap(BACK)
 await craft("shape")
 finish((game.want_color+1)%4,game.want_base)
 deliver(850)
 game.restart()
 tap(NEXT)
 for step in ["heat","blow","shape"]:await craft(step)
 finish(game.want_color,1-game.want_base)
 deliver(900)

func inclusive_edges():
 var r=Studio.Rules.new()
 for shape in 3:
  r.reset(shape)
  for phase in ["heat","blow","shape"]:
   r.begin(phase)
   for side in [-1,1]:
    var edge=r.target+side*r.tolerance
    var fraction=1.+side*r.PACE_MARGIN if phase=="shape" else edge/r.target
    r.update(r.ideal_seconds()*fraction,edge)
    check(r.in_band() and r.quality==100,phase+" inclusive gauge edge")
    r.update(r.ideal_seconds()*fraction*(1.+side*.1),edge+side*.01)
    check(r.quality<100,phase+" beyond gauge edge")
   r.update(r.ideal_seconds(),r.target)
   r.commit()
   r.commit()
  check(r.points(true,true)==1000,"idempotent rule commit")

func mouse_button(point,down):
 var event=InputEventMouseButton.new()
 event.position=surface.to_global(point)
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=down
 surface._input(event)

func play_controls():
 # Exercise the standalone host shortcuts without dispatching OS events.
 surface.play=true
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_P
 surface._input(key)
 check(surface.stopped and game.pressed=="","pause shortcut cancels gesture")
 surface._input(key)
 check(not surface.stopped and game.phase=="heat","resume shortcut")
 h.event("down",HOLD)
 advance(.5)
 key.keycode=KEY_R
 surface._input(key)
 h.event("up",HOLD)
 check(game.phase=="intro" and game.pressed=="" and game.rules.heat==0.,"restart in gesture")
 mouse_button(NEXT,true)
 mouse_button(TURN,false)
 check(game.phase=="intro","release outside start button")
 mouse_button(NEXT,true)
 mouse_button(NEXT,false)
 check(game.phase=="heat","host offsets for the start button")
 mouse_button(HOLD,true)
 advance(.2)
 var move=InputEventMouseMotion.new()
 move.position=surface.to_global(TURN)
 move.button_mask=MOUSE_BUTTON_MASK_LEFT
 surface._input(move)
 mouse_button(HOLD,false)
 check(not game.review and game.rules.heat==0.,"moving off heat button cancels")
 surface.play=false

func remount(night):
 var old=weakref(game.art.view) if game.art.view else null
 if night:h.s.time=1260
 game.mount(h,surface)
 if night:
  check(h.s.time==1260,"read-only night mount")
  h.s.time=SAVE.time
  game.set_order(0)
  await capture("night")
 await frame()
 await frame()
 check((not old or not old.get_ref()) and surface.get_child_count()==1,"single viewport after mount")
 check(game.phase=="intro" and not game.done and game.art.camera.is_current(),"fresh camera on remount")
 tap(NEXT)
 h.event("down",HOLD)
 var view=weakref(game.art.view)
 var camera=weakref(game.art.camera)
 game.release()
 game.release()
 h.event("up",HOLD)
 check(game.order_id==-1 and game.pressed=="" and game.score==0 and game.elapsed==0.,"no round after exit")
 await frame()
 await frame()
 check(not view.get_ref() and not camera.get_ref() and surface.get_child_count()==0,"release during input")

func run():
 var args=OS.get_cmdline_user_args()
 surface.play="--play" in args
 visual="--visual" in args
 if not surface.play and ("--smoke" not in args or "--coast" not in args):
  quit(2)
  return
 if visual:
  folder=OS.get_environment("HOME")+"/glass-%dx%d/"%[root.size.x,root.size.y]
  check(DirAccess.make_dir_recursive_absolute(folder)==OK,"screenshot directory")
 h.s=SAVE.duplicate(true)
 h.game=game
 h.ui=surface
 surface.desk=h
 root.add_child(surface)
 root.size_changed.connect(surface.recenter)
 surface.recenter()
 game.mount(h,surface)
 if surface.play:
  root.focus_exited.connect(surface.pause_round)
  root.focus_entered.connect(func():surface.stopped=false)
  return
 game.set_order(0)
 advance(5.)
 check(game.elapsed==0. and game.phase=="intro","idle instructions")
 check(game.art.view.own_world_3d and game.art.camera.is_current(),"private camera")
 await capture("intro")
 inclusive_edges()
 await all_orders()
 await interruptions()
 await extremes()
 game.restart()
 tap(NEXT)
 h.event("down",HOLD)
 advance(.5)
 play_controls()
 await remount(true)
 await remount(false)
 check(h.s==SAVE and h.data.is_empty(),"no persistent changes")
 surface.free()
 print("Glass Studio: ",checks-failures," passed / ",checks," checks, failures=",failures)
 quit(1 if failures else 0)
