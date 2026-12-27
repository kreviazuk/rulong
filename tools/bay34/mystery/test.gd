extends "play.gd"

const OUT = "res://docs/screenshots/bay34/mystery/"
var folder = ""
var seen = {}

func run():
	extra = true
	visual = "--visual" in args
	if visual:
		folder = OUT+"%dx%d/" % [root.size.x, root.size.y]
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
			quit(2)
			return
	await start(false)

func frame():
	await super.frame()
	if m.page.is_empty():return
	var key = str([g.view, m.page, m.ui.hot.keys(), g.language.chinese])
	if seen.has(key):return
	seen[key] = true
	var boxes = []
	for action in m.ui.hot:
		var r = m.ui.hot[action]
		check(r.has_area() and Rect2(Vector2.ZERO, g.view).encloses(r) and not boxes.any(func(other):return other.intersects(r)), "distinct touch area "+action)
		boxes.append(r)

func shot(label):
	if not visual:return
	for i in 3:await frame()
	var image = root.get_texture().get_image()
	var locale = "zh" if g.language.chinese else "en"
	var path = folder + "%s-%s.jpg" % [label, locale]
	var draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var street = f.stage.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("FRAME ", label, " ", locale, " quality=", f.quality, " size=", image.get_size(), " total_draws=", draws, " street_draws=", street, " mystery=", m.art.stats())
	check(draws > 0 and image.get_size() == root.size and image.save_jpg(path, .93) == OK, "render "+label)

func old_tap(op, n):
	await frame()
	var lights = g.venues.lights
	for entry in lights.desk.game.hot:
		if entry[1] == op and entry[2] == n:
			tap(entry[0].get_center()+lights.origin(g)+Vector2(0, 50))
			return true
	return check(false, "legacy clue "+op)

func negative_cases():
	var d = {}
	var today = g.s.day
	check(Book.valid({}, g.s) and not Book.valid({"2":Book.EMPTY}, g.s), "missing key and unknown case")
	for i in 2:
		var file = Book.CASES[i]
		d = Book.change(d, i, "accept", -1, today)
		for op in ["sort", "circle", "solve", "send", "read"]:
			check(Book.change(d, i, op, 0, today) == null, "no shortcuts to "+op)
		for event in [["talk",1],["item",1],["item",3],["talk",0],["item",2],["item",0],["sort",file.order],["circle",file.conflict],["solve",file.solution],["send",1-i]]:
			d = Book.change(d, i, event[0], event[1], today)
			if not check(d != null and Book.valid(JSON.parse_string(JSON.stringify(d)), {"day":today}), "valid JSON transaction "+event[0]):return false
		check(Book.change(d, i, "read", -1, today) == null and Book.change(d, i, "send", i, today) == null, "no early reply or double send")
		d = Book.change(d, i, "read", -1, today+1)
		check(Book.record(d, i).ending == 2-i and Book.change(d, i, "read", -1, today+1) == null, "alternate letter read only once")
		today += 1
	for invalid in [{"bits":64}, {"day":today+1}, {"ending":3}, {"circled":false}, {"review":2}, {"active":true}, {"bits":3.4}]:
		var bad = d.duplicate(true)
		bad["0"].merge(invalid, true)
		check(not Book.valid(bad, {"day":today}), "reject impossible case "+str(invalid))
	return true

func refuse_corrupt_slot():
	# Life itself must block a corrupt file, even when the player tries to save.
	var scratch = slot + ".broken"
	var file = FileAccess.open(scratch, FileAccess.WRITE)
	if not check(file != null, "isolated damaged copy"):return false
	var damaged = g.s.duplicate(true)
	damaged.extensions.lights[Book.KEY] = {"0":{"bits":64}}
	var raw = JSON.stringify({"version":1,"state":damaged})
	file.store_string(raw)
	file.close()
	var corrupt = g.Life.new(true, scratch, true)
	corrupt.save()
	var refused = corrupt.source == "blocked" and FileAccess.get_file_as_string(scratch) == raw
	return check(refused and m.data.is_empty(), "bad extension never overwritten")

func before_cases():
	if not negative_cases() or not refuse_corrupt_slot():return false
	await shot("office")
	# Establish progress through both original panels, without writing a fixture.
	for i in 2:
		if not await old_tap("case", i) or not await old_tap("clue", i):return false
		check(g.s.extensions.lights.cases[str(i)].bits == 1 << i, "legacy case playable")
		if not await click(L+"back"):return false
	var initial = f.point
	if not await click(Host.ENTRY):return false
	await shot("desk")
	if not await buttons([M+"case:0", M+"accept", M+"back", M+"case:1", M+"accept", M+"back", M+"case:0"]):return false
	check(m.art.stats().sites == 6 and m.record().active, "two cases can overlap")
	await shot("route")
	if not await click(M+"go:4"):return false
	check(m.page == "" and f.guide.destination == 4 and f.point == initial and not f.guide.enter_on_arrival, "original guide started without jumping")
	check(m.nearby(g, f).is_empty() and not m.activate(g, f, M+"site:4") and not m.open(g, f, {}), "guide retains ownership")
	if not await click(C+"stop"):return false
	check(f.guide.destination == -1 and f.point.distance_to(initial) < 1. and m.record().bits == 0, "cancel navigation without a clue")
	if not await buttons([C+"menu", C+"settings", C+"level:0", C+"back"]):return false
	await frame()
	check(f.quality == 0 and f.stage.reflection == null and m.art.stats().sites == 6, "low preset rebuild keeps both cases")
	return await buttons(OFFICE)

