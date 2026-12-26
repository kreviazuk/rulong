extends SceneTree
# --headless --audio-driver Dummy -s tools/quay_radio_test.gd -- --smoke --coast
# Replace --headless with --disable-render-loop --resolution 1544x696 or
# 1024x768 and append --visual for user://radio/ captures in a temporary HOME.
# For an interactive desk use the normal render loop and -- --smoke --coast --play [--night].
const Game = preload("res://scripts/features/quay/radio.gd")
const Rules = preload("res://scripts/features/quay/radio_rules.gd")
const Desk = preload("res://scripts/features/lights/desk.gd")
const ITEMS = [Vector2(110,238), Vector2(305,238), Vector2(500,238)]
const ASK = Vector2(900,320)
const REPLAY = Vector2(710,320)
const RETURN_ITEM = Vector2(875,399)
const SKIP = Vector2(675,399)
const CONFIRM = Vector2(805,320)
const LOWER = Vector2(805,399) # Tune in, cancel, try again, or next.
const DIAL = Vector2(814,265)
const OUT = "user://radio/"

class Studio extends Node2D:
 var desk
 var suspended := false
 var frames := 0

 func step(dt):
  if not suspended:
   desk.step(dt)

 func suspend():
  desk.event("cancel",Vector2.ZERO)
  suspended = true

 func origin():
  return ((get_viewport_rect().size - Vector2(1000,500))*0.5).round()

 func _draw():
  var size = get_viewport_rect().size
  var corner = origin()
  draw_rect(Rect2(Vector2.ZERO,size), Color("152f39"))
  draw_set_transform(corner)
  desk.box(0,0,1000,50,"204850")
  desk.text("Back",50,25,18,"fff4da")
  desk.text("Lantern Hall   /   Bay Radio",500,25,19,"fff4da")
  if not desk.game.done:
   desk.text("Resume" if suspended else "Pause",945,25,18,"fff4da")
  draw_set_transform(corner + Vector2(0,50))
  desk.game.draw(desk)
  frames += 1

# Standalone preview only. Integration uses the outer desk for these controls.
class Preview extends Studio:
 const BACK = Rect2(0,0,123,50)
 const PAUSE = Rect2(875,0,125,50)
 const REPLAY_BUTTON = Rect2(389,286,222,60)
 var pointer := -2
 var pressed := ""

 func _ready():
  get_tree().auto_accept_quit = false
  get_window().close_requested.connect(leave)
  get_window().focus_exited.connect(suspend)

 func leave():
  set_process(false)
  set_process_input(false)
  desk.game.release()
  get_tree().quit()

 func _process(dt):
  if not suspended and not desk.game.done and desk.game.phase != "ready":
   step(dt)
   queue_redraw()

 func suspend():
  pointer = -2
  pressed = ""
  if not desk.game.done: super.suspend()
  queue_redraw()

 func _draw():
  super._draw()
  if not (suspended or desk.game.done): return
  draw_set_transform(origin())
  desk.box(0,50,1000,450,"10263188")
  desk.box(315,176,370,198,"183c46",22)
  if desk.game.done:
   desk.text("Shift over",500,213,25,"fff4da")
   desk.text("%d / 300 points" % desk.game.score,500,253,21,"ffcb62")
   desk.btn(389,286,222,60,"Play again")
  else:
   desk.text("Paused",500,247,27,"fff4da")
   desk.text("Tap Resume to continue.",500,296,20,"bae6d2")

 func target(p):
  if BACK.has_point(p): return "back"
  if desk.game.done: return "again" if REPLAY_BUTTON.has_point(p) else ""
  if PAUSE.has_point(p): return "pause"
  if not suspended and Rect2(0,50,1000,450).has_point(p): return "game"
  return ""

 func _input(event):
  if event.device == InputEvent.DEVICE_ID_EMULATION: return
  var id := -1
  var kind := ""
  if event is InputEventScreenTouch:
   id = event.index
   kind = "cancel" if event.canceled else ("down" if event.pressed else "up")
  elif event is InputEventScreenDrag:
   id = event.index
   kind = "move"
  elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
   kind = "down" if event.pressed else "up"
  elif event is InputEventMouseMotion:
   kind = "move"
  else: return
  var p = event.position - origin()
  if kind == "down" and pointer == -2:
   pointer = id
   pressed = target(p)
  if id != pointer: return
  if pressed == "game":
   desk.event(kind,p-Vector2(0,50))
  elif target(p) != pressed:
   pressed = ""
  elif kind == "up":
   match pressed:
    "back": leave()
    "pause":
     if suspended: suspended = false
     else: suspend()
    "again": desk.game.restart()
  if kind == "up" or kind == "cancel":
   pointer = -2
   pressed = ""
  queue_redraw()

