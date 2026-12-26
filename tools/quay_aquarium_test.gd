extends SceneTree
# Use -- --smoke --coast [--visual] [--all-rounds] to verify or -- --play for a standalone try.
const Desk = preload("res://scripts/features/lights/desk.gd")
const Game = preload("res://scripts/features/quay/aquarium.gd")
const UI = Game.UI
const Rules = Game.Rules
const BACK = Rect2(12, 6, 92, 36)
const REPLAY = Rect2(764, 6, 108, 36)
const PAUSE = Rect2(880, 6, 108, 36)
const ORIGIN = Vector2(0, 50)
const CENTER = Vector2(500, 225)

# A desk with only a mock return bar. Automated taps and play share the same
# coordinates, cancellation and pause path. No game save or main scene.
class Host extends Node2D:
	var desk = Desk.new()
	var game = Game.new()
	var stopped := false
	var pointer := -1
	var button := Rect2()
	var draws := 0

	func _ready():
		desk.ui = self
		desk.s = {"cash": 31, "day": 8, "extensions": {}}
		game.mount(desk, self)
		get_viewport().size_changed.connect(center)
		center()

	func center():
		position = (get_viewport_rect().size - Vector2(1000, 500)) * .5

	func _process(dt):
		if not stopped:
			game.tick(desk, minf(.05, dt))
		queue_redraw()

	func _draw():
		draw_rect(Rect2(-position, get_viewport_rect().size), Color("082134"))
		desk.box(0, 0, 1000, 50, "0c3446")
		desk.text("Lantern Hall   /   Aquarium", 435, 25, 19, "fffbec")
		desk.btn(BACK.position.x, 6, 92, 36, "Back", "fff6db")
		desk.btn(REPLAY.position.x, 6, 108, 36, "Replay", "fff6db")
		desk.btn(PAUSE.position.x, 6, 108, 36, "Resume" if stopped else "Pause", "fff6db")
		draw_set_transform(ORIGIN)
		game.draw(desk)
		if stopped or game.done:
			desk.box(0, 0, 1000, 450, "062b47bd")
			desk.text("Paused" if stopped else "Finished    %d / 300" % game.score, 500, 225, 33, "fff6db")
		draws += 1

	func cancel():
		game.input(desk, "cancel", Vector2.ZERO)
		pointer = -1
		button = Rect2()

	func action(rect):
		cancel()
		if rect == BACK:
			game.release()
			if is_processing():
				get_tree().quit()
		elif rect == REPLAY:
			stopped = false
			game.restart()
		elif rect == PAUSE:
			stopped = not stopped

	func event(kind, point):
		var p = point - position
		if kind == "cancel":
			cancel()
			return
		if kind == "down":
			for r in [BACK, REPLAY, PAUSE]:
				if r.has_point(p):
					button = r
					return
		if button.has_area():
			if not button.has_point(p):
				button = Rect2()
			elif kind == "up":
				action(button)
			return
		if not stopped:
			game.input(desk, kind, p - ORIGIN)

	func _input(e):
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_ESCAPE: action(BACK)
				KEY_P: action(PAUSE)
				KEY_R: action(REPLAY)
		elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
			var id: int = e.index if e is InputEventScreenTouch else -2
			if e.pressed and pointer == -1:
				pointer = id
				event("down", e.position)
			elif pointer == id and not e.pressed:
				pointer = -1
				event("cancel" if e.canceled else "up", e.position)
		elif (e is InputEventScreenDrag and pointer == e.index) or (e is InputEventMouseMotion and pointer == -2):
			event("move", e.position)

var host := Host.new()
var game = host.game
var visual := false
var passed := 0
var failed := 0

func _initialize():
	run.call_deferred()

func check(ok, label):
	if ok:
		passed += 1
	else:
		printerr("FAIL ", label)
		failed += 1
	return ok

func touch(kind, point):
	host.event(kind, host.position + ORIGIN + point)

func tap(rect):
	touch("down", rect.get_center())
	touch("up", rect.get_center())

func cancel_tap(rect):
	touch("down", rect.get_center())
	touch("cancel", rect.get_center())
	touch("up", rect.get_center())

func finger(index, point, down, canceled = false):
	var e = InputEventScreenTouch.new()
	e.index = index
	e.position = host.position + ORIGIN + point
	e.pressed = down
	e.canceled = canceled
	host._input(e)

func mouse_tap(rect):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = host.position + rect.get_center()
	for pressed in [true, false]:
		e.pressed = pressed
		host._input(e)

func drag(delta):
	touch("down", CENTER)
	touch("move", CENTER + delta)
	touch("up", CENTER + delta)

func advance(count):
	for i in count:
		host._process(.05)

