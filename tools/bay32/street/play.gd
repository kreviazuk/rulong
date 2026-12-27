extends SceneTree

# Run with -- --smoke --coast [--demo]. Normal mode leaves WASD, camera,
# touch controls, clock menu and the current street action live.
const Trial=preload("res://tools/bay32/street/trial.gd")
var g
var f

func _init():
 run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  printerr("Use -- --smoke --coast to start an in-memory game.")
  quit(2)
  return
 seed(3205)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 if not g.sim.choose_start("solo"):
  quit(2)
  return
 root.add_child(g)
 g.s.pace=false
 if DisplayServer.get_name()!="headless":
  await process_frame
  RenderingServer.force_draw(false)
 f=Trial.new()
 f.mount(g)
 if "--demo" in args:
  await demo()
  return
 f.interactive=true
 root.close_requested.connect(func():f.close(g))
 print("Street | 1 chat · 2 stroll · 3 chess · 4 sketch · 5 rain | WASD walk · Q/E turn · F approach · Enter/tap interact · L language · Esc exit")
 f.visit(g,"chat")
 g.notice("1–5  Street walks    F  Approach    L  Language")

func demo():
 g.set_process(false)
 g.set_process_input(false)
 var completed=0
 for kind in f.TOUR:
  f.visit(g,kind)
  var live=false
  for i in 820:
   g._process(.05)
   var event=f.street.event
   if not event.is_empty() and event.kind==kind and event.phase=="live":
    live=true
   if live and event.is_empty():
    completed+=1
    break
   if i%8==0:await process_frame
  print("Street demo ",kind," complete=",completed)
 f.close(g)
 await process_frame
 f.open(g)
 f.visit(g,"chess")
 for i in 160:
  g._process(.05)
  if not f.street.event.is_empty():break
 var passed=completed==f.TOUR.size() and not f.street.event.is_empty() and not g.sim.local
 if DisplayServer.get_name()!="headless":
  await process_frame
  RenderingServer.force_draw(false)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Street demo ",completed,"/5, re-entry and exit, failures=",0 if passed else 1)
 quit(0 if passed else 1)
