extends SceneTree

# -s tools/bay35/rov/play.gd -- --smoke --coast [--zh] [--auto | --voice]
const Host = preload("host.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const BEACH = "screen/coast/pastime"
const P = "screen/pastimes/"
const DT = 1.0 / 30.0
var g
var f
var h
var a:
 get: return h.activity
var checks = 0
var failures = 0
var visual = false
var slot = ""
var errors = Errors.new()

class Errors extends Logger:
 var found = false
 func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
   _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
  if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
   found = true

func _init():
 run.call_deferred()

func check(ok, label):
 checks += 1
 if not ok:
  failures += 1
  printerr("FAIL ROV ", label)
 return ok

func run():
 var auto = "--auto" in OS.get_cmdline_user_args()
 if not await open_game(auto): return
 if not auto:
  print("White Beach | Fishing & Snorkeling > ", Host.ROV.entry_label(g), " | F8 exits this preview.")
  return
 if await menu() and await enter() and await trip():
  tap("exit")
  await frames()
  check(h.available() and g.is_processing_input(), "restore original beach panel")
  if await enter():
   check(a.s.phase == "check" and a.s.cargo.is_empty(), "clean re-entry")
   tap("exit")
   await frames()
   if await original(P + "back"):
    check(g.page == f.PAGE and f.action(g) == "pastime", "back at station 16")
 await finish("ROV play")

func open_game(auto):
 var args = OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
  printerr("Use -- --smoke --coast and a graphical display for --visual.")
  quit(2)
  return false
 seed(3535)
 OS.add_logger(errors)
 slot = "user://qa-rov-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
 for suffix in ["", ".bak", ".writing"]:
  if FileAccess.file_exists(slot + suffix):
   quit(2)
   return false
 if not await load_game(auto):
  quit(2)
  return false
 if "--zh" in args and not g.language.chinese: g.toggle_language()
 # Only seed the exterior starting point, never a position in the dive.
 f.point = f.guide.goal(f.stage.district, f.guide.BEACH)
 f.guide.frame_stop(f, f.guide.BEACH)
 f.stage.update(0., f.point, f.heading, false, true)
 g.sim.save()
 await frames()
 check(g.sim.saved and f.guide.BEACH == 16 and f.guide.NAMES.size() == 33, "original station and a saved anchor")
 return true

func load_game(auto):
 g = load("res://main.tscn").instantiate()
 g.set_meta("bay35_outdoor_trial", true)
 g.sim = Slots.new(slot).open_life()
 root.add_child(g)
 f = g.venues.coast
 var layer = CanvasLayer.new()
 layer.layer = 8
 g.add_child(layer)
 h = Host.new()
 layer.add_child(h)
 check(h.setup(g, auto), "register preview adapter")
 if auto: check(h.automated and not h.voice_enabled, "automated sessions cannot use device speech")
 await frames()
 check(g.testing and g.sim.is_solo() and g.sim.path == slot and g.sim.local and g.slots == null and g.language.path == "", "isolated solo and language")
 if f.mode == "home":
  f.leave_home(g)
  await frames()
 return check(f.active and g.page == f.PAGE and is_instance_valid(f.stage), "outside stage ready")

func unload():
 h.leave()
 g.venues.dive.release()
 g.venues.pastimes.stage.release()
 f.close(g)
 g.sim.local = false
 g.queue_free()
 for i in 4:
  await process_frame
  RenderingServer.force_draw(false)

func finish(label):
 await unload()
 for suffix in ["", ".bak", ".writing"]:
  if FileAccess.file_exists(slot + suffix):
   check(DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix)) == OK, "clean temporary file " + suffix)
 check(not errors.found, "no runtime, resource or shader errors")
 OS.remove_logger(errors)
 print(label, " checks=", checks, " failures=", failures)
 quit(mini(failures, 1))

func frames(n = 3):
 for i in n:
  if not a: g.ui.queue_redraw()
  h.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)

func touch(id, point, down, cancel = false):
 var e = InputEventScreenTouch.new()
 e.index = id
 e.position = point
 e.pressed = down
 e.canceled = cancel
 root.push_input(e, true)

func drag(id, point, delta):
 var e = InputEventScreenDrag.new()
 e.index = id
 e.position = point
 e.relative = delta
 root.push_input(e, true)

func key(code, down):
 var e = InputEventKey.new()
 e.keycode = code
 e.pressed = down
 root.push_input(e, true)

func press(code):
 key(code, true)
 key(code, false)

