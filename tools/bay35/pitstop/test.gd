extends "res://tools/bay35/pitstop/play.gd"

const Orders = preload("res://scripts/features/bay35/pitstop/rules/orders.gd")
const OUT = "res://docs/screenshots/bay35/pitstop/"
# Independent oracle: customer location can differ from the repair location.
const CLAIMS = [2, -1, 1, 3, 0, 2, 1, 0, 3, 2]
const REPAIRS = [[2], [], [1], [3], [0], [2], [1, 3], [0, 2], [], [1]]

func _test(): return true

func rules():
	var book := Orders.new()
	for i in CLAIMS.size():
		book.reset(i)
		var original := book.snapshot()
		check(book.apply("accept") and not book.apply("raise") and not book.apply("wheel:4"), "no shortcut to lift %d" % i)
		for wheel in 4:
			check(book.apply("wheel:%d" % wheel), "inspect %d/%d" % [i, wheel])
			if CLAIMS[i] == wheel: check(book.apply("mark"), "claim %d" % i)
		if CLAIMS[i] == -1: check(book.apply("clear"), "no specific wheel")
		check(book.apply("raise"), "claim distinguishes customer and repair %d" % i)
		for wheel in REPAIRS[i]:
			check(book.apply("wheel:%d" % wheel), "service %d/%d" % [i, wheel])
			for cmd in ["loosen", "remove", "fit:" + original.target, "tighten"]:
				check(book.apply(cmd) and not book.apply(cmd), "one step only: " + cmd)
		check(book.apply("lower") and book.apply("run") and not book.apply("run"), "no second roller start")
		check(book.finish_run() and book.snapshot().score == 100 and not book.finish_run(), "single perfect settlement %d" % i)
		book.reset(i)
		check(book.snapshot() == original, "repeatable work order %d" % i)

	# An untouched abnormal car cannot pass. A correct spare on a healthy
	# wheel wastes stock. A third unit of A cannot be fitted.
	for i in [0, 1, 2, 3]:
		book.reset(i)
		for cmd in ["accept", "wheel:0", "wheel:1", "wheel:2", "wheel:3"]: book.apply(cmd)
		if i == 1: book.apply("clear")
		else:
			book.apply("wheel:%d" % CLAIMS[i])
			book.apply("mark")
		book.apply("raise")
		if i == 1:
			for cmd in ["loosen", "remove", "fit:A", "tighten"]: book.apply(cmd)
		book.apply("lower")
		book.apply("run")
		book.finish_run()
		var view := book.snapshot()
		check(not view.passed and view.score < 100 and view.reason == ["tread", "extra", "reading", "spec"][i], "roller explains fault " + str(i))
		if i == 1:
			check(view.extra == 3 and book.apply("retry") and book.snapshot().selected == 3, "identify needless rear right replacement")
			for step in 4:
				check(book.apply("undo") and book.snapshot().extra == (3 if step < 3 else -1), "extra remains flagged until the original assembly is restored")
			check(book.snapshot().stock == Orders.STOCK and book.snapshot().wheels[3].state == "on", "restore original healthy wheel and spare")
			check(book.apply("lower") and book.apply("run") and book.finish_run() and book.snapshot().score == 100, "undo restores full score")
	book.reset(1)
	for cmd in ["accept", "wheel:0", "wheel:1", "wheel:2", "wheel:3", "clear", "raise"]: book.apply(cmd)
	for i in 3:
		for cmd in ["wheel:%d" % i, "loosen", "remove"]: book.apply(cmd)
		check(book.apply("fit:A") == (i < 2), "limited stock %d" % i)
	check(book.snapshot().stock.A == 0 and book.snapshot().reason == "stock", "inventory cannot go negative")
	book.apply("wheel:0")
	check(book.apply("undo") and book.snapshot().stock.A == 1, "undo returns one spare")
	book.apply("wheel:2")
	check(book.apply("fit:A") and book.snapshot().stock.A == 0, "returned spare available elsewhere")

