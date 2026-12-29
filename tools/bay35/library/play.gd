extends SceneTree
const Atlas=preload("res://tools/atlas_helper.gd")

# -- --smoke --coast opens the real Loan desk. Add --auto for a silent
# touch-driven shift, followed by exit and re-entry via the same button.
const Host = preload("res://tools/bay35/library/host.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const DT = 1. / 30.
var g
var f
var h
var a:
 get: return h.activity
var slot := ""
var checks := 0
var failed := 0
var errors := Errors.new()
var baseline: Dictionary
var door: Vector2
var original_pose: Array
var original_viewports: int
var automated := true

class Errors extends Logger:
 var found := false
 func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
  _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
  if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
   found = true

func _init():
 run.call_deferred()

func run():
 var auto = "--auto" in OS.get_cmdline_user_args()
 if not await boot(auto): return
 if not auto:
  g.set_process(true)
  print("Public Library | Loan desk | Tap the night shift button above.")
  return
 if await enter_shift() and await play_shift():
  if await exit_shift() and await enter_shift():
   await exit_shift()
 await finish("Library play")

func check(ok, label) -> bool:
 checks += 1
 if not ok:
  failed += 1
  printerr("FAIL ", label)
 return ok

func boot(auto: bool) -> bool:
 var flags = OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags or ("--visual" in flags and DisplayServer.get_name() == "headless"):
  printerr("Use -- --smoke --coast and a graphical display for --visual.")
  quit(2)
  return false
 seed(3538)
 automated = auto
 OS.add_logger(errors)
 slot = "user://library-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
 for suffix in ["", ".bak", ".writing"]:
  if FileAccess.file_exists(slot + suffix):
   slot = ""
   quit(2)
   return false
 await launch()
 if not await route():
  await finish("Library approach")
  return false
 return true

func launch():
 g = load("res://main.tscn").instantiate()
 g.sim = Slots.new(slot).open_life()
 g.set_meta("bay35_indoor_trial",true)
 root.add_child(g)
 g.set_process(false)
 f = g.venues.coast
 h = Host.new()
 g.add_child(h)
 h.attach(g, automated)
 await frames(4)
 check(g.testing and g.sim.path == slot and g.sim.is_solo() and g.sim.local and g.slots == null and g.language.path == "", "isolated solo life")

func frames(n := 1):
 for i in n:
  if a and automated: h.advance(DT)
  await process_frame
  RenderingServer.force_draw(false)

func tap_at(p: Vector2):
 touch(p, true)
 touch(p, false)

func touch(p: Vector2, down: bool, finger := 2, cancel := false):
 var e = InputEventScreenTouch.new()
 e.index = finger
 e.position = p
 e.pressed = down
 e.canceled = cancel
 root.push_input(e, true)

func key(code, down: bool):
 var e = InputEventKey.new()
 e.keycode = code
 e.pressed = down
 root.push_input(e, true)

func original(action: String) -> bool:
 g.ui.queue_redraw()
 await frames()
 for hit in g.hitboxes:
  if hit[1] != action: continue
  var p = hit[0].get_center()
  if not check(g.get_hit(p) == action and Rect2(Vector2.ZERO, g.view).encloses(hit[0]), "original button " + action):
   return false
  tap_at(p)
  return true
 return check(false, "missing " + action + " on " + g.page + " " + str(g.hitboxes))

func route() -> bool:
 # Use the original navigation command and let traffic, crossings and
 # collision checks run. Never plant a location in the saved street pose.
 if not check(f.active and f.mode == "walk" and f.guide.NAMES.size() == 33, "original stops"): return false
 g.s.pace = false
 for command in ["menu", "guide"]:
  if not await original("screen/coast/" + command): return false
 if not await Atlas.choose(self,9):return false
 if not check(f.guide.destination == 9, "walking to the public library"): return false
 for i in 2600:
  if f.guide.destination < 0: break
  g._process(.064)
  if i % 48 == 47: await frames()
 if not check(f.primary(g) == "door:9" and g.nearest() == 9, "arrived at original door"): return false
 await frames(3)
 if not check(g.hitboxes.size() == 2, "clock and only one nearby action"): return false
 if not await original("screen/coast/door:9"): return false
 await frames(3)
 if not check(g.visit_free() and g.room == 9 and not h.available(), "no remote shelf access"): return false
 if not check(g.hitboxes.any(func(x): return x[1] == "visit_job"), "Rosa's original action"): return false
 if not await original("visit_map") or not await original("screen/visit/go:0"): return false
 for i in 180:
  g._process(.05)
  if h.available(): break
 for i in 40: g._process(.05)
 if not check(h.available(), "walked to Loan desk"): return false
 g.sim.save()
 baseline = g.s.duplicate(true)
 door = f.point
 original_pose = [g.pos, g.orbit, g.cam.transform, f.heading, f.lens_state.duplicate(), f.pending_position]
 await frames(4)
 original_viewports = viewports()
 return check(g.sim.saved and g.sim.valid(g.s) and baseline.extensions.has("coast_position"), "saved real arrival")

func viewports() -> int:
 return root.find_children("*", "SubViewport", true, false).size()

func enter_shift() -> bool:
 if not await original(Host.ENTRY): return false
 await frames(5)
 if not check(a != null and a.phase == "intro", "open via inspected loan desk"): return false
 return check(not g.is_processing() and not g.is_processing_input() and viewports() > original_viewports, "tour frozen, new viewport")

func exit_shift() -> bool:
 var retiring = a
 var previous = weakref(a.view)
 if not await button("exit"): return false
 if a and not await button("yes"): return false
 await frames(5)
 if not check(not a and h.available() and g.is_processing_input() and g.ui.visible, "restore original inspection and input"): return false
 retiring.release()
 if not check(previous.get_ref() == null and viewports() == original_viewports, "release viewport"): return false
 return unchanged()

func unchanged() -> bool:
 return check(g.s == baseline and f.point == door and original_pose == [g.pos, g.orbit, g.cam.transform, f.heading, f.lens_state, f.pending_position], "tour pose, career, reviews, savings and street anchor unchanged")

func button(action: String) -> bool:
 if not check(a != null, "activity for " + action): return false
 var p = a.center(action)
 if not check(p != Vector2.ZERO and Rect2(Vector2.ZERO, g.view).has_point(p), "visible button " + action + " at " + str(p) + " during " + a.phase + " / " + a.event): return false
 tap_at(p)
 await frames(2)
 return true

func aim(key_name: String) -> bool:
 var p = a.world(key_name)
 if not check(Rect2(Vector2.ZERO, g.view).has_point(p), "visible object " + key_name + " at " + str(p)): return false
 tap_at(p)
 await frames(2)
 return true

func wait_motion(seconds: float):
 for i in int(seconds / DT):
  h.advance(DT)
  if i % 6 == 5: await frames()
 await frames(2)

func go(place: String) -> bool:
 if a.pose.zoom != place:
  if not await button("go:" + place): return false
  for i in 410:
   if a.pose.zoom == place: break
   h.advance(DT)
   if i % 6 == 5: await frames()
 if not check(a.pose.zoom == place, "reach " + place + " from " + str(a.pose.point) + " / " + a.event): return false
 await wait_motion(.75)
 return true

func take(id: String) -> bool:
 if not await aim("book:" + id): return false
 if not check(a.shift.hand == id and a.shift.audit(), "take " + id + " / " + a.event): return false
 await wait_motion(.38)
 return true

func reshelve(id: String) -> bool:
 var b = a.shift.books[id]
 if not await go("cart") or not await take(id): return false
 if not await go(b.section) or not await aim("slot:" + b.home): return false
 await wait_motion(.48)
 return check(b.loc == b.home and a.shift.hand == "" and a.shift.audit(), "insert " + id + " in " + b.home + " / " + a.event)

func hold(id: String) -> bool:
 if not await take(id) or not await button("scan"): return false
 if not check(a.shift.books[id].scanned, "scanned hold " + id): return false
 if not await go("desk") or not await button("desk"): return false
 await wait_motion(.55)
 return check(a.shift.books[id].loc == "desk" and a.shift.audit(), "put hold aside " + id)

func play_shift() -> bool:
 if not await button("begin"): return false
 if not check(a.phase == "work" and a.shift.counts().cart == 3, "three returns"): return false
 await wait_motion(.55)
 await observe("aisle")
 if not await reshelve("b18"): return false
 if not await go("cart"): return false
 await observe("cart")
 if not await hold("b01"): return false
 if not await button("ask") or not await take("b01") or not await button("match"): return false
 await wait_motion(.73)
 if not check(a.shift.requests[0].served, "hand over atlas by scan"): return false
 if not await button("ask"): return false
 if not check(a.shift.requests[1].asked, "clarify the volume before searching"): return false
 await observe("reader")
 if not await reshelve("b05"): return false
 await observe("shelf")
 if not await hold("b11") or not await take("b11"): return false
 for action in ["verify", "digit:4", "digit:1", "digit:6", "give"]:
  if not await button(action): return false
 await wait_motion(.65)
 await observe("end")
 return check(a.phase == "end" and a.shift.done() and a.shift.counts() == {"cart":0, "shelf":22, "desk":0, "hand":0, "out":2}, "closed with every copy accounted for")

func observe(_label):
 pass

func unload():
 h.close()
 f.close(g)
 g.queue_free()
 for i in 5:
  await process_frame
  RenderingServer.force_draw(false)
 h = null
 g = null
 f = null

func finish(label: String):
 await unload()
 check(not errors.found, "no script, shader or load errors")
 OS.remove_logger(errors)
 print(label, " checks=", checks, " failures=", failed)
 quit(mini(1, failed))

func _finalize():
 if slot.is_empty(): return
 for suffix in ["", ".bak", ".writing"]:
  if FileAccess.file_exists(slot + suffix):
   DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
