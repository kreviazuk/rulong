extends "res://tools/bay33/watersports/play.gd"

const Race = preload("res://scripts/features/bay33/watersports/rules/race.gd")
const Coach = preload("res://scripts/features/bay33/watersports/feedback/coach.gd")
const Labels = preload("res://scripts/features/bay33/watersports/feedback/labels.tres")
const TITLES = ["surf", "sail", "jet", "parasail", "volley"]
const LOSSES = ["fall", "boundary", "gate", "splash", "defeat"]
var output
var original
var pose
var street_nodes
var street_views
var folder
var slot
var initial_bytes
var shots = 0

func _automatic():
	return true

func _pose():
	return [f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom, g.pos, g.room, f.stage.viewport]

func views():
	return g.find_children("*", "SubViewport", true, false).size()

func nodes():
	return g.find_children("*", "", true, false).size()

func key(code, down = true):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	g._input(event)

func mouse(point, down, device = 0):
	var event = InputEventMouseButton.new()
	event.device = device
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = point
	g._input(event)

func photo(label):
	if not visual:
		return
	for i in 3:
		await redraw()
	var im = root.get_texture().get_image()
	var filename = label + ("-zh" if g.language.chinese else "-en") + ".jpg"
	if check(im != null and im.get_size() == root.size and im.save_jpg(output + filename, .96) == OK, filename):
		shots += 1
	var game = trial.game
	if game != null:
		var view = game.stage.viewport
		check(view.own_world_3d and view.get_camera_3d() == game.stage.camera and game.stage.camera.position.is_finite(),
			"private, finite camera " + label)
		print("SHOT ", filename, " quality=", game.quality, " pixels=", view.size,
			" scene=", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" shadows=", view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" frame=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			" nodes=", nodes(), " views=", views())

# Nested numeric values in a reloaded save are JSON floats.
func _same_life(disk):
	return JSON.parse_string(JSON.stringify(disk.s)) == JSON.parse_string(JSON.stringify(original))

func _seed_save():
	# Give each legacy record enough history to catch accidental resets.
	g.sim.extension_state("pastimes").merge({"casts":4, "landed":2, "fish":{"1":35}}, true)
	g.sim.extension_state("dive").merge({"dates":[1,1,0,0,0,0,0,0,0], "compass":0}, true)
	var lights = g.sim.extension_state("lights")
	lights.bay32_yacht = {"owned":true, "trips":6, "rescues":3, "finds":5}
	lights.quay = {"dash":{"best":4321, "plays":3}}
	folder = DirAccess.create_temp("maple-watersports")
	if not check(folder != null, "private temp directory"):
		return false
	slot = folder.get_current_dir().path_join("trial.json")
	g.sim.path = slot
	g.sim.local = true
	# This trial switches an in-memory character to disk after the scene
	# is already mounted. Start comparisons at the beach checkpoint.
	g._remember_position()
	original = g.s.duplicate(true)
	g.sim.save()
	initial_bytes = FileAccess.get_file_as_bytes(slot)
	var disk = g.Life.new(true, slot)
	return check(g.sim.saved and g.sim.valid(original) and disk.source == "primary" and _same_life(disk), "0.32 records reload")

# Only exercise activity construction and teardown here. A blocked life
# stays on the game's recovery screen and is never mounted into the trial.
func _damaged_slot():
	var path = folder.get_current_dir().path_join("damaged.json")
	var invalid = JSON.stringify({"version":1, "state":{"cash":-1}})
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(invalid)
	file.close()
	var desk = g.venues.lights.Desk.new()
	desk.sim = g.Life.new(true, path)
	desk.s = desk.sim.s
	var state = desk.s.duplicate(true)
	desk.begin(Trial.Activity, {})
	desk.game.release()
	check(desk.sim.source == "blocked" and desk.s == state and FileAccess.get_file_as_string(path) == invalid
		and not FileAccess.file_exists(path + ".bak"), "blocked slot untouched")

func _read_only():
	g.sim.path = slot.path_join("missing.json")
	g.sim.save()
	check(not g.sim.saved, "unavailable destination")
	if not await hit("practice") or not await hit("pause") or not await hit("shore"):
		return false
	check(g.s == original and not g.sim.saved and FileAccess.get_file_as_bytes(slot) == initial_bytes,
		"no partial write, charge or time advance on failed save")
	g.sim.path = slot
	g.sim.save()
	return check(g.sim.saved and g.s == original and FileAccess.get_file_as_bytes(slot) == initial_bytes, "same save after recovery")

func _translations():
	var phrases = Labels.zh.duplicate()
	for en in Coach.ZH.get_message_list():
		phrases[en] = String(Coach.ZH.get_message(en))
	var missing = ""
	var empty = []
	for en in phrases:
		if phrases[en].is_empty():
			empty.append(en)
		for c in String(en) + String(phrases[en]):
			if not g.FONT.has_char(c.unicode_at(0)) and not missing.contains(c):
				missing += c
	print("Labels=", Labels.zh.size(), " coach=", Coach.ZH.get_message_count(), " missing=", missing.length())
	check(missing == "" and empty.is_empty(), "translations and glyphs " + missing + str(empty))
	check(Trial.Activity.rental_label(true) != Trial.Activity.rental_label(false), "bilingual entry")

func _physics():
	var race = Race.new()
	race.reset(1, false)
	for i in 90:
		race.step(1. / 60., Vector2.DOWN, false)
	var stalled = race.speed
	check(race.wind > .5 and race.trim == -1. and stalled < 1., "sheet held against headwind")
	race.reset(1, false)
	for i in 90:
		race.step(1. / 60., Vector2.UP, false)
	check(race.speed > stalled + 2., "sheet catches the same wind")
	race.reset(0, false)
	for i in 1400:
		race.step(1. / 60., Vector2.ZERO, false)
	check(race.done and race.reason == "timeout", "miss every crest")
	race.reset(2, true)
	for i in 180:
		race.step(1. / 60., Vector2.ZERO, true)
	check(not race.done and race.recoveries == 1 and race.progress == 0 and race.score == 0, "practice rescue")
	# Isolate three uncommon flight geometries. The actual matches below
	# use only presses and drags, including serve, jump and spike.
	race.reset(4, false)
	race._launch(Vector3(0,1,.4), Vector3(0,.18,-4), 1.3, false)
	for i in 30:
		race.step(1. / 60., Vector2.ZERO, false)
	check(race.net_hits == 1 and race.against == 1, "low shot stopped by net")
	race.reset(4, false)
	race._launch(Vector3(0,2.06,.1), Vector3(0,.18,-4), 1.3, false)
	for i in 5:
		race.step(1. / 60., Vector2.ZERO, false)
	check(race.net_hits == 1 and is_equal_approx(race.landing.z, -1.7) and race.against == 0, "clip tape and drop just over")
	race.reset(4, false)
	race._launch(Vector3(0,2,5), Vector3(6,.18,-6), 1.9, false)
	for i in 120:
		race.step(1. / 60., Vector2.ZERO, false)
	check(race.against == 1 and race.hint == "out", "long shot out")

func _quality(q):
	var game = trial.game
	var old = game.stage.viewport
	var old_q = f.quality
	var state = [game.sport, game.phase, game.race.pos, game.race.time]
	f.quality = q
	game.mount(trial.desk, g)
	f.quality = old_q
	await redraw()
	await redraw()
	check(game.quality == q and state == [game.sport, game.phase, game.race.pos, game.race.time], "rebuild preserves round")
	check(not is_instance_valid(old) and views() == street_views + 1, "replace viewport on quality change")

func _cancel_menu():
	var game = trial.game
	var p = button("challenge")
	touch(4, p, true)
	touch(4, p, false, true)
	touch(4, p, false)
	check(game.phase == "rental", "canceled button and late release")
	mouse(p, true, -1)
	mouse(p, false, -1)
	check(game.phase == "rental", "no synthetic mouse echo")
	var local = p - trial.origin(g)
	trial.desk.event("down", local)
	trial.desk.event("cancel", local)
	trial.desk.event("up", local)
	check(game.phase == "rental", "legacy single-pointer cancel")

func _camera_and_stick():
	var game = trial.game
	var stick = stick_at - trial.origin(g)
	trial.desk.event("down", stick)
	trial.desk.event("move", stick + Vector2.LEFT * 46.)
	check(game.stick.x < -.9, "single-pointer steering")
	trial.desk.event("cancel", Vector2.ZERO)
	check(game.stick == Vector2.ZERO, "single-pointer cancel clears steering")
	var at = trial.origin(g) + Vector2(500, 244)
	var initial = game.orbit
	touch(3, at, true)
	drag(3, at + Vector2(75, -15))
	check(game.orbit != initial, "drag to look")
	touch(3, at, false, true)
	var stopped = game.orbit
	drag(3, at - Vector2(80, 30))
	check(game.orbit == stopped, "ignore canceled camera drag")

func _tutorial():
	var game = trial.game
	var best = game.best.duplicate()
	if not await hit("demo"):
		return false
	for i in 84:
		g._process(STEP)
	check(game.phase == "demo" and game.race.time > 1., "moving demonstration")
	if game.sport == 0:
		await photo("demo")
	if not await hit("skip"):
		return false
	if not check(game.phase == "play" and game.practice and game.race.limit == 0., "skip to untimed practice"):
		return false
	# Cancel finger 9 without dropping finger 7, then suspend with both
	# still held. Stale releases must not leak through to the street.
	if not grab():
		return false
	drive([Vector2.RIGHT, true])
	check(game.action and game.stick.x > .95, "dual touch")
	touch(8, stick_at, true)
	drag(8, stick_at + Vector2.LEFT * 46.)
	touch(8, stick_at, false)
	check(game.stick.x > .95 and game.action, "second thumb cannot steal the stick")
	touch(9, action_at, false, true)
	check(not game.action and game.stick.x > .95, "cancel only one finger")
	touch(9, action_at, true)
	var pause_point = button("pause")
	var t = game.race.time
	trial.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	trial.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	for i in 9:
		g._process(STEP)
	check(game.paused and game.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"backgrounding stops rendering")
	check(game.race.time == t and not game.action and game.stick == Vector2.ZERO, "sim frozen, gestures cleared")
	touch(3, pause_point, true)
	if not visual:
		trial.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	trial.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	if not visual:
		check(game.paused, "resume waits for focus")
		trial.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	lift()
	touch(3, pause_point, false)
	drag(7, stick_at + Vector2.LEFT * 46.)
	g._process(STEP)
	check(not game.paused and game.race.time > t and not game.action and game.stick == Vector2.ZERO, "resume safely")
	await redraw()
	check(_pose() == pose and g.tap_id < 0 and g.joystick_id < 0 and g.held.is_empty(), "no street movement")
	if game.sport == 2:
		press(action_at)
		check(not game.action and game.tap, "tap between physics steps")
		g._process(STEP)
		check(not game.tap and game.race.speed > 0., "short throttle pulse consumed once")
		_camera_and_stick()
		var camera = game.view
		key(KEY_C)
		key(KEY_C, false)
		check(game.view != camera, "change view by keyboard")
		key(KEY_D)
		key(KEY_SPACE)
		g._process(STEP)
		check(game.stick.x > .9 and game.action and game.race.speed > 0., "desktop steering and throttle")
		key(KEY_D, false)
		key(KEY_SPACE, false)
		await _quality(2)
		var p = button("view")
		mouse(p, true)
		mouse(p, false)
		check(game.view == camera, "mouse camera")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE, false)
	await redraw()
	if not check(game.phase == "pause", "keyboard pause"):
		return false
	t = game.race.time
	trial.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	trial.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	trial.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not game.paused and game.phase == "pause", "repeat background resume preserves explicit pause")
	for i in 12:
		g._process(STEP)
	check(game.race.time == t and not game.action, "pause freezes round")
	if not await hit("resume") or not await hit("pause") or not await hit("shore"):
		return false
	return check(game.phase == "rental" and game.best == best, "practice returns to rental with no result")

