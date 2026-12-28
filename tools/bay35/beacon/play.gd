extends SceneTree

# Run with -- --smoke --coast [--zh] [--auto | --voice]. No input device, speech
# service or regular player save is needed, including in manual preview.
const Slots = preload("res://scripts/features/life_slots.gd")
const Host = preload("res://tools/bay35/beacon/host.gd")
const DT = 1.0 / 30.0
const CALLS = [
	["sail", "amber", 1, ["short", "long"]],
	["tug", "blue", 2, ["long", "short", "long"]],
	["ferry", "red", 2, ["short", "short", "long"]],
	["tug", "blue", 2, ["long", "short", "short"]]
]
var g
var f
var host
var a:
	get: return host.activity
var checks = 0
var failures = 0
var slot
var visual = false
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
		printerr("FAIL beacon ", label)
	return ok

func prepare():
	var args = OS.get_cmdline_user_args()
	visual = "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast. --visual needs a graphical display.")
		quit(2)
		return false
	OS.add_logger(errors)
	seed(3536)
	slot = "user://qa-beacon-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var slots = Slots.new(slot)
	for path in [slot, slots.other, slots.selector]:
		for ext in ["", ".writing", ".bak"]:
			if FileAccess.file_exists(path + ext):
				printerr("A new temporary slot is required.")
				quit(2)
				return false
	return true

func seed_story(_life):
	pass

func launch(auto, arrival = true):
	g = load("res://main.tscn").instantiate()
	g.set_meta("bay35_outdoor_trial", true)
	g.sim = Slots.new(slot).open_life()
	if arrival:
		g.sim.s.pace = false
		seed_story(g.sim)
	root.add_child(g)
	if "--zh" in OS.get_cmdline_user_args() and not g.language.chinese:
		g.toggle_language()
	f = g.venues.coast
	if f.mode == "home":
		f.leave_home(g)
	if not check(is_instance_valid(f.stage) and g.page == f.PAGE, "street ready"):
		return false
	if arrival:
		# Seed the original station, never a coordinate inside the watch.
		f.point = f.guide.goal(f.stage.district, Host.ISLAND)
		f.guide.frame_stop(f, Host.ISLAND)
		f.stage.update(0.0, f.point, f.heading, false, true)
		g.sim.save()
	var layer = CanvasLayer.new()
	layer.layer = 8
	g.add_child(layer)
	host = Host.new()
	layer.add_child(host)
	host.setup(g, auto)
	await frames(3)
	check(g.testing and g.slots == null and g.sim.path == slot and g.sim.local and g.sim.is_solo()
		and g.language.path == "" and g.sim.valid(g.s), "isolated life, language and solo start")
	check(f.guide.NAMES.size() == 33 and f.stage.can_stand(f.point, f.heading), "valid original route and stand point")
	return check(host.available() and f.point.distance_to(f.guide.goal(f.stage.district, Host.ISLAND)) < .05,
		"station 18 available, existing action: " + str(f.action(g)))

func run():
	if not prepare():
		return
	var auto = "--auto" in OS.get_cmdline_user_args()
	if not await launch(auto):
		quit(1)
		return
	if not auto:
		print("Lighthouse Island > Lantern room. Enter twice to board. Arrows adjust, Space sends, R repeats, Esc backs out. F8 quits.")
		return
	var anchor = f.point
	var initial = g.s.duplicate(true)
	if await enter() and await shift(1):
		check(await guide_ship(1), "fog shift from the island to the log")
		if a and a.mode == "log":
			tap("desk")
			await frames()
		if a and a.mode == "desk":
			tap("exit")
			await frames(3)
		check(not a and host.available() and f.point == anchor and g.s == initial, "same island, same life")
		if not a:
			press(KEY_ENTER)
			press(KEY_ENTER)
			await frames(3)
			check(a and a.mode == "desk" and a.s.proof.is_empty(), "re-enter from island")
			press(KEY_ESCAPE)
			await frames(3)
			check(not a and host.available() and g.is_processing() and g.is_processing_input(), "returned to street controls")
	await finish("Beacon play")

func unload():
	host.leave()
	f.close(g)
	g.queue_free()
	for i in 3:
		await process_frame
		RenderingServer.force_draw(false)

func finish(label):
	await unload()
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
	check(not errors.found, "no script, shader or loading errors")
	OS.remove_logger(errors)
	print(label, " checks=", checks, " failures=", failures)
	quit(mini(failures, 1))

func frames(count = 1):
	for i in count:
		host.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)

func snap(_name):
	pass

func key(code, down):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event, true)

func press(code):
	key(code, true)
	key(code, false)

func touch(id, point, down, cancel = false):
	var event = InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	event.canceled = cancel
	root.push_input(event, true)

func center(id):
	var bounds = a.hot if a else host.zones
	var rect = bounds.get(id, Rect2())
	if a:
		rect.position += host.origin()
	if not check(rect.has_area() and Rect2(Vector2.ZERO, host.size).encloses(rect),
			"visible target " + id + " at " + str(rect) + " in " + str(bounds.keys())):
		return Vector2.INF
	return rect.get_center()

func tap(id):
	var p = center(id)
	if not p.is_finite():
		return false
	touch(4, p, true)
	touch(4, p, false)
	return true

func hit(id):
	if not tap(id):
		return false
	await frames()
	return true

func enter():
	if not await hit(Host.OPEN) or not check(host.menu and host.zones.has(Host.BOARD), "island menu"):
		return false
	if not tap(Host.BOARD):
		return false
	await frames(3)
	return check(a and a.mode == "desk" and not g.is_processing_input() and not g.is_processing(), "watch desk owns input and time")

