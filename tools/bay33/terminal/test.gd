extends "res://tools/bay33/terminal/play.gd"

const Flight = preload("res://scripts/features/bay33/terminal/rules/flight.gd")
const Desk = preload("res://scripts/features/lights/desk.gd")
var output_dir
var peak = 0

func _full():
	return true

func capture(label):
	if not visual:return
	for i in 2:await frame()
	var image = root.get_texture().get_image()
	if not check(image != null and image.get_size() == DisplayServer.window_get_size(), "rendered " + label):return
	var draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var path = output_dir + label + ".jpg"
	var colors = {}
	for x in range(9, image.get_width(), 9):
		for y in range(9, image.get_height(), 9):
			colors[image.get_pixel(x, y)] = true
			if colors.size() > 40:break
		if colors.size() > 40:break
	check(draws > 0 and colors.size() > 40, "non-empty " + label)
	if h and h.data.get("p", 10) < 3:peak = maxi(draws, peak)
	print("TERMINAL view ", label, " q=", coast.quality, " zh=", g.language.chinese, " draws=", draws, " primitives=", primitives, " nodes=", nodes(), " views=", views())
	if check(image.save_jpg(path, .94) == OK, "capture " + label):shots += 1

# Start with a real baseline Desk and pass its JSON ticket to the new rules.
# No terminal state or user profile is created for these negative tests.
func compatibility():
	var life = g.Life.new(false)
	life.choose_start("solo")
	var old = Desk.new()
	old.open(life, "trips", Trips)
	for pair in [["go", 1], ["bag", 2], ["bag", 0], ["sec", 0], ["seat", 2]]:
		old.game.act(old, pair[0], pair[1])
	var ticket = JSON.parse_string(JSON.stringify(old.data))
	life.s.extensions.lights.trips = ticket
	old.data = ticket
	var state = life.s.duplicate(true)
	var adapter = Flight.new()
	check(adapter.start(old) and adapter.gate == 2 and adapter.checked, "0.32 passenger and gate")
	check(adapter.act(old, "go", 0) == "phase" and adapter.act(old, "fly", 2) == "pass", "no second fare or direct takeoff")
	check(adapter.act(old, "board", 1) == "gate" and not adapter.boarded, "reject wrong gate")
	check(adapter.act(old, "board", 2) == "ok" and adapter.act(old, "fly", 1) == "row", "reject wrong seat")
	check(adapter.act(old, "seat", 0) == "phase" and adapter.act(old, "unboard") == "ok", "return to gate before changing seats")
	# Trips.start normalizes JSON numeric fields to int on opening.
	check(JSON.parse_string(JSON.stringify(state)) == JSON.parse_string(JSON.stringify(life.s)), "unchanged old ticket and life")
	check(adapter.act(old, "back_sec") == "ok" and ticket.p == 1 and ticket.st == -1, "reset seat only on explicit repack")
	check(adapter.act(old, "bag", 1) == "full" and adapter.act(old, "bag", 3) == "jug", "reject third item and jug")
	check(adapter.act(old, "bag", 2) == "ok" and adapter.act(old, "sec") == "pair", "unpack and recheck")
	adapter.release()
	check(adapter.act(old, "sec") == "invalid", "stale host cannot submit")
	var bad = ticket.duplicate(true)
	bad.b = [3]
	old.data = bad
	life.s.extensions.lights.trips = bad
	check(not life.valid(life.s) and not adapter.start(old) and bad.b == [3], "malformed ticket untouched")
	old.data = {}
	life.s.extensions.lights.trips = old.data
	life.source = "blocked"
	check(not adapter.start(old) and old.data.is_empty(), "blocked slot untouched")
	life.source = "new"
	adapter.start(old)
	life.s.cash = 0
	check(adapter.act(old, "go", 0) == "cash" and old.data.p == 0, "insufficient funds")
	life.s.cash = 100
	life.s.time = 1438.
	check(adapter.act(old, "go", 0) == "late" and life.s.cash == 100, "too late for flight")
	adapter.release()
	var family = g.Life.new(false)
	family.choose_start("family")
	var untouched = family.s.duplicate(true)
	check(family.valid(family.s) and not family.is_solo() and untouched == family.s, "legacy family still valid")

