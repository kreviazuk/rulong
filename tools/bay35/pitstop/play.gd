extends SceneTree

# -- --smoke --coast [--zh] [--auto]. Manual preview opens Garage Tour, where
# the gold last tile starts the training car. Inputs always go through main.
const Trial = preload("res://tools/bay35/pitstop/trial.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const DOOR = "screen/coast/door:7"
const STEP := 1.0 / 30.0

var trial
var g
var f
var game:
	get: return trial.game
var slot: String
var automated := false
var visual := false
var checks := 0
var failures := 0
var shots := 0
var before
var saved
var pose
var nodes
var views

class Errors extends Logger:
	var found := false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init():
	run.call_deferred()

func _test(): return false

func check(ok, label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)
	return ok

func run():
	var args := OS.get_cmdline_user_args()
	visual = "--visual" in args
	automated = _test() or "--auto" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast in a temporary HOME. --visual needs a graphics display.")
		quit(2)
		return
	slot = "user://qa-pitstop-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths = Slots.new(slot)
	for file in [paths.primary, paths.other, paths.selector]:
		for suffix in ["", ".bak", ".writing"]:
			if FileAccess.file_exists(file + suffix):
				quit(2)
				return
	seed(3532)
	var errors := Errors.new()
	if automated: OS.add_logger(errors)
	await launch()
	if g.language.chinese != ("--zh" in args): g.toggle_language()
	g.s.pace = false
	g.s.time = 660
	g.s.bad = ["0-0"]
	var entered = await tour()
	if not automated and entered:
		g.set_process_input(true)
		g.set_process(true)
		print("Garage Tour → ", Trial.Activity.entry_label(g), "  (silent preview)")
		return
	if automated: check(entered and await suite() == true, "entire route completed")
	await unload()
	if automated:
		check(not errors.found, "no script, shader or loading errors")
		OS.remove_logger(errors)
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			check(DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix)) == OK, "remove isolated test file")
	print("Pitstop ", "test" if _test() else "play", ": ", checks, " checks, screenshots=", shots, ", failures=", failures)
	quit(1 if failures > 0 or not automated else 0)

func launch():
	g = load("res://main.tscn").instantiate()
	g.sim = Slots.new(slot).open_life()
	g.set_meta("bay35_indoor_trial",true)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	f = g.venues.coast
	trial = Trial.new()
	trial.attach(g, automated)
	root.add_child(trial)
	await settle()
	check(g.testing and g.slots == null and g.sim.is_solo() and g.sim.local and g.sim.path == slot and g.language.path == "", "isolated local life and language")
	check(g.sim.valid(g.s) and f.active and g.page == f.PAGE, "valid coast on launch")

func unload():
	trial.leave()
	g.venues.friend_plans.stage.release()
	f.close(g)
	trial.queue_free()
	g.queue_free()
	await settle()

func settle():
	for i in 3:
		await process_frame
		RenderingServer.force_draw(false)

func frame():
	if game == null: g._process(STEP)
	else: trial._process(STEP)
	await process_frame
	RenderingServer.force_draw(false)

# Advance ordinary 30 Hz simulation steps without rendering every intermediate
# frame. All event targets below use freshly drawn hit regions.
func idle(extra := 0.0):
	if game != null:
		for i in 240:
			if not game.busy: break
			trial._process(STEP)
		if not check(not game.busy, "motion completed in time"): return false
		for i in ceili(extra / STEP): trial._process(STEP)
	await frame()
	return true

func pointer(p: Vector2, down: bool, index := 5, cancel := false):
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = p
	event.pressed = down
	event.canceled = cancel
	g._input(event)

func drag(p: Vector2, delta: Vector2, index := 5):
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = p
	event.relative = delta
	g._input(event)

func click(p: Vector2):
	var event := InputEventMouseButton.new()
	event.position = p
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	g._input(event)
	event.pressed = false
	g._input(event)

func region(key: String) -> Rect2:
	if game != null: return game.rect(key)
	for pair in g.hitboxes:
		if pair[1] == key: return pair[0]
	return Rect2()

