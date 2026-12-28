extends "res://tools/bay35/climb/play.gd"

const Run = preload("res://scripts/features/bay35/climb/rules/run.gd")
const Controls = preload("res://scripts/features/bay35/climb/feedback/controls.gd")
const OUTPUT = "res://docs/screenshots/bay35/climb/"
var out := ""
var route_id := 1
var targets := 0
var nearest := INF
var pre_nodes := 0
var pre_views := 0
var peak_draws := 0
var peak_nodes := 0
var peak_label := ""
var pictures := []

func run():
	visual = "--visual" in OS.get_cmdline_user_args()
	_rules()
	_occlusion()
	if not await boot(true):
		return
	if visual:
		var pixels := DisplayServer.window_get_size()
		out = OUTPUT + "%dx%d/" % [pixels.x, pixels.y]
		if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) == OK, "shot folder"):
			await finish("Climb tests")
			return
	await _native()
	for route in [1, 0, 2]:
		if failed or not await _tour(route):
			break
	if not failed:
		await _cold()
	check(targets == 61, "play all solutions including repeated move after slip")
	if visual:
		check(pictures.size() >= 7, "render full set")
		print("Climb captures ", out, " ", pictures)
		print("Climb peak observed draws=", peak_draws, " nodes=", peak_nodes, " at ", peak_label)
	await finish("Cloud Peak climb")

func _rules():
	for route in 3:
		var r := Run.new()
		r.begin(route, false)
		var beta := r.solution(route)
		var anchor_pose := {}
		var leans := {}
		var span := 0.0
		for action in beta:
			var before: int = r.s.moves
			check(r.hint() == action, "coach matches reproducible path")
			leans[action[2]] = true
			check(r.shift(action[2]) == "" and r.check(action[0], action[1]) == "", "legal " + str(action))
			if not check(r.move(action[0], action[1]) == "" and r.s.moves == before + 1, "committed move"):
				break
			for i in 4:
				var contact: Vector3 = r.s.holds[r.s.grip[i]]
				span = maxf(span, contact.z)
				check(contact.distance_to(r.s.hip + Run.JOINTS[i]) <= Run.REACH[i] + .0001, "limb fits")
			if r.s.checkpoint == r.s.moves:
				anchor_pose = r.s.duplicate(true)
		check(beta.size() >= 10 and r.s.won and not anchor_pose.is_empty(), "solved route %d" % route)
		check(leans.size() >= 2 and span > .20 and r.s.falls == 0, "lean, roof and stamina")
		var top := r.s.duplicate(true)
		r.fall()
		check(not r.undo() and r.move(0, 0) != "" and r.shift(0) != "" and top == r.s, "locked finish")
		print("Beta ", route, " moves=", beta.size(), " belay=", r.s.checkpoint, " stamina=", r.s.stamina)
	var trial := Run.new()
	trial.begin(1, false)
	var initial := trial.s.duplicate(true)
	for bad in [[-1, 0, "invalid"], [0, 1000, "invalid"], [2, 2, "same"], [0, 1, "occupied"],
			[1, 5, "reach"], [0, 5, "cross"]]:
		check(trial.move(bad[0], bad[1]) == bad[2] and trial.s == initial, "reject " + bad[2])
	trial.move(3, 4)
	trial.shift(1)
	trial.move(2, 3)
	trial.shift(0)
	check(trial.check(1, 5) == "reach", "new feet still need weight transfer")
	trial.shift(1)
	check(trial.move(1, 5) == "", "weight transfer unlocks the same hold")
	var fatigue := Run.new()
	fatigue.begin(0, false)
	for i in 60:
		var result := fatigue.move(3, 4 if i % 2 == 0 else 3)
		if result == "stamina":
			break
		if not check(result == "", "alternate real feet until tired"):
			break
	check(fatigue.s.falls == 1 and fatigue.s.stamina == 100 and fatigue.s.moves == 0, "fatigue auto-catch")
	fatigue.begin(0, true)
	for i in 60:
		check(fatigue.move(3, 4 if i % 2 == 0 else 3) == "", "untimed practice")
	check(fatigue.s.stamina == 100 and fatigue.s.falls == 0, "practice unlimited")

func _occlusion():
	# Use an isolated projection to force two holds onto the same ray. The
	# playable camera avoids this configuration on the recommended paths.
	var controls := Controls.new()
	var p := Vector2(240,250)
	var sample := {"phase":"climb", "menu":false, "size":Vector2(1000,500), "selected":1,
		"covered":[], "points":[p,p], "s":{"grip":[2,3,4,5]}}
	for masked in [false,true]:
		var hot := {}
		if masked:
			hot["climb:side"] = Rect2(p - Vector2(8,8),Vector2(16,16))
			sample.points.pop_back()
		controls.pointer(2,"down",p,hot,sample)
		var command := controls.pointer(2,"up",p,hot,sample)
		check(command == (["climb:side"] if masked else []), "toolbar and overlapping depth reject a hold")
	controls.pointer(2,"down",p,{},sample)
	check(controls.pointer(2,"up",p,{},sample) == ["climb:hold",1,0], "unobscured control target")