var host = Studio.new()
var h = Desk.new()
var game = Game.new()
var passed := 0
var failures := 0
var visual := false
var seen = {}

func _initialize():
 run.call_deferred()

func check(ok, label):
 if ok:
  passed += 1
 else:
  failures += 1
  printerr("Bay Radio failed: ", label)
 return ok

func cases():
 var rng = RandomNumberGenerator.new()
 rng.seed = 909
 var titles = {}
 var captions = {}
 for i in 6:
  var positions = {}
  var clues = {}
  for n in 64:
   var r = Rules.make_case(i,rng)
   titles[r.kind] = true
   check(r.items.size() == 3 and r.index == i, "three items for case %d" % i)
   check(r.broadcast.contains(r.place) and r.reply.contains(r.mark), "spoken clues agree with item tags")
   check(not r.wrong.is_empty() and not r.thanks.is_empty() and r.wrong != r.thanks, "distinct feedback")
   for text in [r.broadcast,r.reply,r.wrong,r.thanks]:
    captions[text] = true
   var matching = 0
   var place = 0
   var mark = 0
   for slot in r.items.size():
    var item = r.items[slot]
    if item.place == r.place: place += 1
    if item.mark == r.mark: mark += 1
    var exact = item.place == r.place and item.mark == r.mark
    check(item.kind == r.kind and Rules.matches(r,item) == exact, "rules follow visible evidence")
    if exact:
     matching += 1
     positions[slot] = true
   check(matching == 1 and place == 2 and mark == 2, "both clues needed for one solution")
   clues[[r.place,r.mark]] = true
  check(positions.size() == 3 and clues.size() == 6, "shuffled answer and clues for " + str(i))
 check(titles.size() == 6, "six different lost items")
 for text in captions:
  var lines = game.ui._wrap(h,text,322)
  check(lines.size() <= 4 and " ".join(lines) == text, "readable caption: " + text)
 for n in 32:
  var reports = Rules.deal(rng)
  var indices = {}
  for report in reports: indices[report.index] = true
  check(reports.size() == 3 and indices.size() == 3, "three distinct calls")
 for n in 6:
  check(Rules.points(n) == [100,75,50,25,25,25][n], "accuracy score %d" % n)

func capture(label):
 var before = host.frames
 host.queue_redraw()
 for i in 2:
  await process_frame
  if visual: RenderingServer.force_draw(false)
 check(host.frames > before and is_instance_valid(game.art.camera), "draw " + label)
 if not visual: return
 var img = root.get_texture().get_image()
 check(img != null and not img.is_empty() and img.save_png(OUT+label+".png") == OK, "save " + label)

func tap(pos):
 h.event("down",pos)
 h.event("up",pos)

func swipe(start, finish, cancel=false):
 h.event("down",start)
 h.event("move",finish)
 if cancel: h.event("cancel",finish)
 h.event("up",finish)

func correct_slot():
 for i in game.report.items.size():
  var item = game.report.items[i]
  if item.mark == game.report.mark and item.place == game.report.place: return i
 return -1

