extends "res://tools/coast_test.gd"

const Trial = preload("res://tools/bay32/liner/trial.gd")
const Course = preload("res://scripts/features/bay32/liner/course.gd")
const Voyage = Course.Voyage
const Layout = Course.Layout
const STICK = Vector2(88, 358)
var trial = Trial.new()
var lights
var ship
var at_door
var street_views
var before
var output_dir
var shots = 0

# A nested Godot callback can fail without aborting the calling GDScript.
class Errors extends Logger:
	var found := false
	func _log_error(_fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and _fn != "get_system_ca_certificates"):
			found = true

func run():
	var args = OS.get_cmdline_user_args()
	visual = "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		quit(2)
		return
	var errors = Errors.new()
	OS.add_logger(errors)
	seed(3206)
	g = trial.create(root)
	f = g.venues.coast
	lights = g.venues.lights
	g.set_process(false)
	g.set_process_input(false)
	if visual:
		var size = DisplayServer.window_get_size()
		output_dir = "res://docs/screenshots/bay32/liner/%dx%d/" % [size.x, size.y]
		check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir)) == OK, "capture folder")
	await frame()
	check(g.testing and g.slots == null and not g.sim.local and g.language.path == "", "in-memory solo and locale")
	check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))), "pre-liner save remains valid")
	_rules()
	_paths()
	var complete = await _tour()
	check(complete == true, "all four voyages reached the street")
	trial.close(g)
	for i in 3:
		await process_frame
	check(not errors.found, "no script or shader errors")
	OS.remove_logger(errors)
	print("Bay 32 liner: ", checks, " checks, captures=", shots, ", failures=", failed)
	quit(mini(1, failed))

func _rules():
	var v = Voyage.new()
	var old = g.s.duplicate(true)
	var d = old.extensions.get("lights", {}).get("bay32_liner", {})
	check(d.is_empty() and Voyage.valid(d, old) and v.begin(8, d), "no data required in older saves")
	for bad in [null, [], {"day":1}, {"day":9,"stamps":1,"cabin":601}, {"day":2,"stamps":3,"cabin":602},
			{"day":3.25,"stamps":1,"cabin":602}, {"day":2,"stamps":true,"cabin":601},
			{"day":2,"stamps":1,"cabin":600}, {"day":2,"stamps":1,"cabin":601,"extra":1}]:
		check(not Voyage.valid(bad, {"day":8}), "reject invalid record " + str(bad))
	check(not v.act("meal", 8) and not v.act("603", 8) and not v.act("return", 8), "no actions before ticket")
	check(v.act("601", 8) and not v.act("602", 8) and not v.begin(8), "one ticket at a time")
	check(not v.act("meal", 8) and not v.act("dance", 8) and not v.act("return", 8), "no skipped stages")
	for id in ["view", "bag", "meal", "dance"]:
		check(v.act(id, 8) and not v.act(id, 8), "one transition " + id)
	check(not v.act("return", 7) and not v.finished and v.snapshot() == {}, "failed settlement leaves ticket active")
	check(v.act("return", 9) and v.earned and v.completed, "midnight settlement")
	var first = {"day":9, "stamps":1, "cabin":601}
	check(v.snapshot() == first and not v.act("return", 10) and not v.act("leave", 10), "stale return ignored after rollover")
	var parsed = JSON.parse_string(JSON.stringify(v.snapshot()))
	v = Voyage.new()
	check(Voyage.valid(parsed, {"day":9}) and v.begin(9, parsed), "load JSON numbers")
	parsed.stamps = 7
	var copy = v.snapshot()
	copy.day = 2
	check(v.snapshot() == first, "separate album snapshots")
	for id in ["602", "bag", "meal", "dance", "return"]:
		check(v.act(id, 9), "same-day replay " + id)
	check(not v.earned and v.snapshot() == first, "no duplicate same-day award")
	check(not v.begin(10, {"day":10}) and v.snapshot() == first, "bad album rolls back")
	check(v.begin(10) and v.act("602", 10) and v.act("leave", 10) and v.snapshot() == first, "early exit rolls back")
	check(v.begin(10), "next day")
	for id in ["602", "bag", "meal", "dance", "return"]:
		check(v.act(id, 10), "next voyage " + id)
	check(v.earned and v.snapshot() == {"day":10, "stamps":2, "cabin":602}, "one more day")
	check(g.s == old and d.is_empty(), "rules never mutate life or input album")