func advance(seconds):
	for i in roundi(seconds / DT):
		host.advance(DT)

func shift(which):
	if not await hit("shift" + str(which)) or not check(a.mode == "climb", "climb the spiral stairs"):
		return false
	advance(1.6)
	await frames()
	if which == 1:
		await snap("stairs")
	for i in 180:
		if a.mode != "climb":
			break
		host.advance(DT)
	await frames()
	return check(a.mode == "watch" and a.s.shift == which and a.s.phase == "find" and a.camera_mode == "gallery", "outer gallery")

func camera(id):
	var s = a.s.duplicate(true)
	if a.camera_mode != id and not await hit(id):
		return false
	return check(a.camera_mode == id and a.s == s, "same ship and lens in " + id)

func identify(call):
	var matches = []
	for i in a.s.boats.size():
		var b = a.s.boats[i]
		if b.kind == call[0] and b.lights == call[1] and b.count == call[2]:
			matches.append(i)
	if not check(matches.size() == 1, "one boat matches the English watch order"):
		return -1
	return matches[0]

func tune(id):
	var boat = a.s.boats[id]
	if not await camera("room"):
		return false
	# Only short key presses and visible touch controls change the optics.
	var diff = wrapf(boat.bearing - a.s.bearing, -180.0, 180.0)
	for i in absi(roundi(diff)):
		press(KEY_RIGHT if diff > 0 else KEY_LEFT)
	if not check(not a.s.blocked and absf(wrapf(boat.bearing - a.s.bearing, -180.0, 180.0)) <= 1.0, "clear of reef"):
		return false
	if absf(boat.distance - a.s.focus) > a.s.depth:
		check(not a.s.aligned and a.s.hold == 0.0, "bearing alone cannot lock")
	var focus_delta = boat.distance - a.s.focus
	if absf(focus_delta) > 1.0:
		if not await hit("far" if focus_delta > 0 else "near"):
			return false
		check(absf(boat.distance - a.s.focus) < absf(focus_delta), "touch adjusts focal distance")
	for i in absi(roundi(boat.distance - a.s.focus)):
		press(KEY_W if focus_delta > 0 else KEY_S)
	advance(.6)
	await frames()
	check(a.s.aligned and a.s.phase == "aim" and a.s.hold > 0.0 and a.s.hold < 1.0, "in range, dwell incomplete")
	advance(.85)
	await frames()
	return check(a.s.phase == "signal" and a.s.aligned, "stable optical lock")

func signal_beat(beat):
	var p = center("signal")
	if not p.is_finite():
		return false
	touch(6, p, true)
	if not check(a.s.pressed, "signal pressed"):
		return false
	advance(.63 if beat == "short" else 1.5)
	touch(6, p, false)
	await frames()
	return check(not a.s.pressed, "signal released")

func signal_checks():
	return true

func guide_ship(n):
	var call = CALLS[n]
	var id = identify(call)
	if id < 0:
		return false
	if n == 1:
		check(a.s.fog > .2 and a.s.blocked, "misty watch starts on the reef")
		if not await hit("boat0"):
			return false
		check(a.s.phase == "find" and a.s.notice == "wrong" and a.s.selected == -1, "reject wrong double lights in mist")
	if not await hit("boat" + str(id)) or not check(a.s.phase == "aim" and a.s.selected == id, "recognized " + call[0]):
		return false
	if n == 1:
		check(a.s.blocked and a.s.notice == "reef", "north beam hits the rock")
		await snap("reef")
	if not await tune(id):
		return false
	if n == 1:
		await snap("lantern")
		if not await camera("gallery"):
			return false
		await snap("fog")
		if not await signal_checks():
			return false
		var before = a.s.errors
		if not await signal_beat("short"):
			return false
		check(a.s.notice == "retry" and a.s.errors == before + 1 and a.s.sent == 0, "wrong rhythm resets this message")
		var count = a.radio_count
		if not await hit("repeat"):
			return false
		check(a.radio_count > count and not host.heard.is_empty(), "listen again without device audio")
		print("BEACON radio ", host.heard.back())
	elif n == 2:
		await snap("crossing")
	elif n == 0:
		await snap("clear-low")
	for beat in call[3]:
		if not await signal_beat(beat):
			return false
	if not check(a.s.phase == "return", "correct message guides the boat"):
		return false
	var start = a.s.boats[id].distance
	if not await camera("sea"):
		return false
	advance(3.4)
	await frames()
	check(a.s.phase == "return" and a.s.boats[id].distance < start and a.s.boats[id].speed > 0.0, "boat is moving in")
	if n == 1:
		await snap("wake")
	if not await camera("gallery"):
		return false
	advance(4.0)
	await frames()
	if not check(a.s.phase == "docked" and a.s.boats[id].docked and a.camera_mode == "gallery", "watch from gallery at the pier"):
		return false
	if n == 1:
		await snap("harbor")
	if not await hit("confirm"):
		return false
	if not check(not a.s.proof.is_empty() and a.s.proof.back().index == id and a.s.proof.back().pattern == call[3], "recorded the actual boat and rhythm"):
		return false
	if n == 2:
		return check(a.mode == "watch" and a.s.phase == "find" and a.s.target == 1 and a.s.proof.size() == 1, "second boat called")
	if not check(a.mode == "log" and a.s.phase == "done" and a.s.proof.size() == (2 if n == 3 else 1), "signed off"):
		return false
	print("BEACON log ", a.s.proof)
	if n == 1:
		await snap("log")
	return true
