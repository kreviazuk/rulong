extends SceneTree

# Run with -- --smoke --coast [--zh]. Starts at the boarding bridge.
# After returning, use Enter Lantern Hall > Ocean liner to sail again.
const Trial = preload("res://tools/bay32/liner/trial.gd")
var trial = Trial.new()

func _init():
	_run.call_deferred()

func _run():
	var args = OS.get_cmdline_user_args()
	if "--smoke" not in args or "--coast" not in args:
		printerr("Use -- --smoke --coast for the isolated liner trial.")
		quit(2)
		return
	var g = trial.create(root)
	var at = g.venues.coast.point
	if not trial.launch(g):
		trial.close(g)
		quit(1)
		return
	print("Liner trial: stick or WASD / arrows to walk, L for language, Esc to go back.")
	if "--check-entry" not in args:
		return
	# Exercise the same play entry without a human driver, including a clean exit.
	g.set_process(false)
	g.set_process_input(false)
	var view = trial.game.view
	for id in ["leave", "confirm"]:
		g._process(.04)
		await process_frame
		RenderingServer.force_draw(false)
		if not trial.game.hot.has(id):
			break
		var p = g.venues.lights.origin(g) + Vector2(0, 50) + trial.game.hot[id].get_center()
		for pressed in [true, false]:
			var e = InputEventScreenTouch.new()
			e.pressed = pressed
			e.position = p
			g._input(e)
	await process_frame
	await process_frame
	var ok = g.testing and g.slots == null and not g.sim.local and g.page == g.venues.coast.PAGE \
		and g.venues.coast.point == at and trial.game.voyage.finished and not is_instance_valid(view)
	trial.close(g)
	await process_frame
	await process_frame
	print("Liner play entry: failures=", 0 if ok else 1)
	quit(0 if ok else 1)
