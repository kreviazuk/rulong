extends SceneTree

# -s tools/bay32/address/play.gd -- --smoke --coast [--zh]
# Open Mia's card, follow the route, ring, choose a greeting, then step in.
# Back returns to the pavement and holds the two-hour window. Leave ends it.
const Host=preload("res://tools/bay32/address/host.gd")

func _init():run.call_deferred()

func _open(args):
 var g=Host.new()
 g.preview=true
 root.add_child(g)
 if "--zh" in args:g.toggle_language()
 var f=g.venues.coast
 f.address.contacts(g,f)
 return g

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  printerr("Use -- --smoke --coast for an in-memory preview")
  quit(2)
  return
 print("Address preview • C or clock > Neighbors • Esc to return, then Esc on the street to exit")
 if DisplayServer.get_name()!="headless" and "--check-play" not in args:
  var game=_open(args)
  game.tree_exited.connect(quit)
  return
 var ok=true
 for close_window in [false,true]:
  var g=_open(args)
  for i in 3:await process_frame
  var f=g.venues.coast
  var porch=f.address.container
  var viewport=f.stage.viewport
  ok=ok and g.testing and not g.sim.local and g.slots==null and f.address.panel=="contacts"
  if close_window:
   # Invoke the preview's close handler without ending the test SceneTree.
   g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
  else:
   g.background=false
   var escape=InputEventKey.new()
   escape.keycode=KEY_ESCAPE
   escape.pressed=true
   g._input(escape)
   ok=ok and f.mode=="walk" and not g.is_queued_for_deletion()
   g._input(escape)
  for i in 3:await process_frame
  ok=ok and not is_instance_valid(g) and not is_instance_valid(porch) and not is_instance_valid(viewport)
 print("Address preview start/exit, failures=",int(not ok))
 quit(int(not ok))
