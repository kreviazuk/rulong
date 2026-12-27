extends SceneTree

# --smoke --coast [--empty | --solo] [--hearth] [--inside] [--zh] [--low]
# The demo always starts a separate in-memory life. It never opens a slot.
const Host=preload("res://tools/bay32/villa/host.gd")
const Life=preload("res://scripts/life.gd")
const Family=preload("res://scripts/features/neighborhood_book.gd")
const Book=preload("res://scripts/features/friend_book.gd")
const Date=Family.Date
const Story=Date.Stories
const Build=Host.Book.MODULES.build
const Plan=Build.Plan
const LILY=20
var args=OS.get_cmdline_user_args()
var g
var host
var coast

func _init():run.call_deferred()

func isolated():
 if "--smoke" in args and "--coast" in args:return true
 printerr("Use -- --smoke --coast for an isolated villa session.")
 quit(2)
 return false

# Use the same relationship milestones and purchase as in the normal game.
func household(sim):
 for kind in [1,2]:
  if not Book.plan(sim,LILY,kind,sim.s.day):return false
  if Book.finish(sim,LILY,kind,Book.PLACES[kind],true).is_empty() or not sim.sleep_at(3):return false
 if not Story.mark_read(sim,LILY) or Story.respond(sim,LILY,1).is_empty():return false
 if not sim.sleep_at(3) or not sim.sleep_at(3):return false
 if not Story.mark_read(sim,LILY) or Story.collect(sim,LILY,Story.Lines.get_story(LILY).place).is_empty():return false
 sim.reward(LILY,15)
 if not Date.express(sim,LILY,true) or not Date.book(sim,LILY,sim.s.day):return false
 if not Date.wait_until(sim,LILY) or not Date.finish(sim,LILY,0,true) or not Date.decide(sim,LILY,true):return false
 sim.rent()
 for milestone in ["live","ask","wed"]:
  if not Family.finish(sim,LILY,milestone) or not sim.sleep_at(1):return false
 return Family.family(sim.s).step=="married" and sim.valid(sim.s)

func buy(sim):
 var h=Host.Desk.new()
 h.open(sim,"build",Build)
 h.game.prompt="buy"
 h.game.confirm(h)
 return h.data.get("owned",false) and sim.valid(sim.s)

func boot(empty,with_family):
 seed(3208)
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 if not g.sim.choose_start("solo"):return false
 g.sim.s.pace=false
 if with_family or not empty:
  g.sim.s.cash=1200
  if with_family and not household(g.sim):return false
  if not empty and not buy(g.sim):return false
 root.add_child(g)
 coast=g.venues.coast
 host=Host.new()
 host.inject(g)
 if "--low" in args:coast.quality=0
 if "--zh" in args:g.toggle_language()
 g.venues.daily.open(g)
 host.open(g)
 return g.page==host.PAGE and g.testing and not g.sim.local and g.slots==null

func run():
 if not isolated():return
 if not boot("--empty" in args,"--solo" not in args and "--empty" not in args):
  printerr("Villa demo setup failed")
  quit(1)
  return
 host.command(g,"hearth" if "--hearth" in args else "build")
 if "--inside" not in args:host.command(g,"villa")
 print("Villa ready. Back returns to the room. Use its Courtyard button to revisit.")
 if "--check-exit" in args:
  for i in 4:await process_frame
  if host.desk.key=="villa":g.back()
  host.street(g)
  await process_frame
  var ok=g.page==coast.PAGE and g.sim.valid(g.s)
  await shutdown()
  print("Villa play exit, failures=",int(not ok))
  quit(int(not ok))

func shutdown():
 if host.opened:host.release(g)
 coast.close(g)
 g.queue_free()
 for i in 3:await process_frame