func capture(label):
	var draws = host.draws
	for i in 2:
		host.queue_redraw()
		await process_frame
		RenderingServer.force_draw(false)
	check(host.draws > draws, "draw " + label)
	if not visual:
		return
	var image = root.get_texture().get_image()
	var path = "user://aquarium_%dx%d_%s.png" % [root.size.x, root.size.y, label]
	check(image and image.get_size() == root.size and image.save_png(path) == OK, "capture " + label)
	print(ProjectSettings.globalize_path(path))

func check_rules(camera):
	var r = Rules.new()
	r.reset()
	var subject = r.fish[0]
	var neighbor = r.fish[1]
	r.fish = [subject]
	subject.pos = Vector3.ZERO
	subject.yaw = 0.
	var clear_shot = r.evaluate(camera, 0)
	check(clear_shot.ok and clear_shot.box.get_center().distance_to(CENTER) < 1., "camera projection")
	check(r.evaluate(camera, 0) == clear_shot, "preview does not consume a shot")
	subject.pos.z = -2.
	subject.scale = 11. / 9.
	var distant = r.evaluate(camera, 0)
	check(distant.box.is_equal_approx(clear_shot.box) and distant.points < clear_shot.points, "distance at equal fill")
	subject.pos.z = 0.
	subject.scale = 1.7
	check(r.evaluate(camera, 0).points > clear_shot.points, "fill the frame")
	subject.scale = 1.
	r.rocks = [{"pos": Vector3(0, 0, 2), "size": Vector3.ONE * 2.}]
	check(r.shoot(camera, 0).reason == "blocked", "rock in front")
	r.rocks[0].pos.z = -2.
	check(r.evaluate(camera, 0).ok, "rock behind")
	r.fish.append(neighbor)
	neighbor.pos = Vector3(0, 0, 1)
	check(r.shoot(camera, 0).reason == "blocked", "fish in front")
	check(r.evaluate(camera, 1).ok, "front fish can still be photographed")
	neighbor.pos = Vector3(2.3, 0, 0)
	var pair = r.evaluate(camera, 0)
	check(pair.ok and pair.points < clear_shot.points, "second subject at edge of frame")
	neighbor.pos = Vector3(0, 0, -1)
	subject.pos.x = 1.35
	check(r.shoot(camera, 0).reason == "other", "wrong subject in focus")
	r.fish.pop_back()
	check(r.evaluate(camera, 0).points < clear_shot.points, "centering bonus")
	for example in [[1.57, 0, "hit"], [1.61, 0, "cropped"], [3, 0, "outside"],
			[0, 10, "outside"], [0, -9, "small"], [0, 6, "large"]]:
		subject.pos = Vector3(example[0], 0, example[1])
		check(r.evaluate(camera, 0).reason == example[2], "frame boundary " + str(example))
	subject.pos = Vector3.ZERO
	check(r.shoot(camera, 0).ok and r.shoot(camera, 0).points == 0, "single credit")
	r.set_tank(1)
	check(r.shoot(camera, 1).reason == "tank", "not in this tank")
	r.set_tank(0)
	check(r.shoot(camera, 0).reason == "duplicate", "changing tank retains credit")
	r.reset()
	check(r.shoot(camera, 0).ok, "reset restores credit")

# No input or tuning for this test. Each swimmer must pass the resting lens
# in clear water at least once, turn around, and stay out of its neighbors.
func check_patrol(camera):
	var r = Rules.new()
	r.reset()
	for tank in 2:
		r.set_tank(tank)
		var sightings = {}
		var directions = {}
		var nearest = INF
		for tick in 900:
			r.tick(.1)
			for f in r.fish:
				if r.evaluate(camera, f.id).ok:
					sightings[f.id] = true
				var bit = 1 if cos(f.yaw) > 0. else 2
				directions[f.id] = directions.get(f.id, 0) | bit
				for other in r.fish:
					if other.id <= f.id:
						continue
					var size = (Rules.SIZE[f.id] + Rules.SIZE[other.id]) * .5
					nearest = minf(nearest, ((other.pos - f.pos) / size).length())
		check(nearest >= 1., "swimmer separation")
		check(sightings.size() == 3, "all targets pass through frame")
		check(directions.values().count(3) == 3, "all swimmers turn")
		# Follow each live swimmer with the five lens settings available in play.
		var eye = camera.position
		var fov = camera.fov
		var perfect = {}
		var blocked = false
		r.set_tank(tank)
		for tick in 900:
			if blocked and perfect.size() == 3:
				break
			r.tick(.1)
			for f in r.fish:
				camera.position = Vector3(clampf(f.pos.x, -4.6, 4.6), clampf(f.pos.y, -1.25, 1.25), 9)
				for zoom in [1., 1.25, 1.5, 1.75, 2.]:
					camera.fov = rad_to_deg(2. * atan(tan(deg_to_rad(16.5)) / zoom))
					var result = r.evaluate(camera, f.id)
					if result.points == 100:
						perfect[f.id] = true
					if not blocked and result.reason == "blocked":
						var rocks = r.rocks
						r.rocks = []
						blocked = r.evaluate(camera, f.id).ok
						r.rocks = rocks
		camera.position = eye
		camera.fov = fov
		check(blocked and perfect.size() == 3, "real reef obstruction and perfect shots in tank " + str(tank))

