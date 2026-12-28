extends SceneTree

# -- --smoke --coast [--zh] [--voice]     manual, at the real airport door
# -- --smoke --coast --auto                drive one shift, leave and return
const Slots = preload("res://scripts/features/life_slots.gd")
const Position = preload("res://scripts/features/coast_position.gd")
const Host = preload("res://tools/bay35/baggage/host.gd")
const C = "screen/coast/"
const B = "baggage:"
const DT = 1. / 30.
var g
var f
var h
var a:
 get: return h.game
var slot := ""
var visual := false
var checks := 0
var failures := 0
var shots := 0
var out := ""
var life_before := {}
var pose_before := []
var counts_before := []
var street_modes := []
var activity_nodes := {}
var errors = Errors.new()

class Errors extends Logger:
 var found := false
 func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
  if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
   found = true

func _init():
 run.call_deferred()

func full(): return false

func run():
 var args = OS.get_cmdline_user_args()
 visual = full() and "--visual" in args
 var auto = full() or "--auto" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless") or (auto and "--voice" in args):
  printerr("Supply -- --smoke --coast. Only manual play supports --voice. --visual needs a graphics driver.")
  quit(2)
  return
 var base = ProjectSettings.globalize_path("user://")
 if not (base.begins_with("/tmp/") or base.begins_with("/private/tmp/") or base.begins_with("/private/var/folders/") or base.begins_with("/var/folders/")):
  printerr("Use a private temporary HOME, CFFIXED_USER_HOME and XDG directories.")
  quit(2)
  return
 slot = "user://qa-baggage-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
 var slots = Slots.new(slot)
 for path in [slot, slot + ".bak", slot + ".writing", slots.other, slots.other + ".bak", slots.selector]:
  if FileAccess.file_exists(path):
   quit(2)
   return
 if visual:
  var pixels = DisplayServer.window_get_size()
  out = "res://docs/screenshots/bay35/baggage/%dx%d/" % [pixels.x, pixels.y]
  if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) != OK:
   quit(2)
   return
 seed(3533)
 if auto: OS.add_logger(errors)
 var launched = await launch(auto, true)
 if launched and not auto:
  print("Station 19 / At the airport → Baggage claim. Tap a bag or drag it to the desk. Esc goes back.")
  return
 if launched: check(await exercise() == true, "complete route")
 await unload()
 for suffix in ["", ".bak", ".writing"]:
  if FileAccess.file_exists(slot + suffix):
   check(DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix)) == OK, "remove temporary slot")
 if auto:
  check(not errors.found, "no script, shader or resource errors")
  OS.remove_logger(errors)
 print("Baggage ", "test" if full() else "play", ": ", checks, " checks, captures=", shots, ", failures=", failures)
 quit(mini(1, failures))

func launch(auto, fresh):
 g = load("res://main.tscn").instantiate()
 g.set_meta("bay35_outdoor_trial", true)
 g.sim = Slots.new(slot).open_life()
 root.add_child(g)
 f = g.venues.coast
 h = Host.new()
 h.attach(g, auto)
 if auto:
  g.set_process(false)
  g.set_process_input(false)
 if not check(g.testing and g.slots == null and g.language.path == "" and g.sim.local and g.sim.path == slot and g.sim.is_solo(), "isolated solo Life"): return false
 if not check(f.active and g.page == f.PAGE and g.sim.valid(g.s), "live coast"): return false
 if fresh:
  g.s.pace = false
  g.s.time = 720
  g.s.bad = ["0-0"]
  if not full() and "--zh" in OS.get_cmdline_user_args(): g.toggle_language()
  if not check(is_instance_valid(f.stage), "street ready for station spawn"): return false
  f.point = f.guide.goal(f.stage.district, 19)
  f.guide.frame_stop(f, 19)
  f.stage.update(0., f.point, f.heading, false, true)
 # On cold launch, observe the real restore code. Never respawn at the door.
 await frames(4)
 return true

func unload():
 h.leave()
 f.close(g)
 g.queue_free()
 for i in 4:
  await process_frame
  RenderingServer.force_draw(false)

func frames(n = 1):
 for i in n:
  if h.automated:
   if a == null: g._process(DT)
   else: h._process(DT)
  await process_frame
  RenderingServer.force_draw(false)

func advance(n):
 for i in n: h._process(DT)

func check(ok, label):
 checks += 1
 if not ok:
  failures += 1
  printerr("FAIL ", label)
 return ok

func counts():
 return [g.find_children("*", "Node", true, false).size(), g.find_children("*", "SubViewport", true, false).size()]

func modes():
 var values = []
 for v in [f.stage.viewport, f.stage.reflection]:
  if is_instance_valid(v): values.append(v.render_target_update_mode)
 return values