func press(key: String, mouse := false):
	# A separate desktop window may take focus during startup. Coast keeps
	# drawing the door when paused, but companions consume all touches.
	# Resume the scripted approach only, never real play or activity input.
	if game == null and (automated or key == DOOR) and f.companions.paused:
		print("PIT resume coast before ", key, " page=", g.page, " mode=", f.mode)
		g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var box := region(key)
	var context = g.page if game == null else str([game.view.phase, game.view.reason, game.view.selected])
	if not check(box.has_area() and Rect2(Vector2.ZERO, g.view).encloses(box), "visible %s at %s in %s" % [key, box, context]): return false
	var p := box.get_center()
	if game == null and not check(g.get_hit(p) == key, "unobstructed " + key): return false
	if mouse: click(p)
	else:
		pointer(p, true)
		if key == DOOR:
			print("PIT door down at=", p, " hit=", g.pressed_on, " id=", g.tap_id, " paused=", f.companions.paused)
		pointer(p, false)
	return true

func tap(key: String, mouse := false):
	if not press(key, mouse): return false
	return await idle(.8 if key.begins_with("wheel:") or key == "raise" else .0)

func taps(keys: Array):
	for key in keys:
		if not await tap(key): return false
	return true

func tour():
	# Spawn by the real door, not inside a room. A resumed apartment has no
	# street stage until we leave; never treat the house camera as the street.
	if f.mode == "home":
		f.leave_home(g)
		await settle()
	if not check(is_instance_valid(f.stage) and f.mode == "walk", "street ready"): return false
	f.point = f.guide.goal(f.stage.district, 7)
	f.guide.frame_stop(f, 7)
	f.stage.update(0., f.point, f.heading, false, true)
	await frame()
	if not await tap(DOOR): return false
	await settle()
	if not check(g.room == 7 and g.site == 7 and g.visiting(),
		"original Garage room=%s site=%s page=%s mode=%s visiting=%s paused=%s" % [g.room, g.site, g.page, f.mode, g.visiting(), f.companions.paused]): return false
	if not await tap("visit_map"): return false
	if not check(trial.at_tour(), "Garage Tour"): return false
	for i in 5:
		var box := region("screen/visit/go:" + str(i))
		check(box.has_area() and not box.intersects(region(Trial.OPEN)), "original stop %d preserved" % i)
	return true

func stored():
	return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func _views():
	return root.find_children("*", "SubViewport", true, false).size()

func _pose():
	var v = g.venues.visit
	return [g.room, g.page, g.pos, g.orbit, v.focus, v.zoom, v.floor_plan.seen.duplicate(),
		f.point, f.heading, f.lens_state.duplicate(), f.pending_position, g.cam.transform]

func enter(quality: int):
	f.quality = quality
	g.camera_move(1., true)
	await frame()
	g.sim.save()
	before = g.s.duplicate(true)
	saved = stored()
	pose = _pose()
	nodes = get_node_count()
	views = _views()
	print("PIT before q=", quality, " nodes=", nodes, " views=", views)
	if not await tap(Trial.OPEN): return false
	await settle()
	if not check(game != null and game.view.phase == "intake" and game.view.order == 0, "fresh demo"): return false
	check(root.disable_3d and _pose() == pose and g.hitboxes.is_empty(), "frozen tour, no stale controls")
	check(_views() == views + 1 and is_instance_valid(game.viewport) and game.viewport.own_world_3d, "one independent viewport")
	print("PIT mounted q=", quality, " nodes=", get_node_count(), " views=", _views())
	return true

func leave(return_key := false):
	var old = game
	var viewport = weakref(old.viewport)
	if return_key: g.back()
	elif not press("exit"): return false
	await settle()
	if not check(game == null and not root.disable_3d and trial.at_tour(), "restored Garage Tour"): return false
	old.release()
	check(_pose() == pose, "restored position, lens and camera")
	check(g.held.is_empty() and g.tap_id < 0 and g.pinch_id < 0 and g.joystick_id < 0, "controls cleared")
	check(viewport.get_ref() == null and _views() == views and get_node_count() == nodes, "all nodes and viewport released")
	print("PIT released q=", f.quality, " nodes=", get_node_count(), " views=", _views())
	g.sim.save()
	return check(g.s == before and g.sim.valid(g.s) and stored() == saved, "same Life on disk and in memory, including car, cash, lessons and street")

func perfect():
	return check(game.view.phase == "result" and game.view.score == 100 and game.view.passed, "perfect test run")

func suite():
	if not await enter(1): return false
	if not await taps(["accept", "wheel:0", "mark", "wheel:1", "wheel:3", "wheel:2", "mark", "raise"]): return false
	if not await taps(["loosen", "remove", "fit:A", "tighten", "lower", "run"]): return false
	if not perfect() or not await tap("next") or not await leave(): return false
	if not await enter(1): return false
	return await leave(true)
