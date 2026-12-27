extends SceneTree

# -- --smoke --coast [--zh] [--auto]. The normal game runs from a new
# in-memory life at White Beach. No real slot or language file is opened.
const Trial = preload("res://tools/bay33/watersports/trial.gd")
const BEACH = "screen/coast/pastime"
const P = "screen/pastimes/"
const ENTRY = P + Trial.RENT
const STEP = 1.0 / 30.0
var trial
var g
var f
var checks = 0
var failures = 0
var visual = false
var stick_at = Vector2.ZERO
var action_at = Vector2.ZERO
var holding = false

class Errors extends Logger:
	var found = false
	func _log_error(fn: String, _file: String, _line: int, _code: String, _reason: String,
			_notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
			found = true

func _init():
	_run.call_deferred()

func _automatic():
	return "--auto" in OS.get_cmdline_user_args()

func check(value, label):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL beach sports ", label)
	return value

func _run():
	var args = OS.get_cmdline_user_args()
	visual = "--visual" in args
	if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name() == "headless"):
		printerr("Use -- --smoke --coast. --visual requires a display.")
		quit(2)
		return
	var errors = Errors.new()
	if _automatic():
		OS.add_logger(errors)
		seed(3317)
	g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(false)
	g.sim.choose_start("solo")
	g.sim.s.pace = false
	root.add_child(g)
	if "--zh" in args:
		g.toggle_language()
	trial = Trial.new()
	trial.scripted = _automatic()
	trial.install(g)
	f = g.venues.coast
	f.point = f.guide.goal(f.stage.district, f.guide.BEACH)
	f.guide.frame_stop(f, f.guide.BEACH)
	f.stage.update(0., f.point, f.heading, false, true)
	print("White Beach > Fishing & Snorkeling > ", Trial.Activity.rental_label(g.language.chinese),
		". WASD / arrows, Space, C camera, L language, Esc back.")
	if not trial.scripted:
		return
	g.set_process(false)
	g.set_process_input(false)
	g._process(STEP)
	await redraw()
	check(g.testing and g.slots == null and not g.sim.local and g.sim.is_solo() and g.language.path == "", "isolated life")
	check(await journey() == true, "round trip")
	trial.unmount(g)
	g.venues.pastimes.stage.release()
	f.close(g)
	g.queue_free()
	for i in 3:
		await process_frame
	check(not errors.found, "no runtime or shader errors")
	OS.remove_logger(errors)
	print("Watersports ", "visual" if visual else "trial", " checks=", checks, " failures=", failures)
	quit(mini(1, failures))

func redraw():
	g.ui.queue_redraw()
	await process_frame
	RenderingServer.force_draw(false)

func touch(id, p, down, canceled = false):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.pressed = down
	e.canceled = canceled
	g._input(e)

func drag(id, p):
	var e = InputEventScreenDrag.new()
	e.index = id
	e.position = p
	g._input(e)

func press(p):
	touch(4, p, true)
	touch(4, p, false)

func tap(cmd):
	for pair in g.hitboxes:
		if pair[1] == cmd:
			var p = pair[0].get_center()
			if not check(g.get_hit(p) == cmd and Rect2(Vector2.ZERO, g.view).encloses(pair[0]), "visible " + cmd):
				return false
			press(p)
			await redraw()
			return true
	return check(false, "missing " + cmd + " at " + g.page)

func button(id):
	if trial.game == null or not trial.game.hot.has(id):
		check(false, "missing button " + id + " on " + g.page)
		return Vector2.INF
	var area = trial.game.hot[id]
	check(area.has_area() and trial.game.field.encloses(area), "visible " + id)
	return trial.origin(g) + area.get_center()

func hit(id):
	var p = button(id)
	if not p.is_finite():
		return false
	press(p)
	await redraw()
	return true

func enter():
	return await tap(BEACH) and await tap(ENTRY) and check(trial.game != null and trial.game.phase == "rental", "real entry")

func depart():
	return await hit("leave") and await tap(P + "back") and check(trial.game == null and g.page == f.PAGE, "back on beach")

# Both the unattended preview and the regression suite drive the visible
# controls through main._input. The pilot supplies directions, never positions.
func grab():
	stick_at = button("stick")
	action_at = button("action")
	holding = false
	if not (stick_at.is_finite() and action_at.is_finite()):
		return false
	touch(7, stick_at, true)
	return true

func drive(controls):
	drag(7, stick_at + controls[0] * 46.)
	if controls[1] != holding:
		holding = controls[1]
		touch(9, action_at, holding)
	g._process(STEP)

func lift():
	touch(7, stick_at, false)
	if holding:
		touch(9, action_at, false)
	holding = false

# A different line from the coach. React at 7.5 Hz, steer by the next marker
# and HUD, trim manually, pump the throttle and aim for the vacant half.
func pilot(r):
	var v = Vector2.ZERO
	var down = false
	if r.progress < r.gates.size():
		v.x = clampf((r.gates[r.progress].x - r.pos.x) * .65, -1., 1.)
	match r.sport:
		0:
			down = not r.riding and r.wave > .9
			if r.riding:
				v.x = clampf((r.target - r.trim) * 3., -1., 1.)
		1:
			v.y = clampf((r.trim - r.target) * 3.9, -1., 1.)
		2:
			down = r.speed < 5.7 or r.progress == r.gates.size()
		3:
			down = r.progress < r.gates.size() and r.pos.y < r.gates[r.progress].y - .21
		4:
			down = r.serving or (r.incoming and r.hint == "jump" and r.trim >= .46)
			if r.incoming:
				if r.pos.y > .05:
					v.x = -.73 * signf(r.landing.x)
				else:
					v = Vector2(r.landing.x - r.pos.x, r.landing.z - 1.65 - r.pos.z)
	return [v.limit_length(), down]

func journey():
	var before = g.s.duplicate(true)
	var point = f.point
	if not await enter() or not await hit("challenge") or not grab():
		return false
	var game = trial.game
	var controls
	for i in 1800:
		if i % 4 == 0:
			controls = pilot(game.race)
		drive(controls)
		if game.phase != "play":
			break
		if i % 3 == 0:
			await redraw()
	lift()
	await redraw()
	if not check(game.phase == "result" and game.race.won, "surf to shore"):
		return false
	print("Surf score=", game.race.score, " time=", game.race.time)
	if not await depart() or not await enter() or not await depart():
		return false
	return check(g.s == before and f.point == point, "same life and location after re-entry")
