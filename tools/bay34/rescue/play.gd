extends SceneTree

# -- --smoke --coast [--zh] [--auto | --voice]. The only placement in this trial
# is on the walk outside station 27. The boats move solely by player input.
const Berth = preload("res://scripts/features/bay34/rescue/berth.gd")
const STEP = 1.0 / 30.0
const STATION = "screen/coast/quay:27"
const CALLS = [["red", 2], ["blue", 3], ["yellow", 1]]
var berth
var g
var f
var lights
var checks = 0
var failures = 0
var visual = false
var wheel
var lever
var held = false
var game:
	get: return berth.game

class Errors extends Logger:
	var found = false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
			_notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init():
	_run.call_deferred()

func automatic():
	return "--auto" in OS.get_cmdline_user_args()

# The in-memory trial keeps g.testing active. Device speech is opt-in and
# isolated to the manual radio, with the same voice settings as main.gd.
func speak_english(line):
	var voices = DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		g.notice("Enable an English voice on this device first.")
		return
	DisplayServer.tts_speak(line, voices[0], 80, 1., .9, 0, true)

func check(value, description):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL rescue ", description, " / ", g.page if is_instance_valid(g) else "teardown")
	return value

func _run():
	var args = OS.get_cmdline_user_args()
	visual = "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast. --visual requires a display.")
		quit(2)
		return
	var errors = Errors.new()
	if automatic():
		OS.add_logger(errors)
		seed(3423)
	g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(false)
	g.sim.choose_start("solo")
	g.sim.s.pace = false
	root.add_child(g)
	if "--zh" in args:
		g.toggle_language()
	f = g.venues.coast
	lights = g.venues.lights
	f.point = f.guide.goal(f.stage.district, 27)
	f.guide.frame_stop(f, 27)
	f.stage.update(0., f.point, f.heading, false, true)
	berth = Berth.new()
	berth.install(g)
	print("Station 27 > Harbor Dash > Rescue. WASD / arrows, Shift + W tow, Space hook, X release, C look back, R radio, H hint, L language, Esc pause.")
	if not automatic():
		if "--voice" in args and not visual and DisplayServer.get_name() != "headless":
			berth.speaker = speak_english
			berth.stop_speaker = DisplayServer.tts_stop
		return
	g.set_process(false)
	g.set_process_input(false)
	g._process(STEP)
	await redraw()
	check(g.testing and g.slots == null and not g.sim.local and g.sim.is_solo() and g.language.path == "", "isolated life and language")
	check(await journey() == true, "round trip complete")
	berth.unmount(g)
	if lights.opened:
		lights.release(g)
	f.close(g)
	g.sim.local = false
	g.queue_free()
	for i in 3:
		await process_frame
	check(not errors.found, "no script, load or shader errors")
	OS.remove_logger(errors)
	print("RESCUE ", "visual" if visual else "walkthrough", " checks=", checks, " failures=", failures)
	quit(mini(1, failures))

func redraw():
	g.ui.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)

func touch(id, point, down, canceled = false):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = point
	e.pressed = down
	e.canceled = canceled
	g._input(e)

func drag(id, point):
	var e = InputEventScreenDrag.new()
	e.index = id
	e.position = point
	g._input(e)

func press(point):
	touch(4, point, true)
	touch(4, point, false)

func tap(command):
	for pair in g.hitboxes:
		if pair[1] != command:
			continue
		var point = pair[0].get_center()
		if not check(g.get_hit(point) == command and Rect2(Vector2.ZERO, g.view).encloses(pair[0]), "visible " + command):
			return false
		press(point)
		await redraw()
		return true
	return check(false, "missing " + command)

func button(id):
	if game == null or not game.buttons.has(id):
		check(false, "missing button " + id)
		return Vector2.INF
	var rect = game.buttons[id]
	var at = berth.origin(g) + rect.position
	if not check(rect.has_area() and Rect2(Vector2.ZERO, g.view).encloses(Rect2(at, rect.size)), "visible " + id):
		return Vector2.INF
	return berth.origin(g) + rect.get_center()

func hit(id):
	var point = button(id)
	if not point.is_finite():
		return false
	press(point)
	g._process(STEP)
	await redraw()
	return true

func at_dash():
	return g.page == lights.PAGE and lights.quay_id == 27 and lights.Harbor.offer(lights) == "yacht"

func enter():
	if not check(berth.available(g) and at_dash() and not game, "real pre-race menu"):
		return false
	press(berth.offer_rect(g).get_center())
	g._process(STEP)
	await redraw()
	return check(game != null and game.mode == "desk", "entered rescue")

func leave():
	if not await hit("exit"):
		return false
	await redraw()
	return check(game == null and at_dash(), "restored race menu")

func grab():
	wheel = button("steer")
	lever = button("throttle")
	if not (wheel.is_finite() and lever.is_finite()):
		return false
	touch(7, wheel, true)
	touch(9, lever, true)
	held = true
	return true

func release_controls(cancel = false):
	if held:
		touch(7, wheel, false, cancel)
		touch(9, lever, false, cancel)
		held = false

