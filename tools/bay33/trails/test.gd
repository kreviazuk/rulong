extends "res://tools/bay33/trails/play.gd"

# Same standalone host and input path as play.gd. Follow a timed pony lap
# and a free bicycle descent on different branches. No position teleports.
const Motion = preload("res://scripts/features/coast_motion.gd")
const OUT = "res://docs/screenshots/bay33/trails/"
var gap = {"path": 0., "tires": 0., "pedals": 0., "bars": 0., "jump": 0., "reins": 0., "stirrups": 0.}
var hoof_down = false
var airborne = false
var rolling = false
var leaning = false
var max_draws = 0
var heavy = ""

func run():
	await _launch(true)

func snap(label):
	if not visual:
		return
	# Refresh the render target and its parent without advancing the race.
	for i in 2:
		await _paint()
	var size = DisplayServer.window_get_size()
	var path = OUT + "%dx%d/" % [size.x, size.y]
	check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path)) == OK, "capture folder")
	var image = root.get_texture().get_image()
	check(image.get_size() == size, "native resolution " + label)
	check(image.save_jpg(path + label + ".jpg", .92) == OK, "capture " + label)
	captures += 1
	if game == null:
		check(label == "paddock" and host.desk == yard, "preview entry in the real stable")
		return
	var v = game.viewport
	var calls = v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var faces = v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var total = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	if total > max_draws:
		max_draws = total
		heavy = label
	print("TRAILS ", label, " q=", game.quality, " zh=", g.language.chinese, " render=", v.size,
		" draws=", calls, " primitives=", faces, " all_draws=", total, " [nodes, views]=", _counts())

func _track():
	var track = game.track
	var a = track.sample(0)
	var b = track.sample(track.LENGTH)
	check(a.pos.distance_to(b.pos) < .001 and a.forward.dot(b.forward) > .999, "continuous closed loop")
	check(track.sample(112).width < track.sample(36).width, "bridge narrows")
	var mid = track.sample(182.)
	for side in [-1, 1]:
		var branch = track.sample(182., side)
		check((branch.pos - mid.pos).dot(mid.right) * side > 3., "fork separates on the indicated side")
		var aligned = true
		for end in [track.SPLIT, track.JOIN]:
			var regular = track.sample(end)
			var fork = track.sample(end, side)
			aligned = aligned and regular.pos.distance_to(fork.pos) < .001 and regular.forward.dot(fork.forward) > .999
		check(aligned, "smooth fork endpoints")

func _sample(st):
	var side = (st.vehicle == "horse" and st.s > 27. and st.s < 46.) or (st.vehicle == "bike" and st.s > 65. and st.s < 88.)
	if game.side != side and game.phase == "ride":
		_click("view")
	var r = game.scene.rider
	var at = game.track.sample(st.s, st.branch)
	gap.path = maxf(gap.path, r.rig.position.distance_to(at.pos + at.right * st.x))
	if st.vehicle == "horse":
		gap.jump = maxf(gap.jump, absf(r.horse.position.y - st.jump))
		var low = INF
		for leg in r.legs:
			low = minf(low, r.rig.to_local(leg[2].global_position).y)
		if st.jump > .95 and low > .95:
			airborne = true
		if st.s > 106. and st.s < 116. and absf(low) < .015:
			hoof_down = true
	else:
		rolling = rolling or (absf(r.tire_roll) > .8 and absf(r.crank_turn) > .3)
		leaning = leaning or (st.s > 60. and st.s < 96. and absf(r.bike.rotation.z) > .05)
	var actor = r.rider
	for i in 2:
		var sign_x = Vector3(-1 if i == 0 else 1, 1, 1)
		var palm = contact(actor, Motion.L_ARM if i == 0 else Motion.R_ARM, Motion.RIGHT_PALM * sign_x)
		var foot = actor.rig.get_bone_global_pose(actor.bone[Motion.L_LEG + 2 if i == 0 else Motion.R_LEG + 2])
		var sole = actor.rig.to_global(foot * Vector3(0, -.119, -.092))
		if st.vehicle == "horse":
			var stirrup = r.horse.to_global(Vector3(.279 * sign_x.x, .977, .005))
			gap.reins = maxf(gap.reins, palm.distance_to(r.reins[i].to_global(Vector3(0, .5, 0))))
			gap.stirrups = maxf(gap.stirrups, sole.distance_to(stirrup))
			continue
		gap.bars = maxf(gap.bars, palm.distance_to(r.frame.to_global(r.GRIP * sign_x)))
		gap.pedals = maxf(gap.pedals, sole.distance_to(r.pedals[i].to_global(Vector3(0, .017, 0))))
		if at.zone in ["slope", "bridge"]:
			var height = (r.hoops[i].global_position - at.pos).dot(at.right.cross(at.forward))
			gap.tires = maxf(gap.tires, absf(height - r.WHEEL))

func _step(count):
	for i in count:
		g._process(.04)

func _key(code, pressed):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	g._input(event)

func _cancel(id):
	var event = InputEventScreenTouch.new()
	event.index = FINGERS[id]
	event.position = down[id]
	event.canceled = true
	g._input(event)
	down.erase(id)

