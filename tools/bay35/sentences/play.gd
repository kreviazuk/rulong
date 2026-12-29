extends SceneTree

const Host = preload("res://tools/bay35/sentences/host.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const CUP = "083-015"
const ABSTRACT = "004-022"
const LEGACY = "unknown-legacy-sense"
const PARK = "screen/word_park/"
const GATE = "screen/coast/word_park"

var flags = OS.get_cmdline_user_args()
var headless = DisplayServer.get_name() == "headless"
var visual = false
var checks = 0
var failures = 0
var slot = "user://qa-sentences-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var host = Host.new()
var g
var f
var park
var book
var baseline
var pose
var record
var errors = Errors.new()

class Errors extends Logger:
 var found = false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
   found = true

func _init():
 run.call_deferred()

func run():
 var auto = "--auto" in flags
 if not await setup(auto):return
 if not auto:
  root.title = "Maple Bay  |  Word Park  ·  3D Sentences"
  print("Enter Word Park at stop 23. Choose Mistakes or a lesson, then the gold sentence button. The demo uses a temporary solo slot.")
  return
 check(await tour() == true,"round trip via the original gate")
 await finish("Sentences play")

func check(ok,label):
 checks += 1
 if ok:return true
 failures += 1
 printerr("FAIL ",label)
 return false

func frames(n=2):
 for i in n:
  await process_frame
  if headless:RenderingServer.force_draw(false)

# Real focus changes from other desktop windows can interrupt the automated
# tour. Only the OS window signal is compensated. Explicit notifications in
# the suspension tests still go through the actual game lifecycle.
func restore_window():
 if is_instance_valid(g) and g.quest.pauses.has(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT):
  print("Sentences auto: restore UI after external window focus loss")
  g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)

func launch():
 g = load("res://main.tscn").instantiate()
 g.sim = Slots.new(slot).open_life()
 g.set_meta("bay35_indoor_trial",true)
 root.add_child(g)
 f = g.venues.coast
 park = g.venues.word_park
 book = park.book
 await frames(3)
 check(g.testing and g.slots == null and g.sim.path == slot and g.sim.is_solo() and g.sim.local and g.language.path == "","temporary solo life with real save hooks")
 check(book.load_catalog(),"read original catalog")
 host.attach(g)

func unload():
 host.detach(g)
 f.close(g)
 g.queue_free()
 await frames(4)

func setup(auto):
 if "--smoke" not in flags or "--coast" not in flags or (headless and (not auto or visual)):
  printerr("Use -- --smoke --coast in an isolated HOME. Headless play requires --auto and no --visual.")
  quit(2)
  return false
 for path in [slot,slot.trim_suffix(".json")+"-second.json",slot+".active",slot+".bak",slot+".writing"]:
  if FileAccess.file_exists(path):
   quit(2)
   return false
 if headless:
  # Dummy windows are 1x1. Match the game's expanded logical landscape area.
  root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
  root.content_scale_size = Vector2i(1109,500)
 elif auto:root.focus_exited.connect(restore_window,CONNECT_DEFERRED)
 OS.add_logger(errors)
 seed(3540)
 await launch()
 if f.mode == "home":f.leave_home(g)
 await frames(3)
 if not check(is_instance_valid(f.stage) and f.guide.WORD_PARK == 23,"street available at station 23"):
  await finish("Sentences setup")
  return false
 if "--zh" in flags:g.toggle_language()
 g.s.pace = false
 g.s.extensions.word_park = {"known":{"004-021":true,LEGACY:true},"missed":{CUP:true,ABSTRACT:true,LEGACY:true},"last":"004-021"}
 f.point = f.guide.goal(f.stage.district,f.guide.WORD_PARK)
 f.guide.frame_stop(f,f.guide.WORD_PARK)
 f.stage.update(0.,f.point,f.heading,false,true)
 await frames(3)
 g.sim.save()
 check(g.sim.saved and g.sim.valid(g.s) and g.page == f.PAGE and f.primary(g) == "word_park","live gate and saved street checkpoint")
 record = snapshot()
 return true

func finish(label):
 await unload()
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   check(DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix)) == OK,"remove own temporary slot")
 check(not errors.found,"no script, shader or loading errors")
 OS.remove_logger(errors)
 print(label,": ",checks," checks, failures=",failures)
 quit(mini(1,failures))

func snapshot():
 return [g.s.extensions.word_park.duplicate(true),g.s.extensions.coast_position.duplicate(true),g.s.cash,g.s.pay]