func finger(point):
 touch(4, point, true)
 touch(4, point, false)

func original(id):
 for pair in g.hitboxes:
  if pair[1] != id: continue
  var point = pair[0].get_center()
  if not check(g.get_hit(point) == id and Rect2(Vector2.ZERO, g.view).encloses(pair[0]), "reachable " + id): return false
  finger(point)
  await frames()
  return true
 return check(false, "missing " + id + " on " + g.page)

func menu():
 if not check(f.action(g) == "pastime" and g.hitboxes.size() == 2 and not h.available(), "only clock and old nearby action"): return false
 if not await original(BEACH): return false
 if not check(h.available() and h.station.has_area(), "real fishing panel with research station"): return false
 for row in g.hitboxes:
  check(not row[0].intersects(h.station), "entry clear of " + row[1])
 return true

func enter():
 if not check(h.available() and h.station.has_area(), "station entry"): return false
 finger(h.station.get_center())
 await frames()
 return check(a != null and a.s.phase == "check" and is_instance_valid(a.vp), "preflight")

func center(id):
 var r = a.panel.rectangles.get("rov:" + id, Rect2())
 check(r.has_area() and Rect2(Vector2.ZERO, h.size).grow(.1).encloses(r), "visible " + id + " on " + a.s.phase)
 return r.get_center()

func tap(id):
 finger(center(id))

func advance(seconds):
 for i in roundi(seconds / DT): h.advance(DT)

func until(test, seconds):
 for i in ceili(seconds / DT):
  if test.call(): return true
  h.advance(DT)
 return test.call()

func drive(code, metres):
 # A held key selects thrust. Account for the stopping distance by waiting
 # for the real controller to brake after each translation.
 key(code, true)
 advance(metres / 1.65)
 key(code, false)
 advance(.6)

# Hooks used by test.gd. The route never writes the pose, velocity or cargo.
func observe(_id):
 pass

func controls():
 pass

func trip():
 await observe("check")
 tap("launch")
 if not check(a.s.phase == "descend" and until(func(): return a.s.phase == "dive", 4.), "launch and descend"): return false
 await frames()
 tap("scan")
 advance(.35)
 if not check(a.s.echoes.size() >= 2 and "case" in a.s.echoes, "two returns including the case"): return false
 var anchor = a.s.pos
 if a.s.focus != "case": tap("next")
 check(a.s.focus == "case" and a.s.pos == anchor, "focus without teleport")
 if not a.s.hold: tap("hold")
 await frames()
 await observe("sonar")
 await controls()
 if not check(a.s.hold and a.s.phase == "dive", "station keeping enabled"): return false
 drive(KEY_D, 2.4)
 check(a.s.pos.x > 2.0, "pass the starboard edge of the wreck")
 await observe("bypass")
 drive(KEY_W, 5.45)
 drive(KEY_A, 2.4)
 if not check(a.s.pos.distance_to(Vector3(0, 1.15, 1.55)) < .35, "below the beam " + str(a.s.pos)): return false
 tap("hold")
 advance(.67)
 tap("grab")
 if not check(a.s.note == "fast" and a.s.cargo.is_empty(), "miss while drifting " + str(a.s.note)): return false
 tap("hold")
 advance(.85)
 if not check(a.s.ready == "ok", "brake and compensate " + str(a.s.ready)): return false
 if a.s.view == "chase": tap("view")
 await frames()
 check(a.s.view == "cockpit", "cockpit view")
 await observe("cockpit")
 tap("view")
 await frames()
 check(a.s.view == "arm", "claw view")
 tap("grab")
 advance(.8)
 check(a.s.arm > .2 and a.s.cargo.is_empty(), "extend before closing jaws")
 await observe("claw")
 advance(6 * DT)
 await observe("contact")
 advance(7 * DT)
 check(a.s.caught == "case" and a.s.cargo == ["case"], "clamp case once")
 await observe("lift")
 advance(8 * DT)
 await observe("swing")
 advance(9 * DT)
 await observe("deposit")
 advance(25 * DT)
 if not check(a.s.arm == 0. and a.s.cargo == ["case"], "stow in basket"): return false
 tap("view")
 await frames()
 await observe("stowed")
 tap("return")
 if not check(until(func(): return a.s.phase == "report", 5.), "return to surface"): return false
 await frames()
 await observe("report")
 return check(a.s.cargo == ["case"] and a.s.trail.size() >= 4 and not a.s.low, "review path and manifest")
