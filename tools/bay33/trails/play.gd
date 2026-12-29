extends "res://tools/coast_test.gd"

# -- --smoke --coast [--zh] [--low] [--auto]. The same simulated taps
# open Forest Trails in the interactive trial and unattended tests.
const TRAILS = "trails"
const FINGERS = {"gas": 2, "brake": 3, "action": 4, "left": 5, "right": 6, "reverse": 7}
var host
var game
var down = {}
var checked_buttons = {}
var before
var walk
var yard
var yard_counts
var captures = 0

class Errors extends Logger:
	var found := false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func run():
	await _launch(false)

func _launch(testing):
	var args = OS.get_cmdline_user_args()
	visual = testing and "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast for the isolated Forest Trails trial. --visual requires a renderer.")
		quit(2)
		return
	var errors = Errors.new()
	OS.add_logger(errors)
	seed(3316)
	g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(false)
	g.sim.choose_start("solo")
	g.sim.s.pace = false
	root.add_child(g)
	f = g.venues.coast
	host = g.venues.lights
	g.set_process(false)
	g.set_process_input(false)
	if "--zh" in args:
		g.toggle_language()
	if "--low" in args:
		f.quality = 0
	await frame()
	check(g.testing and g.slots == null and not g.sim.local and g.language.path == "" and g.sim.is_solo(), "isolated solo game")
	check(not g.s.bike and not g.s.extensions.get("lights", {}).has("ranch"), "first visit without an owned bike or pony record")
	walk = _pose()
	var ready = await _to_ranch() and await _enter()
	if ready and not testing and "--auto" not in args and not failed:
		print("Forest Trails ready. WASD / arrows, Space to jump or brake, X to reverse, R to retry and Esc to pause.")
		OS.remove_logger(errors)
		g.set_process_input(true)
		g.set_process(true)
		return
	var done = ready and await _exercise()
	check(done == true, "complete trial")
	if host.opened:
		host.release(g)
	f.close(g)
	game = null
	yard = null
	g.queue_free()
	for i in 3:
		await process_frame
	check(not errors.found, "no script, resource or shader errors")
	OS.remove_logger(errors)
	print("Forest Trails ", "test" if testing else "play --auto", ": ", checks, " checks, captures=", captures, ", failures=", failed)
	quit(mini(1, failed))

func _pose():
	return [f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom, g.pos, g.room, f.stage.travel, f.running, g.s.bike, g.s.ride_on]

func _counts():
	return [g.get_tree().get_node_count(), g.find_children("*", "SubViewport", true, false).size()]

func _to_ranch():
	for cmd in [C + "menu", C + "daily", "screen/daily/lights", host.C + "explore", host.C + "city", host.C + "ranch"]:
		await tap(cmd)
	await frame()
	if host.desk.key != "ranch":
		return false
	yard = host.desk
	if visual and captures == 0 and game == null:
		await snap("paddock")
	return yard.game.mode == "paddock"

func _enter():
	before = g.s.duplicate(true)
	yard_counts = _counts()
	await tap(host.C + TRAILS)
	await frame()
	if host.desk.key != TRAILS:
		return false
	game = host.desk.game
	checked_buttons.clear()
	check(game.phase == "select" and not game.leaving, "start at trailhead")
	check(_street_idle() and yard.game.stage.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "street and paddock frozen")
	var live = _counts()
	check(live[1] == yard_counts[1] + 1 and is_instance_valid(game.viewport), "one independent activity viewport")
	print("TRAILS mount [nodes, views] ", yard_counts, " -> ", live, " quality=", f.quality)
	return true

func _street_idle():
	return f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and _pose() == walk

func _exit():
	var view = game.viewport
	_click("exit")
	await frame()
	await frame()
	if host.desk != yard:
		return false
	game.release()
	game.release()
	game = null
	var after = _counts()
	print("TRAILS release [nodes, views] ", after)
	check(not is_instance_valid(view) and after == yard_counts, "released activity nodes, repeated release is safe")
	check(yard.game.mode == "paddock" and is_instance_valid(yard.game.stage.view), "same stable restored")
	check(g.s == before and _street_idle(), "no cash, time, progress, camera or transport change")
	check(g.tap_id < 0 and g.held.is_empty() and host.finger < 0, "no dangling input")
	return true