func position():
 return [f.point,f.heading,f.stage.orbit,f.stage.elevation,f.stage.zoom,f.lens_state,f.pending_position,g.pos,g.room,park.mode,park.level,park.zone,park.sheet,park.spoken,park.review,park.cards].duplicate(true)

func stats():
 return [g.find_children("*","Node",true,false).size(),g.find_children("*","SubViewport",true,false).size()]

func touch(p,down,id=4,cancel=false):
 var e = InputEventScreenTouch.new()
 e.index = id
 e.position = p
 e.pressed = down
 e.canceled = cancel
 root.push_input(e,true)

func tap(p):
 touch(p,true)
 touch(p,false)

func route(id):
 for pair in g.hitboxes:
  if pair[1] != id:continue
  var p = pair[0].get_center()
  if not check(Rect2(Vector2.ZERO,g.view).encloses(pair[0]) and g.get_hit(p) == id,"usable "+id):return false
  tap(p)
  await frames(3)
  return true
 return check(false,"missing "+id+" on "+g.page+" / "+park.mode)

func enter():
 var opening = PARK+Host.OPEN
 var box = Rect2()
 for pair in g.hitboxes:
  if pair[1] == opening:box = pair[0]
 for pair in g.hitboxes:
  if pair[1] != opening:check(not box.intersects(pair[0]),"entry clear of "+pair[1])
 pose = position()
 baseline = stats()
 if not await route(opening):return false
 var a = g.quest.hunt
 if headless:check(g.view.is_equal_approx(Vector2(root.content_scale_size)),"requested logical size")
 if not check(a != null and a.phase == "menu","enter from original preview"):return false
 check(g.hitboxes.is_empty() and f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"park controls and street rendering suspended")
 print("Sentences [nodes, views] before=",baseline," active=",stats()," q=",f.quality," logical=",g.view)
 return check(stats()[1] == baseline[1]+1,"one extra room viewport")

func restored(a):
 await frames(4)
 check(g.quest.hunt == null and g.page == park.PAGE and g.is_processing_input() and g.tap_id < 0,"restored original controls")
 check(f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS,"restored street rendering")
 check(position() == pose and snapshot() == record,"page, progress, funds, lens and station unchanged")
 a.release()
 print("Sentences [nodes, views] after=",stats())
 return check(stats() == baseline,"no remaining scene or viewport after repeated release")

func button(id):
 var a = g.quest.hunt
 var name = "sentences:"+id
 if a == null or not a.hot.has(name):
  check(false,"missing "+name+" / "+(a.phase+" "+str(a.hot.keys()) if a else "outside"))
  return null
 var box = a.hot[name]
 if not check(box.has_area() and Rect2(Vector2.ZERO,g.view).grow(1.).encloses(box),"usable "+name):return null
 return box.get_center()

func press(id):
 var p = button(id)
 if p == null:return false
 tap(p)
 await frames()
 return true

func pick(chunk):
 var a = g.quest.hunt
 var index = a.task.bank.find(chunk)
 if not check(index >= 0,"bank contains "+chunk):return false
 return await press("pick:"+str(index))

func assemble(parts):
 for part in parts:
  if not await pick(part):return false
 return check(g.quest.hunt.chunks == parts,"assembled "+str(parts))

func snap(_name):
 pass

# Drive the normal animation clock in small increments to bound the duration
# of the unattended tour, even with uncapped frame rates on a fast desktop.
func observe(a):
 if not check(a.phase == "acting" and a.scene.busy,"animated action"):return false
 for i in 240:
  if a.phase != "acting":break
  a.tick(g,.04)
  if i % 7 == 0:await frames(1)
 await frames(3)
 return check(a.phase == "observe" and not a.scene.busy,"completed action")

func solve(a):
 if not await assemble(a.task.answer):return false
 if not await press("run") or not await observe(a):return false
 if not check(a.verdict.ok,"accepted "+a.task.id):return false
 return await press("next")

