extends Node

# Mounted once under the game so focus and exit notifications also cancel gestures.
const Activity = preload("res://scripts/features/bay33/watersports/main.gd")
const PAGE = "screen/watersports"
const RENT = "watersports:rent"
var desk
var game
var pauses = {}
var ignore_window_focus = false

func install(g):
	var v = g.venues
	v.add_screen("watersports", paint, back, command)
	ignore_window_focus = g.testing and "--visual" in OS.get_cmdline_user_args()
	v.inputs.push_front(self)
	v.tickers.append(self)
	g.add_child(self)

func available(g):
	var p = g.venues.pastimes
	var f = g.venues.coast
	return game == null and g.page == p.PAGE and g.sim.is_solo() \
		and p.mode == "fish" and not p.fishing and f.guide.destination < 0 and p.location(g, "fish")

func button(g):
	if available(g):
		g.button(474, 12, 177, 45, Activity.rental_label(g.language.chinese),
			g.venues.pastimes.C + RENT, g.GOLD, "", 17, true)

func open(g):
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
	# Visual checks may run behind another desktop window.
	if what == NOTIFICATION_APPLICATION_PAUSED or (not ignore_window_focus and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT):
		pauses[what] = true
		game.suspend()
	elif what == NOTIFICATION_APPLICATION_RESUMED or (not ignore_window_focus and what == NOTIFICATION_WM_WINDOW_FOCUS_IN):
		pauses.erase(NOTIFICATION_APPLICATION_PAUSED if what == NOTIFICATION_APPLICATION_RESUMED else NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		if pauses.is_empty():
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
	pauses.clear()
	desk = null
	g.venues.coast.stage.set_rendering(true)
