extends "play.gd"

func full():
	return true

func capture(label):
	if not visual:return
	for i in 2:await frame()
	var image = root.get_texture().get_image()
	if not check(image != null and image.get_size() == DisplayServer.window_get_size(), "native render " + label):return
	var calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var size = image.get_size()
	var colors = {}
	for y in range(0, size.y, 17):
		for x in range(0, size.x, 17):colors[image.get_pixel(x, y).to_rgba32()] = true
	if not check(calls > 0 and colors.size() > 50, "nonempty render " + label):return
	if host.ski:peak = maxi(peak, calls)
	var dir = "res://docs/screenshots/bay34/ski/%dx%d/" % [size.x, size.y]
	if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir)) == OK, "capture folder"):return
	var name = "%s-%s.jpg" % [label, "zh" if g.language.chinese else "en"]
	if check(image.save_jpg(dir + name, .94) == OK, "save " + label):shots += 1
	print("SKI frame ", name, " quality=", coast.quality, " draws=", calls, " primitives=", primitives)

func negative_purchase():
	# Complete the arrival checkpoint before simulating a failed ticket write.
	g.sim.save()
	var anchor = g.s.extensions.coast_position.street
	if not check(g.sim.saved and Vector2(anchor[0], anchor[1]).is_equal_approx(coast.point), "airport checkpoint"):return false
	var before_life = g.s.duplicate(true)
	var primary = FileAccess.get_file_as_string(slot)
	var p = lights.origin(g) + Vector2(0, 50) + h.game.hot.go2.get_center()
	touch(p, true)
	touch(p, false, 1, true)
	check(h.data.p == 0 and lights.finger == -1, "cancel ticket")
	# The missing directory makes the original Sky Tickets transaction fail.
	g.sim.path = slot + "-missing/life.json"
	var clicked = await hall("go2")
	g.sim.path = slot
	return check(clicked and not g.sim.saved and g.s == before_life and FileAccess.get_file_as_string(slot) == primary, "failed ticket rolls back")

func interrupted():
	if not await enter():return false
	check(not Ski.can_enter(g), "no nested lift")
	var p = ski.rect("board").get_center()
	touch(p, true)
	touch(p, false, 1, true)
	check(ski.m.phase == "queue", "cancel boarding")
	key(KEY_ENTER, true)
	key(KEY_ENTER, false)
	advance(23)
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = g.view * .5
	g._input(mouse)
	var move = InputEventMouseMotion.new()
	move.position = mouse.position + Vector2(80, 0)
	g._input(move)
	advance(8)
	check(ski.m.phase == "lift" and ski.m.look > .65, "mouse look around in moving chair")
	mouse.position = move.position
	mouse.pressed = false
	g._input(mouse)
	check(ski.m.steer == 0, "release mouse drag")
	return await leave()

func notify_game(what):
	host.injecting = true
	g.notification(what)
	host.notification(what)
	host.injecting = false