func check_controls():
	var start = game.tank
	finger(4, UI.SNAP.get_center(), true)
	finger(3, UI.TANK.get_center(), true)
	finger(3, UI.TANK.get_center(), false)
	check(host.pointer == 4 and game.tank == start, "ignore unrelated finger")
	finger(4, UI.SNAP.get_center(), false, true)
	check(host.pointer == -1 and game.phase == "play", "canceled tap")
	for rect in [UI.SNAP, UI.TANK, UI.PLUS]:
		cancel_tap(rect)
		touch("down", rect.get_center())
		touch("move", CENTER)
		touch("move", rect.get_center())
		touch("up", rect.get_center())
	check(game.tank == start and game.zoom == 1 and game.phase == "play" and game.score == 0, "disarmed buttons")
	# Release a pan on the shutter while the target is still in focus.
	var shutter = UI.SNAP.get_center()
	touch("down", shutter - Vector2(73, 0))
	touch("move", shutter)
	touch("up", shutter)
	check(game.pan < 0 and game.rules.evaluate(game.camera, game.target).ok and game.score == 0, "pan over shutter")
	touch("down", CENTER)
	touch("move", CENTER + Vector2(96, 30))
	touch("cancel", CENTER)
	var lens = game.camera.position
	touch("move", Vector2(40, 225))
	touch("up", UI.SNAP.get_center())
	check(game.camera.position == lens and game.score == 0, "cancel drag and ignore stale release")
	touch("down", UI.SNAP.get_center())
	host.action(PAUSE)
	var pose = game.rules.fish.duplicate(true)
	advance(40)
	await capture("pause")
	check(pose == game.rules.fish, "paused during shutter press")
	mouse_tap(PAUSE)
	touch("up", UI.SNAP.get_center())
	check(not host.stopped and game.phase == "play" and game.score == 0, "resume does not fire shutter")
	advance(10)
	check(game.rules.fish != pose, "live patrol")
	for i in 6:
		tap(UI.PLUS)
	check(game.zoom == 2. and game.camera.fov < 20., "telephoto limit")
	drag(Vector2(480, 214))
	drag(Vector2(480, 214))
	check(is_equal_approx(game.pan, -4.6) and is_equal_approx(game.tilt, 1.25), "pan limits")
	for i in 6:
		tap(UI.MINUS)
	check(game.zoom == 1. and is_equal_approx(game.camera.fov, 33.), "wide limit")
	var previous = game.rules.elapsed
	var model = weakref(game.art._models[game.target])
	var scene = weakref(game.room)
	tap(UI.TANK)
	check(game.tank != start and game.pan == 0 and game.tilt == 0, "change tank and center lens")
	check(scene.get_ref() and not scene.get_ref().visible and game.room.visible, "hide inactive reef")
	tap(UI.SNAP)
	check(game.phase == "play" and game.score == 0 and game.last.is_empty(), "failed shot is retryable")
	advance(4)
	await capture("retry")
	tap(UI.TANK)
	check(game.tank == start and game.rules.elapsed == previous, "return to the same patrol time")
	check(scene.get_ref() == game.room and game.room.visible and model.get_ref() == game.art._models.get(game.target)
		and host.get_child_count() == 1, "reuse tank and animal in one viewport")

# Center the target with actual drag gestures. Wait for a clear line of sight.
func aim():
	if game.rules.evaluate(game.camera, game.target).reason == "tank":
		tap(UI.TANK)
	# A second card can keep the previous tank and lens.
	for step in 4:
		if game.zoom == 1.:
			break
		tap(UI.MINUS)
	advance(8)
	for i in 80:
		var shot = game.rules.evaluate(game.camera, game.target)
		for step in 4:
			var delta = CENTER - shot.box.get_center()
			if not shot.box.has_area() or delta.length() < 4.:
				break
			drag(delta.clamp(Vector2(-290, -155), Vector2(290, 155)))
			shot = game.rules.evaluate(game.camera, game.target)
		if shot.ok:
			return true
		advance(2)
	return false