func fresh():
 check(game.phase == "ready" and not game.done and game.clock == 0.0, "ready for another game")
 check(game.round_index == 0 and game.score == 0 and game.reports.size() == 3, "fresh deck and score")
 clean_call()

func clean_call():
 check(game.selected == -1 and game.angle == 0.0 and not game.asked and not game.replaying,
  "empty selection and transcript state")
 check(game.mistakes == 0 and game.earned == 0, "no deductions or credit carried over")

func tune():
 fresh()
 host.step(2.0)
 check(game.clock == 0.0 and game.phase == "ready", "no time or play before tuning")
 await capture("ready")
 h.event("up",LOWER)
 swipe(LOWER,LOWER,true)
 swipe(LOWER,Vector2(450,400))
 check(game.phase == "ready", "stray release and cancelled or abandoned presses")
 var low = Vector2(700,265)
 swipe(DIAL,low)
 var dial = game.ui.tuning
 check(game.phase == "ready" and absf(dial - 0.15) < 0.04, "off-frequency station")
 swipe(low,DIAL,true)
 check(game.phase == "ready" and is_equal_approx(game.ui.tuning,dial), "dial rollback")
 swipe(low,DIAL)
 check(game.phase == "search", "tune by sliding")
 host.step(0.03)
 check(game.clock > 0, "running clock")
 await capture("search")

func inspect():
 tap(RETURN_ITEM)
 check(game.phase == "search", "no return without evidence")
 tap(ITEMS[1])
 tap(RETURN_ITEM)
 check(game.phase == "search" and game.selected == 1 and not game.asked, "check with caller first")
 tap(ASK)
 check(game.asked and not game.replaying, "ask the caller")
 await capture("ask")
 tap(REPLAY)
 check(game.replaying and game.asked, "play bulletin again")
 await capture("replay")
 tap(ASK)
 check(not game.replaying and game.asked and game.mistakes == 0, "ask again without penalty")
 swipe(ITEMS[1],ITEMS[1] + Vector2(160,0))
 var angle = game.angle
 check(absf(absf(angle)-PI) < 0.05, "half turn of the inspected item")
 await capture("rotate")
 swipe(ITEMS[0],ITEMS[0] + Vector2(65,0),true)
 check(game.selected == 1 and is_equal_approx(game.angle,angle), "cancel restores previous selection and angle")
 swipe(ITEMS[2],ASK)
 check(game.selected == 1 and is_equal_approx(game.angle,angle), "leaving display cancels rotation")
 h.event("down",ITEMS[0])
 h.event("move",ITEMS[0] + Vector2(45,0))
 check(game.selected == 0 and not is_zero_approx(game.angle), "live drag")
 var clock_at_pause = game.clock
 host.suspend()
 host.step(1.0)
 await capture("pause")
 host.suspended = false
 h.event("up",ITEMS[0])
 check(game.clock == clock_at_pause and game.selected == 1 and game.angle == angle, "pause cancels touch and freezes time")
 host.step(0.04)
 check(game.clock > clock_at_pause, "resume")

func reject_wrong():
 tap(ITEMS[(correct_slot()+1)%3])
 tap(RETURN_ITEM)
 check(game.phase == "confirm", "return requires confirmation")
 await capture("confirm")
 tap(LOWER)
 check(game.phase == "search" and game.mistakes == 0, "cancel return")
 tap(RETURN_ITEM)
 swipe(CONFIRM,CONFIRM,true)
 swipe(CONFIRM,LOWER)
 check(game.phase == "confirm" and game.mistakes == 0, "cancel touch or drag off confirmation")
 tap(CONFIRM)
 check(game.phase == "wrong" and game.mistakes == 1 and game.score == 0, "wrong return can be corrected")
 await capture("wrong")
 tap(LOWER)
 tap(ASK)
 check(game.phase == "search" and game.asked and game.mistakes == 1, "recheck without losing penalty")

