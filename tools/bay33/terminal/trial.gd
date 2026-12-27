extends Node

# Preview-only wiring. Both entrances use the shipping Desk, the registered
# trips key and the real town. The game owns the activity and every save.
const ENTRY = "res://scripts/features/bay33/terminal/main.gd"
const DOOR = "terminal:enter"
const LANGUAGE = "terminal:language"
const STATION = 19
var game
var from_street := false
var automated := false

func create(root, slot = ""):
	var args = OS.get_cmdline_user_args()
	if "--smoke" not in args or "--coast" not in args:
		printerr("Run with -- --smoke --coast")
		return null
	var g = load("res://main.tscn").instantiate()
	# Interactive runs have no disk slot. Only the unattended suite requests
	# a unique, short-lived slot to exercise the real save and reload code.
	g.sim = g.Life.new(slot != "", slot, true)
	if not g.sim.choose_start("solo"):
		g.free()
		return null
	g.s = g.sim.s
	g.s.pace = false
	root.add_child(g)
	g.add_child(self)
	if "--zh" in args:
		g.toggle_language()
	var coast = g.venues.coast
	coast.point = coast.guide.goal(coast.stage.district, STATION)
	coast.guide.frame_stop(coast, STATION)
	coast.stage.update(0., coast.point, coast.heading, false, true)
	g.venues.inputs.push_front(self)
	g.venues.tickers.append(self)
	g.venues.screens.coast.run = _street
	g.venues.screens.coast.command = _station
	g.venues.screens.lights.command = _command
	g.venues.screens.lights.close = _back
	g.venues.screens.lights.run = _draw
	return g

func _near(g):
	var coast = g.venues.coast
	return g.page == coast.PAGE and coast.active and coast.mode == "walk" \
		and g.room < 0 and g.sim.is_solo() and not g.venues.lights.opened \
		and coast.guide.destination < 0 and coast.action(g) in ["", "airport"] \
		and coast.point.distance_to(coast.guide.goal(coast.stage.district, STATION)) <= 2.5

func _street(g):
	g.venues.coast.draw(g)
	if _near(g):
		g.quiet.action_button(g, "Sky Tickets", g.venues.coast.CMD + DOOR, "play_stars")

func _station(g, op):
	if op != DOOR:
		g.venues.coast.command(g, op)
	elif _near(g):
		_launch(g, true)

func _command(g, op):
	var lights = g.venues.lights
	if _active(g):
		if op == "back":
			_back(g)
		elif op == LANGUAGE and lights.finger < 0:
			g.toggle_language()
	elif op == "trips" and lights.opened and lights.city and lights.desk.key == "" and g.sim.is_solo():
		_launch(g, false)
	else:
		lights.command(g, op)

func _launch(g, street):
	var lights = g.venues.lights
	var coast = g.venues.coast
	if not g.testing or not g.sim.valid(g.s) or g.sim.source == "blocked" or game != null:
		return
	from_street = street
	if street:
		coast.guide.clear()
		coast.next_point = null
		coast.stage.set_rendering(false)
		lights.opened = true
	else:
		lights.suspend()
		lights.trail.append(lights.desk)
	lights.desk = lights.Desk.new()
	lights.desk.open(g.sim, "trips", load(ENTRY))
	game = lights.desk.game
	game.mount(lights.desk, g)
	g.display(lights.PAGE)

func _active(g):
	var lights = g.venues.lights
	return game != null and g.page == lights.PAGE and lights.opened and lights.desk.game == game

func _back(g):
	var lights = g.venues.lights
	if not _active(g):
		lights.back(g)
	elif not game.back(lights.desk) or game.leaving:
		_leave(g)

func _leave(g):
	var lights = g.venues.lights
	game = null
	if from_street:
		lights.street(g)
	else:
		lights.close_page()
		lights.desk = lights.trail.pop_back()
		g.display(lights.PAGE)

func tick(g, _dt):
	if game == null:
		return
	if not _active(g):
		game = null
	elif game.leaving:
		_leave(g)

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		if game != null:
			game.resume()
	# An automated visual run may lose desktop focus to another test window.
	# The suite injects a separate pause/resume pair on the real game node.
	if automated and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and game != null:
		game.resume.call_deferred()

# Preserve the existing 500-high legacy destination canvas. The terminal's
# 50-high toolbar is top-aligned on tablets and uses all remaining height.
func origin(g):
	var lights = g.venues.lights
	var o = lights.origin(g)
	if lights.desk.data.p < 3:
		o.y = 0
	return o + Vector2(0, 50)

func _draw(g):
	var lights = g.venues.lights
	var h = lights.desk
	if not _active(g) or h.data.p >= 3:
		lights.draw(g)
		return
	var o = origin(g)
	g.origin = Vector2(o.x, 0)
	h.ui = g.ui
	g.ui.draw_set_transform(o)
	game.draw(h)
	g.ui.draw_set_transform(g.origin)
	h.box(-o.x, 0, g.view.x, 50, "153849")
	h.btn(12, 2, 112, 44, "Back", "fff3d5", "234553", 17)
	g.hit(g.rect(12, 2, 112, 44), lights.C + "back")
	h.text(lights.TITLES.trips, 235, 24, 21, "ffdf99", 188)
	var status = g.sim.day_label() + "    " + g.sim.time_label() + "      $%d" % g.s.cash
	h.text(h.message if h.time < h.until else status, 590, 24, 18, "fff5d8", 504)
	h.btn(860, 2, 128, 44, g.language.next_label(), "c9eee0", "173f48", 16)
	g.hit(g.rect(860, 2, 128, 44), lights.C + LANGUAGE)
	g.ui.draw_set_transform(Vector2.ZERO)
	h.ui = null

func capture_input(g, e):
	if not _active(g):
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_SPACE] and _near(g):
			_station(g, DOOR)
			return true
		return false
	if game.paused:
		return true
	var lights = g.venues.lights
	var h = lights.desk
	if e is InputEventKey:
		if e.keycode in [KEY_ESCAPE, KEY_B]:
			if e.pressed and not e.echo:
				_back(g)
			return true
		if h.data.p < 3:
			game.keyboard(h, e)
			return true
	if h.data.p >= 3:
		return false
	# Same single active pointer as Lights.touch, but include the extra
	# playfield at either side or below the original 1000 x 450 rectangle.
	var pointer = 99
	var kind = "move"
	if e is InputEventScreenTouch:
		pointer = e.index
		kind = "cancel" if e.canceled else ("down" if e.pressed else "up")
	elif e is InputEventScreenDrag:
		pointer = e.index
	elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
		kind = "down" if e.pressed else "up"
	elif not (e is InputEventMouseMotion and e.device != -1):
		return false
	if lights.finger < 0:
		if g.tap_id >= 0 or e.position.y < 50 or kind != "down":
			return false
		lights.finger = pointer
	elif pointer != lights.finger:
		return true
	if kind in ["up", "cancel"]:
		lights.finger = -1
	h.event(kind, e.position - origin(g))
	return true

func close(g):
	if g.venues.lights.opened:
		g.venues.lights.release(g)
	g.venues.coast.close(g)
	game = null
	g.sim.local = false
	g.queue_free()
