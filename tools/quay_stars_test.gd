extends SceneTree
# --smoke --coast [--visual] [--night] or --play [--night] for the standalone booth.
const Desk = preload("res://scripts/features/lights/desk.gd")
const Stars = preload("res://scripts/features/quay/stars.gd")
const Rules = preload("res://scripts/features/quay/stars_rules.gd")
const START = Vector2(500, 300)
const PAUSE = Vector2(775, -25)
const AGAIN = Vector2(920, -25)
const LEAVE = Vector2(65, -25)

class Errors extends Logger:
 var count = 0
 func _log_error(_fn, _file, _line, _code, _why, _editor, kind, _trace):
  if kind != ERROR_TYPE_WARNING: count += 1

# Emulate just the outer toolbar. The game owns its private 3D world.
class Booth extends Node2D:
 var h = Desk.new()
 var game = Stars.new()
 var playing = false
 var stopped = false
 var exited = false
 var finger = -1

 func _ready():
  h.ui = self
  fit()
  get_viewport().size_changed.connect(fit)
  set_process(playing)
  set_process_input(playing)
  game.mount(h, self)

 func fit():
  position = ((get_viewport_rect().size - Vector2(1000, 500)) * .5).round() + Vector2(0, 50)

 func _draw():
  h.box(0, -50, 1000, 50, "17203a")
  h.btn(10, -45, 110, 38, "Back", "e8f0fa")
  if exited:
   h.box(0, 0, 1000, 450, "223558")
   h.text("Back at the pier", 500, 225, 28, "fff8dd")
   return
  var title = "How to play" if game.phase == "ready" else "Star Catch"
  h.text("Score   %d" % game.score if game.done else title, 500, -25, 21, "fff8dd")
  h.btn(710, -45, 130, 38, "Resume" if stopped else "Pause", "e8f0fa")
  h.btn(854, -45, 136, 38, "Restart")
  game.draw(h)
  if stopped or game.done:
   h.box(0, 0, 1000, 450, "132342aa")
   var label = "Score   %d     Best streak   %d" % [game.score, game.best_combo] if game.done else "Paused"
   h.text(label, 500, 225, 32, "fff8dd")

 func step(dt):
  if not stopped and not exited: game.tick(h, dt)

 func _process(dt):
  step(dt)
  queue_redraw()

 func pause_game(value):
  game.input(h, "cancel", Vector2.ZERO)
  finger = -1
  stopped = value

 func _notification(what):
  if playing and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: pause_game(true)

 func _input(event):
  if exited: return
  var id = -2
  var kind = "move"
  if event is InputEventScreenTouch:
   id = event.index
   kind = "cancel" if event.canceled else ("down" if event.pressed else "up")
  elif event is InputEventScreenDrag:
   id = event.index
  elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
   kind = "down" if event.pressed else "up"
  elif not event is InputEventMouseMotion:
   return
  var p = to_local(event.position)
  if kind == "down":
   if finger != -1: return
   if Rect2(10, -45, 110, 38).has_point(p):
    game.release()
    exited = true
    if playing: get_tree().quit()
    return
   if Rect2(710, -45, 130, 38).has_point(p):
    pause_game(not stopped)
    return
   if Rect2(854, -45, 136, 38).has_point(p):
    stopped = false
    game.restart()
    return
   if stopped or not Desk.FIELD.has_point(p): return
   finger = id
  if id != finger: return
  game.input(h, kind, p)
  if kind == "up" or kind == "cancel": finger = -1

var booth = Booth.new()
var game = booth.game
var checks = 0
var failures = 0
var max_error = 0.0
var visual = false
var prefix = ""
var errors = Errors.new()

func check(ok, label):
 checks += 1
 if not ok:
  failures += 1
  printerr("FAIL ", label)
 return ok

func touch(kind, p):
 var event
 if kind == "move":
  event = InputEventScreenDrag.new()
 else:
  event = InputEventScreenTouch.new()
  event.pressed = kind == "down"
  event.canceled = kind == "cancel"
 event.index = 3
 event.position = booth.to_global(p)
 booth._input(event)

func tap(p):
 touch("down", p)
 touch("up", p)

