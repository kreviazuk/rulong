extends "res://tools/bay35/beacon/play.gd"

const Watch = preload("res://scripts/features/bay35/beacon/rules/watch.gd")
const Labels = preload("res://scripts/features/bay35/beacon/feedback/labels.tres")
const Position = preload("res://scripts/features/coast_position.gd")
const OUTPUT = "res://docs/screenshots/bay35/beacon/"
var baseline
var saved
var street
var views = {}
var shots = 0
var base_nodes
var calls = {}

func seed_story(life):
	# An occupied album and an unfinished Rowan story catch accidental resets
	# that checking only for absent extension keys would miss.
	life.s.extensions.dawn = {"stage": 3, "birds": 4, "choice": -1}
	life.s.extensions.camp = {"album": {"18-0": {"who": 20, "day": 1, "site": 18, "minute": 1200, "choice": 1}}}
	life.s.extensions.stars = {"entries": [{"who": 20, "day": 1, "id": 3}]}
	life.s.day = 2
	life.s.bad = ["0-0"]
	check(life.valid(life.s), "legacy solo fixture with camping, Rowan, English and star photo")

func stored():
	return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func pose():
	return [f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom, f.lens_state.duplicate(true),
		f.pending_position, f.stage.viewport, f.preview, f.stage.rain, f.stage.hours, g.sky.weather(g.s), g.page, g.room]

func footprint():
	return [g.find_children("*", "", true, false).size(), g.find_children("*", "SubViewport", true, false).size()]

func remember():
	g.sim.save()
	check(g.sim.saved and g.sim.valid(g.s), "valid baseline after arriving at lighthouse")
	baseline = g.s.duplicate(true)
	street = pose()
	saved = stored()
	views.clear()
	for v in g.find_children("*", "SubViewport", true, false):
		views[v] = v.render_target_update_mode
	base_nodes = footprint()
	print("BEACON baseline nodes/views=", base_nodes, " anchor=", saved.extensions[Position.KEY])

func unchanged(label):
	check(g.s.time == baseline.time and g.s.day == baseline.day and pose() == street, "clock, weather and street lens retained " + label)
	for field in ["stars", "camp", "dawn", Position.KEY]:
		check(g.s.extensions[field] == baseline.extensions[field], field + " unchanged " + label)
	check(g.s == baseline and stored() == saved and g.sim.valid(g.s), "entire live life and saved state unchanged " + label)