func _miss(r):
	match r.sport:
		0: return [Vector2.LEFT, r.wave > .9]
		1: return [Vector2.RIGHT, true]
		2: return [Vector2.ZERO, true]
		3: return [Vector2.ZERO, false]
		_: return [Vector2.ZERO, r.serving]

func _round(win, capture = false):
	var game = trial.game
	var r = game.race
	var sport = game.sport
	if not check(game.phase == "play" and not game.practice and r.sport == sport, "fresh challenge") or not grab():
		return false
	check((stick_at.x > action_at.x) == game.swap, "controls match handedness")
	var controls
	var high = 0.
	var saw_rally = false
	var want_photo = capture and visual
	for i in 1800:
		if i % 4 == 0:
			controls = pilot(r) if win else _miss(r)
		drive(controls)
		if game.phase != "play":
			break
		high = maxf(high, r.pos.y)
		saw_rally = saw_rally or r.rally >= 2
		if want_photo and (r.time >= [3.5,5.2,3.7,6.9,0.][sport] and (sport != 4 or r.incoming and r.pos.y > .45)):
			await photo(TITLES[sport])
			want_photo = false
	lift()
	await redraw()
	print("ROUND ", TITLES[sport], " ", r.reason, " score=", r.score, " t=", snappedf(r.time, .01),
		" gates=", r.progress, " returns=", r.returns, " points=", r.points, ":", r.against,
		" quality=", game.quality)
	if not check(game.phase == "result" and r.done and r.won == win, "completed " + TITLES[sport]):
		return false
	var last = [r.time, r.score, r.reason, game.best.duplicate()]
	for i in 6:
		g._process(STEP)
	check(last == [r.time, r.score, r.reason, game.best], "result locked")
	if not win:
		return check(r.reason == LOSSES[sport], "retry after " + LOSSES[sport])
	check(not want_photo and r.score > 0 and game.best[sport] >= r.score, "challenge score for " + TITLES[sport])
	match sport:
		0: check(r.riding and r.pos.z <= Race.SHORE, "surfed to sand")
		1, 2, 3:
			check(r.progress == r.gates.size() and r.pos.z <= Race.FINISH, "every mark")
			if sport == 3:
				check(high >= 5. and r.pos.y <= .8, "climb and land")
		4: check(saw_rally and r.returns >= 3 and r.points == 3 and r.against < 3, "rally and win")
	return true