func key(code, down):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	g._input(e)

func controls():
	var view = game.stage.viewport
	var point = game.pos
	# Project the physical sign, above the floor and behind the queue.
	# A tap should walk around the barrier, without buying a ticket.
	var sign_point = game.stage.project(Vector2(-5, 2.8), 2.37)
	if not check(game.field.has_point(sign_point), "check-in sign visible"):return false
	tap(trial.origin(g) + sign_point)
	advance(90)
	check(game.view().near == "desk" and h.data.p == 0 and game.panel == "", "walk to check-in sign")
	if not check(game.walk_to(point), "route back through queue"):return false
	advance(90)
	await frame()
	check(game.pos.is_equal_approx(point), "return from check-in")
	key(KEY_D, true)
	advance(4)
	key(KEY_D, false)
	check(game.pos.x > point.x and pose() == before_pose, "keyboard affects only terminal")
	check(not game.walk_to(Vector2(-8, -8)), "no crossing before security")
	var center = trial.origin(g) + game.field.position + Vector2(85, game.field.size.y - 85)
	touch(center, true)
	var extra = target("pass")
	if extra == null:return false
	touch(extra, true, 8)
	touch(extra, false, 8)
	check(game.panel == "" and lights.finger == 4, "second pointer cannot steal the stick")
	var e = InputEventScreenDrag.new()
	e.position = center + Vector2(38, 0)
	e.index = 4
	g._input(e)
	point = game.pos
	advance(4)
	check(game.pos.x > point.x and lights.finger == 4, "touch joystick")
	touch(center, false, 4, true)
	point = game.pos
	advance(5)
	check(game.pos == point and lights.finger == -1, "cancel drag")
	touch(center, true)
	g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var clock = game.view().time
	advance(8)
	check(game.paused and game.view().time == clock and lights.finger == -1, "pause strips live pointer and freezes clock")
	check(view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "terminal rendering stopped")
	g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	game.resume()
	check(view.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "resume viewport")
	var old = weakref(view)
	coast.quality = 0
	await frame()
	await frame()
	check(not is_instance_valid(old.get_ref()) and views() == before_views + 1 and game.pos == point, "rebuild preserves pose and releases old view")
	await capture("low")
	coast.quality = 1
	await frame()
	await frame()
	if not await button(L + Trial.LANGUAGE):return false
	await frame()
	var mouse = target("pass")
	if mouse == null:return false
	for down in [true, false]:
		var click = InputEventMouseButton.new()
		click.position = mouse
		click.pressed = down
		click.button_index = MOUSE_BUTTON_LEFT
		click.device = 0
		g._input(click)
	await frame()
	check(g.language.chinese and game.panel == "pass", "Chinese departures")
	await capture("departures-zh")
	if not await press("close"):return false
	return true

func checkpoint(phase):
	var cash = g.s.cash
	var time = g.s.time
	var data = JSON.parse_string(JSON.stringify(h.data))
	var disk = g.Life.new(true, slot)
	if not check(disk.source == "primary" and disk.s.extensions.lights.trips == data and disk.s.cash == cash, "ticket on disk " + str(phase)):return false
	if not await leave():return false
	# Replace just the ticket with the copy read by the real cold loader.
	g.s.extensions.lights.trips = disk.s.extensions.lights.trips
	if not await enter(phase == 1):return false
	check(g.s.cash == cash and g.s.time == time and JSON.parse_string(JSON.stringify(h.data)) == data, "restore checkpoint " + str(phase))
	return check(h.data.p == mini(phase, 2) and h.data.st == (0 if phase == 3 else -1), "phase and seat restored")

