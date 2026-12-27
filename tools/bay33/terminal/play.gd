extends SceneTree

# -- --smoke --coast [--zh] [--auto]
# Free play starts at the real airport door. --auto follows the same taps
# through check-in, a rejected item, a flight, two stops and a return visit.
const Trial = preload("res://tools/bay33/terminal/trial.gd")
const Trips = preload("res://scripts/features/lights/trips.gd")
const C = "screen/coast/"
const L = "screen/lights/"
var trial = Trial.new()
var g
var coast
var lights
var h
var game
var slot = ""
var checks := 0
var failures := 0
var visual := false
var shots := 0
var before_pose
var before_views
var before_nodes

class Errors extends Logger:
	var found := false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init():
	_run.call_deferred()

func _full():
	return false

func _run():
	var args = OS.get_cmdline_user_args()
	visual = _full() and "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast. --visual requires a graphics driver.")
		quit(2)
		return
	seed(3312)
	trial.automated = _full() or "--auto" in args
	if not trial.automated:
		g = trial.create(root)
		if not g:
			quit(2)
			return
		print("Bay Airport · Sky Tickets. Tap to walk or use WASD. Esc goes back.")
		return
	# A non-default sandbox slot allows real primary/backup round trips.
	# Refuse to start disk checks beside a real player's saves.
	var base = ProjectSettings.globalize_path("user://")
	if not (base.begins_with("/private/tmp/") or base.begins_with("/tmp/") or base.begins_with("/private/var/folders/")):
		printerr("Use a temporary HOME and CFFIXED_USER_HOME for the automated trial.")
		quit(2)
		return
	slot = "user://qa-terminal-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return
	var errors = Errors.new()
	OS.add_logger(errors)
	g = trial.create(root, slot)
	if not g:
		quit(2)
		return
	g.set_process(false)
	g.set_process_input(false)
	coast = g.venues.coast
	lights = g.venues.lights
	await frame()
	check(g.testing and g.slots == null and g.sim.is_solo() and g.language.path == "", "isolated solo profile")
	check(g.sim.valid(g.s) and not g.s.extensions.get("lights", {}).has("bay33_terminal"), "no extra state")
	before_pose = pose()
	before_views = views()
	before_nodes = nodes()
	print("TERMINAL street nodes=", before_nodes, " views=", before_views)
	check(await exercise() == true, "complete tour")
	check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))), "JSON round trip")
	trial.close(g)
	for i in 3:
		await process_frame
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			check(DirAccess.open("user://").remove(slot + suffix) == OK, "remove private slot")
	check(not errors.found, "no engine, script or shader errors")
	OS.remove_logger(errors)
	print("Bay 33 terminal ", "test" if _full() else "play", ": ", checks, " checks, captures=", shots, ", failures=", failures)
	quit(mini(failures, 1))

func check(ok, message):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)
	return ok

func views():
	return g.find_children("*", "SubViewport", true, false).size()

func nodes():
	return g.find_children("*", "Node", true, false).size()

func pose():
	return [coast.point, coast.heading, coast.stage.orbit, coast.stage.elevation, coast.stage.zoom, g.room, g.pos]

func advance(n):
	for i in n:
		g._process(.05)

func frame():
	advance(1)
	await process_frame
	RenderingServer.force_draw(false)

func touch(p, down, pointer = 4, cancel = false):
	var e = InputEventScreenTouch.new()
	e.index = pointer
	e.position = p
	e.pressed = down
	e.canceled = cancel
	g._input(e)

func tap(point):
	touch(point, true)
	touch(point, false)

func button(cmd):
	await frame()
	for b in g.hitboxes:
		if b[1] == cmd:
			var p = b[0].get_center()
			check(g.get_hit(p) == cmd and Rect2(Vector2.ZERO, g.view).has_point(p), cmd + " reachable")
			tap(p)
			return true
	return check(false, "missing " + cmd + " on " + g.page)