func _paths():
	# Exhaust the directed pairs in an isolated navigator. The live tour below
	# uses stick gestures and buttons, without setting the player's position.
	var nav = Course.new()
	nav.voyage.begin(1)
	nav.voyage.act("601", 1)
	for floor_id in ["deck", "cabin", "dining"]:
		nav.floor_id = floor_id
		var stops = nav.stops()
		if floor_id == "dining":
			stops.append("dance")
		for end in stops:
			if end == "dance":
				nav.voyage.act("bag", 1)
				nav.voyage.act("meal", 1)
			for start in stops:
				if start == end:
					continue
				nav.point = Layout.POINTS[floor_id][start]
				var safe = nav.walk_to(end)
				for i in 240:
					if nav.route.is_empty():
						break
					var previous = nav.point
					nav._walk(.05, 0.)
					if not nav._free(nav.point) or nav.point.distance_to(previous) > .18:
						safe = false
				check(safe and nav.route.is_empty() and nav.nearest() == end, floor_id + " walk " + start + " to " + end)

func _views():
	return g.find_children("*", "SubViewport", true, false).size()

func _pose():
	return [f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom, g.pos, g.room]

func _advance(steps):
	for i in steps:
		g._process(.04)

func _pixel(p):
	return lights.origin(g) + Vector2(0, 50) + p

func _cancel(id, p):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.canceled = true
	g._input(e)

func _key(code, down):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	g._input(e)

func _target(id):
	var r = ship.hot.get(id, Rect2())
	check(r.has_area() and lights.Desk.FIELD.has_point(r.get_center()), "field button %s in %s %s" % [id, ship.mode, ship.hot.keys()])
	return _pixel(r.get_center())

func _press(id):
	var p = _target(id)
	touch(4, p, true)
	touch(4, p, false)
	await frame()

func _discard(id):
	var p = _target(id)
	touch(3, p, true)
	_cancel(3, p)
	touch(3, p, false)
	await frame()

func snap(label):
	if not visual:
		return
	for i in 3:
		await frame()
	var texture = root.get_texture().get_image()
	check(texture.get_size() == DisplayServer.window_get_size(), "native dimensions " + label)
	check(texture.save_png(output_dir + label + ".png") == OK, "capture " + label)
	shots += 1
	if ship and is_instance_valid(ship.view):
		var view = ship.view
		var draws = view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var tris = view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		var total = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("LINER ", label, " q=", f.quality, " field=", view.size, " phase=", ship.phase,
			" draws=", draws, " primitives=", tris, " frame_draws=", total)
		if ship.mode != "paused":
			check(draws > 0 and tris > 0, "non-empty rendered world " + label)

func _start(level):
	if f.quality != level:
		f.quality = level
		f.rebuild(g)
		f.guide.frame_stop(f, 32)
		f.stage.update(0., f.point, f.heading, false, true)
		await frame()
		await frame()
	street_views = _views()
	at_door = _pose()
	check(g.page == f.PAGE and f.primary(g) == "quay:32" and g.hitboxes.size() == 2, "one entrance at Lantern Hall")
	await tap(C + "quay:32")
	await frame()
	check(lights.quay_id == 32 and lights.desk.game.choices.size() == 4, "real 32 lobby with all exhibits")
	if level == 1 and ship == null:
		await snap("hall")
	before = g.s.duplicate(true)
	await tap(lights.C + "liner")
	await frame()
	await frame()
	ship = trial.game
	check(g.page == lights.PAGE and lights.desk.game == ship and ship.mode == "walk", "board from hall toolbar")
	check(ship.view.own_world_3d and ship.view.get_camera_3d() != null and _views() == street_views + 1, "one isolated world")
	check(ship.art._quality == level and ship.art._sun.shadow_enabled == (level > 0), "quality and shadow budget")
	var hull = ship.art.ship.transform
	_advance(3)
	check(ship.art.ship.transform != hull, "moving hull")
	check(f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and _pose() == at_door, "coast sleeps in place")
	check(not trial.launch(g) and trial.game == ship, "no nested voyage")
	check(ship.floor_id == "deck" and ship.point == Layout.POINTS.deck.spawn and not ship.voyage.boarded, "new visit at gangway")

func _pause():
	var p = _pixel(STICK)
	touch(1, p, true)
	drag(1, p + Vector2(0, -34))
	g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var step = [ship.clock, ship.point, lights.desk.time, ship.evening.clock]
	_advance(30)
	touch(1, p, false)
	check(ship.mode == "paused" and lights.finger == -1 and ship.move_axis == Vector2.ZERO, "interruption cancels finger")
	check(step == [ship.clock, ship.point, lights.desk.time, ship.evening.clock] and _pose() == at_door, "activity, dance cues and coast frozen")
	check(ship.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "pause freezes viewport")
	g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await frame()
	await _discard("resume")
	check(ship.mode == "paused", "cancel resume")
	await _press("resume")
	check(ship.mode != "paused" and ship.clock > step[0], "resume once")

