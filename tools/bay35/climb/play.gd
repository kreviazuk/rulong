extends SceneTree

# -- --smoke --coast          Walk the original route to Cloud Peak, then play.
# -- --smoke --coast --auto   Use the same door and fingers to finish and re-enter.
const Host = preload("res://tools/bay35/climb/host.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const Position = preload("res://scripts/features/coast_position.gd")
const COAST = "screen/coast/"
const STEP = 1.0 / 30.0
var g
var f
var h
var a:
	get: return h.activity
var slot := ""
var checks := 0
var failed := 0
var visual := false
var anchor := {}
var errors := Errors.new()

class Errors extends Logger:
	var found := false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
			_notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init():
	OS.add_logger(errors)
	run.call_deferred()

func run():
	var auto := "--auto" in OS.get_cmdline_user_args()
	if not await boot(auto):
		return
	if not auto:
		g.set_process(true)
		print("Cloud Peak · Tap the postcard, then Rock Climb. Enter opens both. F8 closes the preview.")
		return
	if await enter() and await choose(1, false) and await climb(1):
		await exit_wall()
		g.set_process(true)
		press(KEY_ENTER)
		press(KEY_ENTER)
		await frames(3)
		if check(a != null and a.m.phase == "lesson" and a.m.total == 0, "fresh re-entry from live coast"):
			await exit_wall()
		check(g.is_processing() and g.is_processing_input(), "live input returned")
		if not a:
			var start = f.point
			key(KEY_W, true)
			await frames(6)
			key(KEY_W, false)
			check(f.point.distance_to(start) > .01, "walk after second exit")
	await finish("Climb play")

func check(ok, label: String) -> bool:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)
	return ok

func frames(count: int = 1):
	for i in count:
		await process_frame
		RenderingServer.force_draw(false)

func boot(auto: bool) -> bool:
	var args := OS.get_cmdline_user_args()
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Pass -- --smoke --coast and use a graphical display for --visual.")
		quit(2)
		return false
	seed(3534)
	slot = "user://qa-climb-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return false
	if not await launch(auto) or not await arrive():
		await finish("Climb setup")
		return false
	return true

func launch(auto: bool) -> bool:
	g = load("res://main.tscn").instantiate()
	g.set_meta("bay35_outdoor_trial", true)
	g.sim = Slots.new(slot).open_life()
	g.sim.s.pace = false
	g.sim.s.time = 660
	root.add_child(g)
	g.set_process(false)
	f = g.venues.coast
	var layer := CanvasLayer.new()
	layer.layer = 9
	g.add_child(layer)
	h = Host.new()
	layer.add_child(h)
	h.setup(g, auto)
	await frames(3)
	return check(g.testing and g.sim.local and g.sim.path == slot and g.sim.is_solo()
		and g.sim.valid(g.s) and g.language.path == "" and g.slots == null, "isolated solo slot and language")

func arrive() -> bool:
	if not check(is_instance_valid(f.stage) and f.active and f.guide.NAMES.size() == 33
		and f.at_cafe() and not h.available(), "original cafe, no remote climb"):
		return false
	var start = f.point
	for command in ["menu", "guide", "area:peak", "route:20"]:
		if not street(command):
			return false
		await frames()
	if not check(f.guide.destination == 20 and start == f.point and not h.available(), "start unmodified summit trail"):
		return false
	# Simulate the walk, including bends, pathfinding and street contacts. No
	# coordinate assignment, warp to the flag or alternate map in this host.
	var steps := 0
	while f.guide.destination >= 0 and steps < 5000:
		g._process(.065)
		steps += 1
		if steps % 100 == 0:
			await process_frame
	for i in 15:
		g._process(.04)
	await frames(3)
	print("Cloud Peak trail steps=", steps, " point=", f.point, " door=", f.action(g))
	if not check(h.available() and f.point.distance_to(f.guide.goal(f.stage.district, 20)) < .28,
		"arrive at stop 20 using the original map"):
		return false
	return baseline()

func stored():
	return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func baseline() -> bool:
	g.sim.save()
	if not check(g.sim.saved and g.s.extensions.has(Position.KEY), "save street before baseline"):
		return false
	anchor = {"state":g.s.duplicate(true), "disk":stored(), "lens":f.lens_state.duplicate(true),
		"pending":f.pending_position, "point":f.point, "heading":f.heading, "camera":camera(),
		"render":f.stage.viewport.render_target_update_mode}
	return true

func camera() -> Vector3:
	return Vector3(f.stage.orbit, f.stage.elevation, f.stage.zoom)

func unchanged(label: String):
	check(f.point == anchor.point and f.heading == anchor.heading and camera() == anchor.camera
		and f.lens_state == anchor.lens and f.pending_position == anchor.pending, "street pose " + label)
	check(g.s == anchor.state and stored() == anchor.disk, "whole life and save unchanged " + label)

func unload():
	if not is_instance_valid(g):
		return
	h.leave()
	f.close(g)
	g.queue_free()
	await frames(3)

func finish(label: String):
	await unload()
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
	check(not errors.found, "no script, shader or load errors")
	OS.remove_logger(errors)
	print(label, ": ", checks, " checks, failures=", failed)
	quit(mini(1, failed))