func enter(menu = false):
	var commands = [C + "menu", C + "daily", "screen/daily/lights", L + "explore", L + "city", L + "trips"] if menu else [C + Trial.DOOR]
	for cmd in commands:
		if not await button(cmd):return false
	await frame()
	game = trial.game
	h = lights.desk
	if not check(game != null and game == h.game and h.key == "trips", "real passenger desk"):return false
	check(is_same(h.data, g.s.extensions.lights.trips), "original ticket")
	check(pose() == before_pose and coast.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "street frozen")
	check(views() == before_views + 1, "one new viewport")
	print("TERMINAL ", "menu" if menu else "station 19", " p=", h.data.p, " seat=", h.data.st, " nodes=", nodes(), " views=", views())
	return true

func leave():
	var menu = not trial.from_street
	for i in 4:
		if not trial.game:break
		if not await button(L + "back"):return false
	if not check(not trial.game, "left terminal"):return false
	if menu:
		check(lights.city and lights.desk.key == "", "returned to Around Town")
		for cmd in [L + "back", L + "back", L + "back", "back"]:
			if not await button(cmd):return false
	game.release()
	await frame()
	await frame()
	print("TERMINAL restore nodes=", nodes(), " views=", views())
	check(g.page == coast.PAGE and not lights.opened and pose() == before_pose, "street and camera restored")
	check(lights.finger == -1 and g.tap_id == -1 and g.held.is_empty(), "no stale gestures")
	check(coast.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "street rendering restored")
	return check(views() == before_views and nodes() == before_nodes, "all terminal nodes released")

func target(id):
	var r = game.hot.get(id, Rect2())
	var origin = trial.origin(g)
	if not check(r.has_area() and Rect2(-origin, g.view).encloses(r), "control %s in %s (%s)" % [id, game.view(), game.hot.keys()]):
		return null
	return origin + r.get_center()

func press(id, drop = "", repeat = false):
	advance(7)
	await frame()
	var p = target(id)
	if p == null:return false
	if drop != "":
		var q = target(drop)
		if q == null:return false
		touch(p, true)
		var e = InputEventScreenDrag.new()
		e.index = 4
		e.position = q
		e.relative = q - p
		g._input(e)
		touch(q, false)
	else:
		tap(p)
	if repeat:tap(p)
	await frame()
	return true

func settle():
	for i in 100:
		if h.data.p >= 3 or game.view().motion == "":break
		advance(1)
	await frame()
	return check(h.data.p >= 3 or game.view().motion == "", "animation finished")

func approach(id, guide = "guide"):
	if game.view().near != id:
		if not await press(guide):return false
		for i in 300:
			if not game.view().moving:break
			advance(1)
	advance(5)
	await frame()
	var v = game.view()
	return check(v.near == id and not v.moving, "arrive at %s, got %s" % [id, v])

func use(id):
	return await approach(id) and await press("use")

func old_press(op, value = null):
	advance(7)
	await frame()
	for entry in game.flight.trips.hot:
		if entry[1] != op or entry[2] != value:continue
		if not check(Rect2(0, 0, 1000, 450).encloses(entry[0]), "legacy " + op):return false
		tap(trial.origin(g) + entry[0].get_center())
		await frame()
		return true
	return check(false, "missing destination action %s %s p=%s" % [op, value, h.data.p])

func walk(op, value = null):
	if not await old_press(op, value):return false
	var world = game.flight.trips.world
	for i in 240:
		if world.trail.is_empty():break
		advance(1)
	advance(12)
	return check(world.trail.is_empty() and world.free_point(world.point), "destination walk")

func capture(_label):
	pass

func checkpoint(_phase):
	return true

func check_gate(_dst):
	return true

func before_purchase():
	return true

func cabin_detour():
	return true

func before_fly():
	return true

func before_stamp(_dst):
	return true