func align_models():
 var art = game.art
 var error = art.project(art.basket).distance_to(Vector2(game.basket_x, Rules.RIM_Y))
 check(art.active.size() == game.drops.size(), "pool matches live drops")
 for item in game.drops:
  if not check(art.active.has(item.id), "live toy %s" % item.id): continue
  var toy = art.active[item.id]
  check(toy.visible and toy.mesh != null, "visible 3D toy")
  error = maxf(error, art.project(toy).distance_to(Vector2(item.x, item.y)))
 max_error = maxf(max_error, error)
 check(error < .25, "rim and drop alignment")

func capture(label):
 if not visual: return
 booth.queue_redraw()
 for n in 2:
  await process_frame
  RenderingServer.force_draw(false)
 var img = root.get_texture().get_image()
 if not check(img and img.get_size() == root.size, "full frame " + label): return
 var colors = {}
 for x in range(50, 951, 45):
  for y in range(-25, 430, 40):
   var px = Vector2i(root.get_final_transform() * booth.to_global(Vector2(x, y)))
   colors[img.get_pixelv(px)] = true
 check(colors.size() > (1 if booth.exited else 24), "nonempty render " + label)
 check(img.save_png(prefix + label + ".png") == OK, "save " + label)

func rules():
 var item = {"hit": .125, "x": 555.0}
 check(Rules.caught(item, 0, .125, 500, 500), "inclusive rim")
 item.x += .01
 check(not Rules.caught(item, 0, .125, 500, 500), "outside rim")
 item.x = 500 + Rules.SPEED * .125
 check(Rules.caught(item, 0, .5, 500, 936), "crossing between endpoints")
 check(not Rules.caught(item, .125, .5, item.x, 936), "shared boundary only once")
 item.x = 936
 check(not Rules.caught(item, 0, .5, 500, 936), "too late despite ending at target")
 for n in 32:
  var plan = Rules.schedule(n)
  var prior = 0.0
  var x = 500.0
  var counts = {"star": 0, "gold": 0, "moon": 0}
  var reachable = true
  var chasers = 0
  for i in plan.size():
   var drop = plan[i]
   counts[drop.kind] += 1
   reachable = reachable and (i == 0 or drop.hit >= plan[i-1].hit)
   reachable = reachable and drop.birth < drop.hit and drop.hit <= 30 and is_equal_approx(Rules.y_at(drop, drop.hit), Rules.RIM_Y)
   if drop.kind != "moon":
    reachable = reachable and Rules.move(x, drop.x, drop.hit - prior - .35) == drop.x
    prior = drop.hit
    x = drop.x
   elif drop.hit == prior:
    reachable = reachable and absf(drop.x - x) >= 2 * Rules.STEP
   else:
    # Staying put breaks the streak. Reacting after 350 ms still clears it.
    chasers += 1
    reachable = reachable and i+1 < plan.size() and plan[i+1].kind != "moon"
    reachable = reachable and Rules.caught(drop, prior, drop.hit, x, x)
    reachable = reachable and not Rules.caught(drop, prior+.35, drop.hit, x, plan[i+1].x)
  check(plan == Rules.schedule(n) and counts == {"star": 27, "gold": 8, "moon": 25}, "repeatable seed %d" % n)
  check(reachable and chasers == 11, "safe route with reaction time %d" % n)

