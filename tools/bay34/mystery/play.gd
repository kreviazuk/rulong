extends SceneTree

# -- --smoke --coast opens Case Files. Add --auto for a hands-free playthrough.
# The tests and manual preview share the same input handler and real game.
const Host = preload("host.gd")
const Service = preload("res://scripts/features/bay34/mystery/main.gd")
const Book = Host.Book
const M = "mystery:"
const C = "screen/coast/"
const L = "screen/lights/"
const OFFICE = [C+"menu", C+"daily", "screen/daily/lights", L+"explore", L+"cases"]
var args = OS.get_cmdline_user_args()
var slot = "user://mystery-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var h
var g
var f
var m
var checks = 0
var failed = 0
var extra = false
var visual = false
var old_cases = {}
var fault = Fault.new()

class Fault extends Logger:
	var found = false

	func _log_error(_fn:String, _file:String, _line:int, _code:String, _reason:String, _notify:bool, kind:int, _trace:Array[ScriptBacktrace])->void:
		if kind in [ERROR_TYPE_SCRIPT, ERROR_TYPE_SHADER]:found = true

func _init():
	run.call_deferred()

func run():
	await start("--auto" not in args)

func start(manual):
	if "--smoke" not in args or "--coast" not in args:
		printerr("Please pass -- --smoke --coast with an isolated HOME.")
		quit(2)
		return
	for suffix in ["", ".writing", ".bak", ".tmp", ".case"]:
		if FileAccess.file_exists(slot + suffix):
			quit(2)
			return
	seed(3429)
	OS.add_logger(fault)
	boot()
	if manual:
		if await buttons(OFFICE) and h.at_desk():
			print("Case Files > Street cases. After sending your reply, use the clock > Home & Lodging > Inn. Sleep, then return via My Life > Town Life > More in town > Case Files.")
			h.manual = true
			h.set_process(true)
			h.set_process_input(true)
			return
		check(false, "open manual preview")
	else:
		check(await journey(), "full journey completed")
	h.shutdown()
	for i in 4:await process_frame
	check(not fault.found, "no script or shader errors")
	OS.remove_logger(fault)
	print("Mystery ", "tests" if extra else "play", " checks=", checks, " failures=", failed)
	quit(int(failed > 0))

func boot():
	h = Host.new()
	h.boot(self, slot, false)
	g = h.g
	f = h.f
	m = h.m
	check(g.testing and g.slots == null and g.language.path == "" and g.sim.is_solo() and g.sim.path == slot and g.sim.source == "primary", "isolated solo life")

func check(ok, label):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL mystery ", label)
		if is_instance_valid(g):
			printerr("  ", g.page, " / ", f.mode, " / ", m.page, " / ", m.note, " / ", m.ui.hot.keys(), " / ", g.hitboxes.map(func(b):return b[1]))
	return ok

# JSON loads integral values as floats. Round-trip both sides
# to compare against live dictionaries with Godot's native integer counters.
func same_json(a, b):
	return JSON.parse_string(JSON.stringify(a)) == JSON.parse_string(JSON.stringify(b))

func frame():
	h._process(.033)
	await process_frame
	RenderingServer.force_draw(false)

func point(p, down, mouse=false, cancel=false, id=3):
	var e
	if mouse:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.device = 0
	else:
		e = InputEventScreenTouch.new()
		e.index = id
	e.pressed = down
	e.canceled = cancel
	e.position = p
	h._input(e)

func move(p):
	var e = InputEventScreenDrag.new()
	e.index = 3
	e.position = p
	h._input(e)

func tap(p, mouse=false):
	point(p, true, mouse)
	point(p, false, mouse)

func target(key):
	if m.page != "":return m.ui.hot.get(key, Rect2())
	if key.begins_with("mystery:site:"):key = C + key
	for hit in g.hitboxes:
		if hit[1] == key and g.get_hit(hit[0].get_center()) == key:return hit[0]
	return Rect2()

func click(key, mouse=false):
	await frame()
	var box = target(key)
	if not check(box.has_area() and Rect2(Vector2.ZERO, g.view).encloses(box), "tap %s %s" % [key, box]):return false
	tap(box.get_center(), mouse)
	return true

func buttons(keys):
	for key in keys:
		if not await click(key):return false
	return true