func _native():
	# Original option is still a real postcard, not a mock.
	street("sun")
	await frames()
	tap("postcard")
	await frames()
	check(g.page == g.venues.sun.PAGE and g.venues.sun.place == 20 and not h.menu, "original postcard intact")
	g.back()
	await frames(3)
	check(h.available() and not a, "return from postcard")
	street("sun")
	await frames()
	tap("close")
	await frames()
	check(not h.menu and h.available() and g.is_processing_input(), "dismiss secondary menu")

func _views() -> int:
	return root.find_children("*", "SubViewport", true, false).size()

func _tour(route: int) -> bool:
	route_id = route
	if route != 1:
		for command in ["menu", "settings", "level:%d" % route, "light:%d" % (2 if route == 2 else 0)]:
			if not street(command):
				return false
			await frames(3)
		if not check(f.quality == route and f.stage.quality == route and h.available(), "native quality setting"):
			return false
		if not baseline():
			return false
	if route == 0 and not g.language.chinese or route != 0 and g.language.chinese:
		g.toggle_language()
		await frames()
	pre_nodes = get_node_count()
	pre_views = _views()
	nearest = INF
	if not await enter() or not await choose(route, route == 0):
		return false
	check(_views() == pre_views + 1 and a.vp.own_world_3d, "one independent viewport")
	check(a.m.chinese == g.language.chinese and a.m.night == (route == 2), "language and time of day")
	print("Climb q=", f.quality, " pixels=", a.vp.size, " nodes=", pre_nodes, " -> ", get_node_count(),
		" views=", pre_views, " -> ", _views())
	if not await climb(route):
		return false
	check(a.m.matched == a.m.s.moves, "one English cue credit per move")
	if route == 0:
		check(a.m.s.stamina == 100 and a.m.best.is_empty(), "practice does not count toward best")
	else:
		check(a.m.best.get(route) == a.m.s.moves, "local best")
	if route == 1:
		await _replay()
	await exit_wall()
	check(_views() == pre_views and get_node_count() == pre_nodes, "return to baseline nodes and views")
	print("Climb q=", f.quality, " after nodes=", get_node_count(), " views=", _views(), " closest projected spacing=", nearest)
	return failed == 0

func place_limb(action: Array, use_drag: bool) -> bool:
	lean(action[2])
	var rig = a._world.climber
	for i in 4:
		var contact: Vector3 = a.m.s.holds[a.m.s.grip[i]]
		check(rig.limbs[i][2].global_position.distance_to(contact) < .001, "boot or palm rests on hold")
	var p: Vector2 = a.point(action[1])
	var gap := INF
	for id in a.m.points.size():
		if id != action[1]:
			gap = minf(gap, p.distance_to(a.point(id)))
	nearest = minf(nearest, gap)
	check(gap >= 10.0, "distinct projected target at quality %d (%.2f)" % [f.quality, gap])
	var placed := super.place_limb(action, use_drag)
	if placed:
		targets += 1
		advance(.10)
		for i in 4:
			var at: Vector3 = rig.limbs[i][2].global_position
			var target: Vector3 = a.m.s.holds[a.m.s.grip[i]]
			if i == action[0]:
				var previous: Vector3 = a.m.previous.holds[a.m.previous.grip[i]]
				check(at.distance_to(previous) > .001 and at.distance_to(target) > .001, "one limb arcs free")
			else:
				check(at.distance_to(target) < .001,"three remaining contacts carry weight")
	return placed

func opening(route: int) -> bool:
	if route == 0:
		if rect("calm").has_area():
			tap("calm")
			check(a.m.calm, "reduced motion on low quality")
		tap("limb3")
		advance(.5)
		await observe("practice")
		tap("limb0")
		return true
	if route == 2:
		advance(.55)
		await observe("night")
		return check(a.m.rain, "rainy night follows coast preview")
	if not await super.opening(route):
		return false
	await observe("too-far")
	press(KEY_1)
	check(a.m.selected == 0, "keyboard chooses left hand")
	mouse_click(a.point(5))
	check(a.m.reason == "cross" and a.m.s.moves == 0, "crossed left hand rejected")
	var line_count: int = h.speech.size()
	tap("repeat")
	check(h.speech.size() == line_count + 1 and not h.speech.back().is_empty(), "repeat routed to simulated speaker")
	tap("language")
	advance(.2)
	check(g.language.chinese and a.m.chinese, "real language switch in the wall")
	tap("repeat")
	check(h.speech.size() == line_count + 2 and h.speech[-1] == h.speech[-2], "same English target in Chinese")
	tap("hint")
	check(a.m.guided and a.m.hint == a.run.solution(1)[0], "English suggestion points to valid start")
	var front: Vector2 = a.point(5)
	tap("side")
	advance(.85)
	check(a.m.side and front.distance_to(a.point(5)) > 3., "side view changes projected depth")
	tap("limb3")
	advance(.15)
	await observe("side")
	tap("side")
	advance(.85)
	await _interruptions()
	if not super.place_limb([3, 4, 0], false):
		return false
	advance(.18)
	check(a.m.motion > 0 and a.m.motion < 1, "limb in transit")
	tap("limb2")
	finger(a.point(3))
	check(a.m.s.moves == 1, "no second move in flight")
	advance(.45)
	tap("undo")
	advance(.60)
	check(a.m.s.moves == 0 and a.m.s.stamina == 100 and a.m.s.grip == [0,1,2,3], "undo pose and energy")
	await frames()
	return failed == 0

