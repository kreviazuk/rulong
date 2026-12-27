extends SceneTree

# -- --smoke --coast [--zh] [--auto]. All navigation, including the
# automated run, uses the real game's input entry and rendered hit areas.
const Trial = preload("res://tools/bay34/fossil/trial.gd")
const Book = Trial.Book
var trial = Trial.new()
var g
var game:
	get: return trial.game
var checks := 0
var failed := 0
var shots := 0
var visual := false
var automated := false
var before
var camera
var nodes
var views

class Errors extends Logger:
	var found := false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init(): run.call_deferred()

func check(ok, label):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)
	return ok

func run():
	var args = OS.get_cmdline_user_args()
	visual = "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast and run --visual on a graphics display.")
		quit(2)
		return
	automated = _test() or "--auto" in args
	var errors = Errors.new()
	if automated: OS.add_logger(errors)
	seed(3424)
	trial.scripted = automated
	root.add_child(trial)
	trial.prepare()
	g = trial.g
	trial.set_process(false)
	g.set_process(false)
	g.set_process_input(false)
	await frame()
	check(g.testing and g.slots == null and not g.sim.local and g.sim.is_solo() and g.language.path == "", "isolated in-memory Life and language")
	if not automated and await _entry():
		trial.set_process(true)
		g.set_process_input(true)
		print("Gallery → Tour → Fossil Lab. The two collections last for this session only.")
		return
	if automated:
		check(await _suite() == true, "entire route completed")
	trial.close()
	for i in 3: await process_frame
	if automated:
		check(not errors.found, "no script, shader or loading errors")
		OS.remove_logger(errors)
	print("Fossil ", "test" if _test() else "play", ": ", checks, " checks, screenshots=", shots, ", failures=", failed)
	quit(1 if failed > 0 or not automated else 0)

func _test(): return false

func frame():
	if game == null: g._process(.04)
	else: trial._process(.04)
	await process_frame
	RenderingServer.force_draw(not automated)

func touch(p, down, index = 7, canceled = false):
	var event = InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	event.position = p
	event.canceled = canceled
	g._input(event)

func drag(p, index = 7):
	var event = InputEventScreenDrag.new()
	event.index = index
	event.position = p
	g._input(event)

func tap(key):
	var p
	if game == null:
		for pair in g.hitboxes:
			if pair[1] == key:
				p = pair[0].get_center()
				if not check(g.get_hit(p) == key, "unobstructed " + key): return false
				break
		if not check(p != null, "missing " + key + " on " + g.page): return false
	else:
		if not check(game.hot.has(key), "missing %s in %s %s" % [key, game.book.phase, game.hot.keys()]): return false
		p = game.origin + game.hot[key].get_center()
	if not check(Rect2(Vector2.ZERO, g.view).has_point(p), "visible %s at %s" % [key, p]): return false
	touch(p, true)
	touch(p, false)
	await frame()
	return true

func taps(keys):
	for key in keys:
		if not await tap(key): return false
	return true

func _views():
	return g.find_children("*", "SubViewport", true, false).size()

func _pose():
	return [g.room, g.page, g.pos, g.orbit, g.venues.visit.focus, g.venues.visit.zoom,
		g.venues.visit.floor_plan.seen.duplicate(), g.venues.coast.point]

func _door():
	if not await tap("screen/coast/door:13"): return false
	return check(g.room == 13 and g.site == 13 and g.visiting() and g.venues.key_at(13) == "museum", "real Gallery")

func _entry():
	if not await _door(): return false
	if not await tap("visit_map"): return false
	return await _open()

func _open():
	# Settle the real Tour camera before freezing the hall underneath.
	g.camera_move(1., true)
	await frame()
	before = g.s.duplicate(true)
	camera = [_pose(), g.cam.transform]
	nodes = get_node_count()
	views = _views()
	if not await tap(Trial.OPEN): return false
	if not check(game != null and not g.inside.visible and g.hitboxes.is_empty(), "Gallery suspended"): return false
	check(g.cam.transform == camera[1] and _pose() == camera[0], "camera frozen")
	check(_views() == views + 1 and is_instance_valid(game.stage.viewport), "one extra viewport")
	return true

func _exit():
	var viewport = game.stage.viewport
	if not await tap("exit"): return false
	await frame()
	if not check(game == null and g.inside.visible and g.visiting() and camera[0] == _pose(), "restored Gallery Tour and position"): return false
	check(g.cam.transform.is_equal_approx(camera[1]), "restored exact camera")
	check(not is_instance_valid(viewport) and _views() == views and get_node_count() == nodes, "all nodes released")
	check(g.held.is_empty() and g.tap_id < 0 and g.pinch_id < 0 and g.joystick_id < 0, "controls released")
	return check(g.s == before and g.sim.valid(g.s), "no changes to Life including learning and household")

func _dig(i):
	var key = "part:" + str(i)
	for depth in Book.TOOL.size():
		var tool = Book.TOOL[depth]
		if game.tool != tool and not await tap(tool): return false
		if not await tap(key): return false
		if not check(game.book.depth[i] == depth + 1, "dig %d with %s at layer %d (%s)" % [i, tool, depth, game.message]): return false
	return true

func _sort(i):
	if not await taps(["part:" + str(i), "cat:" + str(game.book.category(i))]): return false
	return check(game.book.sorted_mask & (1 << i), "classified " + str(i))

func _turn_to(i, angle):
	var delta = posmod(angle - game.book.turns[i], 4)
	if delta == 3:
		if not await tap("left"): return false
	else:
		for j in delta:
			if not await tap("right"): return false
	return check(game.book.turns[i] == angle, "joint rotated")

func _fit(i, reverse = false):
	var slot = "slot:" + str(i)
	if not await tap("part:" + str(i)): return false
	if reverse:
		if not await _turn_to(i, 2): return false
		var old = game.book.snapshot()
		if not await tap(slot): return false
		check(game.message == "turn" and old == game.book.snapshot(), "reverse piece rejected and retained")
	if not await _turn_to(i, 0) or not await tap(slot): return false
	return check(game.book.slots & (1 << i), "installed %d (%s)" % [i, game.message])

func _turn_around():
	var area = game.area
	var start = game.origin + area.position + area.size * Vector2(.18, .72)
	touch(start, true)
	var end = start
	for n in 16:
		end.x += area.size.x * .04
		drag(end)
		if cos(game.yaw) < -.92: break
	touch(end, false)
	await frame()
	return check(cos(game.yaw) < -.85, "view from behind, yaw " + str(game.yaw))

func _suite():
	if not await _entry(): return false
	for model in 2:
		if model and not await tap("switch"): return false
		if game.book.model != model or not await tap("kit"): return false
		for i in 8:
			if not await _dig((i + 3 * model) % 8): return false
		for i in 8:
			if not await _sort(i): return false
		for i in 8:
			if not await _fit(i, i == 0): return false
		if not await tap("tag") or not game.book.ready(model): return false
		if not await _turn_around() or not await _exit() or not await _open(): return false
		check(game.book.ready(model) and game.book.phase == "show", "return to exhibit " + str(model))
	return await _exit()