func _movement():
	var p = _pixel(STICK)
	var start = ship.point
	touch(1, p, true)
	drag(1, p + Vector2(0, -42))
	touch(2, _target("leave"), true)
	touch(2, _target("leave"), false)
	_advance(6)
	check(lights.finger == 1 and ship.mode == "walk" and ship.point.distance_to(start) > .35, "one-finger stick")
	_cancel(1, p)
	var stopped = ship.point
	_advance(6)
	check(lights.finger == -1 and ship.point == stopped and ship.move_axis == Vector2.ZERO, "no drift after cancel")
	_key(KEY_D, true)
	_advance(32)
	_key(KEY_D, false)
	check(ship.point.x > .5 and ship.point.x <= 1.08 and Layout.free_point("deck", ship.point), "keyboard and bridge rail collision")
	check(not ship.walk_to("cabin") and not ship.walk_to("dining"), "entry gate before ticket")
	await _pause()
	await tap(lights.C + "back")
	await frame()
	check(ship.mode != "walk", "back opens exit or pause")
	g.back()
	await frame()
	check(ship.mode == "walk", "back cancels exit or pause")

func _go(id):
	var where = ship.floor_id
	if ship.nearest() != id:
		if id == "view":
			check(ship.walk_to(id), "scenic route")
		else:
			check(ship.goal() == id, "itinerary points to " + id)
			await _press("goal")
	var safe = true
	for i in 240:
		if ship.route.is_empty():
			break
		var prev = ship.point
		_advance(1)
		if not Layout.free_point(where, ship.point) or ship.point.distance_to(prev) > .15:
			safe = false
	await frame()
	check(safe and ship.route.is_empty() and ship.nearest() == id, "walk to %s/%s at %s" % [where, id, ship.point])
	check(ship.hot.has("action"), "nearby action " + id)
	await _press("action")

func _board(room):
	await _go("board")
	check(ship.mode == "ticket", "choose cabin")
	if room == 601:
		_advance(15)
		await snap("ticket")
		await _discard("601")
		check(not ship.voyage.boarded and ship.mode == "ticket", "cancel room selection")
		await _press("cancel")
		check(ship.mode == "walk" and ship.voyage.cabin == 0, "close ticket")
		await _go("board")
	await _press(str(room))
	check(ship.voyage.cabin == room and ship.voyage.boarded and ship.mode == "walk", "key " + str(room))
	check(_pose() == at_door and g.s == before, "complimentary passage")
	_advance(36)
	await frame()

func _explore():
	# Pan toward the horizon if the pins are just above the playfield.
	if not ship.hot.has("to_view"):
		var pan = _pixel(Vector2(452, 175))
		touch(5, pan, true)
		drag(5, pan + Vector2(0, 58))
		touch(5, pan + Vector2(0, 58), false)
		_advance(16)
		await frame()
	await _press("to_view")
	check(not ship.route.is_empty() and ship.mode == "walk", "tap a projected point of interest")
	_advance(120)
	await frame()
	check(ship.nearest() == "view" and ship.mode == "walk" and not ship.voyage.viewed, "pin reached without activating it")
	check(ship.walk_to("return"), "walk to the gangway")
	_advance(120)
	await frame()
	check(ship.nearest() == "return", "walk to early exit")
	await _press("action")
	check(ship.mode == "leave", "leave early from the gangway")
	await _press("cancel")
	_advance(15)
	await frame()
	var target = Vector2(.82, 5.55)
	var p = _pixel(ship.camera.pixel("deck", target))
	touch(5, p, true)
	touch(5, p, false)
	_advance(18)
	await frame()
	check(ship.point.distance_to(target) < .22, "ray from finger meets the moving deck")
	var start = ship.point
	var surface = _pixel(Vector2(476, 185))
	touch(5, surface, true)
	drag(5, surface + Vector2(58, 16))
	touch(5, surface + Vector2(58, 16), false)
	await frame()
	check(ship.point == start and absf(ship.camera.yaw) > .1, "drag orbits without walking")
	check(ship.walk_to("dining"), "both stairs accessible")
	_advance(130)
	await frame()
	check(ship.nearest() == "dining", "starboard landing")
	await _press("action")
	check(ship.floor_id == "deck" and not ship.voyage.packed, "dining waits for luggage")

func _pan_scope(offset: Vector2):
	var center = _pixel(Vector2(500, 225))
	var target = center + offset.clamp(Vector2(-375, -140), Vector2(375, 140))
	touch(5, center, true)
	drag(5, target)
	touch(5, target, false)
	_advance(15)
	await frame()

