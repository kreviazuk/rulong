extends "res://tools/bay34/fossil/play.gd"

const Friends = preload("res://scripts/features/friend_book.gd")
const VISIT = "screen/visit/"
const PLANS = "screen/friend_plans/"
const OUT = "res://docs/screenshots/bay34/fossil/"

func _test(): return true

func _capture(label):
	if not visual: return
	for n in 4: await frame()
	var image = root.get_texture().get_image()
	if not check(image != null and not image.is_empty(), "frame " + label): return
	var folder = OUT + "%dx%d/" % [image.get_width(), image.get_height()]
	var name = folder + label + ("-zh" if g.language.chinese else "-en") + ".jpg"
	var quality = g.venues.coast.quality
	var calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var triangles = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("FOSSIL_VIEW ", name, " quality=", quality, " calls=", calls, " primitives=", triangles,
		" nodes=", get_node_count(), " viewports=", _views())
	if check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) == OK and image.save_jpg(name, .94) == OK, "write " + name):
		shots += 1

func _rules():
	var b = Book.new()
	var base = b.snapshot()
	check(Book.valid({}, g.s) and b.restore({}) and not b.can_undo(), "old saves require no fossil key")
	for bad in [null, [], false, 0, {"model":0}, {"model":0, "cases":[{}, {}]}]:
		check(not Book.valid(bad, g.s) and not b.restore(bad), "invalid type or shape")
	for key in ["kit", "found", "sorted", "slots", "tag", "turns", "sand"]:
		for value in [-1, 0.5, true, 256, "1", {}, [0,0,0,0,0,0,0,4]]:
			var bad = base.duplicate(true)
			bad.cases[1][key] = value
			check(not b.restore(bad) and b.snapshot() == base, "invalid field " + key)
	for key in ["found", "sorted", "slots", "tag"]:
		var bad = base.duplicate(true)
		bad.cases[0][key] = 1
		check(not Book.valid(bad, g.s), "cannot skip to " + key)
	check(b.act("tag") == "incomplete" and b.act("undo") == "empty", "no early label or undo")
	check(b.act("kit") == "" and b.act("kit") == "done", "single tool kit")
	for i in [-1, 8, 99]:
		check(b.act("brush", i) == "stage", "reject nonexistent bone")
	for tool in Book.TOOL: check(b.act(tool, 1) == "", "layer " + tool)
	check(b.act("pick", 1) == "done" and b.depth.count(5) == 1, "no duplicate collection")
	var old = b.snapshot()
	b.commit = func(_d): return false
	for action in ["switch", "reset", "undo"]:
		check(b.act(action, 1) == "save" and b.snapshot() == old, "rollback " + action)
	b.commit = Callable()
	check(b.act("undo") == "" and b.depth[1] == 4, "rollback preserved history")
	check(b.act("pick", 1) == "" and b.snapshot() == old, "retry after rollback")
	check(b.restore(JSON.parse_string(JSON.stringify(old))) and b.snapshot() == old and not b.can_undo(), "JSON integer restoration")
	old.cases[0].turns[0] = -1
	check(b.turns[0] >= 0, "snapshot isolated")

func _legacy_before():
	if not await _door(): return false
	g.activate(Trial.OPEN)
	check(game == null, "no stale entry outside Tour")
	var time = g.s.time
	if not await tap("exhibit"): return false
	check(g.page == "exhibit" and g.s.time == time + 22, "original art exhibition")
	if not await taps(["site", "visit_map", VISIT + "go:0"]): return false
	for n in 360:
		if g.page == "screen/visit": break
		g._process(.05)
	var visit = g.venues.visit
	check(visit.focus == 0 and visit.floor_plan.seen.has(0), "walk to original guest book")
	await frame()
	if not await tap(VISIT + "guide"): return false
	check(Friends.plan(g.sim, 3, 2, g.s.day), "book Gallery with friend")
	check(g.sim.valid(g.s) and not g.s.extensions.get("lights", {}).has(Book.KEY), "unmodified old save valid")
	await _capture("gallery")
	return await _open()