func tour():
 if not await route(GATE) or not await route(PARK+"review"):return false
 if not check(park.review and park.cards == [book.words[CUP],book.words[ABSTRACT]],"mixed mistakes filter unknown ID"):return false
 if park.pictures.is_empty():await snap("entry")
 if not await enter():return false
 var a = g.quest.hunt
 if not await press("card") or not await press("more"):return false
 check(a.card_open and a.card_words[a.card_index] == book.words[ABSTRACT] and a.last_spoken == "Spell your name","abstract mistake still available for review")
 check(a.scene.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"original cards freeze the stage")
 if not await press("prev") or not await press("close"):return false
 if not await press("room:kitchen") or not await press("start"):return false
 if not check(a.review and a.tasks.size() == 5 and a.task.target == "Put the cup in the box.","review begins with the physical cup"):return false
 check(a.tasks[2].ids==[ABSTRACT] and a.tasks[2].steps[0].label=="Spell your name","review includes the missed phrase")
 var initial = a.task.duplicate(true)
 if not await press("listen"):return false
 check(a.last_spoken == a.task.target and g.testing,"English target routed through silent playback")
 if not await assemble(["Put","the cup","on","the box"]):return false
 if not await press("run"):return false
 a.command("sentences:run")
 if not await observe(a):return false
 if not check(not a.verdict.ok and a.verdict.code == "prep" and a.verdict.bad == 2 and a.history.is_empty(),"on is grammatical but misses the target"):return false
 var on_top = a.scene.items[0].position.y
 await snap("on")
 var english = a.task.target
 var old_language = g.language.chinese
 if not await press("language"):return false
 check(g.language.chinese != old_language and a.task.target == english,"switch language without changing the English task")
 if not await press("slot:2") or not await pick("in"):return false
 if not check(a.chunks == a.task.answer,"one-token correction"):return false
 if not await press("run") or not await observe(a):return false
 check(a.verdict.ok and a.scene.items[0].position.y < on_top-.2,"cup rests inside rather than on the lid")
 check(a.history.size() == 1 and not a.history[0].correct and a.history[0].errors == 1,"one recorded correction")
 await snap("in")
 var inside = a.scene.items[0].position.y
 if not await press("compare") or not await observe(a):return false
 check(a.comparing and is_equal_approx(a.scene.items[0].position.y,on_top),"compare the earlier on instruction")
 if not await press("replay") or not await observe(a):return false
 check(not a.comparing and is_equal_approx(a.scene.items[0].position.y,inside) and a.history.size() == 1,"restore the corrected placement without another attempt")
 if not await press("word:0"):return false
 check(a.last_spoken.to_lower() == "put","listen to an individual word after correction")
 if not await press("card"):return false
 if not check(a.card_open and a.card_words[a.card_index] == book.words[CUP],"same original cup card"):return false
 var part = park.regions[CUP]
 var picture = park.visual(part)
 check(part[0] == "cup" and part.size() >= 7 and (picture == null) == (a.image == null),"real picture index and availability")
 print("Sentences cup id=",CUP," picture=",part," available=",picture != null)
 if picture == null:await snap("fallback")
 if not await press("close") or not await press("next"):return false
 if not check(a.task.steps.size() == 2,"two consecutive actions"):return false
 var starts = [a.scene.items[0].position,a.scene.items[1].position]
 if not await assemble(a.task.answer) or not await press("run"):return false
 for i in 15:a.tick(g,.05)
 await frames(3)
 check(a.scene.items[0].position != starts[0] and a.scene.items[1].position == starts[1],"first object moves while second waits")
 if not await press("undo"):return false
 if not check(a.phase == "build" and not a.scene.busy and a.chunks == a.task.answer and a.history.size() == 1,"undo mid-animation with sentence intact"):return false
 check([a.scene.items[0].position,a.scene.items[1].position] == starts,"revert both props to their initial positions")
 if not await press("run") or not await observe(a):return false
 var final_pose = [a.scene.items[0].position,a.scene.items[1].position]
 if not await press("replay"):return false
 check(a.scene.step_index == 0 and a.scene.busy,"replay starts with first instruction")
 for i in 15:a.tick(g,.05)
 await snap("sequence")
 check(a.scene.items[0].position != starts[0] and a.scene.items[1].position == starts[1],"replay preserves order")
 if not await observe(a):return false
 check(a.history.size() == 2 and [a.scene.items[0].position,a.scene.items[1].position] == final_pose,"replay reaches same result without scoring twice")
 if not await press("next"):return false
 var ink = a.scene.items[0].get_child(0)
 check(ink is Label3D and ink.text=="Spell your name","original phrase printed on the prop")
 await snap("word-card")
 for i in 3:
  if not await solve(a):return false
 if not check(a.phase == "result" and a.history.size() == 5,"complete five tasks"):return false
 await snap("results")
 if not await press("retry"):return false
 check(a.phase == "build" and a.room != "kitchen" and a.task.ids == initial.ids and a.task.steps == initial.steps,"practise the same meaning in another setting")
 if not await press("exit") or not await restored(a):return false
 if not await enter():return false
 a = g.quest.hunt
 if not await press("exit") or not await restored(a):return false
 return check(book.progress == record[0] and book.missed_count == 2 and book.studied == 1,"no Word Park payment or study progress")
