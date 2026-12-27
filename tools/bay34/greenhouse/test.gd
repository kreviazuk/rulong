extends "res://tools/bay34/greenhouse/play.gd"

const SHOTS = "res://docs/screenshots/bay34/greenhouse/"
var legacy
var pictures = 0

func automatic():
	return true

func fixtures():
	# Existing progress in three other systems, not merely empty defaults.
	var ext = g.s.extensions
	ext.pastimes = {"plots":{"1":{"crop":1, "day":1, "water":1, "count":1}}, "harvests":2}
	ext.home_layout = {"items":g.Life.Furnish.DEFAULT.duplicate(true)}
	ext.apartment = {"floor":1, "wall":2}
	var lights = ext.get_or_add("lights", {})
	lights.build = g.Life.Lights.MODULES.build.Plan.create(1)
	lights.build.owned = true
	lights.build.clean = 1
	lights.hearth = g.Life.Lights.Hearth.initial(g.s)
	lights.hearth.plant = 1
	lights.hearth.water = 1
	lights.hearth.crop = 2
	legacy = preserved()

func preserved():
	var e = g.s.extensions
	var yard = e.lights.hearth
	return [e.pastimes, e.home_layout, e.apartment, e.lights.build, yard.plant, yard.water, yard.crop, g.s.rent].duplicate(true)