func pose():
 return [g.page, g.room, f.mode, f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom, f.lens_state.duplicate(), f.pending_position]

func touch(pos, down, id = 5, canceled = false):
 var e = InputEventScreenTouch.new()
 e.index = id
 e.position = pos
 e.pressed = down
 e.canceled = canceled
 g._input(e)

func drag(p, q, id = 5):
 var e = InputEventScreenDrag.new()
 e.index = id
 e.position = q
 e.relative = q - p
 g._input(e)

func key(code):
 for down in [true, false]:
  var e = InputEventKey.new()
  e.keycode = code
  e.pressed = down
  g._input(e)

func click(p, mouse = false):
 if mouse:
  for down in [true, false]:
   var e = InputEventMouseButton.new()
   e.button_index = MOUSE_BUTTON_LEFT
   e.pressed = down
   e.position = p
   g._input(e)
 else:
  touch(p, true)
  touch(p, false)

func button(id, mouse = false):
 var rect = Rect2()
 if a == null:
  for pair in g.hitboxes:
   if pair[1] == C + id: rect = pair[0]
  if not check(g.get_hit(rect.get_center()) == C + id, "airport button " + id + " on " + str(f.mode)): return false
 else:
  rect = a.hot.get(B + id, Rect2())
  if not check(rect.has_area(), "button %s / %s / %s" % [id, a.view().event, a.hot.keys()]): return false
 var p = rect.get_center()
 if not check(Rect2(Vector2.ZERO, g.view).has_point(p), "visible " + id): return false
 click(p, mouse)
 await frames()
 return true

func arrival():
 if not check(f.mode == "walk" and f.action(g) == "airport" and f.transport.near(g, f), "real station 19 action"): return false
 if not await button("airport"): return false
 if not check(h.eligible(), "airport menu"): return false
 return original_buttons()

func original_buttons():
 var active = []
 for row in g.hitboxes:
  if row[1].begins_with(C) and g.get_hit(row[0].get_center()) == row[1]: active.append(row[1].trim_prefix(C))
 return check(active.has("pilot:board") and active.has("terminal:enter") and active.count(Host.OPEN) == 1, "original pilot and terminal plus one desk")

# Street residents, queues and lights can appear or leave after the street
# resumes. Track the exact lifetime of the borrowed view and its children.
func watch_tree(node):
 activity_nodes[node.get_instance_id()] = str(node.name)
 for child in node.get_children(true): watch_tree(child)

func released():
 var remaining = []
 for id in activity_nodes:
  if is_instance_id_valid(id): remaining.append([activity_nodes[id], id])
 print("BAGGAGE released [nodes,views]=", counts() if is_instance_valid(g) else [0,0], " activity_ids=", activity_nodes.size(), " remaining=", remaining)
 return check(not activity_nodes.is_empty() and remaining.is_empty(), "every activity node released")

func journey(state):
 return {"ticket":state.extensions.get("lights", {}).get("trips"), "cash":state.cash,
  "bank":state.get("bank"), "route":state.get("route"), "time":state.time, "day":state.day,
  "bad":state.bad, "book":state.get("book"), "learning":state.extensions.get("learning"),
  "position":state.extensions.get(Position.KEY)}

func diff_fields(before, after, path = "life"):
 if typeof(before) == typeof(after) and before == after: return
 if before is Dictionary and after is Dictionary:
  for k in before:
   if after.has(k): diff_fields(before[k], after[k], path + "." + str(k))
   else: printerr("BAGGAGE removed ", path, ".", k)
  for k in after:
   if not before.has(k): printerr("BAGGAGE added ", path, ".", k)
 else:
  printerr("BAGGAGE changed ", path, ": ", str(before).left(128), " -> ", str(after).left(128))

func unchanged(before, after, message):
 if before != after: diff_fields(before, after)
 return check(before == after and g.sim.valid(g.s), message)

func enter():
 g.sim.save()
 if not check(g.sim.saved and g.sim.valid(g.s) and g.s.extensions.has(Position.KEY), "saved at real door before baseline"): return false
 life_before = g.s.duplicate(true)
 pose_before = pose()
 counts_before = counts()
 street_modes = modes()
 if not await button(Host.OPEN): return false
 await frames(3)
 if not check(a != null and a.view().score == 0 and not a.paused, "fresh shift"): return false
 activity_nodes.clear()
 watch_tree(a.viewport)
 print("BAGGAGE quality=", f.quality, " [nodes,views] airport=", counts_before, " desk=", counts())
 check(counts()[1] == counts_before[1] + 1 and is_instance_valid(a.viewport), "one isolated 3D viewport")
 check(g.hitboxes.is_empty() and not g.is_processing(), "no underlying action or passive clock")
 check(modes().all(func(mode): return mode == SubViewport.UPDATE_DISABLED), "freeze hidden street")
 return check(pose() == pose_before, "unchanged airport and lens on entry")

