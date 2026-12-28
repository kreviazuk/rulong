extends SceneTree

# Run with -- --smoke --coast [--auto] [--zh]. Only the isolated slot
# survives a cold boot within this process. No audio device is used.
const Trial = preload("trial.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const COAST = "screen/coast/"

var g
var f
var host
var game:
	get: return host.game
var slot := "user://qa-dubbing-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var automatic := false
var visual := false
var checks := 0
var failed := 0
var baseline := {}
var shots := 0


class Errors extends Logger:
	var found := false

	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
			_notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] \
				or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true


func _init():
	run.call_deferred()


func testing():
	return false


func check(ok, label):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL dubbing ", label)
	return ok


func run():
	var args = OS.get_cmdline_user_args()
	automatic = testing() or "--auto" in args
	visual = "--visual" in args
	var path = ProjectSettings.globalize_path(slot)
	if not (path.begins_with("/private/tmp/") or path.begins_with("/tmp/")) \
			or "--smoke" not in args or "--coast" not in args \
			or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use temporary HOME, CFFIXED_USER_HOME and XDG_DATA_HOME under /tmp, -- --smoke --coast and a display for --visual.")
		quit(2)
		return
	for suffix in ["", ".bak", ".writing", ".active", "-second.json"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return
	var errors = Errors.new()
	if automatic: OS.add_logger(errors)
	seed(3539)
	var ready = await launch(true)
	if ready and not automatic:
		if await enter_gallery():
			print("Gallery > Tour > Dubbing Studio. Use the keyboard or three line choices. Esc goes back.")
			return
	elif ready:
		check(await suite() == true, "entire route finished")
	await unload()
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
	if automatic:
		check(not errors.found, "no script, loading or shader errors")
		OS.remove_logger(errors)
	print("Dubbing ", "test" if testing() else "play", ": ", checks, " checks, screenshots=", shots, ", failures=", failed)
	quit(1 if failed > 0 or not automatic else 0)


func launch(fresh):
	g = load("res://main.tscn").instantiate()
	g.sim = Slots.new(slot).open_life()
	g.set_meta("bay35_indoor_trial",true)
	root.add_child(g)
	f = g.venues.coast
	host = Trial.new()
	host.attach(g, automatic)
	root.add_child(host)
	if not check(g.testing and g.slots == null and g.sim.is_solo() and g.sim.local \
			and g.sim.path == slot and g.language.path == "", "isolated solo life"): return false
	if fresh:
		g.s.pace = false
		g.s.time = 660
		g.s.bad = ["0-0"]
		if "--zh" in OS.get_cmdline_user_args() and not g.language.chinese: g.toggle_language()
	await frames(4)
	if f.mode == "home":
		f.leave_home(g)
		await frames(4)
	if not check(f.active and f.mode == "walk" and is_instance_valid(f.stage), "street restored"): return false
	if fresh:
		# The only travel shortcut. Entry itself uses the unchanged nearby action.
		f.point = f.guide.goal(f.stage.district, 13)
		f.guide.frame_stop(f, 13)
		f.stage.update(0., f.point, f.heading, false, true)
		await frames(3)
	return check(g.sim.valid(g.s) and g.page == f.PAGE, "valid launch")


func unload():
	host.close_dubbing()
	f.close(g)
	g.venues.friend_plans.stage.release()
	host.queue_free()
	g.queue_free()
	await frames(4)


func frames(count = 1):
	for i in count:
		await process_frame
		RenderingServer.force_draw(false)


func press_key(code, character = 0):
	for down in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.pressed = down
		event.unicode = character
		root.push_input(event, true)


func tap(key):
	for hit in g.hitboxes:
		if hit[1] != key: continue
		var point = hit[0].get_center()
		if not check(Rect2(Vector2.ZERO, g.view).encloses(hit[0]) and g.get_hit(point) == key, "unobstructed " + key): return false
		for down in [true, false]:
			var event = InputEventScreenTouch.new()
			event.index = 2
			event.position = point
			event.pressed = down
			root.push_input(event, true)
		await frames(2)
		return true
	return check(false, "missing %s on %s / %s" % [key, g.page, f.mode])


func click(key):
	var control = game.button("dubbing:" + key)
	if not check(is_instance_valid(control) and control.is_visible_in_tree(), "visible %s in %s" % [key, game.phase]): return false
	var box = control.get_global_rect()
	if not check(box.has_area() and root.get_visible_rect().grow(1).encloses(box), "%s fits %s" % [key, box]): return false
	var motion = InputEventMouseMotion.new()
	motion.position = box.get_center()
	root.push_input(motion, true)
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = box.get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event, true)
	await frames(2)
	return true