func _point(id):
	var box = game.hud.rect(id)
	var p = box.get_center() + host.origin(g)
	if checked_buttons.get(id) != box:
		var screen = Rect2(Vector2.ZERO, g.view)
		check(box.has_area() and screen.encloses(Rect2(box.position + host.origin(g), box.size)), "visible " + id + " in " + game.phase)
		checked_buttons[id] = box
	return p

func _click(id):
	var p = _point(id)
	touch(1, p, true)
	touch(1, p, false)

func _hold(id, value):
	if down.has(id) == value:
		return
	if value:
		down[id] = _point(id)
		touch(FINGERS[id], down[id], true)
	else:
		touch(FINGERS[id], down[id], false)
		down.erase(id)

func _lift():
	for id in down.keys():
		_hold(id, false)

func _start(vehicle, mode):
	for id in [vehicle, mode, "start"]:
		_click(id)
		await frame()
	check(game.phase == "ride" and game.run.state.vehicle == vehicle and game.run.state.mode == mode, vehicle + " " + mode)

# The driver reads the public state and uses the same virtual buttons as
# the player. No checkpoint, speed or position is injected into the run.
func _ride(side, views = {}, miss_fork = false):
	var st = game.run.state
	var jumped = false
	var landing = false
	var bridge = false
	var descent = false
	var missed = false
	var route = false
	var old_time = st.elapsed
	var monotone = true
	var points = views.keys()
	for step in 2200:
		if game.phase != "ride" or st.finished:
			break
		if st.fault != "":
			if st.fault != "fork" or not miss_fork or missed:
				break
			missed = true
			_lift()
			await snap("fork-help")
			await _paint()
			_click("creek" if side == "right" else "ridge")
		var bike = st.vehicle == "bike"
		var target = 4.1 if st.s >= 17. and st.s < 42. else 6.3
		var limit = bike and st.mode != "practice"
		_hold("gas", not limit or st.speed < target)
		_hold("brake", limit and st.speed > target + .25)
		var take_off = not bike and not jumped and st.can_jump and game.track.LOG - st.s <= .54 * st.speed
		# Exercise both jump gestures. The timed lap slides the throttle thumb
		# across to Jump and back while practice adds another contact.
		var slide = take_off and st.mode == "time"
		if slide:
			drag(FINGERS.gas, _point("action"))
		_hold("action", take_off and not slide)
		jumped = jumped or take_off
		var flag = game.run.flag_direction()
		var choosing = not miss_fork and st.s >= 144. and st.branch == 0
		_hold("left", flag < 0 or (choosing and side == "left"))
		_hold("right", flag > 0 or (choosing and side == "right"))
		g._process(.04)
		if slide:
			check(st.jump > 0. and game.controls.active("gas"), "sliding the throttle thumb takes off without losing pace")
			drag(FINGERS.gas, down.gas)
		_sample(st)
		monotone = monotone and st.elapsed >= old_time
		old_time = st.elapsed
		landing = landing or st.land > 0.
		descent = descent or (st.s > 60 and st.s < 90 and game.track.sample(st.s).grade < 0.)
		bridge = bridge or (st.s > 105. and st.s < 119. and game.track.sample(st.s).zone == "bridge")
		route = route or (st.s > 170. and st.s < 190. and st.branch == (-1 if side == "left" else 1))
		if not points.is_empty() and st.s >= points[0]:
			await snap(views[points.pop_front()])
	_lift()
	print("TRAILS ride ", st.vehicle, " ", st.mode, " ", side, " s=", st.s, " fault=", st.fault, " seconds=", st.elapsed, " retries=", st.retries)
	check(monotone and st.finished and game.phase == "finish", "complete lap without losing time")
	check(descent and bridge and route and missed == miss_fork, "descent, bridge and " + side + " branch")
	check(st.vehicle == "bike" or (jumped and landing), "jump and landing")
	check(game.scene.valley.time_flags.visible == st.flags, "gold flags only on a timed pony lap")
	if st.flags:
		check(st.hits == game.track.FLAGS.size(), "hold the indicated lane through every flag")
	check(st.checkpoint == game.track.CHECKPOINTS.size() - 1 and points.is_empty(), "all checkpoints and views")
	await frame()
	return st.finished

func _sample(_state):
	pass

func _paint():
	g.ui.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)

func snap(_label):
	pass

func _exercise():
	await _start("horse", "practice")
	if not await _ride("left") or not await _exit():
		return false
	return await _enter() and await _exit()