func exercise_priority():
	var old_time = g.s.time
	var date = g.s.extensions.get("first_date")
	g.s.time = 990
	g.s.extensions.first_date = {"active":{"who":3,"step":"booked","day":g.s.day}}
	check(m.nearby(g, f).is_empty() and not m.open(g, f, {}), "yield to scheduled date")
	if date == null:g.s.extensions.erase("first_date")
	else:g.s.extensions.first_date = date
	g.s.time = old_time
	var visits = g.venues.social33.visitors
	var panel = visits.panel
	visits.panel = "notice"
	check(m.nearby(g, f).is_empty() and not m.open(g, f, {}), "yield to visitor notice")
	visits.panel = panel
	check(not m.activate(g, f, M+"site:12"), "a candidate from another block has no effect")

func site_checks(id):
	if id == 4:
		exercise_priority()
		var lens = [f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom]
		var previous = f.stage.viewport.render_target_update_mode
		if not await buttons([M+"site:4", M+"back"]):return false
		check([f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom] == lens and f.stage.viewport.render_target_update_mode == previous, "restore street pose and lens")
		var old = f.stage.get_instance_id()
		if not await buttons([M+"site:4", M+"door"]):return false
		await frame()
		check(g.room == 4 and not f.active and m.art.stats().sites == 0, "legacy bakery doorway still enters the venue")
		if not await click("leave"):return false
		await frame()
		check(f.stage.get_instance_id() != old and m.art.stats().sites == 6, "restored props after leaving the bakery")
		m.attach(g, f)
		m.attach(g, f)
		check(f.stage.find_children("MysterySites*", "Node3D", false, false).size() == 1, "one temporary street attachment")
		await shot("bakery-low")
	elif id == 24:
		if not await buttons([C+"menu", C+"settings", C+"level:2", C+"back"]):return false
		await frame()
		check(f.quality == 2 and m.art.stats().sites == 3, "high preset keeps case two")
		await shot("arcade-high")
	elif id == 11:
		await shot("diner-low")
	elif id == 14:
		await shot("station-high")
	return true

func item_checks(turn):
	if m.case_id == 0 and m.which == 3:return await interruption()
	if m.which != 0:return true
	var center = turn.get_center()
	var prev = m.data.duplicate(true)
	var actor = f.point
	point(center, true)
	move(center+Vector2(turn.size.x*.5, 0))
	point(center, false, false, true)
	check(not m.turned() and m.data == prev, "cancel returns object to initial pose")
	point(center, true)
	var close = target(M+"close").get_center()
	point(close, true, false, false, 4)
	point(close, false, false, false, 4)
	check(m.page == "item", "second finger cannot close a held object")
	h.focus_out(Node.NOTIFICATION_APPLICATION_PAUSED)
	h.focus_out(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	h.focus_in(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._process(.2)
	check(m.art.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and f.point == actor and not h.paused.is_empty(), "background freezes the lens and street")
	h.focus_in(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	point(close, false)
	check(m.page == "item" and m.data == prev, "resume discards interrupted touch")
	var zh = g.language.chinese
	var event = InputEventKey.new()
	event.keycode = KEY_L
	event.pressed = true
	h._input(event)
	check(g.language.chinese != zh, "keyboard uses global language switch")
	await shot("front-"+str(m.case_id))
	if not await buttons([M+"hint", M+"hint"]):return false
	check(m.hint == 2 and m.data == prev, "tiered hint costs no progress")
	return true

func interruption():
	if not check(m.record().bits == 1, "interrupt after filing the basket"):return false
	var saved = m.data.duplicate(true)
	var n = get_node_count()
	var views = g.find_children("*", "SubViewport", true, false).size()
	var stats = m.art.stats()
	m.release()
	await process_frame
	var after = g.find_children("*", "SubViewport", true, false).size()
	print("RELEASE tree_nodes=", n, " -> ", get_node_count(), " subviews=", views, " -> ", after, " mystery=", stats, " -> ", m.art.stats())
	check(stats.viewports == 1 and after == views-1 and m.art.stats().nodes == 0 and f.stage.find_children("MysterySites*", "", false, false).is_empty(), "release removes all clues and lens")
	h.mount(Service.new())
	m = h.m
	if not check(same_json(m.data, saved) and not m.restore(g, {"0":{}}) and same_json(m.data, saved), "resume valid JSON only"):return false
	if not await buttons([M+"site:4", M+"file", M+"pause"]):return false
	check(not m.record().active and m.art.stats().sites == 3, "pause one investigation independently")
	if not await buttons([M+"case:0", M+"accept", M+"go:4", M+"item:3"]):return false
	await frame()
	return check(m.page == "item" and m.art.stats().sites == 6 and same_json(m.data, saved), "resume at same doorstep")

func after_sleep():
	var data = m.data.duplicate(true)
	var day = g.s.day
	check(m.art.stats().sites == (3 if day == 2 else 0), "closed scenes cleared")
	h.shutdown()
	for i in 4:await process_frame
	boot()
	await frame()
	check(g.s.day == day and not g.sim.fallback and same_json(m.data, data) and same_json(old_cases, g.s.extensions.lights.cases), "cold reload after real overnight")
	if day == 2:
		check(Book.record(m.data, 1).active and m.art.stats().sites == 3, "other investigation active across midnight")
	return true
