extends SceneTree

# -- --smoke --coast [--auto] [--trial] [--zh] [--low]
# Use a temporary HOME/CFFIXED_USER_HOME. The original Life and a separate
# greenhouse JSON travel together only in this preview, never in player slots.
const Garden = preload("res://scripts/features/bay34/greenhouse/rules/garden.gd")
const KEY = Garden.KEY
const STEP = 1.0 / 30.0
const H = "screen/coast/"
var args = OS.get_cmdline_user_args()
var slot = "user://qa-greenhouse-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var sidecar = slot + ".balcony"
var main_scene
var g
var f
var bridge
var router
var store = {}
var writes = 0
var reject_write = false
var failures = 0
var checks = 0
var visual = false
var before_room
var before_nodes
var before_views
var game:
	get: return bridge.game

class Errors extends Logger:
	var found = false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
			_notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

class Router extends Node:
	var host
	func _input(event):
		host.dispatch(event)
	func _process(dt):
		host.step(minf(dt, .067))
	func _notification(what):
		if host == null: return
		if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
			host.bridge.suspend()
		elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
			host.bridge.resume()

func _init():
	run.call_deferred()

func automatic():
	return "--auto" in args

func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL greenhouse ", label)
	return ok

func run():
	visual = "--visual" in args
	var data = ProjectSettings.globalize_path("user://")
	var safe = data.begins_with("/private/tmp/") or data.begins_with("/tmp/")
	if not safe or "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use temporary HOME and CFFIXED_USER_HOME under /private/tmp, -- --smoke --coast, and a display for --visual.")
		quit(2)
		return
	for suffix in ["", ".writing", ".bak", ".balcony", ".balcony.writing"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return
	seed(3427)
	var errors = Errors.new()
	if automatic(): OS.add_logger(errors)
	main_scene = load("res://main.tscn")
	var ready = await boot(false)
	if ready and not automatic():
		print("Bayview Apartments > Balcony. Select a pot, plant and water, open the window and rest overnight.")
		router.host = self
		router.set_process(true)
		router.set_process_input(true)
		return
	if ready: check(await journey() == true, "complete greenhouse visit")
	else: check(false, "start in apartment")
	await shutdown()
	if automatic():
		check(not errors.found, "no runtime or shader errors")
		OS.remove_logger(errors)
	print("GREENHOUSE ", "visual" if visual else "run", " checks=", checks, " failures=", failures)
	quit(mini(failures, 1))

func fixtures():
	pass

func boot(restarting):
	g = main_scene.instantiate()
	g.set_meta("workshop_preview",true)
	g.sim = g.Life.new(true, slot, true)
	if restarting:
		if not check(g.sim.source == "primary" and g.sim.is_solo(), "restart original Life from disk"): return false
	else:
		if not check(g.sim.choose_start("solo"), "create isolated single life"): return false
		g.sim.s.pace = false
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	f = g.venues.coast
	if "--zh" in args: g.toggle_language()
	if "--low" in args: f.quality = 0
	if not restarting:
		if automatic() or "--trial" not in args: g.sign_lease()
		fixtures()
		g.sim.save()
	if not check(g.testing and g.slots == null and g.language.path == "" and g.sim.saved and g.sim.valid(g.s), "valid temporary save"): return false
	store = g.s.extensions.get("lights", {}).duplicate(true)
	if FileAccess.file_exists(sidecar): store[KEY] = read_garden()
	bridge = load("res://scripts/features/bay34/greenhouse/bridge.gd").new()
	bridge.attach(g, store, commit)
	bridge.rest = func(): return g.sim.sleep_at(1)
	g.ui.draw.connect(bridge.draw)
	router = Router.new()
	root.add_child(router)
	router.set_process(false)
	router.set_process_input(false)
	if restarting:
		if not check(f.mode == "home", "resume in the original apartment"): return false
	else:
		for op in ["menu", "lodging", "home"]:
			if not await coast_button(op): return false
	await frame(3)
	return check(f.mode == "home" and f.home.mode == "roam" and f.home.stage.props.has("balcony"), "real apartment and balcony")

# JSON numbers load as floats. Godot nested Dictionary equality distinguishes
# 1 from 1.0 even though both satisfy the integral field constraints.
func json_copy(d):
	return JSON.parse_string(JSON.stringify(d))

func read_garden():
	var json = JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(sidecar)) == OK else null