func shot(_label):
	pass

func before_cases():
	return true

func site_checks(_id):
	return true

func item_checks(_turn):
	return true

func after_sleep():
	return true

func walk(id):
	var start_at = f.point
	var goal = f.guide.goal(f.stage.district, id)
	if not check(f.guide.destination == id and not m.page and start_at.distance_to(goal) > 2.4, "start on foot to " + str(id)):return false
	var progress = 0
	for n in 2600:
		if f.guide.destination < 0:break
		var a = f.point
		h._process(.065)
		if a != f.point:progress += 1
		if a.distance_to(f.point) > .46 or (f.active and f.stage._blocked(f.point)):
			return check(false, "unsafe step %s to %s" % [a, f.point])
		# Batch movement for CI, leaving the automatic playthrough visible.
		if not extra and n % 8 == 7:await process_frame
	print("WALK ", id, "  ", start_at, " -> ", f.point, "  steps=", progress)
	return check(progress > 0 and f.guide.destination == -1 and f.point.distance_to(goal) < .26, "arrived at " + str(id))

func visit(id):
	var before = f.point
	if not await click(M+"go:"+str(id)):return false
	if not check(f.point == before, "no teleport"):return false
	if m.page == "site":return check(m.site == id, "already at review site")
	if not await walk(id):return false
	for n in 24:h._process(.05)
	await frame()
	var candidate = m.nearby(g, f)
	var key = M+"site:"+str(id)
	if not check(candidate.get("id") == key and candidate.distance < .26 and not candidate.label.is_empty(), "eligible door "+str(id)):return false
	check(f.primary(g) == "door:"+str(id) and g.hitboxes.size() == 2 and target(key).has_area(), "one visible candidate besides clock")
	if extra and not await site_checks(id):return false
	if not await click(key):return false
	return check(m.page == "site" and m.site == id and m.nearby(g, f).is_empty(), "opened correct street corner")

func inspect(i, review=false):
	if not await click(M+"item:"+str(i)):return false
	await frame()
	var turn = target(M+"turn")
	if not check(m.page == "item" and turn.has_area() and not target(M+"take").has_area(), "must turn to inspect the back"):return false
	if extra and not review and not await item_checks(turn):return false
	if review:
		if not await click(M+"flip", true):return false
	else:
		var half = Vector2(turn.size.x*.25, 0)
		var p = turn.get_center()
		point(p-half, true)
		for step in range(-3, 5):move(p+half*(step*.25))
		point(p+half, false)
	if not check(m.turned(), "back stamp revealed"):return false
	if not review and i in [0, 1]:await shot("stamp-%d-%d" % [m.case_id, i])
	if not await click(M+"take"):return false
	return check(m.page == "site" and m.record().bits & (1 << i) and m.record().review == -1, "verified item "+str(i))

func gather(file, stops):
	for site in stops:
		if m.page == "site" and not await click(M+"file"):return false
		if not await visit(site):return false
		if site == 14:await shot("station-menu")
		for i in file.items.size():
			if file.items[i].site == site and not await inspect(i):return false
		for i in file.witnesses.size():
			if file.witnesses[i].site != site:continue
			if not await click(M+"talk:"+str(i), true):return false
			if not check(m.page == "talk" and m.record().bits & (16 << i), "took a witness statement"):return false
			if i == 0:
				if not await click(M+"hint"):return false
				await shot("witness-"+str(m.case_id))
			if not await click(M+"back"):return false
	return check(m.record().bits == 63 and m.page == "site", "four exhibits and two witnesses")

func timeline(file):
	if not await click(M+"board"):return false
	if not check(m.page == "board" and m.order != file.order, "unsorted evidence"):return false
	if not await click(M+"sort"):return false
	check(not m.record().sorted, "wrong timeline leaves case open")
	for i in file.order.size():
		var id = file.order[i]
		if m.order[i] == id:continue
		await frame()
		var a = target(M+"card:"+str(id)).get_center()
		var b = target(M+"card:"+str(m.order[i])).get_center()
		point(a, true)
		move(a.lerp(b, .5))
		move(b)
		point(b, false)
		if not check(m.order[i] == id, "dragged timeline card "+str(id)):return false
	if not await click(M+"sort"):return false
	if not check(m.record().sorted, "confirmed chronology"):return false
	if not await click(M+"card:"+str((file.conflict+1)%4)):return false
	check(not m.record().circled, "wrong conflict leaves case open")
	await frame()
	var center = target(M+"card:"+str(file.conflict)).get_center()
	point(center+Vector2(24, 0), true)
	for j in range(1, 17):move(center+Vector2.from_angle(j*TAU/16.)*24.)
	point(center+Vector2(24, 0), false)
	if not check(m.record().circled, "circled contradiction with touch"):return false
	await shot("timeline-"+str(m.case_id))
	return true

