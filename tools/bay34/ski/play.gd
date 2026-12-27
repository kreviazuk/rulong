extends SceneTree

# Both modes actually board at station 19. In free play, hand the controls
# to the player on arrival. --auto keeps driving the same input dispatcher.
const Bridge = preload("bridge.gd")
const Ski = Bridge.Ski
const Trips = preload("res://scripts/features/lights/trips.gd")
const C = "screen/coast/"
const L = "screen/lights/"
const DT = .05
var g
var coast
var lights
var h
var host = Bridge.new()
var ski
var slot = ""
var checks = 0
var failures = 0
var visual = false
var automatic = false
var fare
var start_cash
var start_time
var street
var parked
var ticket
var before
var peak = 0
var shots = 0

class Errors extends Logger:
	var found = false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init():
	run.call_deferred()

func full():
	return false

func run():
	var args = OS.get_cmdline_user_args()
	visual = full() and "--visual" in args
	automatic = full() or "--auto" in args
	var base = ProjectSettings.globalize_path("user://")
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast. Visual checks need a graphics device.")
		quit(2)
		return
	if not (base.begins_with("/private/tmp/") or base.begins_with("/tmp/") or base.begins_with("/private/var/folders/")):
		printerr("Use a temporary HOME and CFFIXED_USER_HOME.")
		quit(2)
		return
	slot = "user://qa-ski-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for suffix in ["", ".writing", ".bak"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return
	seed(3421)
	var errors = Errors.new()
	OS.add_logger(errors)
	g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(automatic, slot, true)
	check(g.sim.choose_start("solo"), "solo life")
	g.sim.s.pace = false
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	coast = g.venues.coast
	lights = g.venues.lights
	host.automated = automatic
	host.attach(g)
	if not automatic and "--zh" in args:g.toggle_language()
	for i in 3:await frame()
	check(g.testing and g.slots == null and g.sim.is_solo() and g.language.path.is_empty(), "temporary life and language")
	if check(await arrive(), "reach Frostpine"):
		if not automatic:
			OS.remove_logger(errors)
			g.set_process(true)
			g.set_process_input(true)
			print("Frostpine · ", Ski.entry_label(g), " · Enter to board, 1/2/3 to ski, A/D to turn, Space to brake.")
			return
		check(await tour(), "finish skiing and return")
	if host.ski:host.back(g)
	if lights.opened:lights.release(g)
	coast.close(g)
	g.sim.local = false
	var game_ref = weakref(g)
	var host_ref = weakref(host)
	g.queue_free()
	# Drop the test driver's references before graphics teardown. Keep
	# the error logger active through deferred frees and final GL draws.
	ski = null
	h = null
	lights = null
	coast = null
	host = null
	g = null
	for i in 5:
		await process_frame
		if DisplayServer.get_name() != "headless":RenderingServer.force_draw(false)
	check(game_ref.get_ref() == null and host_ref.get_ref() == null, "release game and preview host")
	for suffix in ["", ".writing", ".bak"]:
		if FileAccess.file_exists(slot + suffix):
			check(DirAccess.open("user://").remove(slot + suffix) == OK, "delete temporary life")
	check(not errors.found, "engine, scripts and shaders")
	OS.remove_logger(errors)
	print("Bay 34 ski ", "test" if full() else "play", " checks=", checks, " shots=", shots, " peak_draws=", peak, " failures=", failures)
	quit(mini(1, failures))

func check(value, label):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ", label)
	return value

func counts():
	return {"nodes":g.find_children("*", "Node", true, false).size(), "views":g.find_children("*", "SubViewport", true, false).size()}

func advance(ticks):
	for i in ticks:g._process(DT)

func frame():
	advance(1)
	await process_frame
	RenderingServer.force_draw(false)

func touch(p, down, id = 1, cancel = false):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.pressed = down
	e.canceled = cancel
	g._input(e)

func tap(p):
	touch(p, true)
	touch(p, false)

func drag(p, id = 3):
	var e = InputEventScreenDrag.new()
	e.index = id
	e.position = p
	g._input(e)

func key(code, down):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	g._input(e)

func button(cmd):
	await frame()
	for pair in g.hitboxes:
		if pair[1] == cmd:
			var p = pair[0].get_center()
			if not check(g.get_hit(p) == cmd and Rect2(Vector2.ZERO, g.view).has_point(p), cmd):return false
			tap(p)
			return true
	return check(false, "button " + cmd + " on " + g.page)

func hall(id, twice = false):
	advance(6)
	await frame()
	var r = h.game.hot.get(id, Rect2())
	if not check(r.has_area(), "terminal " + id + " " + str(h.game.view())):return false
	var p = lights.origin(g) + Vector2(0, 50) + r.get_center()
	tap(p)
	if twice:tap(p)
	for i in 300:
		if h.data.p >= 3 or (h.game.motion == "" and h.game.route.is_empty()):break
		advance(1)
	await frame()
	return true

