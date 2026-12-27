extends SceneTree

# Pass -- --smoke --coast. Add --auto to complete a lap and exit unattended.
var host
var game
var frames=0
var auto=false
var last_phase=""

func _init():
 start.call_deferred()

func start():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  printerr("Start the air demo with -- --smoke --coast")
  quit(2)
  return
 auto="--auto" in args
 seed(3202)
 game=load("res://main.tscn").instantiate()
 game.sim=game.Life.new(false)
 game.sim.choose_start("solo")
 root.add_child(game)
 host=load("res://tools/bay32/air/host.gd").new()
 game.add_child(host)
 host.mount(game,auto)
 host.follow=true
 if auto:host.air.time_scale=8.
 print("Air demo | C follow / walk | T 1x / 4x / 12x | G cross / clear | L sky | V quality | F8 quit")
 print("WASD walk, drag to orbit in walking view. Enter the runway during approach to trigger a go-around.")
 # Game handles ordinary controls and updates the real map before this hook.
 process_frame.connect(_after_game,CONNECT_DEFERRED)
 root.window_input.connect(_key)

func _after_game():
 if not is_instance_valid(host):return
 var dt=.05 if auto else minf(game.get_process_delta_time(),.067)
 host.advance(dt)
 if not host.stage:return
 var state=host.air.snapshot()
 if last_phase!=state.phase:
  last_phase=state.phase
  print("Air ",last_phase,"  cycles=",state.cycles,"  go-arounds=",state.go_arounds)
 if not auto:return
 frames+=1
 if state.cycles>0 or frames>=800:
  var success=state.cycles>0 and not game.sim.local
  print("Air play: frames=",frames," cycles=",state.cycles," failures=",int(not success))
  _finish(int(not success))

func _key(e):
 if auto or not e is InputEventKey or not e.pressed or e.echo:return
 if e.keycode==KEY_F8:
  _finish(0)
  return
 var f=host.f
 if game.page!=f.PAGE or f.mode!="walk" or not is_instance_valid(f.stage):return
 match e.keycode:
  KEY_C:
   host.follow=not host.follow
   if not host.follow:host.stage_pose()
  KEY_T:
   var rate=host.air.time_scale
   host.air.time_scale=4. if rate==1. else (12. if rate==4. else 1.)
   print("Air speed ",host.air.time_scale,"x")
  KEY_G:
   host.place(host.WATCH if host.air.snapshot().blocked else host.RUNWAY)
  KEY_L:
   f.preview=(f.preview+1)%3
   f.sync_light(game)
  KEY_V:
   host.detach()
   f.quality=(f.quality+1)%3
   f.rebuild(game)
   host.sync_stage()

func _finish(code):
 host.detach()
 host.f.close(game)
 game.queue_free()
 quit(code)