func commit_once(key):
	await frame()
	var p = target(key).get_center()
	var before = m.data.duplicate(true)
	var old = g.s.duplicate(true)
	var saved = h.writes
	var snapshot = FileAccess.get_file_as_string(slot)
	h.fail_write = true
	if not await click(key):return false
	check(m.data == before and g.s == old and h.writes == saved and FileAccess.get_file_as_string(slot) == snapshot, "rollback on failed " + key)
	h.fail_write = false
	if not await click(key):return false
	var after = m.data.duplicate(true)
	var committed = g.s.duplicate(true)
	tap(p)
	return check(h.writes == saved+1 and m.data == after and g.s == committed and before != after and same_json(m.data, h.read_copy()), "one durable transaction despite second tap "+key)

func explain(file, ending):
	if not await buttons([M+"next", M+"solve:"+str((file.solution+1)%3)]):return false
	if not check(m.page == "solve" and m.record().review == file.conflict and not m.record().solved, "incorrect explanation requires recheck"):return false
	await shot("recheck-"+str(m.case_id))
	if not await click(M+"review"):return false
	if not await visit(file.items[file.conflict].site):return false
	if not await inspect(file.conflict, true):return false
	if not await buttons([M+"board", M+"next", M+"solve:"+str(file.solution)]):return false
	if not check(m.page == "send" and m.record().solved, "explanation supported"):return false
	if not await commit_once(M+"send:"+str(ending)):return false
	await frame()
	check(m.page == "mail" and m.record().ending == ending+1 and m.record().day == g.s.day and not target(M+"read").has_area(), "reply is due tomorrow")
	if not await click(M+"close"):return false
	await frame()
	return check(m.page.is_empty() and f.active and g.page == f.PAGE and m.nearby(g, f).is_empty() and target(C+f.primary(g)).has_area(), "street action returned")

func overnight():
	var day = g.s.day
	if not await buttons([C+"menu", C+"lodging", C+"inn"]):return false
	if not await walk(3):return false
	if not check(g.room == 3 and g.page == "site", "entered original inn"):return false
	if not await buttons(["sleep", "restnight"]):return false
	if not check(g.s.day == day+1 and g.page == "diary" and g.sim.saved, "slept and saved at the inn"):return false
	if not await buttons(["back", "leave"]):return false
	await frame()
	return await after_sleep()

func complete(i, route):
	if not await click(M+"case:"+str(i)):return false
	if not m.record().active and not await click(M+"accept"):return false
	var file = Book.CASES[i]
	if not await gather(file, route):return false
	if not await timeline(file):return false
	if not await explain(file, i):return false
	if not await overnight():return false
	if not await buttons(OFFICE+[Host.ENTRY, M+"case:"+str(i)]):return false
	if not await commit_once(M+"read"):return false
	await shot("letter-"+str(i))
	if not check(m.record().read and m.page == "mail", "received keepsake"):return false
	return await click(M+"back")

func journey():
	if not await buttons(OFFICE) or not h.at_desk():return false
	if not await before_cases():return false
	old_cases = g.s.extensions.lights.cases.duplicate(true)
	if not await click(Host.ENTRY, true):return false
	if not await complete(0, [4, 2, 11]):return false
	if extra and not await complete(1, [24, 12, 14]):return false
	var data = m.data.duplicate(true)
	for i in 3:
		if not await buttons([M+"close", Host.ENTRY]):return false
		check(m.page == "desk" and same_json(m.data, data), "repeated exit and re-entry")
	if not await click(M+"close"):return false
	check(h.at_desk() and same_json(old_cases, g.s.extensions.lights.cases) and same_json(g.s.extensions.lights[Book.KEY], data) and g.sim.valid(g.s), "original cases and valid life retained")
	return true