func counter(stop):
	if h.game.view().near != stop and not await hall("guide"):return false
	if not check(h.game.view().near == stop, "walk to " + stop):return false
	return await hall("use")

func negative_purchase():
	return true

func arrive():
	check(not Ski.can_enter(g), "no remote access")
	# Walking all the way from the café uses the existing street guide.
	for id in ["menu", "bay32", "bay33", "more:terminal"]:
		if not await button(C + id):return false
	if not check(coast.guide.destination == 19, "station 19"):return false
	for i in 2000:
		if lights.opened:break
		g._process(.065)
	await frame()
	h = lights.desk
	if not check(lights.opened and h.game is Bridge.Terminal and h.key == "trips", "airport Sky Tickets"):return false
	street = [coast.point, coast.stage.orbit, coast.stage.elevation, coast.stage.zoom]
	start_cash = g.s.cash
	start_time = g.s.time
	fare = Trips.DEST[2].fee
	if not await counter("desk") or not await negative_purchase():return false
	if not await hall("go2", true):return false
	if not check(h.data.p == 1 and h.data.d == 2 and g.s.cash == start_cash - fare and g.s.time == start_time + 15, "one paid ticket"):return false
	g.activate(L + Bridge.ENTER)
	if not check(not host.ski and not Ski.can_enter(g), "no lift at check-in"):return false
	if not await counter("drop") or not await counter("security"):return false
	for id in ["bag0", "bag1", "sec"]:
		if not await hall(id):return false
	if not await counter("gate0") or not await hall("seat2") or not await hall("board"):return false
	if not await counter("door") or not await counter("seat2"):return false
	if not check(h.data.p == 2 and not Ski.can_enter(g), "no lift in flight"):return false
	if not await hall("fly", true):return false
	for i in 3:await frame()
	return check(h.data.p == 3 and host.offered(g) and g.s.time == start_time + 30 and g.s.cash == start_cash - fare, "land once")

func old(op, value = null):
	await frame()
	for pair in host.destination().hot:
		if pair[1] != op or pair[2] != value:continue
		var p = lights.origin(g) + Vector2(0, 50) + pair[0].get_center()
		tap(p)
		if op in ["lead", "follow"]:
			var w = host.destination().world
			for i in 240:
				if w.trail.is_empty():break
				advance(1)
			advance(16)
			if not check(w.trail.is_empty() and w.free_point(w.point), "reach old marker"):return false
		return true
	return check(false, "old destination " + op + " " + str(value))

func pose():
	var w = host.destination().world
	return [w.point, w.cam.transform, w.wide, host.destination().strolling, h.data.duplicate(true), g.s.cash, g.s.time]

func enter():
	await frame()
	before = counts()
	if not await button(L + Bridge.ENTER):return false
	ski = host.ski
	if not check(ski and ski.m.phase == "queue", "lower station"):return false
	parked = pose()
	ticket = FileAccess.get_file_as_string(slot)
	for i in 3:await frame()
	check(host.destination().world.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "freeze old world")
	check(ski.vp.own_world_3d and counts().views == before.views + 1, "one private viewport")
	print("SKI mounted q=", coast.quality, " before=", before, " active=", counts())
	return true

func leave():
	var token = weakref(ski.vp)
	if not press("leave"):return false
	if not check(not host.ski and pose() == parked, "destination, camera, steps and ticket restored"):return false
	check(host.destination().world.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "restore old rendering")
	check(FileAccess.get_file_as_string(slot) == ticket and g.sim.valid(g.s), "life file untouched by skiing")
	await frame()
	await frame()
	print("SKI restored ", counts())
	check(g.tap_id < 0 and lights.finger < 0 and g.held.is_empty(), "no stuck controls")
	ski = null
	return check(not is_instance_valid(token.get_ref()) and counts() == before, "release viewport and all children")

func press(id):
	var r = ski.rect(id)
	if not check(r.has_area() and Rect2(Vector2.ZERO, g.view).encloses(r), "HUD " + id + " " + str(r)):return false
	tap(r.get_center())
	return true

func ride(id, skip = false):
	if not press("board" if ski.m.phase == "queue" else "again"):return false
	advance(3)
	if not check(ski.m.phase == "lift", "ride chair"):return false
	if skip:
		if not press("skip"):return false
	else:
		for i in 300:
			if ski.m.lift > .44:break
			if not full() and i % 3 == 0:await frame()
			else:advance(1)
		if not check(ski.m.phase == "lift" and ski.m.lift < .6, "scenic ascent"):return false
		await capture("lift")
	for i in 300:
		if ski.m.phase == "summit":break
		if not full() and i % 3 == 0:await frame()
		else:advance(1)
	await frame()
	if not check(ski.m.phase == "summit", "summit choice"):return false
	if not skip or (id == "race" and g.language.chinese):await capture("summit")
	if not press(id):return false
	await frame()
	return check(ski.m.phase == "run" and ski.m.s.route == id, "start " + id)