func enter_gallery():
	if not await tap(COAST + "door:13"): return false
	await frames(3)
	if not check(g.room == 13 and g.site == 13 and g.visiting(), "real museum"): return false
	if not await tap("visit_map"): return false
	if not check(g.hitboxes.any(func(row): return row[1] == "screen/visit/fossil:open"), "Fossil Lab preserved"): return false
	return await open_studio()


func pose():
	return [g.room, g.page, g.pos, g.orbit, g.venues.visit.focus, g.venues.visit.zoom,
		g.venues.visit.floor_plan.seen.duplicate(), f.point, f.lens_state.duplicate(), f.pending_position]


func metrics(label):
	var info = {"nodes": get_node_count(), "views": root.find_children("*", "SubViewport", true, false).size(),
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	print("DUBBING ", label, " quality=", f.quality, " ", info)
	return info


func open_studio():
	g.camera_move(1., true)
	await frames(3)
	g.sim.save()
	baseline = {"life": g.s.duplicate(true), "pose": pose(), "camera": g.cam.transform,
		"stats": metrics("gallery"), "disabled": root.disable_3d}
	if not await tap(Trial.OPEN): return false
	await frames(3)
	if not check(game != null and game.phase == "films" and not g.is_processing() \
			and not g.is_processing_input() and not g.ui.visible, "studio owns input and tick"): return false
	if not check(game.studio != null and is_instance_valid(game.studio.viewport), "live stage"): return false
	baseline.viewport = weakref(game.studio.viewport)
	return check(metrics("browse").views == baseline.stats.views + 1, "one isolated stage viewport")


func leave_studio(escape = false):
	var old = game
	if escape:
		press_key(KEY_ESCAPE)
	else:
		if not await click("exit"): return false
	if not check(game == null and host.at_tour() and baseline.pose == pose(), "return to unchanged tour"): return false
	old.release()
	await frames(4)
	var stats = metrics("released")
	check(stats.views == baseline.stats.views and baseline.viewport.get_ref() == null, "stage viewport released")
	check(stats.nodes == baseline.stats.nodes, "all temporary nodes released")
	check(g.is_processing_input() and g.is_processing() and g.ui.visible and root.disable_3d == baseline.disabled, "host input and rendering restored")
	check(g.tap_id < 0 and g.pinch_id < 0 and g.joystick_id < 0 and g.held.is_empty(), "no held input")
	check(g.cam.transform.is_equal_approx(baseline.camera), "tour camera restored")
	return check(g.sim.valid(g.s) and g.s == baseline.life, "all original data preserved")


# Advance simulated stage time only. The buttons and keyboard above still go
# through the real viewport and the GUI's hit test, including headless runs.
func advance(seconds):
	for i in ceili(seconds / .05):
		if game == null: break
		game.tick(host, .05)


func next_cue():
	for step in 500:
		if game.phase in ["cue", "result"]:
			await frames(2)
			return true
		game.tick(host, .05)
	return check(false, "failed to reach cue or ending from " + game.phase)


func choose_line():
	var line = game.films[game.film_index].lines[game.index]
	if not check(line.actor == game.role, "player's cue at " + str(game.index)): return false
	if not await click("choice:" + str(line.choices.find(line.text))): return false
	return check(game.phase == "take", "perform accepted line")


func finish_reel():
	for i in game.films[game.film_index].lines.size():
		if not await next_cue(): return false
		if game.phase == "result":
			return check(game.takes.size() * 2 == game.films[game.film_index].lines.size(), "full role performed")
		if not await choose_line(): return false
	return check(false, "no final cut")


func suite():
	if not await enter_gallery(): return false
	if not await click("film:0") or not await click("role:1"): return false
	if not await next_cue(): return false
	if not await click("choice:" + str(game.films[0].lines[1].choices.find("Could we meet at five instead?"))): return false
	if not check(game.phase == "cue" and game.takes.is_empty(), "incorrect time retry"): return false
	if not await finish_reel() or not await click("replay"): return false
	advance(100.)
	if not check(game.phase == "result", "whole reel replay"): return false
	if not await leave_studio() or not await open_studio(): return false
	return await leave_studio(true)