func commit(candidate):
	if reject_write or not Garden.valid(candidate, g.s) or candidate.trial: return false
	if FileAccess.file_exists(sidecar):
		var prior = read_garden()
		if not Garden.valid(prior, g.s) or prior != json_copy(store.get(KEY)): return false
	var pending = sidecar + ".writing"
	var out = FileAccess.open(pending, FileAccess.WRITE)
	if out == null: return false
	out.store_string(JSON.stringify(candidate))
	out.flush()
	var ok = out.get_error() == OK
	out.close()
	if not ok or DirAccess.open("user://").rename(pending, sidecar) != OK: return false
	writes += 1
	return true

func shutdown():
	if is_instance_valid(router):
		router.host = null
		router.queue_free()
	if is_instance_valid(g):
		if bridge:
			g.ui.draw.disconnect(bridge.draw)
			bridge.release()
		g.sim.local = false
		if f and f.active: f.close(g)
		g.queue_free()
	bridge = null
	for i in 3: await process_frame

func dispatch(e):
	if not bridge.capture_input(g, f, e): g._input(e)

func step(dt):
	if game == null: g._process(dt)
	else: g.ui.queue_redraw()
	bridge.tick(dt)

func frame(n = 1):
	for i in n:
		step(STEP)
		await process_frame
		RenderingServer.force_draw(false)

func advance(seconds):
	for i in ceili(seconds / STEP): step(STEP)

func touch(at, phase, index = 2):
	var e
	if phase == "move":
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = phase == "down"
		e.canceled = phase == "cancel"
	e.index = index
	e.position = at
	dispatch(e)