func _scope():
	await _go("view")
	await _press("scope")
	_advance(15)
	await frame()
	check(ship.mode == "scope" and ship.sightings == 0, "start lookout after free photo")
	var off: Vector2 = ship.focus_offset()
	if absf(off.x) < 90. and absf(off.y) < 90.:
		await _pan_scope(Vector2(160, 0))
	off = ship.focus_offset()
	check(absf(off.x) > 72. or absf(off.y) > 68., "outside the viewfinder")
	await _press("capture")
	check(ship.sightings == 0 and ship.mode == "scope" and ship.missed and ship.prints.is_empty(), "missed shot allows a retry")
	for i in 2:
		# The yacht moves. Correct from its projected position after each pan.
		for attempt in 8:
			off = ship.focus_offset()
			if absf(off.x) < 28. and absf(off.y) < 28.:
				break
			await _pan_scope(-off / 1.57)
		await _discard("capture")
		check(ship.sightings == i, "cancelled capture does not count")
		await snap("scope" if i == 0 else "yacht")
		off = ship.focus_offset()
		check(absf(off.x) <= 72. and absf(off.y) <= 68., "sight %d framed at %s" % [i, off])
		await _press("capture")
		check(ship.sightings == i + 1 and not ship.missed, "record sight " + str(i + 1))
		if visual:
			check(ship.prints.size() == i + 1 and ship.prints.back() != ship.photograph, "keep the free photo and sight " + str(i + 1))
	check(ship.mode == "walk" and ship.floor_id == "deck", "return to promenade after both sightings")

func _meal():
	await _go("meal")
	var feedback = ship.evening
	check(ship.mode == "meal" and feedback.state == "order", "dinner request")
	_advance(15)
	await snap("order")
	var correct = feedback.answer_id()
	await _discard(correct)
	check(feedback.step == 0 and not ship.voyage.served, "cancelled order ignored")
	await _press("dish1" if correct == "dish0" else "dish0")
	check(feedback.step == 0 and feedback.wrong == 1 and feedback.help and not ship.voyage.served, "wrong order prompts a hint")
	await snap("retry_order")
	await _press("cancel")
	check(ship.mode == "walk" and not ship.voyage.served, "cancel dining")
	await _go("meal")
	feedback = ship.evening
	await _press("help")
	check(feedback.help, "bilingual help")
	await _press(feedback.answer_id())
	check(feedback.step == 1 and not ship.voyage.served, "confirm drink separately")
	await _press(feedback.answer_id())
	check(ship.mode == "walk" and ship.voyage.served and not ship.voyage.danced, "second choice completes order")
	_advance(60)
	await frame()
	check(ship.art._plate.visible and ship.art._plate.mesh == ship.art.PLATES[feedback.food], "correct dish on table")
	check(ship.art._drink.visible and ship.art._drink.mesh == ship.art.DRINKS[feedback.drink], "correct drink on table")
	await snap("dinner")

func _wait_for(state):
	for i in 180:
		if ship.evening.state == state:
			break
		_advance(1)
	await frame()
	check(ship.evening.state == state, "waiting for %s, got %s" % [state, ship.evening.state])

func _ball():
	await _go("dance")
	var feedback = ship.evening
	check(ship.mode == "dance" and feedback.state == "ready", "dance invitation")
	await _press("begin")
	await _wait_for("echo")
	await _pause()
	check(ship.mode == "dance" and feedback.state == "echo", "resume the same beat")
	await _wait_for("miss")
	check(feedback.wrong == 1 and not ship.voyage.danced, "unanswered cue")
	await _press("retry")
	await _wait_for("echo")
	await _press("move1" if feedback.answer_id() == "move0" else "move0")
	check(feedback.state == "miss" and feedback.step == 0 and feedback.help, "wrong motion retries same cue")
	await _press("retry")
	for n in feedback.ROUNDS:
		await _wait_for("echo")
		check(feedback.step == n, "beat " + str(n))
		if n == 0:
			await snap("dance")
		await _press(feedback.answer_id())
		check(feedback.state == "together" and not ship.voyage.danced, "joint motion")
		if n == 1:
			_advance(6)
			await snap("duet")
	await _wait_for("finish")
	await _press("finish")
	check(ship.mode == "walk" and ship.voyage.danced, "complete all dance movements")