func capture(label: String):
	if not visual: return
	await settle()
	# Occluded desktop windows can skip automatic draws. Force a final
	# composite of the offscreen camera and HUD before reading the texture.
	await process_frame
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	if not check(image != null and not image.is_empty(), "camera output " + label): return
	var size := image.get_size()
	var path := OUT + "%dx%d/" % [size.x, size.y]
	if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path)) == OK, "screenshot directory"): return
	if check(image.save_jpg(path + label + ".jpg", .94) == OK, "render " + label): shots += 1
	print("PIT shot ", label, " ", size, " q=", f.quality, " nodes=", get_node_count(), " views=", _views(),
		" draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func key(code: int):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)
	event.pressed = false
	g._input(event)
	await frame()

func _signal_life(what: int):
	g._notification(what)
	trial.lifecycle(what)

func _pause():
	_signal_life(Node.NOTIFICATION_APPLICATION_PAUSED)
	_signal_life(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_signal_life(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(game.paused and game.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "suspended until application and window are back")
	var progress = game.view.progress
	await frame()
	check(game.view.progress == progress and stored() == saved and _pose() == pose, "paused motion and original saved position")
	_signal_life(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	check(not game.paused and game.viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED, "render resumed")

func _wheel(i: int):
	var p = game.wheel_screen(i)
	if not check(game.area.has_point(p), "wheel %d projected into scene %s" % [i, p]): return false
	pointer(p, true)
	pointer(p, false)
	await idle()
	return check(game.view.selected == i and game.view.wheels[i].checked, "3D wheel %d picked at %s" % [i, p])

func _turn(to: float):
	var delta := -angle_difference(game.view.yaw, to) / TAU
	var area: Rect2 = game.area
	var point := area.position + area.size * Vector2(.5 - delta * .5, .42)
	var step := Vector2(area.size.x * delta / 12., 0.)
	pointer(point, true)
	for i in 12:
		point += step
		drag(point, step)
	pointer(point, false)
	await idle(.5)
	return check(absf(angle_difference(game.view.yaw, to)) < .08, "drag camera to %.2f actual %.2f" % [to, game.view.yaw])

func _inspect():
	if not await tap("accept", true): return false
	var centre: Vector2 = game.area.get_center()
	var a := centre - Vector2(60., 0.)
	var b := centre + Vector2(60., 0.)
	var spread := Vector2(22., 0.)
	pointer(a, true)
	pointer(b, true, 8)
	drag(b + spread, spread, 8)
	check(game.lens.zoom > 1., "two-finger zoom")
	drag(b, -spread, 8)
	pointer(a, false)
	pointer(b, false, 8)
	check(is_equal_approx(game.lens.zoom, 1.) and game.view.count == 0, "pinch release cannot pick a wheel")
	for direction in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var scroll := InputEventMouseButton.new()
		scroll.position = centre
		scroll.button_index = direction
		scroll.pressed = true
		g._input(scroll)
		check(is_equal_approx(game.lens.zoom, 1.1 if direction == MOUSE_BUTTON_WHEEL_UP else 1.), "mouse wheel zoom")
	if not await _wheel(0) or not await _wheel(0): return false
	check(game.view.count == 1, "repeat hit never replaces a second inspection")
	if not await tap("mark"): return false
	check(game.view.marked == 0 and game.view.reason == "remark", "front left contradicts the English clue")
	if not await _turn(-PI): return false
	await capture("nose")
	if not await _turn(PI * .51) or not await _wheel(1) or not await _wheel(3): return false
	if not await _turn(.03) or not await _turn(-PI * .49) or not await _wheel(2): return false
	if not await tap("raise"): return false
	check(game.view.phase == "inspect" and game.view.count == 4 and game.view.reason == "remark", "incorrectly marked wheel blocks lift")
	if not await tap("mark"): return false
	await capture("inspect-zh")
	return check(game.view.marked == 2 and game.view.wheels[2].fault == "tread", "rear left confirmed at driver's left")

func _tool(cmd: String, stop := ""):
	var box := region(cmd)
	if not check(box.has_area(), "visible tool " + cmd): return false
	var stock: Dictionary = game.view.stock.duplicate()
	var wheels: Array = game.view.wheels.duplicate(true)
	var p := box.get_center()
	var target: Vector2 = game.wheel_screen(2)
	var hand := target + Vector2(72., -38.)
	pointer(p, true)
	drag(hand, hand - p)
	await frame()
	if not check(game.view.tool == cmd, "tool in hand " + cmd): return false
	if stop == "focus":
		pointer(target, true, 12)
		pointer(target, false, 12)
		check(game.view.tool == cmd and not game.busy, "second pointer cannot steal the tool")
		await _pause()
		pointer(target, false)
	elif stop == "cancel":
		pointer(target, false, 5, true)
	elif stop == "miss":
		var miss: Vector2 = game.area.position + game.area.size * Vector2(.08, .2)
		drag(miss, miss - hand)
		pointer(miss, false)
		check(game.notice == "miss", "missed wheel gives feedback")
	else:
		drag(target, target - hand)
		var source: Vector3 = game.view.drag
		pointer(target, false)
		check(source.is_finite() and game.view.from_hand.is_equal_approx(source) and game.view.align == 0., "tool retains 3D release point")
		trial._process(STEP)
		check(game.view.align > 0. and game.view.align < 1. and game.view.progress == 0., "tool aligns before wheel movement")
	if stop != "":
		await idle()
		return check(game.view.tool == "" and not game.busy and game.view.wheels == wheels and game.view.stock == stock, "interrupted drag clears without applying")
	return true

# Inspect the actual 3D moving parts, not just the order state (which is
# committed at the start of each motion).
func _part(label: String):
	return game.viewport.find_child(label, true, false)

func _mesh_motion(cmd: String, stationary: Transform3D):
	var axle = _part("TrainingCar").get_node("RearLeft/Spindle")
	var rim = axle.get_node("RubberAndRim")
	match cmd:
		"raise":
			var h = _part("LiftSaddle").position.y
			check(h > .1 and is_equal_approx(h, _part("TrainingCar").position.y), "saddle lifts the chassis")
			check(absf(_part("Scissor0").rotation.x) > .1, "lift linkage unfolds")
		"loosen", "tighten":
			var visible := 0
			for i in 5:
				if axle.get_node("Fastener%d" % i).visible: visible += 1
			check(_part("ImpactDriver").visible and visible > 0 and visible < 5, "fasteners move individually")
		"remove", "fit:A":
			check(_part("Cradle").visible and rim.visible and rim.position.x > .12, "gloved hands carry detached wheel along spindle")
		"run":
			var rotor = axle.get_node("RotorAndStuds")
			var knuckle = axle.get_parent().get_node("Knuckle")
			check(not axle.basis.is_equal_approx(Basis.IDENTITY) and not _part("Roller2").basis.is_equal_approx(Basis.IDENTITY), "rollers and wheel are both rotating")
			check(knuckle.global_transform.is_equal_approx(stationary), "suspension and caliper stay fixed")
			check(rotor.visible and rim.visible and rotor.global_basis.is_equal_approx(rim.global_basis) and not rotor.global_basis.is_equal_approx(stationary.basis), "disc and studs turn with the rim")

func _motion(cmd: String, progress: float, shot: String, drag_tool := false):
	var stationary := Transform3D.IDENTITY
	if cmd == "run": stationary = _part("TrainingCar").get_node("RearLeft/Knuckle").global_transform
	if drag_tool:
		if not await _tool(cmd): return false
	elif not press(cmd): return false
	if not check(game.busy, "animated " + cmd): return false
	for i in 180:
		if not game.busy or game.view.progress >= progress: break
		trial._process(STEP)
	if not check(game.busy and game.view.progress >= progress and game.view.progress < 1., "continuous motion " + cmd): return false
	if drag_tool: check(game.view.align == 1., "tool fully docked before service motion")
	_mesh_motion(cmd, stationary)
	if cmd == "raise":
		check(game.view.lift > 0. and game.view.lift < 1., "lift in motion")
		await _pause()
	await capture(shot)
	return await idle(.85)

func _repair():
	if not await _motion("raise", .52, "lift"): return false
	if not await _tool("loosen", "focus") or not await _tool("loosen", "cancel"): return false
	if not await _motion("loosen", .50, "wrench", true): return false
	if not await _motion("remove", .58, "removal", true): return false
	check(game.view.wheels[2].state == "off", "wheel dismounted")
	var corner = _part("TrainingCar").get_node("RearLeft")
	check(corner.get_node("Knuckle").visible and not corner.get_node("Spindle/RubberAndRim").visible, "visible suspension, removed tire")
	await capture("hub")
	if not await tap("wheel:1"): return false
	check(game.view.selected == 1 and not game.view.can_undo, "another wheel has independent service history")
	if not await tap("undo"): return false
	check(game.view.reason == "undo" and game.view.wheels[2].state == "off", "cannot undo work on a different hub")
	if not await tap("wheel:2"): return false
	check(game.view.selected == 2 and game.view.can_undo, "return to same missing wheel")
	if not await tap("lower"): return false
	check(game.view.phase == "service" and game.view.reason == "missing", "missing wheel prevents lowering")
	if not await tap("fit:B"): return false
	check(game.view.reason == "spec" and game.view.stock.B == 1, "wrong part uses one unit and shows warning")
	if not await tap("undo"): return false
	check(game.view.stock.B == 2 and game.view.wheels[2].state == "off", "undo returns stock and exposes hub")
	if not await _tool("fit:A", "miss"): return false
	if not await _motion("fit:A", .5, "replacement", true): return false
	if not await tap("lower"): return false
	check(game.view.phase == "service" and game.view.reason == "loose", "loose fasteners prevent lowering")
	if not await _motion("tighten", .68, "tighten", true): return false
	for i in 5: check(corner.get_node("Spindle/Fastener%d" % i).visible, "fastener %d secured" % i)
	if not await _turn(-PI * .5 + .68): return false
	await capture("tread")
	if not await tap("lower") or not await _motion("run", .52, "rollers"): return false
	return perfect()

func _healthy():
	if not await tap("next"): return false
	if not check(game.view.order == 1 and game.view.phase == "intake" and game.view.marked == -2 and game.view.count == 0 and game.view.stock.A == 2 and game.view.reason == "", "new car clears tool, hint and readings"): return false
	if not await taps(["accept", "wheel:0", "wheel:1", "wheel:2", "wheel:3", "clear", "raise", "lower", "run"]): return false
	if not perfect(): return false
	check(game.view.stock == Orders.STOCK, "healthy car needs no new parts")
	await capture("healthy-zh")
	return await tap("next") and check(game.view.order == 2 and game.view.phase == "intake", "next job after two returns")

func _language():
	if g.language.chinese: g.toggle_language()
	await idle()
	await capture("intake-en")
	var lines := {}
	for i in CLAIMS.size():
		trial.spoken.clear()
		if not await tap("repeat"): return false
		if not check(game.view.order == i and not trial.spoken.is_empty(), "customer on job %d" % i): return false
		lines[trial.spoken.back()] = true
		if not await tap("next"): return false
	check(lines.size() == CLAIMS.size() and game.view.order == 0, "ten distinct spoken lines and order wrap")
	if not await tap("prev") or not await tap("demo"): return false
	check(game.view.order == 0, "demo available after browsing")
	trial.spoken.clear()
	if not await tap("repeat"): return false
	if not check(not trial.spoken.is_empty() and not trial.spoken.back().is_empty(), "spoken English via silent adapter"): return false
	var line = trial.spoken.back()
	await key(KEY_L)
	check(g.language.chinese, "language toggle through real keyboard input")
	await key(KEY_R)
	check(not trial.spoken.is_empty() and trial.spoken.back() == line, "English clue retained in Chinese")
	if not await tap("mute"): return false
	trial.spoken.clear()
	if not await tap("repeat"): return false
	return check(not trial.spoken.any(func(s): return s != ""), "mute blocks playback")

func _retry_and_restart():
	if not await taps(["accept", "wheel:0", "wheel:1", "wheel:3", "wheel:2", "mark", "raise", "lower", "run"]): return false
	if not check(game.view.phase == "result" and game.view.reason == "tread" and game.view.issue == 2, "unsolved roller test finds wear and location"): return false
	await capture("failed-low")
	if not await tap("retry"): return false
	check(game.view.phase == "service" and game.view.selected == 2, "retry targets the worn wheel")
	if not await taps(["loosen", "remove", "fit:A", "tighten", "lower"]): return false
	if not press("run"): return false
	await frame()
	if not check(game.view.phase == "run" and game.busy, "roller test started"): return false
	if not await tap("restart"): return false
	await idle(4.)
	return check(game.view.phase == "intake" and game.view.order == 0 and game.view.score == 0 and game.view.stock.A == 2 and game.view.count == 0 and game.view.lift == 0., "restart cancels old result and inventory")

func _demo():
	if not await taps(["accept", "wheel:0", "wheel:1", "wheel:3", "wheel:2", "mark", "raise"]): return false
	if not await taps(["loosen", "remove", "fit:A", "tighten", "lower", "run"]): return false
	return perfect()

func _street():
	if not await taps(["back", "leave"]): return false
	await settle()
	return check(g.room < 0 and g.page == f.PAGE and f.mode == "walk" and f.point.distance_to(pose[7]) < .01, "restored original street through normal door")

func _cold():
	var anchor = pose[7]
	var disk = stored()
	if game != null:
		var viewport = weakref(game.viewport)
		trial.leave()
		await settle()
		check(viewport.get_ref() == null and _views() == views and get_node_count() == nodes, "paused activity released before cold launch")
		print("PIT released q=", f.quality, " nodes=", get_node_count(), " views=", _views(), " background=true")
	await unload()
	await launch()
	if f.mode == "home":
		f.leave_home(g)
		await settle()
	if not check(is_instance_valid(f.stage) and f.mode == "walk" and g.room < 0, "cold launch returned to map"): return false
	check(g.sim.source == "primary" and g.sim.valid(g.s) and disk == stored() and g.s.bad == ["0-0"], "old slot and review list survived reload")
	return check(f.point.distance_to(anchor) < .01 and f.stage.can_stand(f.point, f.heading), "valid original street position after cold reload")

func suite():
	rules()
	await capture("garage")
	if not await enter(2) or not await _language() or not await _inspect(): return false
	if not await _repair() or not await _healthy() or not await leave(): return false
	g.s.time = 1140
	if not await enter(0): return false
	await capture("low-night")
	if not await _retry_and_restart() or not await _demo() or not await leave(true): return false
	if not await _street() or not await _cold() or not await tour(): return false
	if not await enter(1) or not await _demo(): return false
	_signal_life(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(game.paused and saved == stored(), "backgrounded during job, only map position stored")
	return await _cold()
