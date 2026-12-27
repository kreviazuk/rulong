extends SceneTree

# godot -s tools/bay32/ocean/play.gd -- --smoke --coast [--auto]

func _init():
 run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 if not ("--smoke" in args and "--coast" in args):
  printerr("Use -- --smoke --coast to play without a save.")
  quit(2)
  return
 var automatic="--auto" in args
 var tour=load("res://tools/bay32/ocean/tour.gd").new()
 root.add_child(tour)
 tour.open(automatic)
 var help="1 Airport   2 Lighthouse   3 Quay   4 Pier   T Light   H Photo   Esc Exit"
 root.title="Maple Bay   |   "+help
 print(help,"   |   WASD to walk, drag to orbit, wheel to zoom")
 tour.visit(0)
 if not automatic:return
 var failed=0
 for stop in [0,1,2,3,0]:
  var key=InputEventKey.new()
  key.keycode=KEY_1+stop
  key.pressed=true
  tour._input(key)
  var reached=false
  for i in [106,174,106,20][stop]:
   tour._process(.05)
   var animal=tour.ocean.wildlife
   if stop==1:reached=reached or animal.blowing
   elif stop==3:reached=not tour.ocean.root.visible
   else:reached=reached or animal.surfaced>=2
   if i%10==0:await process_frame
  if not reached or tour.ocean.wildlife.visible:failed+=1
  if not tour.stage.can_stand(tour.f.point,tour.f.heading) or not is_instance_valid(tour.ocean.root):failed+=1
  print("Visited ",tour.STOPS[stop]," ",tour.f.point)
 var prior=tour.ocean.root
 var exit_key=InputEventKey.new()
 exit_key.keycode=KEY_ESCAPE
 exit_key.pressed=true
 tour._input(exit_key)
 await process_frame
 await process_frame
 if not tour.closed or is_instance_valid(prior):failed+=1
 tour.queue_free()
 await process_frame
 print("Ocean play: 5 stops, failures=",failed)
 quit(mini(1,failed))