func controls():
	var p = ski.rect("steer").get_center()
	var b = ski.rect("brake").get_center()
	touch(p, true, 3)
	drag(p + Vector2(60, 0))
	touch(b, true, 7)
	drag(p - Vector2(80, 0), 5)
	check(ski.m.steer > .7 and ski.m.brake, "two fingers and unrelated drag")
	touch(p, false, 3, true)
	check(ski.m.steer == 0 and ski.m.brake, "cancel turn only")
	advance(15)
	check(ski.m.s.speed == 0 and ski.m.phase == "run", "stall before finish")
	touch(b, false, 7, true)
	check(not ski.m.brake, "cancel brake")
	key(KEY_A, true)
	key(KEY_SPACE, true)
	check(ski.m.steer == -1 and ski.m.brake, "keyboard turn and brake")
	var frozen = [ski.m.clock, ski.m.s.d, h.time]
	notify_game(Node.NOTIFICATION_APPLICATION_PAUSED)
	notify_game(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	notify_game(Node.NOTIFICATION_APPLICATION_RESUMED)
	advance(8)
	check(ski.paused and frozen == [ski.m.clock, ski.m.s.d, h.time], "wait for focus")
	check(ski.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED and not ski.m.brake and ski.m.steer == 0, "sleep and clear")
	notify_game(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	check(not ski.paused and ski.vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "wake ski")
	check(host.destination().world.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "parent remains frozen")
	if not press("pause"):return false
	advance(7)
	check(ski.m.menu and frozen == [ski.m.clock, ski.m.s.d, h.time], "pause menu")
	if not press("continue"):return false
	advance(11)
	return check(ski.m.s.speed > 0, "accelerate again")

func forest():
	key(KEY_LEFT, true)
	for i in 220:
		if ski.m.s.status != "running":break
		advance(1)
	key(KEY_LEFT, false)
	var s = ski.m.s
	if not check(s.status == "fallen" and s.reason == "forest" and s.falls == 1, "fall in trees"):return false
	advance(12) # Let the knees and torso settle into the fall.
	await capture("forest")
	var d = s.d
	if not press("resume"):return false
	return check(s.status == "running" and absf(s.d - d) < .0001 and s.speed == 0, "stand up in place")

func penalties():
	var record = ski.m.best.race
	if not await ride("race", true):return false
	var s = ski.m.s
	for i in 240:
		if s.status != "running":break
		advance(1)
	if not check(s.status == "missed", "miss first race gate"):return false
	var missed_at = s.d
	if not press("resume"):return false
	check(s.status == "running" and absf(s.d - missed_at) < .0001 and s.next == 1 and s.passed == 0, "skip without gate credit")
	if not await descend("overrun", true):return false
	key(KEY_R, true)
	key(KEY_R, false)
	if not check(s.status == "running" and s.d == s.gates.back().d, "recover to last gate from run-out"):return false
	for i in 300:
		if s.d >= s.length:break
		advance(1)
	key(KEY_SPACE, true)
	advance(80)
	key(KEY_SPACE, false)
	return check(ski.m.phase == "result" and s.passed == 9 and ski.m.penalty == 8 and ski.m.best.race == record, "faults accumulate, preserve better run")

func legacy():
	var itinerary = h.data.duplicate(true)
	for i in 2:g.back()
	await frame()
	if not check(g.page == coast.PAGE and coast.mode == "walk", "exit terminal with open ticket"):return false
	for cmd in [C + "menu", C + "daily", "screen/daily/lights", L + "explore", L + "city", L + "trips"]:
		if not await button(cmd):return false
	await frame()
	h = lights.desk
	return check(h.game is Trips and host.offered(g) and h.data == itinerary and h.data.step == 1, "resume from original Sky Tickets")

func tour():
	await capture("arrival")
	if not await interrupted() or not await enter():return false
	await capture("station")
	if not await ride("lesson") or not controls() or not await descend("lesson"):return false
	if not press("language") or not press("calm") or not press("guide"):return false
	check(g.language.chinese and ski.m.chinese and ski.m.calm and not ski.m.guide, "Chinese, reduced motion, no line")
	if not await ride("race", true) or not await miss() or not await descend("race"):return false
	check(ski.m.penalty == 3 and ski.m.best.race == ski.m.total, "miss penalty belongs to race")
	await capture("record")
	if not press("guide") or not await ride("pine", true) or not await forest() or not await descend("pine"):return false
	check(ski.m.penalty == 5 and ski.m.best.has_all(["pine","race"]), "separate route records")
	if not await leave():return false
	if not await old("lead", 0) or not await old("s1", 0) or not await old("follow") or not await old("stop", 0):return false
	if not check(h.data.step == 1 and h.data.sp == [0,0,0], "old trail progress, no stamp yet"):return false
	if not await legacy():return false
	coast.quality = 0
	if not await enter() or not await ride("pine", true) or not await descend("low"):return false
	if not await leave():return false
	coast.quality = 2
	if not await enter() or not press("language"):return false
	if not await ride("race", true) or not await descend("high"):return false
	if not await penalties() or not await leave():return false
	if not await finish_trip():return false
	if visual:check(shots >= 15 and peak > 0, "capture coverage")
	return true