func _legacy_after():
	if not check(Friends.pending(g.s) == {"who":3, "kind":2, "day":g.s.day}, "friend booking survived all exhibits"): return false
	if not await taps([VISIT + "go:0", VISIT + "resume", "site_more", "ext/museum/outing", PLANS + "go"]): return false
	var friends = g.venues.friend_plans
	if not check(friends.mode == "game" and friends.kind == 2 and friends.who == 3, "original painting and frame game"): return false
	var goal = friends.scene.goal
	var time = g.s.time
	if not await taps([PLANS + "task:pick:0:" + str(goal[0]), PLANS + "task:pick:1:" + str(goal[1]), PLANS + "task:submit"]): return false
	return check(friends.mode == "result" and g.s.time == time + 45 and Friends.pending(g.s).is_empty() and Friends.record(g.s, 3).kind == 2, "friend outing settled once")

func _key(code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func _mouse(button, point):
	var e = InputEventMouseButton.new()
	e.position = point
	e.button_index = button
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func _point(id):
	return game.origin + game.hot[id].get_center()

func _interruption():
	var kit = _point("kit")
	touch(kit, true)
	touch(kit, false, 7, true)
	check(game.book.phase == "kit" and game.pressed == "", "touch cancelled")
	var elapsed = game.elapsed
	touch(kit, true)
	trial.lifecycle(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	trial.lifecycle(Node.NOTIFICATION_APPLICATION_PAUSED)
	trial.lifecycle(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frame()
	check(game.paused and game.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and elapsed == game.elapsed, "background freezes time and rendering")
	_key(KEY_ENTER)
	trial.lifecycle(Node.NOTIFICATION_APPLICATION_RESUMED)
	touch(kit, false)
	await frame()
	check(not game.paused and game.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS and game.book.phase == "kit" and game.pressed == "", "resume without stale touch")
	var old = game.hint
	_key(KEY_H)
	await frame()
	check(game.hint != old and g.held.is_empty(), "desktop hint shortcut")
	_mouse(MOUSE_BUTTON_LEFT, _point("hint"))
	await frame()
	check(game.hint == old, "mouse toggles same hint")
	# Mixed touches on the scene must only zoom.
	var c = game.origin + game.area.get_center()
	var x = Vector2(68, 0)
	touch(c - x, true)
	touch(c + x, true, 9)
	drag(c + x * 1.4, 9)
	touch(c + x * 1.4, false, 9)
	touch(c - x, false)
	check(game.zoom > 1. and game.pressed == "", "pinch zoom")
	var zoom = game.zoom
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, c)
	check(game.zoom < zoom, "wheel zoom")
	trial.deny_save = true
	if not await tap("kit"): return false
	check(game.message == "save" and trial.writes == 0 and game.book.phase == "kit", "failed save rolls back kit")
	trial.deny_save = false
	return true

func _excavate():
	if not await taps(["kit", "pick", "part:0"]): return false
	check(game.message == "brush" and game.book.depth[0] == 0, "covered bone cannot be taken")
	if not await tap("brush"): return false
	var p = _point("part:0")
	# One fast sweep passes across two adjacent mounds in the first bed.
	touch(_point("part:2") - Vector2(20, 0), true)
	drag(p + Vector2(20, 0))
	touch(p + Vector2(20, 0), false)
	await frame()
	check(game.book.depth == [2,0,2,0,0,0,0,0], "sweep reaches both crusts and stops")
	if not await taps(["undo", "undo", "undo", "undo"]): return false
	check(game.book.depth.count(0) == 8, "four consecutive undos")
	if not await _dig(0): return false
	# Retry a failed lift, then leave one partially exposed bone on the tray.
	if not await taps(["brush", "part:1", "part:1", "tap", "part:1", "brush", "part:1", "pick"]): return false
	trial.deny_save = true
	if not await tap("part:1"): return false
	check(game.message == "save" and game.book.depth[1] == 4 and game.book.depth.count(5) == 1, "failed pickup stays in sand")
	trial.deny_save = false
	if not await taps(["part:1", "brush", "part:2", "part:2", "tap", "part:2"]): return false
	await _capture("dig")
	if not await _exit() or not await _open(): return false
	check(game.book.depth == [5,5,0,0,0,0,0,0], "only collected pieces persist")
	for i in range(2, 8):
		if not await _dig(i): return false
	if not await taps(["part:0", "cat:2"]): return false
	check(game.book.sorted_mask == 0 and game.message == "category", "wrong category rejected")
	if not await taps(["part:2", "hint"]): return false
	await _capture("sort")
	for i in 8:
		if not await _sort(i): return false
	return true

func _assemble():
	if not await tap("part:0") or not await _turn_to(0, 0): return false
	if not await tap("slot:1"): return false
	check(game.message == "slot" and game.book.slots == 0, "wrong joint did not consume the piece")
	var src = _point("part:0")
	var dst = _point("slot:0")
	touch(src, true)
	drag(dst)
	touch(dst, false, 7, true)
	check(game.book.slots == 0 and game.pressed == "", "cancel drag")
	touch(src, true)
	drag(dst)
	touch(dst, false)
	await frame()
	check(game.book.slots == 1, "drag to snap")
	var fitted = game.book.snapshot()
	touch(_point("part:1"), true)
	drag(dst)
	touch(dst, false)
	await frame()
	check(game.message == "slot" and game.book.snapshot() == fitted and game.selected == 1, "drop on occupied joint returns loose piece")
	if not await tap("left"): return false
	check(game.book.turns[1] == posmod(fitted.cases[0].turns[1] - 1, 4), "left quarter turn")
	if not await tap("right"): return false
	check(game.book.snapshot() == fitted, "opposite quarter turn restores orientation")
	if not await tap("slot:0"): return false
	check(game.book.slots == 0 and game.selected == 0, "dismantle from joint")
	for i in 4:
		if not await _fit(i, i == 0): return false
	if not await taps(["undo", "undo"]): return false
	check(game.book.slots == 7, "undo attachment then rotation")
	if not await _fit(3): return false
	var partial = game.book.snapshot()
	if not await _exit() or not await _open(): return false
	check(game.book.phase == "build" and game.book.snapshot() == partial, "half-assembled skeleton and all angles restored")
	await _capture("build")
	for i in range(4, 8):
		if not await _fit(i): return false
	trial.deny_save = true
	if not await tap("tag"): return false
	check(game.book.phase == "build" and game.book.slots == 255 and game.message == "save", "failed label recoverable")
	trial.deny_save = false
	var tag = _point("tag")
	for n in 2:
		touch(tag, true)
		touch(tag, false)
	await frame()
	return check(game.book.phase == "show" and game.book.act("tag") == "done", "no double label")

func _exhibit_details(model):
	var stage = game.stage
	var sides = {}
	for label in stage.hall.species_labels:
		if label is Label3D and label.is_visible_in_tree() and label.text == game.LabUI.MODELS[model]:
			sides[signf(label.global_position.z)] = true
	check(sides.has(1.) and sides.has(-1.), "species named on both sides of the display")
	var walker = stage.walker
	if not check(walker.size() == 7 and walker[2].is_visible_in_tree(), "separate reconstruction on display"): return
	# Compare local rotations, independent of the orbit camera and pedestal.
	var initial = walker.map(func(part): return part.basis)
	for n in 3: await frame()
	var moving = walker.map(func(part): return part.basis)
	for i in range(2, 7):
		check(not initial[i].is_equal_approx(moving[i]), "tail and leg motion " + str(i))
	var frozen = walker.map(func(part): return part.transform)
	trial.lifecycle(Node.NOTIFICATION_APPLICATION_PAUSED)
	for n in 3: await frame()
	check(frozen == walker.map(func(part): return part.transform), "whole reconstruction frozen in background")
	trial.lifecycle(Node.NOTIFICATION_APPLICATION_RESUMED)
	for n in 3: await frame()
	for i in range(2, 7):
		check(not moving[i].is_equal_approx(walker[i].basis), "tail and leg motion resumed " + str(i))

func _show(model):
	var title = ["stegosaurus", "triceratops-low"][model]
	await _capture(title)
	# A distant vertebra lies outside every projected joint marker. It
	# should be the tail on the visible mesh, even when prompted for ribs.
	var stage = game.stage
	var projected = stage.lens.unproject_position(stage.hall._back(3.82))
	var tip = game.area.position + projected * game.area.size / Vector2(stage.viewport.size)
	check(game.target == 2 and game.area.has_point(tip) and not game.hot["part:6"].has_point(tip), "tail tip outside joint marker")
	touch(game.origin + tip, true)
	touch(game.origin + tip, false)
	await frame()
	check(game.selected == 6 and game.message == "wrong" and game.found == 0, "touch visible tail tip")
	# Re-enter without a selection overlay for the reverse-side capture.
	if not await _exit() or not await _open(): return false
	if not await _turn_around(): return false
	await _capture(title + "-back")
	await _exhibit_details(model)
	if not await tap("part:0"): return false
	check(game.found == 0 and game.message == "wrong", "check English label")
	for n in 8:
		var target = game.target
		if not check(target in range(8), "next named bone"): return false
		if not await tap("part:" + str(target)): return false
		check(game.found & (1 << target), "visible from reverse " + str(target))
	check(game.target == -1 and game.found == 255, "all labels found")
	if not await taps(["plus", "minus"]): return false
	check(is_equal_approx(game.zoom, 1.), "on-screen zoom controls")
	if not await _exit() or not await _open(): return false
	return check(game.book.model == model and game.book.ready(model) and game.book.phase == "show", "reopen completed skeleton")

func _complete(model):
	if not check(game.book.model == model and game.book.phase == "kit", "fresh exhibit " + str(model)): return false
	if not await tap("kit"): return false
	for i in range(7, -1, -1):
		if not await _dig(i): return false
	for i in range(7, -1, -1):
		if not await _sort(i): return false
	for i in range(7, -1, -1):
		if not await _fit(i, i == 7): return false
	if not await tap("tag"): return false
	return check(game.book.ready(model), "finish exhibit " + str(model))

func _reset():
	var old = game.book.snapshot()
	if not await tap("reset"): return false
	check(game.confirm and game.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "reset modal covers controls")
	var c = game.origin + game.area.position + Vector2(18,18)
	touch(c, true)
	touch(c, false)
	check(game.confirm and old == game.book.snapshot(), "no click through modal")
	if not await tap("no"): return false
	check(not game.confirm and old == game.book.snapshot(), "cancel reset")
	if not await taps(["reset", "yes"]): return false
	var other = 1 - game.book.model
	return check(game.book.phase == "kit" and not game.book.can_undo() and old.cases[other] == game.book.snapshot().cases[other], "reset only current exhibit")

func _suite():
	_rules()
	g.venues.coast.quality = 1
	if g.language.chinese: g.toggle_language()
	if not await _legacy_before(): return false
	var old = g.s.duplicate(true)
	if not await _interruption(): return false
	if not await _excavate() or not await _assemble(): return false
	if not await _show(0): return false
	if not await taps(["switch", "lang"]): return false
	check(g.language.chinese and game.book.ready(0), "Chinese, first display intact")
	g.venues.coast.quality = 0
	await frame()
	if not await _complete(1) or not await _show(1): return false
	if not await taps(["switch", "switch"]): return false
	check(game.book.ready(0) and game.book.ready(1), "swap displays twice")
	if not await _reset() or not await tap("switch") or not await _reset(): return false
	g.venues.coast.quality = 2
	if not await taps(["lang", "switch"]): return false
	if not await _complete(1): return false
	await _capture("triceratops-high")
	if not await tap("switch") or not await _complete(0): return false
	check(game.book.ready(1) and game.book.ready(0), "completed in both orders")
	var trial_data = trial.copy.extensions.lights[Book.KEY]
	check(Book.valid(trial_data, g.s) and JSON.stringify(trial_data).length() < 400, "bounded extension in copy")
	print("FOSSIL_RELEASE before=", nodes, "/", views, " active=", get_node_count(), "/", _views())
	if not await _exit(): return false
	print("FOSSIL_RELEASE after=", get_node_count(), "/", _views())
	var bad = {"model":9}
	trial.copy.extensions.lights[Book.KEY] = bad.duplicate()
	var count = trial.writes
	if not await _open(): return false
	check(game.blocked and not game.hot.has("kit"), "quarantine corrupted data")
	_key(KEY_ENTER)
	if not await _exit(): return false
	check(trial.writes == count and trial.copy.extensions.lights[Book.KEY] == bad, "no overwrite on read failure")
	check(g.s == old and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))), "old save unchanged after every route")
	return await _legacy_after()