func photograph(label):
	if not visual: return
	if label != "water" and label != "drag": advance(1.7)
	else: advance(.23)
	await frame(3)
	var image = root.get_texture().get_image()
	if not check(image != null and image.get_size() == root.size, "full resolution " + label): return
	var dir = SHOTS + "%dx%d/" % [image.get_width(), image.get_height()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path = dir + label + ("-zh" if g.language.chinese else "-en") + ".jpg"
	if check(image.save_jpg(path, .95) == OK, "screenshot " + path): pictures += 1
	if game == null: return
	var view = game.stage.viewport
	print("GREENHOUSE_VIEW ", path, " quality=", game.spec.quality, " pixels=", view.size,
		" visible=", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		" shadow=", view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		" primitives=", view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" frame=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func rules():
	var fresh = Garden.fresh(1)
	check(Garden.valid(fresh, g.s) and fresh.pots.size() == 6, "fresh six pots")
	for damaged in [null, {}, {"day":1}, {"day":0}, {"day":1.5}, {"day":Garden.MAX_DAY + 1},
			{"pots":[]}, {"shade":0}, {"vent":null}, {"harvests":Garden.MAX_HARVESTS + 1}, {"other":true}]:
		var invalid = damaged
		if damaged is Dictionary and not damaged.is_empty():
			invalid = fresh.duplicate(true)
			invalid.merge(damaged, true)
			if damaged == {"day":1}: invalid.erase("vent")
		check(not Garden.valid(invalid, g.s), "reject invalid " + str(damaged))
	for patch in [{"stage":2}, {"crop":3}, {"crop":1.5}, {"water":-1}, {"water":4}, {"wilt":false}]:
		var bad = fresh.duplicate(true)
		bad.pots[0].merge(patch, true)
		check(not Garden.valid(bad, g.s), "reject invalid pot " + str(patch))
	for crop in 3:
		for vent in [false, true]:
			for shade in [false, true]:
				var d = Garden.fresh(1)
				for i in 6:
					Garden.act(d, 1, "plant", i, crop)
					Garden.act(d, 1, "water", i)
				d.vent = vent
				d.shade = shade
				var jump = JSON.parse_string(JSON.stringify(d))
				Garden.advance(jump, 10)
				for day in range(2, 11): Garden.advance(d, day)
				check(json_copy(d) == json_copy(jump) and Garden.valid(jump, g.s), "jump equals daily progression " + str([crop, vent, shade]))
				var frozen = d.duplicate(true)
				Garden.advance(d, 10)
				Garden.advance(d, 2)
				check(Garden.act(d, 9, "water", 0) == "rollback" and d == frozen, "no repeated growth or rewind")
				Garden.advance(d, Garden.MAX_DAY)
				check(d.pots == frozen.pots and d.day == Garden.MAX_DAY, "long absence bounded")
	var sample = Garden.fresh(1, true)
	sample.trial = false
	sample.harvests = Garden.MAX_HARVESTS
	check(Garden.act(sample, 1, "harvest", 1) == "limit" and sample.pots[1].stage == 4, "full basket preserves crop")

func mouse(at, down):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.pressed = down
	dispatch(e)

func cancel_and_pause():
	var frozen = store.duplicate(true)
	var count = writes
	var a = game.centers[0]
	var b = game.centers[1]
	touch(a, "down")
	touch(b, "move")
	check(game.spec.drag == 0, "pot follows finger")
	touch(b, "cancel")
	touch(b, "up")
	check(game.spec.drag == -1 and store == frozen, "canceled swap")
	var can = game.hot.water.get_center()
	var up = can + Vector2.UP * 42.
	touch(can, "down")
	touch(up, "move")
	for phase in ["down", "up"]: touch(game.hot.shade.get_center(), phase, 3)
	check(game.spec.pour > .9 and not game.spec.shade, "second finger does not take control")
	bridge.suspend()
	touch(up, "up")
	keyboard(KEY_W)
	await frame()
	check(game.paused and game.spec.pour == 0 and game.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "background cancels and freezes")
	bridge.resume()
	touch(up, "up")
	check(not game.paused and game.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS and writes == count and store == frozen, "resume without stale release")
	var p = game.centers[1]
	mouse(p, true)
	mouse(p, false)
	check(game.spec.selected == 1, "mouse selection")
	keyboard(KEY_RIGHT)
	await frame()
	check(game.spec.selected == 2 and pose() == before_room and g.held.is_empty(), "arrows move selection only")
	return true

func retries():
	# Inject the failure in the storage callback, never in the player's Life.
	var before = store.duplicate(true)
	var life = g.s.duplicate(true)
	var calls = writes
	reject_write = true
	if not await tap("harvest"): return false
	reject_write = false
	check(game.error == "save" and store == before and game.spec.pots[1].stage == 4, "failed pick leaves ripe crop")
	check(read_garden() == json_copy(before[KEY]) and writes == calls and g.s == life, "no half receipt")
	advance(.5)
	return true

func showroom():
	# Lease ends during a gesture. The old touch must not apply to a sample.
	var d = store[KEY].duplicate(true)
	var paid = g.s.rent
	var count = writes
	var p = game.hot.harvest.get_center()
	touch(p, "down")
	g.s.rent = 0
	var life = g.s.duplicate(true)
	touch(p, "up")
	await frame()
	check(game.spec.trial and game.spec.pots[1].stage == 4 and not game.hot.has("rest"), "expired lease switches to unpicked samples")
	if not await tap("harvest"): return false
	check(game.spec.pots[1].crop == -1 and game.spec.harvests == 0 and life == g.s, "trial picks no rewards")
	if not await leave(): return false
	for q in [0, 1, 2]:
		f.quality = q
		if not await enter(): return false
		if not check(game.spec.trial and game.spec.pots[1].stage == 4, "preview resets on re-entry"): return false
		var frozen = g.s.duplicate(true)
		if q == 0: await photograph("samples-low")
		if not await tap("harvest"): return false
		advance(.5)
		if not await tap("plant1") or not await pull("water") or not await tap("vent"): return false
		check(game.spec.pots[1].crop == 1 and game.spec.pots[1].water == 3 and game.spec.vent, "trial controls at quality " + str(q))
		check(frozen == g.s, "trial actions leave life untouched " + str(q))
		if q < 2 and not await leave(): return false
	for field in ["day", "time", "cash", "bank", "meals", "xp", "rent"]:
		check(life[field] == g.s[field], "no trial changes to " + field)
	check(writes == count and store[KEY] == d and read_garden() == json_copy(d), "sample pots never persisted")
	g.s.rent = paid
	await frame()
	if not check(not game.spec.trial and game.spec.pots[1].stage == 4 and store[KEY] == d, "original planting after moving back"): return false
	return await pot(1)

func skipped_days():
	# The harvested pot is empty. Sow there, then sleep away from the activity.
	if not await enter() or not await pot(1) or not await tap("plant1") or not await tap("water"): return false
	if not await leave(): return false
	var count = writes
	check(g.sim.sleep_at(1) and g.sim.sleep_at(1), "two nights while away")
	if not await enter(): return false
	check(writes == count + 1 and game.spec.pots[1].stage == 2 and game.spec.pots[1].water == 1, "catch up once after two days")
	if not await pot(1): return false
	keyboard(KEY_H)
	await frame()
	check(game.spec.harvests == 1 and game.spec.pots[1].stage == 2 and game.spec.pots[0].stage == 4 and writes == count + 1, "neither skipped days nor the new batch re-credit the old pick")
	var d = store[KEY].duplicate(true)
	g.s.day -= 1
	await frame()
	keyboard(KEY_S)
	await frame()
	check(game.error == "rollback" and game.spec.today < game.spec.day and store[KEY] == d, "calendar rewind freezes activity")
	g.s.day += 1
	await frame()
	check(game.spec.day == g.s.day and store[KEY] == d and writes == count + 1, "return to date does not replay mornings")
	if not await leave(): return false
	for i in 2:
		if not await enter() or not await leave(): return false
	check(read_garden() == json_copy(d) and writes == count + 1, "repeated visits remain read-only")
	return true

func broken_record():
	var clean = read_garden()
	var broken = clean.duplicate(true)
	broken.pots[0].water = 7
	if not await enter(): return false
	var out = FileAccess.open(sidecar, FileAccess.WRITE)
	out.store_string(JSON.stringify(broken))
	out.close()
	var count = writes
	keyboard(KEY_S)
	await frame()
	check(game.error == "save" and writes == count and read_garden() == json_copy(broken) and json_copy(store[KEY]) == clean, "refuse to overwrite disk damage discovered mid-session")
	if not await leave(): return false
	store[KEY] = read_garden()
	if not await enter(): return false
	keyboard(KEY_1)
	await frame()
	check(game.spec.invalid and game.error == "invalid" and read_garden() == json_copy(broken) and writes == count, "bad data preserved unchanged")
	return await leave()

func evening_views():
	# Lighting previews only. Suppress focus-loss saves while the fixture
	# clock is displaced. Never advance Life or the garden calendar.
	var life = g.s.duplicate(true)
	var count = writes
	var local = g.sim.local
	g.sim.local = false
	g.s.time = 1050.0
	await photograph("sunset")
	g.s.time = 1250.0
	await photograph("night")
	g.s.time = life.time
	g.sim.local = local
	advance(1.7)
	await frame()
	check(g.s == life and game.spec.time == int(life.time) and count == writes, "lighting preview restores time without progress")

func journey():
	rules()
	# Stable screenshot names even when manual play flags were supplied.
	if g.language.chinese: g.toggle_language()
	await photograph("balcony")
	var p = bridge.entry.get_center()
	touch(p, "down")
	touch(p, "cancel")
	check(game == null, "canceled doorway touch")
	f.quality = 2
	if not await prepare() or not await cancel_and_pause(): return false
	if not await grow(): return false
	if visual: await evening_views()
	if not await tap("help"): return false
	check(not game.panel.hint, "hide translation independently")
	var was_chinese = g.language.chinese
	if not await tap("lang"): return false
	check(game.panel.hint == g.language.chinese and g.language.chinese != was_chinese, "new language and care hint")
	if not await pull("shade"): return false
	await photograph("shade")
	var a = game.centers[3]
	var b = game.centers[5]
	touch(a, "down")
	touch(a.lerp(b, .28), "move")
	await photograph("drag")
	touch(b, "cancel")
	if not await tap("shade"): return false
	if not await showroom() or not await retries() or not await harvest(): return false
	if not await skipped_days() or not await broken_record(): return false
	keyboard(KEY_G)
	await frame(2)
	if not check(game != null, "keyboard balcony entry"): return false
	keyboard(KEY_ESCAPE)
	await frame(2)
	check(game == null and bridge.entry.has_area(), "keyboard return")
	if not await coast_button("view"): return false
	await frame()
	check(not bridge.entry.has_area() and f.home.mode == "quiet", "no duplicate entry in scenic mode")
	click(g.view * .5)
	await frame()
	if not await coast_button("back"): return false
	await frame(2)
	check(json_copy(legacy) == json_copy(preserved()) and not g.s.extensions.lights.has(KEY) and not g.Life.new(true, slot).s.extensions.lights.has(KEY), "park, villa, apartment, lease and original schema retained")
	if visual: check(pictures == 10, "all rendered views")
	return check(g.page == f.PAGE and f.mode == "walk" and not bridge.entry.has_area() and g.sim.valid(g.s), "original street and controls restored")
