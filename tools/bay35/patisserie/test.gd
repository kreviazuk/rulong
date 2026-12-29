extends "res://tools/bay35/patisserie/play.gd"

const Book = preload("res://scripts/features/bay35/patisserie/rules/book.gd")
const SHOTS = "res://docs/screenshots/bay35/patisserie/"

func run():
	suite = true
	await super.run()

func photo(label):
	if "--visual" not in args:
		return
	for i in 16:
		host.desk.step(1.0 / 30)
	await frame(3)
	var image = root.get_texture().get_image()
	if not check(image != null and image.get_size() == root.size, "native capture " + label):
		return
	var folder = SHOTS + "%dx%d/" % [image.get_width(), image.get_height()]
	var path = folder + label + ("-zh" if g.language.chinese else "-en") + ".jpg"
	if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) == OK, "create output"):
		return
	if check(image.save_jpg(path, 0.95) == OK, "render " + path):
		shots += 1
	var vp = m.stage.viewport
	var visible = Viewport.RENDER_INFO_TYPE_VISIBLE
	var shadow = Viewport.RENDER_INFO_TYPE_SHADOW
	var calls = Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
	print("PATISSERIE_VIEW ", path, " q=", f.quality, " pixels=", vp.size,
		" visible=", vp.get_render_info(visible, calls), " shadows=", vp.get_render_info(shadow, calls),
		" primitives=", vp.get_render_info(visible, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" frame_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func _dab(b, tool, p):
	b.begin(tool, p)
	b.end()

func _recipes():
	var b = Book.new()
	check(Book.ORDERS.size() >= 12, "at least twelve orders")
	for i in Book.ORDERS.size():
		b.reset(i, false)
		var order = b.order
		check(order.layers == order.fills.size() + 1 and not b.judge(false).ok, "empty cake rejected " + str(i))
		for filling in order.fills:
			b.add_fill(filling)
		for y in [-0.72, -0.36, 0, 0.36, 0.72]:
			var r = sqrt(0.92 * 0.92 - y * y)
			b.begin("ice", Vector2(-r, y))
			b.move(Vector2(r, y))
			b.end()
		_dab(b, order.top, Vector2(0.72, 0))
		check("top" in b.judge(false).missing and "pattern" in b.judge(false).missing, "outside target and no piping")
		b.undo("pipe")
		for point in b.targets():
			_dab(b, "pink", point)
		_dab(b, order.top, Vector2.ZERO)
		check(b.judge(false).ok, "achievable original order " + str(i))
		if order.change != "":
			check("top" in b.judge(true).missing, "amendment requires a new choice")
			b.undo("pipe")
			_dab(b, order.change, Vector2.ZERO)
			check(b.judge(true).ok, "achievable amended order " + str(i))
		_dab(b, order.ban, Vector2(0, 0.42))
		check("ban" in b.judge(true).missing, "forbidden decoration " + str(i))
		b.undo("pipe")
		if order.layers > 2:
			b.fills.reverse()
			if b.fills != order.fills:
				check("fills" in b.judge(true).missing, "sequence matters " + str(i))
	var samples = []
	for rate in [15, 30, 60, 120]:
		b.reset(0, false)
		b.begin("cream", Vector2(-0.75, 0))
		for i in range(1, rate + 1):
			b.move(Vector2(-0.75 + 1.5 * i / rate, 0))
		b.end()
		var stroke = b.strokes[0]
		if samples.is_empty():
			samples = stroke.points.duplicate()
		var same = samples.size() == stroke.points.size()
		for i in mini(samples.size(), stroke.points.size()):
			same = same and samples[i].distance_to(stroke.points[i]) < 0.0001
		check(same and is_equal_approx(stroke.width, Book.WIDTH.cream), "fixed width and spacing at " + str(rate) + " Hz")
	b.reset(0, true)
	check(not b.begin("cream", Vector2(1.2, 0)) and not b.begin("unknown", Vector2.ZERO), "reject outside and invalid tools")
	for phase in ["ice", "pipe"]:
		var cap = Book.ICE_STROKES if phase == "ice" else Book.PIPE_STROKES
		var tool = "ice" if phase == "ice" else "cream"
		for i in cap + 1:
			_dab(b, tool, Vector2.ZERO)
		check(b.strokes.size() == cap, "bounded " + phase + " history")
		var undos = 0
		for i in cap + 1:
			undos += int(b.undo(phase))
		check(undos == cap and b.strokes.is_empty() and b.coverage() == 0, "undo limit " + phase)
	b.reset(0, false)
	b.begin("cream", Vector2(0.8, 0))
	for i in range(1, 26):
		b.move(Vector2.from_angle(TAU * i / 36.0) * 0.8)
	b.end()
	check(b.judge(false).gap > 6 and "pattern" in b.judge(false).missing, "large gap in border")
	b.add_fill("honey")
	_dab(b, "ice", Vector2.ZERO)
	check(b.clear_layer("pipe") and b.strokes.size() == 1 and b.coverage() > 0 and b.fills == ["honey"],
		"redo one layer without disturbing frosting or filling")

func _key(code):
	for pressed in [true, false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = pressed
		g._input(e)

func _mouse(point):
	for pressed in [true, false]:
		var e = InputEventMouseButton.new()
		e.device = 0
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = point
		e.pressed = pressed
		g._input(e)

func _language():
	await frame()
	await photo("ticket")
	var english = "Strawberries on top, but none in the middle."
	if not await tap("listen"):
		return false
	if not check(not host.spoken.is_empty() and english in host.spoken.back(), "English order repeated through mock only"):
		return false
	var zh = g.language.chinese
	if not await tap("language"):
		return false
	await frame()
	check(m.zh == g.language.chinese and m.zh != zh, "live language toggle")
	if not await tap("listen"):
		return false
	check(english in host.spoken.back(), "English goal remains in translation")
	if not await tap("mute"):
		return false
	check(m.muted, "silent mode selected")
	var count = host.spoken.size()
	_key(KEY_R)
	check(host.spoken.size() == count, "muted replay stays silent")
	if not await tap("accept"):
		return false
	await frame()
	var wrong = ""
	for key in m.hot:
		if key.begins_with(PREFIX + "answer:") and key != PREFIX + "answer:honey":
			wrong = key.trim_prefix(PREFIX)
			break
	if not check(wrong != "", "wrong alternative available") or not await tap(wrong):
		return false
	check(m.phase == "confirm" and m.book.fills.is_empty(), "incorrect restatement cannot advance")
	g.back()
	await frame()
	return check(m.phase == "order" and not m.unlocked, "back to original ticket")

func exercise_gestures():
	await frame(3)
	var b = m.book
	var center = m.project(Vector2.ZERO)
	var p = m.project(Vector2(0.52, 0))
	var old = b.strokes.duplicate(true)
	touch(center, "down")
	touch(p, "move")
	touch(p, "cancel")
	check(not m.held and b.strokes == old, "cancel restores prior strokes")
	touch(center, "down")
	touch(p, "move")
	g.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	host._process(0.05)
	click(center)
	var vp = m.stage.viewport
	check(m.paused and vp.render_target_update_mode == SubViewport.UPDATE_DISABLED and b.strokes == old,
		"background cancels brush, blocks taps and pauses rendering")
	check(stored().extensions.coast_position == JSON.parse_string(JSON.stringify(original.extensions.coast_position)),
		"background preserves exterior pose and lens")
	g.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	touch(p, "up")
	check(not m.paused and not m.held and not b.active and vp.render_target_update_mode != SubViewport.UPDATE_DISABLED,
		"resume without continuing old input")
	touch(center, "down")
	touch(p, "move")
	touch(m.project(Vector2(1.3, 0)), "move")
	var finished = b.strokes.duplicate(true)
	touch(center, "move")
	touch(center, "up")
	check(finished.size() == old.size() + 1 and b.strokes == finished and not m.held and not b.active,
		"going outside ends stroke until next press")
	if not await tap("undo"):
		return false
	_mouse(center)
	check(b.strokes.size() == old.size() + 1, "mouse dab")
	_key(KEY_Z)
	check(b.strokes == old, "keyboard undo")
	var angle = m.angle
	touch(p, "down")
	touch(center, "down", 8)
	touch(center + Vector2(76, 0), "move", 8)
	var arc = b.strokes.back().points
	var expect = Vector2(0.52, 0).rotated(m.angle - angle)
	check(arc.size() >= 6 and arc.back().distance_to(expect) < 0.065
		and arc.all(func(q): return absf(q.length() - 0.52) < 0.01), "stationary nozzle traces wheel arc")
	var local = Vector2(0.26, 0.48)
	var end = m.project(local)
	touch(end, "move")
	touch(end, "up")
	touch(center + Vector2(76, 0), "up", 8)
	check(absf(angle_difference(m.angle, angle)) > 0.04, "second finger turns the wheel")
	check(b.strokes.size() == old.size() + 1 and b.strokes.back().points.back().distance_to(local) < 0.065
		and m.local(end).distance_to(local) < 0.005, "rotating platter preserves local landing")
	if not await tap("undo"):
		return false
	return check(b.strokes == old, "undo leaves the completed frosting")

func _geometry():
	var s = m.stage
	var shade = s.room.find_child("SoftShadow", true, false)
	check(shade != null and s.sun.shadow_enabled == (f.quality > 0), "contact shadow and quality tier")
	if shade != null:
		var bottom = (shade.transform * shade.get_aabb()).position.y
		check(bottom > 0 and bottom < 0.01, "shadow plane clear of worktop")
	var floor_y = (s.body.transform * s.body.get_aabb()).position.y
	check(absf(floor_y - 0.18) < 0.01, "sponge sits on turntable board")
	var touching = 0
	for mesh in s.piping.find_children("*", "MeshInstance3D", true, false):
		if not mesh.visible or mesh.mesh == null:
			continue
		var box = mesh.transform * mesh.get_aabb()
		if box.position.y >= s.top - 0.09 and box.position.y <= s.top + 0.02 and box.end.y > s.top:
			touching += 1
	check(touching > 0, "piping meets the icing without sinking through")

func _free_stress():
	if not await taps(["free", "fill:cocoa", "fill:lemon", "fill:berry", "next"]):
		return false
	if not check(m.mode == "free" and m.book.fills == ["cocoa", "lemon", "berry"], "four-layer free creation"):
		return false
	await frame()
	for i in 5:
		_key(KEY_SPACE)
	if not check(m.book.coverage() >= Book.COVER, "accessible spreading by keyboard"):
		return false
	if not await taps(["next", "tool:pink"]):
		return false
	await frame()
	var start = m.project(Vector2(-0.81, 0))
	touch(start, "down")
	var at_limit = []
	for i in 600:
		var p = m.project(Vector2(0.81 if i % 2 == 0 else -0.81, sin(i * 0.51) * 0.42))
		touch(p, "move")
		if i == 110:
			await frame(3)
			at_limit = usage("low-limit")
		if i % 20 == 0:
			await frame()
	touch(start, "up")
	await frame(3)
	var total = 0
	for stroke in m.book.strokes:
		if stroke.tool != "ice":
			total += stroke.points.size()
	var counts = usage("low-long")
	print("PATISSERIE_STRESS moves=600 points=", total, " cap=", Book.PIPE_POINTS)
	check(total == Book.PIPE_POINTS and counts[1] == at_limit[1] and counts[0] <= at_limit[0] + 2,
		"long drawing plateaus at the point budget")
	_geometry()
	await photo("low-limit")
	if not await taps(["reset", "reset"]):
		return false
	check(m.book.coverage() >= Book.COVER and m.book.strokes.all(func(s): return s.tool == "ice"),
		"redo piping only")
	if not await tap("tool:pink"):
		return false
	await frame()
	var diameters = []
	for i in 15:
		if not await tap("size"):
			return false
		click(m.project(Vector2.from_angle(TAU * i / 15.0) * 0.78))
		var size = m.book.strokes.back().width
		if size not in diameters:
			diameters.append(size)
	check(diameters.size() == 3 and m.book.strokes[-15].width == diameters.front(),
		"changing tip keeps each earlier rosette intact")
	for id in ["berry", "lemon", "mint"]:
		if not await tap("tool:" + id):
			return false
		await frame()
		for i in 3:
			var angle = TAU * (i + ["berry", "lemon", "mint"].find(id) / 3.0) / 3
			click(m.project(Vector2.from_angle(angle) * 0.44))
	await photo("low-free")
	if not await taps(["next", "submit", "whole", "spin"]):
		return false
	var angle = m.angle
	for i in 30:
		host.desk.step(0.05)
	check(m.spin > 0 and absf(angle_difference(m.angle, angle)) > 1, "turn completed cake")
	for i in 96:
		host.desk.step(0.05)
	check(is_zero_approx(m.spin) and absf(angle_difference(m.angle, angle)) < 0.01, "one full revolution")
	return await tap("home")

func _challenge():
	if not await tap("challenge"):
		return false
	for attempt in 3:
		var order = m.book.order
		if not await tap("answer:" + order.fills[0]):
			return false
		for id in order.fills:
			if not await tap("fill:" + id):
				return false
		if not await tap("next"):
			return false
		for i in 5:
			if not await tap("assist"):
				return false
		if not await taps(["next", "tool:cream"]):
			return false
		await frame()
		for i in m.book.targets().size():
			_key(KEY_SPACE)
		if not await tap("next"):
			return false
		if order.change != "" and not await taps(["agree", "next"]):
			return false
		if not check(m.phase == "cut" and "top" in m.result.missing, "missing garnish in cross-section"):
			return false
		var garnish = order.change if order.change != "" else order.top
		if not await taps(["fix:top", "tool:" + garnish, "assist", "next"]):
			return false
		if not check(m.result.ok, "repair directly from missing garnish " + str(m.result)):
			return false
		if attempt == 2:
			await photo("challenge")
		if not await tap("submit"):
			return false
		m.act(PREFIX + "submit")
		check(stored().extensions[Book.KEY].best == (300 if attempt == 2 else 0), "complete sets only")
		if not check(m.scores.size() == attempt + 1, "one score per challenge ticket"):
			return false
		if attempt < 2 and not await tap("continue"):
			return false
	return check(m.best > 0 and m.scores.size() == 3, "three-order challenge completed")

func _records():
	check(not g.s.extensions.has(Book.KEY) and g.sim.valid(g.s), "older save does not need the bakery key")
	check(Book.valid({}) and Book.valid({"intro":true,"best":300.0}), "empty and JSON scores accepted")
	for record in [null,[],false,{"best":20},{"intro":true},{"intro":0,"best":8},{"intro":false,"best":300},
			{"intro":true,"best":30,"cake":[]},{"intro":true,"best":-1},{"intro":true,"best":301},
			{"intro":true,"best":1.2},{"intro":true,"best":"300"},{"intro":true,"best":true}]:
		var bad = g.s.duplicate(true)
		bad.extensions[Book.KEY] = record
		check(not Book.valid(record) and not g.sim.valid(bad), "invalid bakery record " + str(record))

func automatic():
	_records()
	_recipes()
	if not await enter(1) or not await _language() or not await make_cake():
		return false
	_geometry()
	var first = stored().extensions.get(Book.KEY, {})
	check(first.size() == 2 and first.get("intro") == true and first.get("best") == 0, "first order saved on serving " + str(first))
	if not check(m.unlocked, "free and challenge modes unlocked") or not await leave():
		return false
	if not await enter(0) or not await _free_stress() or not await leave(true):
		return false
	if not await enter(2) or not await tap("language") or not await _challenge():
		return false
	return await leave()

func shutdown():
	if is_instance_valid(g) and original != null and failures == 0:
		g.sim.save()
		var saved = stored()
		var expected = original.duplicate(true)
		expected.extensions[Book.KEY] = {"intro":true, "best":300}
		check(saved == JSON.parse_string(JSON.stringify(expected)), "normal exit changes only bakery progress")
		await unload()
		if await boot():
			var street = saved.extensions.coast_position.street
			check(g.sim.source == "primary" and g.room < 0 and f.mode == "walk" and is_instance_valid(f.stage)
				and f.point.distance_to(Vector2(street[0], street[1])) < 0.02, "cold restart at valid bakery entrance")
			check(g.s.cash == saved.cash and g.s.bread == saved.bread and g.s.bad == saved.bad and g.s.book == saved.book,
				"inventory and study survive cold restart")
			if await shop() and await enter(1):
				check(m.unlocked and m.best == 300 and m.hot.has(PREFIX + "challenge"), "unlock, challenge and high score restored")
				if not await leave() or not await hit("site_more"):
					await super.shutdown()
					return
				await frame(3)
				check(g.visit_free() and g.venues.visit.active(), "bakery visit still active")
				var cash = g.s.cash
				var bread = g.s.bread
				g.activate("buy:1")
				check(g.s.bread == bread + 1 and g.s.cash == cash - 5, "old bread purchase on isolated slot")
	await super.shutdown()