func finish_call(expected):
 var kind = game.report.kind
 var slot = correct_slot()
 var reverse = kind in ["satchel","camera","book"]
 seen[kind] = true
 if game.selected != slot or not is_zero_approx(game.angle): tap(ITEMS[slot])
 tap(ASK)
 for j in 7: host.step(0.05)
 await capture(kind)
 check(game.selected == slot and is_zero_approx(game.angle), "inspect front of " + kind)
 for i in 3:
  var body = game.art.nodes[i]
  check(body.mesh != null and body.mesh.get_surface_count() > 0, "3D body: " + kind)
  var center = body.global_transform * body.get_aabb().get_center()
  var pixel = game.art.camera.unproject_position(center)
  var point = game.art.rect.position + pixel * game.art.rect.size / Vector2(game.art.view.size)
  check(point.distance_to(ITEMS[i]) < 36 and game.ui._slot(point) == i, "projected model over corresponding tag")
  var badge = game.art.nodes["badge%d" % i]
  var marking = game.report.items[i].mark + ("_back" if reverse else "")
  check(badge.mesh != null and badge.mesh == game.art.meshes[marking], "evidence on " + kind)
 if reverse:
  tap(ITEMS[slot])
  check(absf(absf(game.angle)-PI) < 0.01, "tap selected item to turn over")
  for j in 7: host.step(0.05)
  await capture(kind + "_back")
  check(game.art.nodes[slot].transform.basis.z.z < -0.99, "model turned to reveal evidence")
  tap(ITEMS[slot])
  tap(ITEMS[slot])
  check(absf(absf(game.angle)-PI) < 0.01, "repeat flip stays aligned")
 tap(RETURN_ITEM)
 tap(CONFIRM)
 check(game.phase == "thanks" and game.score == expected and not game.done, "accept once and show thanks")
 tap(CONFIRM)
 h.event("up",CONFIRM)
 host.step(0.04)
 check(game.phase == "thanks" and game.score == expected, "no repeat award")
 if game.round_index == 0 and expected == 75:
  await capture("thanks")
 tap(LOWER)

func finished(expected):
 check(game.done and game.phase == "done" and game.score == expected, "complete three calls")
 var final_clock = game.clock
 for point in [LOWER,ASK,ITEMS[0],RETURN_ITEM,CONFIRM,LOWER]: tap(point)
 host.step(1.0)
 check(game.done and game.clock == final_clock and game.score == expected, "locked result and clock")

func skip_all():
 tap(LOWER)
 tap(ASK)
 tap(SKIP)
 await capture("skip")
 check(game.phase == "skip", "skip asks first")
 tap(LOWER)
 check(game.phase == "search" and game.asked and game.round_index == 0, "cancel skip keeps progress")
 for i in 3:
  tap(SKIP)
  tap(CONFIRM)
  check(game.phase == "skipped" and game.round_index == i and game.earned == 0, "skip earns nothing")
  if i == 0: await capture("skipped")
  tap(LOWER)
 finished(0)

func play():
 # Complementary seeded deals cover all six props without replacing live game state.
 game.rng.seed = 1
 game.mount(h,host)
 var view = game.art.view
 check(is_instance_valid(view) and view.own_world_3d and view.get_parent() == host, "private viewport")
 await tune()
 await inspect()
 await reject_wrong()
 for i in 3:
  if i > 0: clean_call()
  await finish_call(75 + 100*i)
 finished(275)
 game.rng.seed = 18
 game.restart()
 fresh()
 check(game.art.view == view and host.get_child_count() == 1, "restart reuses the stage")
 tap(LOWER)
 check(game.phase == "search", "tune in button")
 for i in 3:
  await finish_call(100 + 100*i)
 finished(300)
 check(seen.size() == 6, "all six models inspected")
 game.restart()
 fresh()
 await skip_all()
 game.restart()
 tap(LOWER)
 tap(ITEMS[0])
 tap(ASK)
 tap(RETURN_ITEM)
 h.event("down",CONFIRM)
 game.restart()
 h.event("up",CONFIRM)
 fresh()
 await release_stage()