func _pause_and_steer():
	var st = game.run.state
	_hold("gas", true)
	_hold("left", true)
	_step(10)
	check(st.x < 0 and st.gait == "walk" and st.speed > 0, "slow walk with two fingers")
	var v = st.speed
	drag(FINGERS.left, _point("right"))
	_step(6)
	check(st.steer > .2 and st.speed > v, "drag from left to right while accelerating")
	_cancel("left")
	_step(6)
	check(st.speed > v and absf(st.steer) < .01, "cancel one pointer without dropping throttle")
	# Simulate a failed background save in a missing subdirectory. Never
	# direct even a failed autosave to the normal slot.
	var old_path = g.sim.path
	var stamp = "user://qa-bay33-trails-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	slot = stamp + ".json"
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			check(false, "isolated recovery slot already exists")
			return
	g.sim.path = stamp + "-missing/save.json"
	g.sim.local = true
	g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	check(not g.sim.saved and g.s == before, "background save failed without mutating life")
	g.sim.path = slot
	g.sim.save()
	g.sim.local = false
	g.sim.path = old_path
	var restored = g.Life.new(true, slot)
	check(g.sim.saved and restored.source == "primary" and g.s == before, "real save retry restored the isolated slot")
	var original = JSON.parse_string(JSON.stringify(before))
	var reopened = JSON.parse_string(JSON.stringify(restored.s))
	check(JSON.parse_string(FileAccess.get_file_as_string(slot)).state == original, "no trail state on disk")
	check(reopened == original, "reloaded life matches original, changed keys " + str(original.keys().filter(func(k): return original[k] != reopened.get(k))))
	for suffix in ["", ".bak", ".writing"]:
		if FileAccess.file_exists(slot + suffix):
			check(DirAccess.open("user://").remove(slot + suffix) == OK, "remove temporary recovery file")
	var paused = st.duplicate(true)
	_step(10)
	check(game.paused and game.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and st == paused, "background freezes time and rendering")
	g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	_step(5)
	check(game.paused and st == paused, "no restart until explicit resume")
	await _paint()
	_click("resume")
	_step(5)
	check(not game.paused and st.speed < paused.speed, "resume cleared stale throttle")
	_lift()
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	check(game.paused, "keyboard pause")
	g.back()
	check(not game.paused and game.phase == "ride", "system back resumes")
	_key(KEY_W, true)
	_key(KEY_D, true)
	for i in 100:
		if st.fault != "":
			break
		_step(1)
	_key(KEY_D, false)
	_key(KEY_W, false)
	check(st.fault == "edge", "off course by keyboard")
	_retry("edge")

func _retry(fault):
	var st = game.run.state
	var old_time = st.elapsed
	var count = st.retries
	var cp = st.checkpoint
	check(st.fault == fault, "expected " + fault + ", got " + st.fault)
	if st.fault == "":
		return
	_click("retry")
	var elapsed = old_time + (3. if st.mode == "time" else 0.)
	check(st.fault == "" and st.s == game.track.CHECKPOINTS[cp] and st.speed == 0 and st.x == 0, "safe recovery " + fault)
	_key(KEY_R, true)
	_key(KEY_R, false)
	check(st.retries == count + 1 and is_equal_approx(st.elapsed, elapsed), "single retry, no time refund " + fault)

func _miss_and_reverse():
	var st = game.run.state
	_hold("gas", true)
	for i in 240:
		_step(1)
		if st.fault != "":
			break
	_lift()
	check(st.checkpoint == 1 and st.s < game.track.LOG, "stopped in front of the log")
	_retry("log")
	var splits = st.splits.duplicate()
	var seconds = st.elapsed
	for i in 2:
		_hold("reverse", true)
		for n in 80:
			if st.s < 24.:
				break
			_step(1)
		_hold("reverse", false)
		check(st.s < 25. and st.speed < 0, "reverse across first checkpoint")
		_hold("gas", true)
		for n in 60:
			if st.s > 25.2:
				break
			_step(1)
		_lift()
		check(st.s > 25. and st.checkpoint == 1 and st.splits == splits and st.elapsed > seconds, "crossing again never duplicates a split")
		_hold("brake", true)
		_step(22)
		_lift()

func _bike_spills():
	var st = game.run.state
	_hold("gas", true)
	_step(30)
	var prior = st.speed
	_hold("action", true)
	_step(5)
	check(prior - st.speed > 1.8 and st.gait == "brake", "strong brake overrides pedalling")
	_lift()
	for fault in ["log", "turn", "bridge"]:
		for n in 430:
			if st.fault != "":
				break
			var slow = fault == "turn" and st.s < 41. or fault == "bridge"
			var target = 4. if fault == "turn" else 6.
			_hold("gas", not slow or st.speed < target)
			_hold("brake", slow and st.speed > target + .3)
			_hold("right", fault == "bridge" and st.s > 104.)
			_step(1)
		_lift()
		if fault == "bridge":
			check(st.checkpoint == 3 and st.s > 102. and st.s < 122., "bridge rail stops the rider")
			await snap("bridge-help")
		_retry(fault)