func capture(_label):
	pass

# No writes to ski state. Hold the stick with finger 3, steer relative to
# the next posted gate, then hold the independent brake with finger 7.
func descend(label, overshoot = false):
	var s = ski.m.s
	var p = ski.rect("steer").get_center()
	var brake = ski.rect("brake").get_center()
	var stopping = false
	# In the high-quality run, brake on approach and carry momentum
	# through the arch. Other runs wait until the line is crossed.
	var brake_at = s.length - (6.8 if label == "high" else 0.)
	var seen = {}
	var photographed = false
	touch(p, true, 3)
	for i in 1300:
		if ski.m.phase == "result" or s.status != "running":break
		seen[s.surface] = true
		var target = s.gates[s.next].x if s.next < s.gates.size() else 0.
		var turn = clampf((target - s.x - s.vx * .28) * .5, -1., 1.)
		drag(p + Vector2(80 * turn, 0))
		if not overshoot and not stopping and s.d >= brake_at:
			stopping = true
			touch(brake, true, 7)
			if label == "high":
				await capture("brake")
				check(ski.m.phase == "run" and ski.m.brake and s.speed > 0 and s.d < s.length, "braking before the arch")
		advance(1)
		if not overshoot and not photographed and s.d > s.length * .28 and absf(s.lean) > .65:
			photographed = true
			await capture(label)
		if not full() and i % 3 == 0:await frame()
	touch(p, false, 3)
	if stopping:touch(brake, false, 7)
	await frame()
	print("SKI ", label, " d=", s.d, " gates=", s.passed, "/", s.gates.size(), " faults=", s.missed, "/", s.falls, " t=", s.elapsed, " snow=", seen.keys())
	if overshoot:
		return check(s.status == "fallen" and s.reason == "overrun" and ski.m.phase == "run", "no finish without braking")
	if not check(s.status == "finished" and s.speed == 0 and s.d >= s.length and ski.m.phase == "result", label + " stop " + str(s)):return false
	check(stopping and s.passed == s.gates.size(), "brake and pass all gates " + label)
	if s.route == "lesson":
		return check(ski.m.lesson_done and ski.m.best.is_empty(), "free lesson")
	return check(seen.size() == 3 and ski.m.best.has(s.route), "snow and score " + label)

func miss():
	var s = ski.m.s
	for i in 240:
		if s.status != "running":break
		if not full() and i % 3 == 0:await frame()
		else:advance(1)
	if not check(s.status == "missed" and s.missed == 1, "miss flag"):return false
	await capture("missed")
	if not full():
		for i in 18:await frame()
	var d = s.d
	if not press("checkpoint"):return false
	if full():advance(2)
	else:
		for i in 6:await frame()
	return check(s.status == "running" and s.d < d and s.missed == 1, "checkpoint replay with penalty")

func finish_trip():
	for j in range(int(h.data.step), 3):
		if not await old("follow") or not await old("stop", j):return false
		if not check(h.data.step == j + 1, "original checkpoint " + str(j)):return false
	if not await old("lead", 5) or not await old("s2", 2):return false
	if not check(h.data.p == 5 and h.data.tr == 1 and h.data.sp == [0,0,1] and not Ski.can_enter(g), "one stamp"):return false
	check(g.s.time == start_time + 50 and g.s.cash == start_cash - fare, "only original time and fare")
	await capture("stamp")
	if not await old("home", 0):return false
	if not check(h.data.p == 0 and h.data.d == -1, "return flight"):return false
	# Terminal.home builds a fresh sky and viewport. Let them draw before
	# the automated back action disposes of the arrivals hall.
	for i in 3:await frame()
	for i in 6:
		if g.page == coast.PAGE:break
		g.back()
	for i in 3:await frame()
	check(g.page == coast.PAGE and coast.mode == "walk" and not lights.opened, "return to street")
	check(street == [coast.point, coast.stage.orbit, coast.stage.elevation, coast.stage.zoom], "same airport and camera")
	var disk = g.Life.new(true, slot)
	var data = disk.s.extensions.lights.trips
	print("SKI passport ", data, " fare=", start_cash - g.s.cash, " minutes=", g.s.time - start_time)
	return check(disk.source == "primary" and disk.valid(disk.s) and data.p == 0 and data.tr == 1 and data.m == JSON.parse_string(JSON.stringify([[g.s.day,2,2,0,1,0,2]])), "cold load journal")

func tour():
	if not await enter() or not await ride("lesson") or not await descend("lesson"):return false
	if not await ride("race") or not await miss() or not await descend("race"):return false
	if not await leave() or not await old("lead", 0) or not await old("s1", 0):return false
	if not await enter() or not await leave():return false
	return await finish_trip()