func gestures():
 booth.step(15)
 touch("down", START)
 touch("cancel", START)
 game.input(booth.h, "up", START)
 check(game.phase == "ready" and game.elapsed == 0, "ready and cancelled start cost no time")
 # Round to actual window pixels, as if a finger touched the outer columns.
 var xf = root.get_final_transform() * booth.get_global_transform()
 for x in [1, 999]:
  var physical = (xf * Vector2(x, 300)).round()
  tap(xf.affine_inverse() * physical)
  booth.step(.7)
  check(game.basket_x == clampf(x, 64, 936), "physical edge tap %d" % x)
  align_models()
 touch("down", Vector2(4, 350))
 for x in [0, 200, 500, 800, 999, 0]:
  touch("move", Vector2(x, 305))
  booth.step(.7)
  check(game.basket_x == clampf(x, 64, 936), "drag to %d" % x)
  align_models()
 touch("move", Vector2(999, 320))
 booth.step(.1)
 var held = game.basket_x
 touch("cancel", Vector2.ZERO)
 game.input(booth.h, "move", Vector2(900, 320))
 game.input(booth.h, "up", Vector2(900, 320))
 booth.step(1)
 check(held > 64 and held < 936 and game.basket_x == held, "cancel brakes drag, stale move/up ignored")
 tap(Vector2(500, 350))
 booth.step(1)
 tap(START)
 booth.step(.8)
 await capture("countdown")
 tap(PAUSE)
 booth.step(10)
 check(booth.stopped and is_equal_approx(game.countdown, 2.2) and game.elapsed == 0, "freeze countdown")
 tap(PAUSE)
 booth.step(2.4)
 check(is_equal_approx(game.elapsed, .2), "countdown carries fractional frame")
 booth.step(2.3)
 check(game.score == 10 and game.combo == 1 and not game.art.active.has(0), "crossed first star")
 touch("down", Vector2(999, 330))
 booth.step(.05)
 booth.pause_game(true)
 var frozen = [game.clock, game.basket_x, game.elapsed, game.drops.duplicate(true)]
 booth.step(6)
 await capture("paused")
 check(frozen == [game.clock, game.basket_x, game.elapsed, game.drops], "pause freezes active round")
 tap(PAUSE)
 booth.step(.1)
 check(game.basket_x == frozen[1] and game.score == 10, "resume without ghost input or duplicate")
 # Cross two more stars, then deliberately collect the moon beside the next gold.
 for item in [game.plan[1], game.plan[2], game.plan[4]]:
  tap(Vector2(item.x, 310))
  booth.step(item.hit + .01 - game.elapsed)
 check(game.score == 30 and game.best_combo == 3 and game.combo == 0, "moon resets streak")
 await capture("moon")

func complete_round():
 tap(START)
 booth.step(3)
 var total = 0
 var streak = 0
 for item in game.plan:
  if item.kind == "moon": continue
  tap(Vector2(item.x, 320))
  booth.step(item.hit - game.elapsed - .17)
  align_models()
  if streak == 2: await capture("edge")
  if streak == 3: await capture("gold")
  if streak == 20: await capture("warning")
  if streak == 26: await capture("rush")
  if streak == 0:
   # At 25 fps the 14th update can leave a sub-pixel sparkle at age 0.5599999999.
   booth.step(item.hit - game.elapsed)
   for n in 14: booth.step(.04)
   await capture("fade")
  elif streak == 7:
   booth.step(.12)
   align_models()
   await capture("rim")
   booth.step(.12)
  else:
   booth.step(.24)
  streak += 1
  total += 30 if item.kind == "gold" else 10
  check(game.score == total and game.combo == streak, "catch once %d" % item.id)
  if streak == 4: await capture("combo")
 booth.step(29.999 - game.elapsed)
 check(not game.done and game.score == 510 and game.best_combo == 35, "play through last millisecond")
 booth.step(.001)
 check(game.done and game.elapsed == 30 and game.drops.is_empty() and game.art.active.is_empty(), "finish at 30")
 await capture("finish")
 tap(START)
 booth.step(90)
 check(game.done and game.score == total and game.elapsed == 30, "fixed result")

func drag_round(fps):
 tap(AGAIN)
 tap(START)
 var stars = game.plan.filter(func(item): return item.kind != "moon")
 var next = 1
 var dt = 1.0 / fps
 var chase = -1.0
 for i in range(1, game.plan.size()):
  if game.plan[i].kind == "moon" and game.plan[i].hit > game.plan[i-1].hit:
   chase = game.plan[i].hit
   break
 touch("down", Vector2(stars[0].x, 330))
 for n in 33 * fps:
  # Hold the same finger throughout. React 200 ms after each successful catch.
  if next < stars.size() and game.elapsed >= stars[next-1].hit + .20:
   touch("move", Vector2(stars[next].x, 330))
   next += 1
  if fps == 25 and game.elapsed < chase and game.elapsed + dt >= chase:
   align_models()
   await capture("chase")
  booth.step(dt)
 touch("up", Vector2(stars[-1].x, 330))
 check(game.done and game.elapsed == 30 and game.score == 510 and game.combo == 35, "full drag round at %d fps" % fps)