func mouse_click(p: Vector2):
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.pressed = down
		root.push_input(event, true)

func _notify(what):
	g._notification(what)
	h.focus_event(what)

func _interruptions():
	var origin := rect("limb3").get_center()
	var p: Vector2 = a.point(4)
	touch(13, origin, true)
	drag(13, p, p - origin)
	touch(14, p, true)
	touch(14, p, false)
	touch(13, p, false, true)
	check(a.m.s.moves == 0, "second pointer and canceled drag ignored")
	touch(13, origin, true)
	drag(13, p, p - origin)
	_notify(Node.NOTIFICATION_APPLICATION_PAUSED)
	var clock = a.m.clock
	advance(.6)
	check(a.paused and a.m.clock == clock and a.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"pause holds motion and viewport")
	unchanged("after background save")
	_notify(Node.NOTIFICATION_APPLICATION_RESUMED)
	touch(13, p, false)
	check(not a.paused and a.m.s.moves == 0 and a.vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS,
		"orphan release on resume ignored")
	press(KEY_ESCAPE)
	await frames()
	if not check(a.m.menu and a.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED, "escape pauses"):
		return
	# A modal may put a button on the same pixel, so choose another visible
	# grip when necessary. World input must be disabled under the whole sheet.
	for id in a.m.reachable:
		var candidate: Vector2 = a.point(id)
		if not Rect2(Vector2.ZERO, g.view).has_point(candidate):
			continue
		if not _covered(candidate):
			finger(candidate)
			break
	check(a.m.menu and a.m.s.moves == 0, "modal blocks the wall")
	tap("resume")
	advance(.2)
	check(not a.m.menu, "resume after overlay")

func _covered(p: Vector2) -> bool:
	for id in ["resume", "exit", "routes", "language", "calm", "back"]:
		if rect(id).has_point(p):
			return true
	return false

func _replay():
	var state = a.m.s.duplicate(true)
	var start = a.m.yaw
	var p: Vector2 = g.view * .5
	var dx := Vector2(112, 0)
	touch(4, p, true)
	drag(4, p + dx, dx)
	touch(4, p + dx, false)
	advance(.5)
	check(not is_equal_approx(start, a.m.yaw), "drag summit panorama")
	tap("replay")
	advance(.71)
	check(a.m.phase == "replay" and a.m.clips >= 3, "replay with key moves")
	await observe("replay")
	advance(11.)
	check(a.m.phase == "summit" and a.m.total == 1 and a.m.s == state, "replay cannot settle again")
	tap("replay")
	advance(.45)
	tap("skip")
	advance(.15)
	check(a.m.phase == "summit" and a.m.total == 1, "skipping leaves same score")

func _cold():
	route_id = -1
	if not await enter() or not await choose(1, false):
		return
	for i in 3:
		if not super.place_limb([3,4,0], false):
			return
		advance(.57)
		tap("retry")
		advance(1.2)
		check(a.m.s.falls == i + 1 and a.m.s.moves == 0, "consecutive retry")
	if not super.place_limb([3,4,0], false):
		return
	advance(.2)
	_notify(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	unchanged("during move")
	await unload()
	if not await launch(true):
		return
	check(g.sim.source == "primary" and g.sim.valid(g.s) and stored() == anchor.disk, "cold load after focus loss")
	if not is_instance_valid(f.stage):
		check(f.mode == "home" and f.home.stage != null, "valid restored home")
		f.leave_home(g)
		await frames(3)
	check(h.available() and f.point.distance_to(anchor.point) < .01 and camera().is_equal_approx(anchor.camera),
		"restore original summit after closing mid-reach")
	if not baseline() or not await enter():
		return
	check(a.m.total == 0 and a.m.s.moves == 0 and a.m.s.falls == 0, "temporary scores clear on restart")
	await exit_wall()

func observe(label: String):
	if not visual or route_id < 0:
		return
	var names = [
		{"practice":"practice-low-zh"},
		{"door":"door-en", "too-far":"reach-en", "side":"side-zh", "reach":"traverse-zh",
		 "slip":"belay-zh", "summit":"summit-zh", "replay":"replay-zh"},
		{"night":"rain-high-en", "summit":"summit-high-en"}
	]
	if not names[route_id].has(label):
		return
	var name: String = names[route_id][label]
	await frames(3)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var nodes := get_node_count()
	if a:
		var wall = a.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		print("View ", name, " draws=", draws, " wall visible draws=", wall, " nodes=", nodes, " views=", _views())
		if draws > peak_draws:
			peak_draws = draws
			peak_nodes = nodes
			peak_label = name
	var img := root.get_texture().get_image()
	if check(img != null and not img.is_empty() and img.save_jpg(out + name + ".jpg", .93) == OK, "capture " + name):
		pictures.append(name)