func play_round(n):
	var total = 0
	var best = {}
	var pixels = PackedByteArray()
	advance(5)
	check(game.phase == "ready" and game.score == 0 and not game.done and game.rules.elapsed == 0., "ready is untimed")
	check(game.last.is_empty() and game.best.is_empty() and game.index == 0, "clean album")
	if n == 0:
		await capture("ready")
	tap(UI.START)
	if not check(game.phase == "play", "start"): return
	if n == 0:
		await check_controls()
	for i in 3:
		check(game.index == i and game.target == game.cards[i], "current observation card")
		if not check(aim(), "reachable species " + str(game.target)): return
		var prediction = game.rules.evaluate(game.camera, game.target)
		# Favor the second tank to exercise best-shot restoration across tanks.
		if i == 1:
			for step in 4:
				tap(UI.PLUS)
				var closer = game.rules.evaluate(game.camera, game.target)
				if closer.points <= prediction.points:
					tap(UI.MINUS)
					break
				prediction = closer
		if not check(prediction.ok, "clear view " + str(game.target)): return
		if n < 2:
			await capture("aim_" + str(game.target))
		var pose = game.rules.fish.duplicate(true)
		tap(UI.SNAP)
		total += prediction.points
		if not check(game.phase == "photo" and game.score == total, "shutter awards preview points"): return
		check(game.last.fish == pose and game.last.id == game.target, "shutter pose saved")
		check(not prediction.get("tip", "").is_empty() and game.last.get("tip") == prediction.tip, "preserve framing tip")
		if best.is_empty() or game.last.points > best.points:
			best = game.last.duplicate(true)
		advance(15)
		check(not game.done and game.rules.fish == pose, "photo freezes time")
		if n < 2:
			await capture("photo_" + str(game.target))
			if visual and best.id == game.target:
				pixels = game.view.get_texture().get_image().get_data()
		tap(UI.SNAP)
		check(game.score == total and game.phase == "photo", "no double shutter")
		tap(UI.NEXT)
	if not check(game.phase == "best" and not game.done and game.best == best, "best of three"): return
	check(game.tank == best.tank and game.target == best.id and game.zoom == best.zoom
		and game.pan == best.pan and game.tilt == best.tilt, "restore winning lens")
	for f in best.fish:
		check(game.art._models[f.id].position == f.pos, "review restores 3D pose")
	if n < 2:
		check(best.tank != game.last.tank, "review across tanks")
		await capture("best_" + str(n))
		if visual:
			check(not pixels.is_empty() and pixels == game.view.get_texture().get_image().get_data(), "exact best frame")
	cancel_tap(UI.NEXT)
	check(game.phase == "best" and not game.done and game.score == total, "canceled finish")
	tap(UI.NEXT)
	tap(UI.NEXT)
	tap(UI.SNAP)
	advance(20)
	check(game.done and game.score == total and total > 0 and total <= 300, "finish and lock result")

func run():
	var args = OS.get_cmdline_user_args()
	var playing = "--play" in args
	visual = "--visual" in args
	if (not playing and "--smoke" not in args) or ((visual or playing) and DisplayServer.get_name() == "headless"):
		printerr("Use --smoke for checks, or a graphical session for --visual or --play.")
		host.free()
		quit(2)
		return
	root.add_child(host)
	host.set_process(playing)
	host.set_process_input(playing)
	if playing:
		root.focus_exited.connect(func():
			if not game.done and not host.stopped: host.action(PAUSE))
		return
	var original = host.desk.s.duplicate(true)
	var viewport = weakref(game.view)
	var camera = weakref(game.camera)
	check(game.view.own_world_3d and game.camera.current, "private world")
	check_rules(game.camera)
	check_patrol(game.camera)
	var species = {}
	var rounds = Game.DECKS.size() if "--all-rounds" in args else 2
	for n in rounds:
		if n:
			mouse_tap(REPLAY)
			check(viewport.get_ref() == game.view, "no remount for replay")
		for id in game.cards:
			species[id] = true
		await play_round(n)
		if n == 1:
			check(species.size() == 6, "six different cards in two rounds")
	mouse_tap(BACK)
	game.release()
	await process_frame
	check(viewport.get_ref() == null and camera.get_ref() == null and host.get_child_count() == 0, "back and repeated release")
	game.mount(host.desk, host)
	check(game.phase == "ready" and game.score == 0 and host.get_child_count() == 1, "reopen")
	tap(UI.START)
	tap(UI.SNAP)
	tap(UI.NEXT)
	tap(UI.PLUS)
	touch("down", UI.SNAP.get_center())
	host.action(PAUSE)
	check(host.stopped and game.score > 0 and game.index == 1, "pause partway through a round")
	mouse_tap(REPLAY)
	touch("up", UI.SNAP.get_center())
	check(not host.stopped and game.phase == "ready" and game.score == 0 and game.zoom == 1
		and game.index == 0 and game.last.is_empty() and game.best.is_empty(), "replay from pause")
	game.release()
	await process_frame
	check(host.desk.s == original and host.get_child_count() == 0, "unchanged player state and clean host")
	host.free()
	print("Aquarium pass=", passed, " failures=", failed)
	quit(1 if failed else 0)