func sweep():
 # The first two cross mid-frame. The last crosses before the basket arrives.
 tap(AGAIN)
 game.plan = [
  {"id": 0, "kind": "star", "x": 645.0, "birth": 0.0, "hit": .10},
  {"id": 1, "kind": "moon", "x": 790.0, "birth": .04, "hit": .20},
  {"id": 2, "kind": "gold", "x": 936.0, "birth": .08, "hit": .24},
 ]
 tap(START)
 booth.step(3)
 tap(Vector2(936, 320))
 booth.step(.21)
 check(game.score == 10 and game.best_combo == 1 and game.combo == 0, "swept star then isolated moon")
 booth.step(.12)
 check(game.basket_x == 936 and game.score == 10, "late arrival cannot rescue gold")

func _init(): run.call_deferred()

func run():
 var args = OS.get_cmdline_user_args()
 booth.playing = "--play" in args
 if not booth.playing and ("--smoke" not in args or "--coast" not in args):
  booth.free()
  quit(2)
  return
 visual = "--visual" in args
 var night = "--night" in args
 booth.h.s = {"time": 1230 if night else 720, "cash": 500, "extensions": {}}
 var state = booth.h.s.duplicate(true)
 if not booth.playing: OS.add_logger(errors)
 RenderingServer.set_default_clear_color(Color("12162e"))
 root.add_child(booth)
 if booth.playing: return
 if visual:
  prefix = "user://quay_stars_%dx%d_%s_" % [root.size.x, root.size.y, "night" if night else "day"]
  print("Saved frames at ", ProjectSettings.globalize_path(prefix), "*.png")
  check(DisplayServer.get_name() != "headless", "graphics enabled")
 var view = weakref(game.art.view)
 var camera = weakref(game.art.camera)
 var nodes = booth.find_children("*", "", true, false).size()
 check(game.art.view.own_world_3d and game.art.camera.current, "private viewport and camera")
 check(root.get_visible_rect().grow(1).encloses(Rect2(booth.position - Vector2(0, 50), Vector2(1000, 500))), "toolbar and field fit")
 rules()
 await capture("ready")
 await gestures()
 var first = game.plan.duplicate(true)
 for n in 12:
  if n > 0:
   tap(START)
   booth.step(5.4 + 2 * n)
  check(game.phase == "play" and not game.art.active.is_empty(), "interrupt live drops %d" % n)
  tap(AGAIN)
  check(game.phase == "ready" and game.basket_x == 500 and game.elapsed == 0 and not game.done and game.score == 0 and game.best_combo == 0 and game.drops.is_empty(), "clean restart %d" % n)
  check(game.art.view == view.get_ref() and booth.find_children("*", "", true, false).size() == nodes, "stable node count")
 check(game.plan != first, "new route")
 await complete_round()
 for fps in [25, 60]:
  await drag_round(fps)
  check(game.art.view == view.get_ref() and booth.find_children("*", "", true, false).size() == nodes, "pool stable after %d fps" % fps)
 tap(AGAIN)
 tap(START)
 var expected = 0
 for item in game.plan:
  if item.x == 500: expected += Rules.points(item.kind)
 booth.step(34)
 check(game.done and game.score == expected and game.elapsed == 30, "replay crossing whole round in one frame")
 sweep()
 tap(AGAIN)
 tap(START)
 booth.step(4)
 tap(LEAVE)
 await capture("exit")
 game.release()
 await process_frame
 check(booth.exited and not view.get_ref() and not camera.get_ref() and booth.get_child_count() == 0, "exit during play and idempotent release")
 check(game.plan.is_empty() and game.drops.is_empty() and game.elapsed == 0 and game.score == 0, "exit clears local round")
 check(state == booth.h.s, "no writes to player state")
 booth.free()
 OS.remove_logger(errors)
 check(errors.count == 0, "engine errors %d" % errors.count)
 print("Star Catch: ", checks - failures, " passed, failures=", failures, ", max projection error=%.6f logical px" % max_error)
 quit(1 if failures else 0)
