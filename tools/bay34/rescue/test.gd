extends "res://tools/bay34/rescue/play.gd"

const Passport = preload("res://scripts/features/quay/passport.gd")
const Ledger = preload("res://scripts/features/bay32/yacht/logbook.gd")
const Voyage = preload("res://scripts/features/bay34/rescue/rules/voyage.gd")
const Labels = preload("res://scripts/features/bay34/rescue/feedback/labels.tres")
const DISPATCH = [
	"Mayday! Northeast of port. Red boat, two lights.",
	"We need a tow northwest of port. Blue boat, three lights.",
	"We're adrift due north of port. Yellow boat, one light."
]
var heard = []
var stops = 0
var folder
var slot
var saved
var original
var door
var dock
var baseline
var shots = 0

func automatic():
	return true

func record_radio(line):
	heard.append(line)

func stop_radio():
	stops += 1

func pose():
	return [f.point, f.heading, f.stage.orbit, f.stage.elevation, f.stage.zoom, g.pos, g.room, f.stage.viewport]

func footprint():
	return [g.find_children("*", "", true, false).size(), g.find_children("*", "SubViewport", true, false).size()]

func photo(label):
	if label.ends_with("-tow") or label.ends_with("-approach"):
		var state = game.s
		var camera = game.view.get_camera_3d()
		for p in [state.pos, state.boats[state.target].pos]:
			var point = Vector3(p.x, .9, p.y)
			check(camera != null and not camera.is_position_behind(point)
					and Rect2(Vector2.ZERO, game.view.size).has_point(camera.unproject_position(point)),
					"both boats in frame " + label)
	if not visual:
		return
	if label not in ["harbor", "desk", "radio", "snapped", "day-approach", "day-tow", "mist-approach", "mist-home",
			"night-approach", "night-tow", "night-home", "night-review"]:
		return
	if label.begins_with("night-") and f.quality == 0:
		if label != "night-approach":
			return
		label += "-low"
	for i in 3:
		await redraw()
	var output = "res://docs/screenshots/bay34/rescue/%dx%d/" % [root.size.x, root.size.y]
	var ok = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var image = root.get_texture().get_image()
	var name = label + ("-zh" if g.language.chinese else "-en") + ".jpg"
	if check(ok == OK and image and image.get_size() == root.size and image.save_jpg(output + name, .95) == OK, name):
		shots += 1
	if not game:
		return
	var view = game.view
	var visible = view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var shadow = view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	check(view.own_world_3d and view.get_camera_3d() and view.get_camera_3d().transform.is_finite()
			and visible > 0, "active camera and visible geometry " + name)
	print("SHOT ", name, " quality=", f.quality, " field=", view.size, " visible=", visible, " shadow=", shadow,
		" frame=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" nodes/views=", footprint())

func key(code, down, shift = false, echo = false):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	e.shift_pressed = shift
	e.echo = echo
	g._input(e)

func glyphs():
	var characters = {}
	var missing = ""
	var empty = []
	for en in Labels.zh:
		var zh = Labels.zh[en]
		if en.strip_edges().is_empty() or zh.strip_edges().is_empty():
			empty.append(en)
		for c in en + zh:
			if not characters.has(c):
				characters[c] = true
				if not g.FONT.has_char(c.unicode_at(0)):
					missing += c
	print("RESCUE labels=", Labels.zh.size(), " unique characters=", characters.size(), " missing=", missing.length())
	check(not Labels.zh.is_empty() and empty.is_empty(), "bilingual labels " + str(empty))
	check(missing.is_empty(), "English and Chinese font coverage " + missing)

func mouse(point, device = 0):
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.device = device
		e.position = point
		e.pressed = down
		g._input(e)

func seed_life():
	g.s.cash = 1200
	g.sim.extension_state("pastimes").merge({"casts":4, "landed":2, "fish":{"1":35}}, true)
	g.sim.extension_state("dive").merge({"dates":[1,1,0,0,0,0,0,0,0], "compass":0}, true)
	g.sim.extension_state("lights").quay = {"dash":{"best":4321, "plays":3}}
	folder = DirAccess.create_temp("maple-rescue")
	if not check(folder != null, "unique disposable slot"):
		return false
	slot = folder.get_current_dir().path_join("life.json")
	g.sim.path = slot
	g.sim.local = true
	g.sim.save()
	return check(g.sim.saved and g.sim.valid(g.s) and not g.s.extensions.lights.has(Ledger.KEY), "legacy solo without yacht")

func snapshot():
	original = g.s.duplicate(true)
	saved = FileAccess.get_file_as_bytes(slot)
	check(not saved.is_empty() and g.sim.valid(JSON.parse_string(JSON.stringify(original))), "valid legacy JSON")

func unchanged():
	var disk = g.Life.new(true, slot)
	check(disk.source == "primary" and FileAccess.get_file_as_bytes(slot) == saved and g.s == original
			and JSON.parse_string(JSON.stringify(disk.s)) == JSON.parse_string(JSON.stringify(original)), "whole slot unchanged")
	check(Passport.station(g.s, 27) == Passport.station(original, 27)
			and g.s.extensions.lights.get(Ledger.KEY) == original.extensions.lights.get(Ledger.KEY)
			and g.s.cash == original.cash, "Dash record, yacht, cash and passport intact")

# Isolate edge geometries; the live rescue routes below never edit state.
func line_rules():
	for n in 3:
		var v = Voyage.new()
		v.reset(n)
		var s = v.s
		var boat = s.boats[radio_target(s)]
		var start = s.duplicate(true)
		for dt in [-1., NAN, INF]:
			v.step(dt, 1., 1.)
		check(s == start and not v.hook(), "invalid frame and remote hook ignored")
		s.pos = boat.pos + Vector2.DOWN * 6.
		s.yaw = deg_to_rad(56.)
		check(not v.hook() and s.reason == "angle", "outside approach cone")
		s.yaw = deg_to_rad(54.)
		s.speed = 3.51
		check(not v.hook() and s.reason == "fast", "too fast inside cone")
		s.speed = 3.49
		check(v.hook() and not v.hook() and s.reason == "slack", "one line inside cone")
		check(v.detach() and not v.detach() and s.breaks == 0, "duplicate release ignored")
		v.reset(n)
		var other = Voyage.new()
		other.reset(n)
		for i in 90:
			v.step(STEP, .2, .7)
			other.step(STEP * .5, .2, .7)
			other.step(STEP * .5, .2, .7)
		check(v.s == other.s and v.s.speed > 5., "same voyage at 30 and 60 Hz")
		var speed = v.s.speed
		v.step(STEP, 0., 0.)
		check(v.s.speed > 0. and v.s.speed <= speed and v.s.pos != other.s.pos, "coasting after release")

# Exercise the old activity, including its actual finish callback and save,
# before measuring the independent, read-only rescue activity.
func race():
	check(not berth.available(g), "no rescue on street")
	if not await tap(STATION) or not check(at_dash(), "station 27 original race"):
		return false
	var hall = lights.desk.game
	var point = berth.offer_rect(g).get_center()
	check(g.get_hit(point) == lights.C + Berth.ACTION, "visible pre-race rescue offer")
	touch(2, point, true)
	touch(2, point, false, true)
	touch(2, point, false)
	if not check(berth.available(g) and not game and g.tap_id < 0 and lights.finger < 0, "canceled offer did not board"):
		return false
	press(lights.origin(g) + Vector2(500, 432))
	if not check(hall.game.race.racing and not berth.available(g), "cannot board mid-race"):
		return false
	for i in 1150:
		g._process(.05)
		if hall.mode == "result":
			break
	await redraw()
	var stats = Passport.station(g.s, 27)
	check(hall.mode == "result" and hall.recorded and stats.plays == 4 and stats.stamps == 1
			and stats.best == maxi(4321, hall.points) and not berth.available(g), "one genuine score, previous best kept")
	press(lights.origin(g) + Vector2(0, 50) + hall.LEAVE.get_center())
	await redraw()
	return check(g.page == f.PAGE and pose() == door, "old race returned to door")

func yacht_button(id):
	var yacht = lights.desk.game
	if not check(yacht.hot.has(id), "yacht " + id):
		return false
	press(lights.origin(g) + yacht.hot[id].get_center())
	await redraw()
	return true

func purchase():
	if not await tap(lights.C + "yacht") or not await yacht_button("buy"):
		return false
	var yacht = lights.desk.game
	g.sim.path = slot.path_join("missing.json")
	if not await yacht_button("confirm"):
		return false
	check(not g.sim.saved and not yacht.book.data.owned and not berth.available(g), "purchase failure rolls back")
	unchanged()
	g.sim.path = slot
	if not await yacht_button("confirm"):
		return false
	var disk = g.Life.new(true, slot)
	check(g.sim.saved and disk.s.cash == original.cash - Ledger.PRICE and disk.s.extensions.lights[Ledger.KEY].owned
			and not yacht.book.purchase(), "real yacht purchase exactly once")
	g.back()
	await redraw()
	return check(g.page == f.PAGE and pose() == door and not lights.opened, "returned from yacht")

func controls():
	var launch = button("launch")
	touch(1, launch, true)
	touch(1, launch, false, true)
	touch(1, launch, false)
	mouse(launch, -1)
	check(game.mode == "desk", "canceled tap and synthetic mouse ignored")
	var language = g.language.chinese
	mouse(button("language"))
	await redraw()
	check(g.language.chinese != language, "language by real mouse")
	var dispatches = game.radio_count
	key(KEY_ENTER, true, false, true)
	check(game.mode == "desk" and game.radio_count == dispatches, "held Enter cannot accept a new call")
	key(KEY_ENTER, true)
	for i in 3:
		key(KEY_ENTER, true, false, true)
	key(KEY_ENTER, false)
	g._process(STEP)
	await redraw()
	check(game.radio_count == dispatches + 1, "one dispatch on repeated Enter")
	check(heard == [DISPATCH[0]], "English call on launch in Chinese UI")
	check(game.mode == "sail" and not game.buttons.has("hook"), "hook hidden offshore")
	var hint = game.hint
	var count = game.radio_count
	for i in 2:
		key(KEY_R, true)
		key(KEY_R, false)
	if not await hit("radio") or not await hit("hint"):
		return false
	check(game.hint != hint and game.radio_count == count + 3, "replay and translation")
	check(heard == [DISPATCH[0], DISPATCH[0], DISPATCH[0], DISPATCH[0]], "R and Replay repeat the same English message")
	if not grab():
		return false
	drive(-1., 1.)
	check(game.steer < -.95 and game.throttle > .95, "independent wheel and throttle")
	for i in 93:
		drive(.12, .8)
	check(game.s.speed > 3. and game.hint and game.radio_time > 0. and game.radio_time < 2., "second radio phrase underway")
	await photo("radio")
	drive(-1., 1.)
	touch(9, lever, false, true)
	drag(9, lever + Vector2.UP * 52.)
	check(game.steer < -.95 and game.throttle == 0., "cancel only one finger and ignore late drag")
	release_controls()
	key(KEY_D, true)
	key(KEY_W, true, true)
	check(game.steer > .95 and absf(game.throttle - .6) < .05, "keyboard tow speed")
	# Deliver both notifications synchronously. Restore the visual runner's
	# normal handling of incidental OS focus changes before yielding a frame.
	var automated = berth._automated
	berth._automated = false
	var before_stop = stops
	g.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(stops == before_stop + 1, "radio cut on loss of focus")
	check(game.paused and game.steer == 0. and game.throttle == 0., "focus loss cancels both keys")
	g.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	var frozen = game.s.duplicate(true)
	for i in 20:
		g._process(STEP)
	check(game.paused and game.steer == 0. and game.throttle == 0. and game.s == frozen
			and game.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "background stops water, clock and keys")
	g.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	g._process(STEP)
	check(game.paused and game.s == frozen and game.view.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"background cleared but focus still absent")
	g.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	berth._automated = automated
	key(KEY_D, false)
	key(KEY_W, false)
	g._process(STEP)
	await redraw()
	check(not game.paused and game.mode == "sail" and game.s.time > frozen.time, "foreground resumes")
	# Some platforms only deliver an application pause, without a focus event.
	key(KEY_R, true)
	key(KEY_R, false)
	before_stop = stops
	g.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	check(game.paused and stops == before_stop + 1 and game.radio_time == 0., "background stops radio independently")
	g.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	key(KEY_ESCAPE, true, false, true)
	check(game.mode == "pause" and g.page == lights.PAGE, "platform back pauses and Escape echo is inert")
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	check(game.mode == "sail", "Escape returns to the voyage")
	await redraw()
	if not await hit("pause"):
		return false
	frozen = game.s.duplicate(true)
	g._process(STEP)
	check(game.s == frozen and game.mode == "pause", "menu pauses physics")
	if not await hit("retry"):
		return false
	return check(game.mode == "sail" and game.s.time < .2 and not game.s.towing and game.s.misses == 0, "clean retry")

func mount_check(q):
	# A fresh activity reads the live quality; the old street need not rebuild.
	f.quality = q
	baseline = footprint()
	dock = lights.desk.game.game.scene
	if not await enter():
		return false
	var active = footprint()
	print("MOUNT q=", q, " nodes/views ", baseline, " -> ", active)
	check(dock.view.render_target_update_mode == SubViewport.UPDATE_DISABLED
		and f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED
		and active[1] == baseline[1] + 1, "only the rescue viewport renders")
	return true

func unmount_check():
	var view = game.view
	var camera = view.get_camera_3d()
	if not await leave():
		return false
	await redraw()
	var remaining = footprint()
	print("EXIT nodes/views ", remaining)
	check(not is_instance_valid(view) and not is_instance_valid(camera) and remaining == baseline, "release all nodes and views")
	check(lights.desk.game.game.scene == dock and pose() == door and not lights.desk.game.game.race.racing
			and g.held.is_empty() and g.tap_id < 0 and lights.finger < 0, "same dock, street camera and inputs")
	unchanged()
	return true

func journey():
	berth.speaker = record_radio
	berth.stop_speaker = stop_radio
	glyphs()
	line_rules()
	door = pose()
	if not seed_life() or not await race() or not await tap(STATION):
		return false
	snapshot()
	await photo("harbor")
	if not await mount_check(2):
		return false
	await photo("desk")
	if not await controls() or not await voyage(true) or not await unmount_check():
		return false
	print("RESCUE day checked without yacht")
	if not await purchase() or not await tap(STATION):
		return false
	snapshot()
	heard.clear()
	if not await mount_check(0) or not await hit("mission1") or not await hit("launch"):
		return false
	check(heard == [DISPATCH[1]], "northwest call on departure")
	if not check(game.s.mission == 1, "mist briefing") or not await voyage(false, false, true):
		return false
	var count = game.radio_count
	key(KEY_ENTER, true, false, true)
	check(game.mode == "review" and game.radio_count == count, "held Enter cannot skip debrief")
	if not await hit("next") or not check(game.mode == "sail" and game.s.mission == 2, "consecutive dispatch"):
		return false
	check(heard == [DISPATCH[1], DISPATCH[2]], "north call once on consecutive dispatch")
	if not await hit("language") or not await voyage(false, true):
		return false
	var complete = game.completed.duplicate()
	for i in 20:
		g._process(STEP)
	check(game.completed == complete and complete == [0, 1, 1], "one review credit per call")
	if not await unmount_check() or not await mount_check(1):
		return false
	if not await hit("mission2") or not await hit("launch") or not await voyage():
		return false
	if not await unmount_check() or not await mount_check(1):
		return false
	g.sim.path = slot.path_join("unwritable.json")
	g.sim.save()
	if not await hit("launch") or not await hit("pause") or not await unmount_check():
		return false
	check(not g.sim.saved, "rescue cannot mask failed save")
	g.sim.path = slot
	g.sim.save()
	unchanged()
	if not await tap(lights.C + "back"):
		return false
	var hall = lights.desk.game
	press(lights.origin(g) + Vector2(0, 50) + hall.LEAVE.get_center())
	await redraw()
	check(g.page == f.PAGE and pose() == door and not lights.opened and not berth.available(g)
			and f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "back at station 27")
	if visual:
		check(shots == 13, "complete evidence set")
	print("RESCUE captured=", shots, " street nodes/views=", footprint())
	return true