func touch(id: int, p: Vector2, down: bool, cancel := false):
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = p
	event.pressed = down
	event.canceled = cancel
	root.push_input(event, true)

func drag(id: int, p: Vector2, delta: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = p
	event.relative = delta
	root.push_input(event, true)

func key(code, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event, true)

func press(code):
	key(code, true)
	key(code, false)

func finger(p: Vector2):
	touch(2, p, true)
	touch(2, p, false)

func street(command: String) -> bool:
	for pair in g.hitboxes:
		var point = pair[0].get_center()
		if pair[1] == COAST + command and g.get_hit(point) == pair[1]:
			finger(point)
			return true
	return check(false, "missing native " + command + " in " + g.page + "/" + f.mode)

func rect(id: String) -> Rect2:
	var action := "climb:" + id
	return a.rect(action) if a else h.zones.get(action, Rect2())

func tap(id: String) -> bool:
	var box := rect(id)
	if not check(box.has_area() and Rect2(Vector2.ZERO, g.view).grow(1).encloses(box),
		"visible button " + id + " " + str(box)):
		return false
	finger(box.get_center())
	return true

func enter() -> bool:
	if not street("sun"):
		return false
	await frames()
	if not check(h.menu and h.zones.has(Host.CARD) and h.zones.has(Host.CLIMB), "postcard and climb share one door"):
		return false
	await observe("door")
	tap("enter")
	await frames(3)
	if not check(a != null and a.m.phase == "lesson" and is_instance_valid(a.vp), "lesson mounted"):
		return false
	check(not g.is_processing() and not g.is_processing_input() and
		f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "walk and outdoor rendering frozen")
	await observe("lesson")
	return true

func choose(route: int, practice: bool) -> bool:
	tap("lesson")
	await frames()
	if not check(a.m.phase == "select", "lesson to selection"):
		return false
	if practice:
		tap("practice")
		await frames()
	tap("route%d" % route)
	await frames(3)
	return check(a.m.phase == "climb" and a.m.s.route == route and a.m.s.practice == practice, "start route %d" % route)

func exit_wall():
	var previous = a
	var handle = weakref(a.vp)
	if not rect("exit").has_area():
		tap("back")
		await frames()
	if not tap("exit"):
		return
	await frames(3)
	check(not a and handle.get_ref() == null and h.available(), "release wall and restore original action")
	check(f.stage.viewport.render_target_update_mode == anchor.render, "restore street viewport")
	previous.release()
	unchanged("after exit")

func advance(seconds: float):
	for i in ceili(seconds / STEP):
		h.advance(STEP)

func lean(value: int):
	if a.m.s.lean != value:
		tap(["left", "center", "right"][value + 1])
		advance(.3)
		check(a.m.s.lean == value, "shift to %d" % value)

func place_limb(action: Array, use_drag: bool) -> bool:
	var limb: int = action[0]
	var id: int = action[1]
	lean(action[2])
	if not tap("limb%d" % limb):
		return false
	advance(STEP)
	var p: Vector2 = a.point(id)
	if not check(a.m.selected == limb and id in a.m.reachable and Rect2(Vector2.ZERO, g.view).has_point(p),
		"reachable target " + str(action) + " at " + str(p) + " visible=" + str(a.m.reachable)):
		return false
	if use_drag:
		var origin := rect("limb%d" % limb).get_center()
		touch(7, origin, true)
		drag(7, p, p - origin)
		touch(7, p, false)
	else:
		finger(p)
	return check(a.m.s.grip[limb] == id, "land " + str(action) + " at " + str(p) + " reason=" + a.m.reason)

func climb(route: int) -> bool:
	var steps = a.run.solution(route)
	var fallen := false
	var index := 0
	if not await opening(route):
		return false
	while index < steps.size():
		if not place_limb(steps[index], index % 5 == 1):
			return false
		advance(.20)
		if index == 2:
			await observe("reach")
		advance(.38)
		await frames()
		index += 1
		if not check(a.m.s.moves == index, "count one committed move"):
			return false
		if route == 1 and a.m.s.checkpoint > 0 and not fallen and index > a.m.s.checkpoint:
			var checkpoint = a.m.s.checkpoint
			tap("retry")
			advance(.36)
			await observe("slip")
			advance(.80)
			await frames()
			if not check(a.m.s.falls == 1 and a.m.s.moves == checkpoint and checkpoint > 0, "rope catches at belay"):
				return false
			index = checkpoint
			fallen = true
	advance(2.1)
	await frames(3)
	print("Summit route=", route, " quality=", f.quality, " moves=", a.m.s.moves, " falls=", a.m.s.falls)
	if not check(a.m.s.won and a.m.phase == "summit" and a.m.total == 1 and (fallen or route != 1), "one summit"):
		return false
	await observe("summit")
	var start = a.m.yaw
	tap("next")
	advance(.65)
	await frames()
	check(not is_equal_approx(start, a.m.yaw), "turn over the bay")
	await observe("pan")
	return true

func opening(route: int) -> bool:
	if route != 1:
		return true
	tap("limb1")
	finger(a.point(5))
	advance(STEP)
	return check(a.m.s.moves == 0 and a.m.reason == "reach", "right hand too far before foot exchange")

func observe(_label: String):
	pass