func _return(complete):
	var view = ship.view
	var prior = ship.voyage.snapshot()
	if complete:
		await _go("exit")
		_advance(45)
		await frame()
		check(ship.floor_id == "deck" and ship.phase > 1.5, "evening on the deck")
		await snap("night")
		await _go("return")
		check(ship.mode == "postcard" and not ship.voyage.earned, "preview before settlement")
		_advance(15)
		await snap("postcard")
	else:
		await _press("leave")
	await _discard("confirm")
	check(not ship.voyage.finished and ship.voyage.snapshot() == prior, "cancel disembark")
	check(_pose() == at_door and g.s == before, "original street pose and save before disembarking")
	await _press("confirm")
	_advance(9)
	await frame()
	await frame()
	check(ship.voyage.finished and ship.voyage.completed == complete and ship.voyage.earned == complete, "voyage outcome")
	check(g.page == f.PAGE and f.mode == "walk" and not lights.opened and _pose() == at_door, "exact position and lens restored")
	check(f.stage.viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED, "street rendering restored")
	check(not is_instance_valid(view) and _views() == street_views, "liner viewport released")
	check(g.s == before and g.sim.valid(g.s) and not g.s.extensions.lights.has("bay32_liner"), "no changes to money, time, steps, passport or save")
	check(lights.finger < 0 and g.tap_id < 0 and g.held.is_empty(), "return without stale press")

func _reboard(album):
	# Re-enter without rebuilding Coast. Stop at the outer edge of the boarding
	# prompt, where the ticket starts beyond the usual on-deck walking limits.
	var original = _pose()
	var street = f.stage
	await _start(1)
	check(_pose() == original and f.stage == street and ship.voyage.snapshot() == album, "same-door reentry")
	var p = _pixel(STICK)
	touch(6, p, true)
	drag(6, p - Vector2(0, 43))
	for i in 30:
		if ship.nearest() == "board":
			break
		_advance(1)
	touch(6, p, false)
	await frame()
	var edge = ship.point.distance_to(Layout.POINTS.deck.board)
	check(ship.nearest() == "board" and edge > .8, "first frame in range at " + str(ship.point))
	await _board(602)
	check(ship._free(ship.point) and ship.point.y < 7.25, "pass from ticket edge onto deck " + str(ship.point))
	await _return(false)
	check(f.stage == street and _pose() == original and ship.voyage.snapshot() == album, "second landing on unchanged street")

func _tour():
	await _start(1)
	await snap("gangway")
	await _movement()
	await _board(601)
	await snap("deck")
	await _explore()
	await _go("view")
	check(ship.voyage.viewed and ship.mode == "view", "optional bow view")
	_advance(15)
	await snap("bow")
	await _press("photo")
	check(ship.mode == "walk", "keep a bow photo")
	if visual:
		check(ship.photograph != null and ship.photograph.get_size() == Vector2(760, 342), "private viewport postcard")
	await _scope()
	await _go("cabin")
	check(ship.floor_id == "cabin" and ship.phase > .95, "sunset cabin 601")
	check(not ship.art._finish.get_shader_parameter("coral"), "turquoise cabin")
	check(ship.cast.bag.visible and not ship.art._bag.visible, "luggage carried")
	await snap("cabin601")
	await _go("bag")
	check(ship.voyage.packed and "bag" not in ship.stops(), "luggage once")
	check(not ship.cast.bag.visible and ship.art._bag.visible, "bag placed on cabin rack")
	await _go("view")
	_advance(15)
	await snap("porthole")
	await _press("cancel")
	await _go("exit")
	await _go("dining")
	check(ship.floor_id == "dining", "enter dining room")
	await _meal()
	await tap(lights.C + "liner_lang")
	await frame()
	check(g.language.chinese and g.language.path == "", "Chinese, no saved preference")
	await _ball()
	await _return(true)
	await snap("harbour")
	var album = ship.voyage.snapshot()
	check(album == {"day":g.s.day, "stamps":1, "cabin":601}, "one stamp")
	await _reboard(album)
	await _start(0)
	check(ship.voyage.snapshot() == album, "reenter with in-memory album")
	await _board(602)
	await snap("low_deck")
	await _go("cabin")
	check(ship.art._finish.get_shader_parameter("coral"), "coral cabin")
	await snap("cabin602")
	await _press("leave")
	await _press("cancel")
	check(ship.floor_id == "cabin" and ship.mode == "walk", "stay on board")
	await _return(false)
	check(ship.voyage.snapshot() == album, "no award on early exit")
	await _start(2)
	_key(KEY_L, true)
	_key(KEY_L, false)
	await frame()
	check(not g.language.chinese and ship.voyage.snapshot() == album, "back to English on high quality")
	await snap("high")
	g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await frame()
	check(ship.mode == "paused", "focus loss pauses")
	await snap("pause")
	g.back()
	await frame()
	await _return(false)
	return true
