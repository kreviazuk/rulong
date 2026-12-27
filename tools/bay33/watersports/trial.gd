extends Node

# Preview adapter only. White Beach still owns a single nearby action. The
# activity gets its own page and input priority only after a second tap.
const Activity = preload("res://scripts/features/bay33/watersports/main.gd")
const PAGE = "screen/watersports"
const RENT = "watersports:rent"
var desk
var game
var scripted = false

func install(g):
	var v = g.venues
	v.add_screen("watersports", paint, back, command)
	v.screens.pastimes.run = hobbies
	v.screens.pastimes.command = choose
	v.inputs.push_front(self)
	v.tickers.append(self)
	g.add_child(self)

func available(g):
	var p = g.venues.pastimes
	var f = g.venues.coast
	return g.testing and game == null and g.page == p.PAGE and g.sim.is_solo() \
		and p.mode == "fish" and not p.fishing and f.guide.destination < 0 and p.location(g, "fish")

func hobbies(g):
	g.venues.pastimes.draw(g)
	if available(g):
		g.button(474, 12, 177, 45, Activity.rental_label(g.language.chinese),
			g.venues.pastimes.C + RENT, g.GOLD, "", 17, true)

func choose(g, op):
	if op != RENT:
		g.venues.pastimes.command(g, op)
		return
	if not available(g):
		return
	g.venues.pastimes.stage.release()
	var f = g.venues.coast
	f.next_point = null
	f.stage.set_rendering(false)
	g.pressed_on = ""
	g.dragged = false
	desk = g.venues.lights.Desk.new()
	desk.sim = g.sim
	desk.s = g.s
	desk.ui = g.ui
	# No Desk.open(), so nothing is added to extensions.lights.
	desk.begin(Activity, {})
	game = desk.game
	game.mount(desk, g)
	g.display(PAGE)

static func origin(g):
	return ((g.view - Vector2(1000, 500)) * .5).round()

func paint(g):
	g.ui.draw_set_transform(origin(g))
	game.draw(desk)
	g.ui.draw_set_transform(Vector2.ZERO)

func tick(g, dt):
	if game == null:
		return
	if g.page != PAGE:
		unmount(g)
		return
	desk.step(dt)
	_check_exit(g)

func capture_input(g, e):
	if e is InputEventScreenTouch and e.canceled and e.index == g.tap_id and g.page == g.venues.pastimes.PAGE \
			and g.pressed_on == g.venues.pastimes.C + RENT:
		g.tap_id = -1
		g.pressed_on = ""
		return true
	if game == null or g.page != PAGE:
		return false
	game.capture_input(g, g.venues.coast, e)
	_check_exit(g)
	return true

func back(g):
	if game != null and g.page == PAGE:
		var e = InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = true
		capture_input(g, e)

func command(g, op):
	if op == "back":
		back(g)

func _notification(what):
	if game == null:
		return
	# Allow unattended captures in a background window. Application pause
	# and resume still go through the very same callbacks during tests.
	if what == NOTIFICATION_APPLICATION_PAUSED or (not scripted and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT):
		game.suspend()
	elif what == NOTIFICATION_APPLICATION_RESUMED or (not scripted and what == NOTIFICATION_WM_WINDOW_FOCUS_IN):
		game.resume()
	elif what == NOTIFICATION_EXIT_TREE:
		game.release()

func _check_exit(g):
	if game != null and game.leaving:
		unmount(g)
		g.display(g.venues.pastimes.PAGE)

func unmount(g):
	if game == null:
		return
	game.release()
	game = null
	desk = null
	g.venues.coast.stage.set_rendering(true)