func _event(sport):
	var game = trial.game
	if not await hit("sport%d" % sport) or not check(game.sport == sport, "select " + TITLES[sport]):
		return false
	if sport == 1 and (not await hit("swap") or not check(game.swap, "left-handed action")):
		return false
	if not await _tutorial():
		return false
	if sport == 3:
		await _quality(0)
	if sport % 2 == 1:
		var prior = g.language.chinese
		if not await hit("language") or not check(g.language.chinese != prior, "locale switch"):
			return false
	var best = game.best.duplicate()
	if not await hit("challenge") or not await _round(false):
		return false
	if sport == 0:
		await photo("fall")
	var again = button("retry")
	press(again)
	press(again)
	await redraw()
	check(game.phase == "play" and game.race.score == 0 and game.race.time == 0., "repeat press starts once")
	if not await _round(true, true):
		return false
	if sport == 4:
		await photo("result")
	best[sport] = game.best[sport]
	check(game.best == best and g.s == original, "independent score and unmodified save")
	if not await hit("shore") or not check(game.phase == "rental", "return after scoring"):
		return false
	if sport == 1:
		return await hit("swap") and check(not game.swap, "restore handedness")
	return true

func _old_beach():
	if not await tap(BEACH):
		return false
	var p = g.venues.pastimes
	check(p.outside and p.mode == "fish" and g.get_hit(Vector2.ZERO) == "", "original fishing panel")
	for id in [P + "cast", P + "dive", P + "tide", P + "back", ENTRY]:
		check(g.hitboxes.any(func(pair): return pair[1] == id), "old or new action " + id)
	await photo("beach")
	for pair in g.hitboxes:
		if pair[1] == ENTRY:
			var at = pair[0].get_center()
			touch(5, at, true)
			touch(5, at, false, true)
			touch(5, at, false)
			check(g.page == p.PAGE and g.tap_id < 0 and trial.game == null, "cancel rental entry")
			break
	if not await tap(P + "dive"):
		return false
	check(g.page == g.venues.dive.PAGE and g.venues.dive.mode == "swim", "old dive entry")
	g.back()
	await redraw()
	if not await tap(P + "tide"):
		return false
	check(g.page == g.venues.festival.PAGE and g.venues.festival.id == "tide", "old tide pools entry")
	if not await tap("screen/festival/pause") or not await tap("screen/festival/lobby"):
		return false
	return check(p.location(g, "fish") and g.page == p.PAGE and g.s == original, "return to fish")

