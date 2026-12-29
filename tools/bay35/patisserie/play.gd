extends SceneTree

const Host = preload("host.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const PREFIX = "patisserie:"
var args = OS.get_cmdline_user_args()
var suite = false
var checks = 0
var failures = 0
var shots = 0
var slot = ""
var g
var f
var host
var m
var original
var previous
var baseline
var logger = Errors.new()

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
		printerr("FAIL patisserie ", label)
	return ok

func frame(count = 1):
	for i in count:
		if is_instance_valid(host) and host.desk != null:
			host._process(1.0 / 30)
		elif is_instance_valid(g):
			g.ui.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)

func boot():
	g = load("res://main.tscn").instantiate()
	g.sim = Slots.new(slot).open_life()
	g.set_meta("bay35_indoor_trial",true)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	f = g.venues.coast
	await frame(3)
	return check(g.testing and g.slots == null and g.sim.path == slot and g.sim.local and g.sim.is_solo()
		and g.language.path == "" and g.sim.valid(g.s) and f.active, "isolated solo slot")

func unload():
	if is_instance_valid(host) and host.desk != null:
		host.leave(g)
	if is_instance_valid(g):
		f.close(g)
		g.queue_free()
		g = null
		host = null
		m = null
	await frame(3)

func stored():
	return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func touch(point, kind, id = 7):
	var e
	if kind == "move":
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = kind == "down"
		e.canceled = kind == "cancel"
	e.index = id
	e.position = point
	g._input(e)

func click(point):
	touch(point, "down")
	touch(point, "up")

func target(key):
	for row in g.hitboxes:
		if row[1] == key:
			return row[0]
	return Rect2()

func hit(key):
	await frame()
	var box = target(key)
	var p = box.get_center()
	if not check(box.has_area() and Rect2(Vector2.ZERO, g.view).encloses(box) and g.get_hit(p) == key,
			"reachable " + key + " in " + g.page):
		return false
	click(p)
	return true

func shop():
	g.s.pace = false
	g.s.time = 660
	if "--zh" in args and not g.language.chinese:
		g.toggle_language()
	if not is_instance_valid(f.stage) and f.mode == "home":
		f.leave_home(g)
		await frame(3)
	if not check(is_instance_valid(f.stage), "street ready"):
		return false
	host = Host.new()
	if not check(host.install(g, slot, suite or "--auto" in args), "preview host"):
		return false
	# Start at the existing stop. The door, More and page switches all use touches.
	f.point = f.guide.goal(f.stage.district, 4)
	f.guide.frame_stop(f, 4)
	f.stage.update(0.0, f.point, f.heading, false, true)
	if not check(f.primary(g) == "door:4", "only the original bakery door nearby"):
		return false
	if not await hit(f.CMD + "door:4"):
		return false
	await frame(3)
	if not check(g.page == "site" and g.room == 4 and g.visit_free(), "free walk in bakery"):
		return false
	if not await hit("site_more"):
		return false
	await frame()
	for i in g.site_pages(g.choices_for(4)):
		if target(Host.ENTRY).has_area():
			break
		if not await hit("page_site:1"):
			return false
		await frame()
	g.sim.save()
	original = g.s.duplicate(true)
	return check(g.sim.saved and original.extensions.has("coast_position") and g.site_expanded
		and target(Host.ENTRY).has_area(), "bakery menu and outdoor checkpoint")

func pose():
	return [f.point, f.heading, f.lens_state.duplicate(), f.pending_position, g.room, g.pos, g.orbit,
		g.yaw, g.target, g.cam.transform, g.venues.visit.zoom, g.venues.visit.tilt, g.site_page,
		g.site_expanded, g.get_viewport().disable_3d, g.is_processing()]

func usage(label):
	var counts = [get_node_count(), g.find_children("*", "SubViewport", true, false).size()]
	print("PATISSERIE_NODES ", label, " nodes=", counts[0], " views=", counts[1])
	return counts

func enter(quality):
	f.quality = quality
	baseline = usage("bakery")
	previous = pose()
	if not await hit(Host.ENTRY):
		return false
	await frame(3)
	if not check(host.desk != null and g.page == Host.PAGE and not g.roam_controls(), "bakery suspended"):
		return false
	m = host.desk.game
	var active = usage("q" + str(quality))
	return check(active[1] == baseline[1] + 1 and m.phase == "order" and not m.paused
		and not g.is_processing() and g.get_viewport().disable_3d, "fresh counter with one 3D viewport")

func leave(by_back = false):
	var view = weakref(m.stage.viewport)
	if by_back:
		g.back()
	elif not await tap("exit"):
		return false
	await frame(3)
	if not check(host.desk == null and g.page == "site" and pose() == previous, "restore menu, camera and input"):
		return false
	m.release()
	check(g.tap_id < 0 and g.joystick_id < 0 and g.held.is_empty(), "no stuck gestures")
	check(view.get_ref() == null and usage("returned") == baseline, "release viewport and nodes")
	return check(target(Host.ENTRY).has_area(), "entry remains available")

func tap(id):
	await frame()
	var key = PREFIX + id
	if not check(m.hot.has(key), "missing " + key + " in " + m.phase + " " + str(m.hot.keys())):
		return false
	var box = m.hot[key]
	if not check(box.has_area() and Rect2(Vector2.ZERO, g.view).encloses(box), "visible " + key):
		return false
	click(box.get_center())
	return true