func drive(steer, throttle):
	drag(7, wheel + Vector2.RIGHT * steer * 52.)
	drag(9, lever + Vector2.UP * throttle * 52.)
	g._process(STEP)

func photo(_label):
	pass

func radio_target(s):
	var clue = CALLS[s.mission]
	var matches = []
	for i in s.boats.size():
		var boat = s.boats[i]
		if boat.color == clue[0] and boat.lamp == clue[1]:
			matches.append(i)
	if not check(matches.size() == 1, "exactly one match to colour and lights"):
		return -1
	return matches[0]

# Pilot for the two-finger walkthrough and the regression suite. Aim for
# the vessel with the reported paint and light pattern, then the basin.
# Do not place boats, set speed, snap a bearing, or force a line failure.
func voyage(release_once = false, overload = false, overshoot = false):
	var s = game.s
	var id = radio_target(s)
	if id < 0 or not grab():
		return false
	var decoy = false
	var too_fast = false
	var hooks = 0
	var rear_shot = false
	var home_shot = false
	var line_time = 0.
	var peak = 0.
	var passed = false
	var last_aim = Vector2.UP
	var tag = ["day", "mist", "night"][s.mission]
	for i in 2700:
		if game.mode != "sail":
			break
		if not s.towing:
			if s.near >= 0 and s.near != id and not decoy:
				decoy = true
				if s.mission == 0:
					var misses = s.misses
					await redraw()
					if not await hit("hook"):
						return false
					check(not s.towing and not s.can_hook and s.reason == "wrong"
							and game.notice == "wrong" and s.misses == misses + 1, "wrong hook counted and reported")
			if s.near == id and s.reason == "fast" and overshoot and not too_fast:
				too_fast = true
				last_aim = Vector2.UP.rotated(s.yaw)
				await redraw()
				if not await hit("hook"):
					return false
				check(not s.towing and not s.can_hook, "fast pass rejected")
			if s.can_hook and (not overshoot or passed):
				release_controls()
				await redraw()
				if hooks == 0:
					await photo(tag + "-approach")
				if not await hit("hook") or not check(s.towing, "line attached"):
					return false
				hooks += 1
				line_time = 0.
				if release_once and hooks == 1:
					if not await hit("detach") or not check(not s.towing and s.breaks == 0, "cast off intact"):
						return false
				if not grab():
					return false
		var aim = (s.port if s.towing else s.boats[id].pos) - s.pos
		var error = wrapf(Vector2.UP.angle_to(aim) - s.yaw, -PI, PI)
		var throttle = clampf((aim.length() - 6.) / 20., 0., .93)
		if s.towing:
			line_time += STEP
			peak = maxf(peak, s.tension)
			throttle = 1. if overload and s.breaks == 0 else .6
			if not rear_shot and line_time > 5. and (not overload or s.breaks > 0):
				if not await hit("rear") or not check(game.rear, "look astern"):
					return false
				rear_shot = true
			if rear_shot and game.rear and line_time > 6.:
				await photo(tag + "-tow")
				if not await hit("rear") or not check(not game.rear, "look forward"):
					return false
			if not home_shot and aim.length() < 30. and not game.rear:
				home_shot = true
				await photo(tag + "-home")
		elif overshoot and not passed:
			throttle = .93
			if too_fast:
				error = 0.
				passed = aim.dot(last_aim) < -5.
		if absf(error) > .45:
			throttle = 0.
		var breaks = s.breaks
		drive(clampf(3. * error, -1., 1.), throttle)
		if s.breaks > breaks:
			check(not s.towing and game.notice == "broken" and s.tension == 0., "broken line released and reported")
			await redraw()
			if s.mission == 2:
				await photo("snapped")
		elif "--auto" in OS.get_cmdline_user_args() and i % 6 == 0:
			await redraw()
	release_controls()
	await redraw()
	print("ROUTE ", tag, " time=", snappedf(s.time, .01), " pos=", s.pos, " speed=", s.speed,
		" hooks=", hooks, " breaks=", s.breaks, " peak=", peak, " decoy=", decoy, " misses=", s.misses, " reason=", s.reason)
	if not check(game.mode == "review" and s.done and s.pos.distance_to(s.port) <= s.radius
			and s.boats[id].pos.distance_to(s.port) <= s.radius, "both hulls home " + tag):
		return false
	check(rear_shot and home_shot, "tow and return " + tag)
	if s.mission == 0:
		check(decoy, "passed the decoy")
	if overshoot:
		check(too_fast and passed, "overshot, turned back and recovered")
	if overload:
		check(s.breaks == 1 and peak > .8, "load broke line once")
	check(hooks == 1 + int(release_once) + int(overload), "reconnected every line")
	await photo(tag + "-review")
	return true

func journey():
	if not await tap(STATION):
		return false
	var before = g.s.duplicate(true)
	var point = f.point
	if not await enter() or not await hit("launch") or not await voyage(true, true):
		return false
	if not await leave() or not await enter() or not await leave():
		return false
	return check(g.s == before and f.point == point, "same life and location after re-entry")