func journey(dst):
	var start_time = g.s.time
	var cash = g.s.cash
	var fare = Trips.DEST[dst].fee
	var trips = h.data.tr
	if not await use("desk"):return false
	if dst == 0 and not await before_purchase():return false
	if not await press("go" + str(dst), "", true):return false
	if not check(h.data.p == 1 and h.data.d == dst and g.s.cash == cash - fare and g.s.time == start_time + 15, "one payment"):return false
	if dst == 0 and not await checkpoint(1):return false
	if not await approach("drop"):return false
	if not await press("use", "belt" if dst == 0 else ""):return false
	advance(11)
	if dst == 0:await capture("drop")
	if not await settle() or not check(game.flight.checked, "checked bag on belt"):return false
	if not await use("security"):return false
	if dst == 0:
		if not await press("bag3"):return false
		check(game.view().result == "jug" and h.data.b.is_empty(), "tea jug stays out")
		await capture("security-1-jug")
		if not await press("sec"):return false
		check(game.view().result == "pair" and h.data.p == 1, "reject incomplete tray")
		await capture("security-2-denied")
	if not await press("bag0", "tray" if dst == 0 else ""):return false
	if not await press("bag1", "", true):return false
	check(h.data.b == [0, 1], "drag and double tap pack exactly two")
	if dst == 0:await capture("security-3-tray")
	if not await press("sec") or not await settle():return false
	if not check(h.data.p == 2 and game.flight.gate == (dst + 1) % 3, "security and new gate"):return false
	if dst == 0:
		await capture("security-4-cleared")
		if not await checkpoint(2) or not await check_gate(dst):return false
	if not await use("gate" + str((dst + 1) % 3)):return false
	if not await press("seat" + str(dst)):return false
	if not check(h.data.st == dst, "seat assigned"):return false
	if dst == 0:
		await capture("seat")
		# Only the full suite leaves the gate to cold-load a selected seat.
		if _full() and (not await checkpoint(3) or not await use("gate1")):return false
	if not await press("board") or not await settle():return false
	if not check(game.view().zone == "bridge", "boarding pass accepted"):return false
	if dst == 0:await capture("bridge")
	if not await use("door") or not await settle():return false
	if not check(game.view().zone == "cabin", "entered cabin"):return false
	if dst == 2:await capture("cabin")
	if dst == 1 and not await cabin_detour():return false
	if not await use("seat" + str(dst)):return false
	if dst == 0 and not await before_fly():return false
	if not await press("fly", "", true):return false
	if dst == 2:
		advance(27)
		await capture("takeoff")
	if not await settle():return false
	if not check(h.data.p == 3 and game.flight.trips.strolling and g.s.time == start_time + 30 and g.s.cash == cash - fare, "one flight to " + Trips.DEST[dst].n):return false
	await frame()
	check(views() == before_views + 1, "one destination viewport")
	var first = [0, 0, 1][dst]
	if not await walk("lead", first):return false
	await capture(["springs", "farm", "ski"][dst])
	if not await old_press("s1", first):return false
	for step in 3:
		if not await walk("follow") or not await old_press("stop", step):return false
		if not check(h.data.step == step + 1, "original outing step"):return false
	if not await walk("lead", dst + 3):return false
	if dst == 0 and not await before_stamp(dst):return false
	if not await old_press("s2", dst):return false
	var price = Trips.S2[dst][dst][2]
	if not check(h.data.p == 5 and h.data.tr == trips + 1 and h.data.sp[dst] == 1 and g.s.time == start_time + 50 and g.s.cash == cash - fare - price, "stamp, fare and stop fee"):return false
	check(h.data.m[0] == [int(g.s.day), dst, dst, 0, 1, first, dst], "original travel journal")
	print("TERMINAL landed ", Trips.DEST[dst].n, " fare=", fare, " stop=", price, " minutes=", g.s.time - start_time, " record=", h.data.m[0])
	if not await old_press("book", 0):return false
	if dst == 2:await capture("stamps")
	if not await old_press("home", 0):return false
	return check(h.data.p == 0, "return to terminal")

func exercise():
	if not await enter() or not await journey(0) or not await leave():return false
	if not await enter():return false
	check(h.data.tr == 1 and h.data.sp == [1, 0, 0], "stamp preserved on return")
	return await leave()