func _released():
	await redraw()
	await redraw()
	print("STREET before=", street_nodes, "/", street_views, " after=", nodes(), "/", views())
	check(nodes() == street_nodes and views() == street_views, "node and viewport counts restored")
	check(f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "street rendering restored")
	check(g.page == f.PAGE and f.mode == "walk" and _pose() == pose, "street location and camera")
	check(g.tap_id < 0 and g.joystick_id < 0 and g.held.is_empty(), "no held inputs")

func journey():
	_translations()
	_physics()
	if not _seed_save():
		return false
	_damaged_slot()
	if visual:
		output = "res://docs/screenshots/bay33/watersports/%dx%d/" % [root.size.x, root.size.y]
		check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) == OK, "screenshot directory")
	street_nodes = nodes()
	street_views = views()
	pose = _pose()
	check(f.primary(g) == "pastime" and f.guide.BEACH == 16, "White Beach near action")
	if not await _old_beach() or not await tap(ENTRY):
		return false
	await redraw()
	if not check(trial.game != null and trial.game.phase == "rental", "enter rental"):
		return false
	var game = trial.game
	check(f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and views() == street_views + 1,
		"single activity viewport with street stopped")
	if is_instance_valid(f.stage.reflection):
		check(f.stage.reflection.render_target_update_mode == SubViewport.UPDATE_DISABLED, "street reflection stopped")
	g.activate(ENTRY)
	check(trial.game == game and g.page == Trial.PAGE, "ignore duplicate entry")
	await photo("rental")
	_cancel_menu()
	await redraw()
	if not await _read_only():
		return false
	for sport in 5:
		if not await _event(sport):
			return false
	check(game.best.all(func(score): return score > 0), "five separate best scores")
	var view = game.stage.viewport
	if not await depart():
		return false
	game.release()
	await _released()
	check(not is_instance_valid(view) and game.phase == "closed", "idempotent release")
	if not await enter():
		return false
	check(trial.game != game and trial.game.best == [0,0,0,0,0], "new rental session")
	if not visual:
		# Complete every course on every rendering tier. Reuse the same live
		# host, replacing only its viewport, to expose stale references.
		for q in 3:
			await _quality(q)
			for sport in 5:
				if not await hit("sport%d" % sport) or not await hit("challenge") or not await _round(true):
					return false
				if not await hit("shore"):
					return false
	if not await hit("practice") or not await hit("pause") or not await depart():
		return false
	await _released()
	if not await tap(BEACH) or not await tap(P + "cast"):
		return false
	g.activate(ENTRY)
	check(g.venues.pastimes.fishing and trial.game == null and not trial.available(g), "cannot interrupt a fishing cast")
	if not await tap(P + "back"):
		return false
	var disk = g.Life.new(true, slot)
	check(g.s == original and _same_life(disk) and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))), "legacy life and JSON")
	check(FileAccess.get_file_as_bytes(slot) == initial_bytes, "cash, clock, catch, dive, yacht and quay unchanged on disk")
	g.sim.local = false
	print("Captures=", shots)
	return check(not visual or shots == 10, "all planned views")