func keyboard(code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	dispatch(e)
	e.pressed = false
	dispatch(e)

func pull(id):
	await frame()
	if not check(game.hot.has(id), "pull " + id): return false
	var a = game.hot[id].get_center()
	var b = a + Vector2.UP * 42.
	touch(a, "down")
	touch(a.lerp(b, .45), "move")
	touch(b, "move")
	if id == "water": check(game.spec.pour > .95, "tilt the can")
	touch(b, "up")
	await frame()
	return true

func click(at):
	touch(at, "down")
	touch(at, "up")

func coast_button(op):
	await frame()
	for b in g.hitboxes:
		if b[1] != H + op: continue
		var p = b[0].get_center()
		if not check(g.get_hit(p) == H + op, "reachable " + op): return false
		click(p)
		return true
	return check(false, "missing apartment control " + op)

func tap(id):
	await frame()
	if not check(game != null and game.hot.has(id), "available " + id): return false
	var rect = game.hot[id]
	if not check(rect.has_area() and Rect2(Vector2.ZERO, g.view).encloses(rect), "on screen " + id): return false
	click(rect.get_center())
	await frame()
	return true

func pot(i):
	await frame()
	if not check(Rect2(Vector2.ZERO, g.view).has_point(game.centers[i]), "visible pot " + str(i)): return false
	click(game.centers[i])
	await frame()
	return check(game.spec.selected == i, "select pot " + str(i))

func pose():
	var stage = f.home.stage
	# In solo mode the old room still interpolates the absent child’s yaw.
	# Only compare characters actually instantiated in this apartment.
	var n = stage.family.family.size()
	return [g.page, f.mode, f.home.mode, f.point, f.heading, stage.spots.slice(0, n), stage.yaws.slice(0, n),
		stage.orbit, stage.elevation, stage.zoom, stage.cam.transform, f.home.editor.items.duplicate(true)]

func views():
	return g.find_children("*", "SubViewport", true, false).size()

func usage(label):
	print("GREENHOUSE ", label, " nodes=", get_node_count(), " views=", views())

func enter():
	await frame(2)
	before_room = pose()
	before_views = views()
	before_nodes = get_node_count()
	usage("apartment")
	if not check(bridge.entry.has_area() and Rect2(Vector2.ZERO, g.view).encloses(bridge.entry), "balcony entry visible"): return false
	click(bridge.entry.get_center())
	await frame(2)
	if not check(game != null and game.centers.size() == 6, "balcony via touch"): return false
	usage("greenhouse")
	check(views() == before_views + 1 and game.stage.viewport.own_world_3d, "one private greenhouse view")
	check(f.home.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "apartment suspended")
	check(game.spec.quality == f.quality, "render profile")
	var frame_box = Rect2(Vector2.ZERO, g.view)
	check(game.hot.values().all(func(r): return frame_box.encloses(r)), "all visible controls fit")
	for point in game.centers:
		check(frame_box.has_point(point) and not game.hot.values().any(func(r): return r.has_point(point)), "unobstructed pot target")
	return true

func leave():
	var view = game.stage.viewport
	if not await tap("exit"): return false
	await frame(2)
	usage("returned")
	check(game == null and pose() == before_room, "same room, furniture, pose and camera")
	check(g.tap_id < 0 and g.held.is_empty() and f.home.paths[0].is_empty(), "no gesture or walking leaked")
	check(not is_instance_valid(view) and views() == before_views and get_node_count() == before_nodes, "private nodes released")
	return check(bridge.entry.has_area() and f.home.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "balcony available again")

func photograph(_label):
	pass

func prepare():
	if not await enter(): return false
	var old = g.s.duplicate(true)
	for i in 6:
		var crop = [0, 1, 2, 0, 1, 2][i]
		if not await pot(i) or not await tap("plant" + str(crop)): return false
		if not check(game.spec.pots[i].crop == crop, "plant " + str(i)): return false
		if not await tap("water"): return false
		if not check(game.spec.pots[i].water == 3, "water " + str(i)): return false
	check(game.spec.pots[0].issue == "hot" and game.spec.pots[4].issue == "dim", "wrong light for mint and berries")
	var a = game.centers[0]
	var b = game.centers[4]
	touch(a, "down")
	touch(a.lerp(b, .4), "move")
	touch(b, "move")
	touch(b, "up")
	await frame()
	if not check(game.spec.pots[0].crop == 1 and game.spec.pots[4].crop == 0, "swap plants by dragging"): return false
	if not await pull("shade"): return false
	check(game.spec.shade and game.spec.pots[0].issue == "dim", "blind darkens strawberries")
	if not await tap("shade"): return false
	check(not game.spec.shade and game.spec.pots.all(func(p): return p.issue == ""), "each plant in suitable light")
	return check(old == g.s and read_garden() == json_copy(store[KEY]), "only temporary extension updated")

func morning():
	advance(.65)
	var day = g.s.day
	if not check(game.hot.has("rest"), "resident can rest"): return false
	var at = game.hot.rest.get_center()
	if not await tap("rest"): return false
	await frame(2)
	click(at)
	await frame()
	return check(g.s.day == day + 1 and game.spec.day == g.s.day and g.sim.saved, "fast double tap sleeps only one night")

func grow():
	if not await morning() or not await morning(): return false
	check(game.spec.pots[1].issue == "air" and game.spec.rain, "day three rain and poor circulation")
	await photograph("rain")
	if not await tap("vent"): return false
	check(game.spec.vent and game.spec.pots[1].issue == "", "open window")
	if not await morning(): return false
	if not check(game.spec.pots.all(func(p): return p.wilt and p.stage == 3), "wilt without dying"): return false
	if not game.panel.hint and not await tap("help"): return false
	check(game.panel.hint and game.spec.pots[game.spec.selected].issue == "dry", "translate wilting advice in place")
	await photograph("wilt")
	for i in 6:
		if not await pot(i) or not await pull("water"): return false
		check(not game.spec.pots[i].wilt and game.spec.pots[i].water == 3, "revive " + str(i))
		if i == 1: await photograph("water")
	if not await morning() or not await pot(1): return false
	if not check(game.spec.pots.all(func(p): return p.stage == 4), "six ripe plants"): return false
	await photograph("ripe")
	return true

func harvest():
	var old = g.s.duplicate(true)
	if not check(game.hot.has("harvest"), "pick button for ripe berries"): return false
	var retired_pick = game.hot.harvest.get_center()
	var count = writes
	click(retired_pick)
	click(retired_pick)
	await frame()
	# The seed list now covers the old harvest button. A bounced tap must
	# neither harvest again nor silently plant a new crop.
	click(retired_pick)
	await frame()
	if not check(game.spec.harvests == 1 and game.spec.pots[1].crop == -1 and writes == count + 1, "double tap claims one batch"): return false
	if not check(old == g.s and read_garden() == json_copy(store[KEY]), "no money, meals or home changes on harvest"): return false
	if not await leave(): return false
	g.sim.save()
	await shutdown()
	if not await boot(true) or not await enter() or not await pot(1): return false
	count = writes
	keyboard(KEY_H)
	await frame()
	check(game.spec.harvests == 1 and game.spec.pots[1].crop == -1 and not game.hot.has("harvest") and writes == count, "reload cannot re-claim the picked batch")
	return await leave()

func journey():
	if not await prepare() or not await grow() or not await harvest(): return false
	if not await coast_button("back"): return false
	await frame(2)
	return check(f.mode == "walk" and g.page == f.PAGE and g.sim.valid(g.s), "original exit to coast")