func check_gate(dst):
	if not await press("pass"):return false
	await capture("gate-change")
	if not await approach("gate" + str(dst), "to_gate" + str(dst)):return false
	if not await press("use"):return false
	check(game.result == "gate" and game.panel == "" and not game.flight.boarded, "old gate refuses boarding")
	await capture("wrong-gate")
	if not await use("gate1"):return false
	if not await press("seat2") or not await press("back_sec"):return false
	check(h.data.p == 1 and h.data.st == -1 and h.data.b == [0, 1], "repack in person")
	if not await press("sec") or not await settle():return false
	return true

# The parent directory is deliberately absent, so Life.save fails before
# opening any temporary file. Compare the whole life as well as its disk copy.
func failed_save(id):
	var before = g.s.duplicate(true)
	var primary = FileAccess.get_file_as_string(slot)
	g.sim.path = slot + "-missing/life.json"
	var tried = false
	if id == "s2":
		tried = await old_press("s2", 0)
	else:
		tried = await press(id) and await settle()
	g.sim.path = slot
	if not tried:return false
	check(not g.sim.saved and g.s == before and FileAccess.get_file_as_string(slot) == primary, "roll back " + id)
	return check(is_same(h.data, g.s.extensions.lights.trips) and g.sim.valid(g.s), "retain ticket identity " + id)

func before_purchase():
	await capture("desk")
	var p = target("go0")
	if p == null:return false
	touch(p, true)
	touch(p, false, 4, true)
	touch(p, false)
	check(h.data.p == 0 and lights.finger == -1, "cancelled payment")
	if not await failed_save("go0"):return false
	return check(game.result == "save" and h.data.p == 0, "retry ticket")

func cabin_detour():
	if not await press("pass") or not await approach("seat0", "to_seat0"):return false
	if not await press("use"):return false
	check(game.result == "row" and game.panel == "" and h.data.st == 1, "wrong row keeps seat 2B")
	if not await use("seat1") or not await press("unboard"):return false
	if not check(game.zone == "hall" and not game.flight.boarded and h.data.st == 1, "return to gate"):return false
	if not await use("gate2") or not await press("seat0"):return false
	check(h.data.st == 0, "change to 1A")
	if not await press("seat1") or not await press("board") or not await settle():return false
	if not await use("door") or not await settle():return false
	return check(game.zone == "cabin" and game.flight.boarded and h.data.st == 1, "reboard at 2B")

func before_fly():
	if not await failed_save("fly"):return false
	return check(game.flight.boarded and game.panel == "seat" and h.data.p == 2 and game.flight.trips.world == null, "retry flight")

func before_stamp(dst):
	if not await failed_save("s2"):return false
	return check(h.data.p == 4 and h.data.sp[dst] == 0 and game.flight.trips.strolling, "retry destination")

func exercise():
	if visual:
		var size = DisplayServer.window_get_size()
		output_dir = "res://docs/screenshots/bay33/terminal/%dx%d/" % [size.x, size.y]
		check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir)) == OK, "screenshot folder")
	compatibility()
	if g.language.chinese:g.toggle_language()
	await capture("airport")
	var wallet = g.s.cash
	var time = g.s.time
	for dst in 3:
		coast.quality = [1, 0, 2][dst]
		if not await enter():return false
		if dst == 0:
			await capture("hall")
			if not await controls():return false
		if dst == 1 and not await button(L + Trial.LANGUAGE):return false
		if not await journey(dst):return false
		if not await leave():return false
	var disk = g.Life.new(true, slot)
	var data = disk.s.extensions.lights.trips
	check(disk.source == "primary" and disk.valid(disk.s), "load after all destinations")
	check(data.sp == [1., 1., 1.] and data.tr == 3 and data.m.size() == 3 and data.rc == 2, "three stamps and original daily cap")
	check(disk.s.time == time + 150 and disk.s.cash == wallet - 32, "three fares and one paid finish")
	check(not disk.s.extensions.lights.has("bay33_terminal"), "no new ledger")
	if visual:
		print("TERMINAL peak sampled draws=", peak)
		check(shots >= 16 and peak > 0, "dual-language render evidence")
	return true