func release_stage():
 var view = game.art.view
 var camera = game.art.camera
 game.release()
 game.release()
 tap(LOWER)
 host.step(0.03)
 await process_frame
 await process_frame
 check(not is_instance_valid(view) and not is_instance_valid(camera) and host.get_child_count() == 0, "dispose viewport and camera")
 check(game.art == null and game.report.is_empty() and game.reports.is_empty() and game.score == 0, "release clears visit")

func finger(pos, down: bool, id := 1, cancel := false):
 var event = InputEventScreenTouch.new()
 event.position = host.origin() + pos
 event.index = id
 event.pressed = down
 event.canceled = cancel
 host._input(event)

func press_at(pos):
 finger(pos,true)
 finger(pos,false)

# Exercise the standalone host too, in viewport coordinates including the
# 50-pixel toolbar. Use a second pointer to try to steal the first press.
func night_shift():
 host.free()
 host = Preview.new()
 host.desk = h
 h.ui = host
 root.add_child(host)
 host.set_process(false)
 game.rng.seed = 7
 game.mount(h,host)
 press_at(Vector2(345,149))
 check(game.phase == "search", "tap the physical radio")
 finger(Vector2(305,288),true)
 finger(Vector2(500,288),true,3)
 finger(Vector2(500,288),false,3)
 finger(Vector2(305,288),false)
 check(game.selected == 1, "independent fingers and toolbar offset")
 finger(Vector2(110,288),true)
 finger(Vector2(110,288),false,1,true)
 check(game.selected == 1, "platform touch cancelled")
 press_at(Vector2(900,370))
 check(game.asked, "ask on the night shift")
 await capture("night")
 finger(Vector2(875,449),true)
 host.suspend()
 finger(Vector2(875,449),false)
 press_at(Vector2(875,449))
 check(host.suspended and game.phase == "search", "suspend cancels return and blocks taps")
 await capture("suspended")
 press_at(Vector2(945,25))
 check(not host.suspended, "resume from toolbar")
 press_at(Vector2(345,149))
 check(game.replaying, "radio replays report during a call")
 for i in 3:
  press_at(Vector2(675,449))
  press_at(Vector2(805,370))
  press_at(Vector2(805,449))
 check(game.done and game.score == 0, "preview shift result")
 await capture("result")
 press_at(Vector2(500,316))
 fresh()
 await release_stage()

func run():
 var args = OS.get_cmdline_user_args()
 visual = "--visual" in args
 if not ("--smoke" in args and "--coast" in args) or ((visual or "--play" in args) and DisplayServer.get_name() == "headless"):
  printerr("Bay Radio requires --smoke --coast and a graphical display for --visual or --play")
  host.free()
  quit(2)
  return
 if "--play" in args:
  host.free()
  host = Preview.new()
  host.desk = h
  h.game = game
  h.ui = host
  h.s = {"time":1200 if "--night" in args else 720}
  root.add_child(host)
  game.mount(h,host)
  return
 if visual:
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) == OK, "screenshot folder")
  print("Bay Radio captures: ", ProjectSettings.globalize_path(OUT))
 cases()
 host.desk = h
 h.game = game
 h.ui = host
 h.s = {"time":720,"cash":51,"day":7,"extensions":{"untouched":[1,2,3]}}
 var saved = h.s.duplicate(true)
 root.add_child(host)
 await play()
 check(h.s == saved and h.data.is_empty(), "does not write progress")
 h.s.time = 1200
 saved = h.s.duplicate(true)
 await night_shift()
 check(h.s == saved, "night visit is also read-only")
 host.free()
 print("Bay Radio: ",passed," passed, failures=",failures)
 quit(mini(failures,1))