func leave(escape = false, live = false):
 var old = a
 watch_tree(old.viewport)
 if escape:
  key(KEY_ESCAPE)
 else:
  var rect = old.hot.get(B + "exit", Rect2())
  if not check(rect.has_area() and Rect2(Vector2.ZERO, g.view).has_point(rect.get_center()), "visible exit"): return false
  click(rect.get_center())
 if not check(a == null and h.eligible(), "back at arrival menu"): return false
 # Check before a single frame of the original simulation has elapsed.
 unchanged(life_before, g.s, "whole Life unchanged during activity")
 unchanged(journey(life_before), journey(g.s), "original ticket, seat, luggage and learning at exit")
 check(pose() == pose_before, "original airport position and camera")
 if live:
  check(g.is_processing() and g.is_processing_input(), "restore manual game tick and input")
  g.set_process(false)
  g.set_process_input(false)
 old.release()
 await frames(4)
 released()
 check(counts()[1] == counts_before[1] and modes() == street_modes, "release and restore viewports")
 check(g.tap_id < 0 and g.pinch_id < 0 and g.joystick_id < 0 and g.held.is_empty(), "no stale fingers or keys")
 unchanged(journey(life_before), journey(g.s), "ticket, luggage, cash and study record after street resumes")
 return original_buttons()

func capture(_label): pass

func take(id, to_desk = false):
 # Wait for an accessible projected bag instead of selecting via rules.
 for i in 100:
  if a.points().has(id) and a.area.has_point(a.points()[id]): break
  advance(10)
 if not check(a.points().has(id), "visible case " + id): return false
 var p = a.points()[id]
 if not check(a.area.has_point(p), "pickup in 3D area"): return false
 if to_desk:
  var q = a.desk_point()
  touch(p, true)
  drag(p, q)
  touch(q, false)
 else:
  click(p, true)
 advance(17)
 await frames()
 return check(a.view().held == id, "bag on desk %s, got %s" % [id, a.view().held])

func quiz(op, retry = false):
 if not await button(op): return false
 var v = a.view()
 var suffix = v.request.tag.right(2)
 if not check(v.quiz and v.choices.size() == 3 and v.choices.count(suffix) == 1, "choose a two-digit suffix"): return false
 if retry:
  var wrong = v.choices.duplicate()
  wrong.erase(suffix)
  if not await button("digit:" + wrong.front()): return false
  if not check(a.view().correction and a.view().quiz and not a.view().verified, "retry after listening error"): return false
  await capture("03-listening-en")
 return await button("digit:" + suffix)

func solve():
 var v = a.view()
 if not v.asked and not await button("ask"): return false
 if v.request.belt == 0:
  if not await quiz("scan") or not check(a.view().cleared and not a.view().done, "final manifest checked"): return false
  if not await button("delay"): return false
  advance(17)
  return check(a.view().delayed and a.view().done and not a.view().report.is_empty(), "filed delay " + v.flight)
 if v.belt != v.request.belt:
  if not await quiz("scan") or not check(a.view().event == "wrong_belt" and not a.view().cleared, "misrouted, not delayed"): return false
  if not await button("belt:" + str(v.request.belt)): return false
  advance(17)
 if not await take(v.request.id, true): return false
 if not await button("flip"): return false
 advance(18)
 if not await quiz("verify"): return false
 if not check(a.view().verified and a.view().held == v.request.id, "verified claim"): return false
 if not await button("give"): return false
 if full() and v.index == 0 and v.case_index == 0:
  advance(23)
  await capture("04-handover-zh")
  advance(17)
 else:
  advance(40)
 return check(a.view().done and a.view().delivered == v.request.id, "returned exactly one bag " + v.request.id)

func shift():
 var n = a.view().total
 for i in n:
  if i:
   if not await button("next"): return false
   advance(16) # Wait for the previous close-up to pull out.
  if not check(a.view().case_index == i and a.view().score == i and not a.view().done, "new order " + str(i)): return false
  if not await solve(): return false
  if a.view().index == 0:
   if i == 1: await capture("05-delay-zh")
   if i == n - 1: await capture("06-result-zh")
 return check(a.view().complete and a.view().score == n and a.view().returned == n - 1 and a.view().reports == 1, "full flight " + a.view().flight)

# The host must restore ticking for a real player too, not only for
# deterministic tests that normally call _process by hand.
func live_reentry():
 g.set_process(true)
 g.set_process_input(true)
 if not await enter(): return false
 return await leave(true, true)

func exercise():
 if not await arrival() or not await enter() or not await shift() or not await leave(): return false
 if not await live_reentry(): return false
 if not await button("back"): return false
 return check(f.mode == "walk" and f.action(g) == "airport", "back to street after replay")