func _legacy():
	# Use the authentic coat picker and old race. Only this explicit entry
	# may charge the original 5 coins / 25 minutes in the in-memory save.
	for op in ["coat", "race"]:
		await frame()
		for btn in yard.game.hot:
			if btn[1] == op and (op == "race" or btn[2] == 2):
				var p = host.origin(g) + Vector2(0, 50) + btn[0].get_center()
				touch(9, p, true)
				touch(9, p, false)
				break
	await frame()
	check(yard.data.coat == 2 and yard.game.mode == "ride", "original Pony Club race and Sunny")
	check(not g.hitboxes.any(func(b): return b[1] == host.C + host.TRAILS), "entry only in the paddock")
	g.activate(host.C + host.TRAILS)
	check(host.desk == yard, "stale entry rejected during a race")
	for i in 920:
		_step(1)
		if yard.game.mode == "result":
			break
	check(yard.game.mode == "result" and yard.data.races == 1 and yard.data.best > 0, "old race still finishes")
	g.back()
	await frame()
	await frame()
	check(yard.game.mode == "paddock", "race result returns to stable")

func _street():
	for i in 8:
		if g.page == f.PAGE:
			break
		g.back()
		await frame()
	await frame()
	check(g.page == f.PAGE and f.mode == "walk" and not host.opened, "back through town menus to walk")
	check(_pose() == walk and f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "original street pose, transport and rendering")

func _exercise():
	_track()
	for key in [KEY_D, KEY_S]:
		_key(key, true)
		_key(key, false)
	check(game.vehicle == "bike" and game.mode == "free", "select bike and free ride from keyboard")
	for key in [KEY_A, KEY_W]:
		_key(key, true)
		_key(key, false)
	check(game.vehicle == "horse" and game.mode == "practice", "select horse and practice from keyboard")
	if g.language.chinese:
		_click("language")
	g.activate(host.C + host.TRAILS)
	check(host.trail.back() == yard and host.desk.game == game and _counts()[1] == yard_counts[1] + 1, "duplicate tap cannot stack entries")
	await snap("trailhead")
	await _start("horse", "time")
	await _pause_and_steer()
	_miss_and_reverse()
	if not await _ride("left", {37.8:"jump", 73.:"horse-slope", 111.:"horse-bridge", 147.:"sign", 181.:"ridge"}):
		return false
	check(game.record and is_equal_approx(game.best, game.run.state.elapsed), "timed run stores a session record")
	await snap("finish")
	_click("again")
	check(game.phase == "ride" and game.run.state.s == 0 and game.best > 0., "replay retains the target")
	_click("pause")
	_click("select")
	await _start("horse", "free")
	_click("pause")
	check(game.paused and game.mode == "free", "pause after switching modes")
	_click("resume")
	_step(4)
	check(not game.paused and game.run.state.elapsed > 0., "resume the new mode")
	_click("pause")
	if not await _exit():
		return false
	await _legacy()
	f.quality = 0
	if not await _enter():
		return false
	check(game.pony == "Sunny" and game.quality == 0, "previous pony and low quality")
	_click("language")
	_click("swap")
	check(game.left_handed and g.language.chinese, "Chinese and left-handed layout")
	var choose = _point("bike")
	for pressed in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = choose
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		g._input(event)
	check(game.vehicle == "bike", "desktop mouse selection")
	await snap("bike-select")
	await _start("bike", "free")
	check(_point("gas").x < _point("left").x, "throttle moved to left hand")
	if not await _ride("right", {32.:"bike-forest", 82.:"bend", 111.:"bike-bridge", 182.:"creek"}, true):
		return false
	_click("again")
	await _bike_spills()
	_click("pause")
	if not await _exit():
		return false
	await _street()
	g.s.bike = true
	g.s.ride_on = true
	await frame()
	walk = _pose()
	check(f.stage.travel == "bike", "existing street bicycle")
	if not await _to_ranch() or not await _enter():
		return false
	var previous = game.viewport
	f.quality = 2
	await frame()
	await frame()
	check(game.quality == 2 and not is_instance_valid(previous) and _counts()[1] == yard_counts[1] + 1, "quality change replaces one viewport")
	await _start("bike", "practice")
	if not await _ride("left", {80.:"high-slope"}):
		return false
	if not await _exit():
		return false
	await _street()
	check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))) and not g.s.extensions.lights.has("bay33_trails"), "old save JSON remains valid")
	print("TRAILS max deviations (m) ", gap, " peak all_draws=", max_draws, " in ", heavy)
	check(gap.path < .001 and gap.jump < .001 and airborne and hoof_down, "rider follows path, jumps and plants a hoof on the bridge")
	check(gap.tires < .025 and rolling and leaning, "turning wheels stay on the slope and bridge")
	check(gap.reins < .001 and gap.stirrups < .001, "hands and boots stay on reins and stirrups through flight and landing")
	check(gap.pedals < .001 and gap.bars < .001, "hands and feet follow bars and pedals")
	return true
