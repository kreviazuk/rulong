extends Node

# Local router for the 0.33 scene. The real life uses a unique test slot.
# Never pass the proposed extension to Life.save or open a Desk for it.
const Book = preload("res://scripts/features/bay34/mystery/rules/book.gd")
const ENTRY = "mystery:street"
var g
var f
var m
var slot = ""
var manual = false
var paused = {}
var finger = -1
var press = ""
var fail_write = false
var writes = 0

# Keep the existing HUD layout, with one action at a door. The site menu
# also offers the old door action. Other street activities keep priority.
class StreetHUD extends "res://scripts/quiet_ui.gd":
	var service

	func action_button(game, label, command, icon_key=""):
		if command.begins_with("screen/coast/door:"):
			var candidate = service.nearby(game, game.venues.coast)
			if not candidate.is_empty():
				super.action_button(game, candidate.label, candidate.id, "compass")
				return
		super.action_button(game, label, command, icon_key)

func boot(tree, service, path, interactive):
	slot = path
	manual = interactive
	g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(true, slot, true)
	if g.sim.choosing:
		g.sim.choose_start("solo")
	g.sim.s.pace = false
	tree.root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	if "--zh" in OS.get_cmdline_user_args():g.toggle_language()
	f = g.venues.coast
	g.add_child(self)
	set_process(manual)
	set_process_input(manual)
	g.ui.draw.disconnect(g.paint)
	g.ui.draw.connect(paint)
	g.quiet = StreetHUD.new()
	mount(service)

func mount(service):
	m = service
	g.quiet.service = m
	m.attach(g, f)
	m.persist = store
	var d = read_copy()
	if d != null:m.restore(g, d)
	g.ui.queue_redraw()

func read_copy():
	if not FileAccess.file_exists(slot + ".case"):return {}
	var record = JSON.parse_string(FileAccess.get_file_as_string(slot + ".case"))
	if not record is Dictionary or not record.get("extensions") is Dictionary:return null
	var town = record.extensions.get("lights")
	if not town is Dictionary or not town.has(Book.KEY):return null
	var d = town[Book.KEY]
	town.erase(Book.KEY)
	if not g.sim.valid(record) or not Book.valid(d, record) or not Book.valid(d, g.s):return null
	return d

func store(data):
	if g.sim.source == "blocked" or not g.sim.valid(g.s) or not Book.valid(data, g.s):return false
	if read_copy() == null or fail_write:return false
	var copy = g.s.duplicate(true)
	var town = copy.extensions.get_or_add("lights", {})
	if town.has(Book.KEY):return false
	town[Book.KEY] = data
	var file = FileAccess.open(slot + ".tmp", FileAccess.WRITE)
	if not file:return false
	file.store_string(JSON.stringify(copy))
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	var dir = DirAccess.open("user://")
	if not ok or dir.rename(slot + ".tmp", slot + ".case") != OK:return false
	writes += 1
	return true

func _process(dt):
	if not paused.is_empty():return
	g.view = g.get_viewport().get_visible_rect().size
	dt = clampf(dt, .0001, .067)
	if not m.tick(g, f, dt):g._process(dt)
	g.ui.queue_redraw()

func at_desk():
	var lights = g.venues.lights
	return g.page == lights.PAGE and lights.desk.key == "cases" and lights.desk.game.index == -1

func paint():
	if m.page != "":
		g.hitboxes.clear()
		g.origin = Vector2.ZERO
		m.draw(g, f)
		return
	g.paint()
	if at_desk():
		g.origin = g.venues.lights.origin(g)
		g.button(343, 2, 189, 44, m.ui.t(g, "Street cases"), ENTRY, g.GOLD, "compass", 17, true)
		g.origin = Vector2.ZERO

func launch(id):
	if id == ENTRY:
		if at_desk():m.open(g, f, {})
	else:m.activate(g, f, id)

func _input(e):
	if not paused.is_empty():return
	if m.capture_input(g, f, e) or m.page != "":return
	if e is InputEventKey and e.keycode in [KEY_ENTER, KEY_SPACE]:
		for hit in g.hitboxes:
			if hit[1].begins_with("mystery:"):
				if e.pressed and not e.echo:launch(hit[1])
				return
	var touch = e is InputEventScreenTouch
	var mouse = e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT
	if touch or mouse:
		var id = e.index if touch else 99
		var target = g.get_hit(e.position)
		if e.pressed and finger < 0 and target.begins_with("mystery:"):
			finger = id
			press = target
			return
		if finger == id:
			finger = -1
			if not e.canceled and target == press:launch(press)
			press = ""
			return
	if (e is InputEventScreenDrag and e.index == finger) or (e is InputEventMouseMotion and finger == 99):return
	g._input(e)

func focus_out(what):
	paused[what] = true
	finger = -1
	press = ""
	g.clear_inputs()
	m.suspend()

func focus_in(what):
	paused.erase(what)
	if paused.is_empty():m.resume()

func _notification(what):
	if not manual or m == null:return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:focus_out(what)
		NOTIFICATION_APPLICATION_RESUMED:focus_in(NOTIFICATION_APPLICATION_PAUSED)
		NOTIFICATION_WM_WINDOW_FOCUS_IN:focus_in(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		NOTIFICATION_WM_CLOSE_REQUEST:shutdown()

func shutdown():
	manual = false
	set_process(false)
	set_process_input(false)
	g.ui.draw.disconnect(paint)
	m.release()
	if g.venues.lights.opened:g.venues.lights.release(g)
	f.close(g)
	g.queue_free()