func taps(ids):
	for id in ids:
		if not await tap(id):
			return false
	return true

func photo(_name):
	pass

func exercise_gestures():
	return true

func make_cake():
	await photo("counter")
	if not await taps(["accept", "answer:honey", "fill:berry"]):
		return false
	if not check(m.phase == "stack" and m.book.fills == ["berry"], "wrong filling placed"):
		return false
	if not await tap("undo") or not check(m.book.fills.is_empty(), "undo without restarting"):
		return false
	if not await tap("fill:honey"):
		return false
	await photo("honey")
	if not await tap("next") or not check(m.phase == "ice", "spread frosting"):
		return false
	await frame(3)
	# Overlapping sweeps across chords of the top. No synthetic coverage.
	for y in [-0.78, -0.47, -0.16, 0.16, 0.47, 0.78]:
		var r = sqrt(0.88 * 0.88 - y * y)
		var p = m.project(Vector2(-r, y))
		touch(p, "down")
		for i in range(1, 14):
			p = m.project(Vector2(lerpf(-r, r, i / 13.0), y))
			touch(p, "move")
		touch(p, "up")
		await frame()
	if not check(m.book.coverage() >= 0.78, "manual frosting " + str(m.book.coverage())):
		return false
	if not await taps(["next", "tool:cream"]) or not await exercise_gestures():
		return false
	var before = m.angle
	if not await tap("turn_r") or not check(not is_equal_approx(before, m.angle), "turn platter by button"):
		return false
	await frame()
	for i in 97:
		var p = m.project(Vector2.from_angle(TAU * i / 96.0) * 0.8)
		touch(p, "down" if i == 0 else "move")
		if i % 8 == 0:
			await frame()
		if i == 64:
			await photo("piping")
		if i == 96:
			touch(p, "up")
	if not await tap("next") or not check(m.phase == "change", "customer amendment"):
		return false
	await photo("change")
	if not await taps(["agree", "tool:lemon"]) or not check(m.changed and m.phase == "pipe", "amendment applied"):
		return false
	await frame()
	click(m.project(Vector2.ZERO))
	if not await tap("next") or not check(m.phase == "cut", "inspect cut"):
		return false
	await photo("slice")
	if not await tap("submit") or not check(m.phase == "result", "result shown"):
		return false
	var first = m.result.duplicate(true)
	print("PATISSERIE_ORDER q=", f.quality, " coverage=", m.book.coverage(), " result=", first)
	check(first.missing.is_empty() and first.score >= 90, "customer accepted all details")
	m.act(PREFIX + "submit")
	check(m.result == first and m.phase == "result", "ignore duplicate submission")
	await photo("served")
	return true

func automatic():
	var level = 0 if "--low" in args else 1
	if not await enter(level):
		return false
	if "--layouts" in args and DisplayServer.get_name() == "headless":
		# A dummy renderer cannot supply screenshots. Exercise the logical
		# extents Godot uses with canvas_items + expand, including resize.
		for pixels in [Vector2i(1544, 696), Vector2i(1024, 768)]:
			var scale = minf(pixels.x / 1000.0, pixels.y / 500.0)
			var extent = Vector2i((Vector2(pixels) / scale).round())
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
			root.content_scale_size = extent
			await frame(3)
			print("PATISSERIE_LAYOUT target=", pixels, " logical=", m.field.size, " zh=", m.zh)
			if not check(m.field.size.distance_to(Vector2(extent)) < 2.0, "logical size on resize"):
				return false
			if not await make_cake() or not await leave() or not await enter(level):
				return false
			if not await tap("language"):
				return false
	else:
		if not await make_cake() or not await leave() or not await enter(level):
			return false
	if not await leave(true):
		return false
	# Original clerk interaction still dispatches after returning from the counter.
	g.activate("talk")
	return check(g.page == "talk" and g.conversation == 4, "bakery conversation unchanged")

func shutdown():
	await unload()
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
	check(not logger.found, "no script, load, shader or runtime errors")
	OS.remove_logger(logger)
	print("Patisserie ", "test" if suite else "play", " checks=", checks, " shots=", shots, " failures=", failures)
	quit(mini(1, failures))

func run():
	if "--smoke" not in args or "--coast" not in args or ("--visual" in args and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast in an isolated home directory. --visual needs a display.")
		quit(2)
		return
	seed(3537)
	slot = "user://qa-patisserie-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return
	OS.add_logger(logger)
	if not await boot() or not await shop():
		await shutdown()
		return
	if not suite and "--auto" not in args:
		g.set_process(true)
		g.set_process_input(true)
		if "--low" in args:
			f.quality = 0
		if not await hit(Host.ENTRY) or host.desk == null:
			check(false, "manual entrance")
			await shutdown()
			return
		print("Patisserie ready. Exit to the bakery menu. Temporary life only.")
		return
	check(await automatic(), "full bakery tour")
	var expected = original.duplicate(true)
	expected.extensions.patisserie = {"intro":true, "best":300 if suite else 0}
	check(g.s == expected and g.sim.valid(g.s), "only the bakery record changes")
	await shutdown()