func snap(label):
	if not visual:
		return
	await frames(3)
	var folder = OUTPUT + "%dx%d/" % [root.size.x, root.size.y]
	var filename = label + ("-zh" if g.language.chinese else "-en") + ".jpg"
	var image = root.get_texture().get_image()
	var ok = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if check(ok == OK and image and image.get_size() == root.size and image.save_jpg(folder + filename, .95) == OK, "saved " + filename):
		shots += 1
	if not a:
		return
	var view = a.view
	var visible = view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var shadow = view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	check(view.own_world_3d and is_instance_valid(view.get_camera_3d()) and view.get_camera_3d().transform.is_finite()
		and visible > 0, "rendered geometry and finite camera " + filename)
	print("BEACON shot ", filename, " q=", a.quality, " view=", view.size, " visible=", visible, " shadow=", shadow,
		" frame=", draws, " primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" nodes/views=", footprint())

func rules():
	var watch = Watch.new()
	watch.reset(1)
	var s = watch.s
	check(s.blocked and not watch.press() and not watch.confirm(), "no signing or keying before identification")
	watch.adjust(-.5, 0)
	check(s.bearing == 359.5 and s.blocked, "west of north")
	watch.adjust(1.0, 0)
	check(s.bearing == .5 and s.blocked, "east of north")
	watch.adjust(5, 0)
	check(not s.blocked, "just outside the reef")
	watch.adjust(-10.8, 0)
	check(s.blocked, "inside the other edge of the shadow")
	var before = s.duplicate(true)
	watch.step(NAN)
	watch.adjust(INF, NAN)
	check(s == before, "invalid inputs ignored")
	var fog = s.fog
	watch.step(7.0)
	check(absf(s.fog - fog) > .2, "intermittent fog")
	check(not watch.select(0) and s.phase == "find" and s.errors == 1, "wrong boat")
	check(watch.select(1) and s.notice == "reef", "correct boat still blocked")
	var boat = s.boats[1]
	watch.adjust(boat.bearing - s.bearing, 0.0)
	watch.step(1.5)
	check(s.hold == 0.0 and not watch.press(), "no dwell on bad focus")
	watch.adjust(0.0, boat.distance - s.focus)
	watch.step(1.35)
	check(watch.press() and not watch.press(), "one owner of signal")
	watch.step(.1)
	watch.cancel()
	check(not watch.release_signal() and s.errors == 1 and not s.pressed, "cancellation has no penalty")
	watch.adjust(45, 0)
	watch.step(3.3)
	check(s.phase == "find" and s.lost == 1 and s.selected == -1 and not watch.press(), "drift loses contact")
	check(watch.select(1), "reacquire")
	watch.adjust(boat.bearing - s.bearing, 0)
	watch.step(1.4)
	for duration in [1.5, 1.5]:
		watch.press()
		watch.step(duration)
		watch.release_signal()
	check(s.errors == 2 and s.sent == 0 and s.phase == "signal", "wrong second beat clears first")
	for duration in [1.5, .6, 1.5]:
		watch.press()
		watch.step(duration)
		check(watch.release_signal(), "accepted custom beat")
	check(s.phase == "return" and not watch.confirm(), "cannot sign off at sea")
	watch.step(7.1)
	check(watch.confirm() and not watch.confirm() and s.proof.size() == 1 and s.proof[0].lost == 1, "one signed log, even if confirmed twice")
	watch.reset(2)
	s = watch.s
	var order = s.boats[0].bearing - s.boats[1].bearing
	watch.step(19.0)
	check(order * (s.boats[0].bearing - s.boats[1].bearing) < 0 and s.boats[0].distance != s.boats[1].distance, "boats pass at different ranges")

func localization():
	var missing = ""
	var lines = []
	for key_name in Labels.calls:
		var value = Labels.calls[key_name]
		for line in (value if value is Array else [value]):
			lines.append(line)
			check(not line.is_empty() and Labels.zh.has(line) and not Labels.zh[line].is_empty(), "bilingual order " + line)
	for en in Labels.zh:
		for ch in en + Labels.zh[en]:
			if not g.FONT.has_char(ch.unicode_at(0)) and not missing.contains(ch):
				missing += ch
	check(lines.size() >= 10, "at least ten illustrated English orders")
	print("BEACON messages=", lines.size(), " labels=", Labels.zh.size(), " missing font characters=", missing)

func focus(what):
	g._notification(what)
	host.focus_event(what)

func signal_checks():
	if not await hit("steady") or not check(a.steady, "steady light option on"):
		return false
	var p = center("signal")
	if not p.is_finite():
		return false
	var mistakes = a.s.errors
	touch(7, p, true)
	advance(.6)
	touch(3, p, true)
	touch(3, p, false)
	check(a.s.pressed and a.s.errors == mistakes, "second finger cannot finish a signal")
	touch(7, p, false, true)
	check(not a.s.pressed and a.s.sent == 0 and a.s.errors == mistakes, "touch cancellation")
	key(KEY_SPACE, true)
	advance(.45)
	check(a.s.pressed, "space holds the key")
	focus(Node.NOTIFICATION_APPLICATION_PAUSED)
	focus(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var frozen = a.s.duplicate(true)
	focus(Node.NOTIFICATION_APPLICATION_RESUMED)
	advance(1.1)
	key(KEY_SPACE, false)
	check(a.paused and not a.s.pressed and a.s == frozen and a.view.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"background and focus loss independently freeze the watch")
	unchanged("background")
	focus(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames()
	check(not a.paused and a.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "focus returned")
	press(KEY_ESCAPE)
	advance(1.5)
	await frames()
	check(a.mode == "pause" and a.s == frozen, "manual pause via Back")
	if not await hit("resume"):
		return false
	return check(a.mode == "watch" and a.steady and a.s == frozen, "resumed in steady mode without a phantom release")

func mouse(id):
	var p = center(id)
	if not p.is_finite():
		return false
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.pressed = down
		root.push_input(event, true)
	await frames()
	return true

func replay(n):
	var proof = a.s.duplicate(true)
	var completed = a.completed.duplicate()
	if not await hit("replay") or not check(a.mode == "replay" and a.camera_mode == "sea", "replay on sea camera"):
		return false
	var duration = a.review.duration
	check(absf(duration - (14.0 if n == 2 else 7.0)) < .2, "recorded arrival length")
	advance(2.4)
	check(a.review.elapsed > 2.0 and a.review.frame().phase == "return", "replay cursor samples original voyage")
	if n == 1:
		await snap("replay")
		if not await hit("log"):
			return false
	else:
		advance(duration)
		await frames()
	return check(a.mode == "log" and a.s == proof and a.completed == completed, "replay cannot double count")

func tour(quality, n):
	# Only the activity reads the temporary quality choice. Keep the existing
	# street and its camera alive through this entire test, including re-entry.
	var prior = f.quality
	f.quality = quality
	var entered = await enter()
	f.quality = prior
	if not entered:
		return false
	for v in views:
		check(v.render_target_update_mode == SubViewport.UPDATE_DISABLED, "street and reflections frozen")
	check(a.quality == quality and a.simulated and a.view.own_world_3d and footprint()[1] == base_nodes[1] + 1, "one night viewport")
	if g.language.chinese != (n == 1):
		if not await mouse("language"):
			return false
	check(a.zh == (n == 1) and g.language.chinese == a.zh, "actual language toggle")
	if n == 1:
		await snap("desk")
	if not await shift(n):
		return false
	print("BEACON mounted q=", quality, " nodes/views=", footprint(), " view=", a.view.size)
	if n == 0:
		if not await hit("mute"):
			return false
		var old = host.heard.size()
		if not await hit("repeat"):
			return false
		check(a.muted and old == host.heard.size(), "repeat remains captioned but silent")
	if not await guide_ship(n):
		return false
	if n == 2 and not await guide_ship(3):
		return false
	if not await replay(n):
		return false
	unchanged("log")
	var old_view = a.view
	var old_game = a
	if not await hit("desk") or not await hit("exit"):
		return false
	old_game.release()
	await frames(3)
	check(not a and not is_instance_valid(old_view) and not old_game.view and host.available(), "released twice; island action restored")
	check(g.is_processing_input() and g.is_processing() and f.mode == "walk", "control returned")
	print("BEACON released q=", quality, " nodes/views=", footprint(), " baseline=", base_nodes)
	check(footprint() == base_nodes, "all nodes and viewports reclaimed")
	for v in views:
		check(v.render_target_update_mode == views[v], "street rendering restored")
	unchanged("exit")
	return true

func run():
	if not prepare():
		return
	rules()
	if not await launch(true):
		quit(1)
		return
	localization()
	remember()
	await snap("island")
	var p = center(Host.OPEN)
	touch(2, p, true)
	touch(2, p, false, true)
	check(not host.menu and not a, "canceled door tap")
	for pair in [[2, 1], [0, 0], [1, 2]]:
		if not check(await tour(pair[0], pair[1]) == true, "completed quality " + str(pair[0])):
			break
	if not failures:
		for line in host.heard:
			calls[line] = true
		check(calls.size() >= 10 and Labels.calls["find"][1] in calls and Labels.calls["signal"][1] in calls, "English radio in both languages")
		press(KEY_ENTER)
		press(KEY_ENTER)
		await frames(3)
		if check(a and a.mode == "desk", "enter via keyboard"):
			press(KEY_2)
			await frames()
			press(KEY_ENTER)
			advance(.5)
			check(a.mode == "watch" and a.s.proof.is_empty(), "skip the climb and start a fresh session")
			focus(Node.NOTIFICATION_APPLICATION_PAUSED)
			unchanged("suspended mid-watch")
			await unload()
			if not await launch(true, false):
				quit(1)
				return
			print("BEACON cold restart source=", g.sim.source, " mode=", f.mode, " point=", f.point)
			check(g.sim.source == "primary", "cold restart reads the primary slot")
			check(f.mode == "walk" and g.page == f.PAGE, "cold restart on the walking map")
			check(not a and not host.menu, "cold restart outside the tower")
			# Compare the disk representation on both sides. JSON numbers in the
			# saved album are floats, but the pre-save fixture uses integers.
			var restored = JSON.parse_string(JSON.stringify(g.s))
			for field in ["stars", "camp", "dawn", Position.KEY]:
				check(restored.extensions.get(field) == saved.extensions[field], "cold restart retained " + field)
			check(restored.bad == saved.bad and restored.book == saved.book, "cold restart retained English progress")
			check(f.point.is_equal_approx(street[0]) and is_equal_approx(f.heading, street[1]) and is_equal_approx(f.stage.orbit, street[2])
				and is_equal_approx(f.stage.elevation, street[3]) and is_equal_approx(f.stage.zoom, street[4]), "original camera and street position restored")
			key(KEY_W, true)
			await frames(6)
			key(KEY_W, false)
			check(f.point.distance_to(street[0]) > .001, "original walking input works after cold restart")
	if visual:
		check(shots >= 10, "evidence for both languages and three qualities")
	await finish("Beacon tests")
