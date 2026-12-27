extends Node

# Preview-only delegate. Keep the live Desk, terminal and destination together.
# Only the new button, modal dispatch and notification forwarding are missing
# from the shipping game. Replace the Lights tick in place to freeze Desk.time.
const Ski = preload("res://scripts/features/bay34/ski/main.gd")
const Terminal = preload("res://scripts/features/bay33/terminal/main.gd")
const ENTER = "ski:enter"
var lights
var ski
var pauses = {}
var automated = false
var injecting = false

func attach(g):
	lights = g.venues.lights
	g.add_child(self)
	g.venues.inputs.push_front(self)
	g.venues.tickers[g.venues.tickers.find(lights)] = self
	var screen = g.venues.screens.lights
	screen.command = command
	screen.close = back
	screen.run = draw

func destination():
	var game = lights.desk.game
	return game.flight.trips if game is Terminal else game

func offered(g):
	return g.page == lights.PAGE and lights.desk.key == "trips" \
		and lights.desk.data.get("d") == 2 and lights.desk.data.get("p") in [3, 4] \
		and destination().strolling and Ski.can_enter(g)

func command(g, op):
	if ski:
		if op == "back":back(g)
	elif op != ENTER:
		lights.command(g, op)
	elif offered(g) and lights.finger < 0:
		ski = Ski.new()
		ski.start(lights.desk)
		ski.mount(lights.desk, g)
		g.hitboxes.clear()
		g.ui.queue_redraw()

func back(g):
	if not ski:
		lights.back(g)
		return
	ski.release()
	ski = null
	pauses.clear()
	g.clear_inputs()
	g.hitboxes.clear()
	g.ui.queue_redraw()

func draw(g):
	if not ski:
		lights.draw(g)
		if offered(g):
			g.origin = lights.origin(g)
			g.button(509, 64, 145, 51, Ski.entry_label(g), lights.C + ENTER, g.GOLD, "", 17, true)
		return
	g.origin = Vector2.ZERO
	lights.desk.ui = g.ui
	ski.draw(lights.desk)
	lights.desk.ui = null

func tick(g, dt):
	if not ski:
		lights.tick(g, dt)
		return
	ski.tick(lights.desk, dt)
	if ski.leaving:back(g)

func capture_input(g, e):
	if ski:
		ski.capture_input(g, g.venues.coast, e)
		if ski.leaving:back(g)
		return true
	# The lift is in the gap between the trail heading and Vista. Route
	# just this control through the game's usual press/release hit testing.
	if g.page != lights.PAGE or lights.desk.key != "trips" or lights.finger >= 0:return false
	var touch = e is InputEventScreenTouch
	var mouse = e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT
	if not (touch or mouse):return false
	if g.get_hit(e.position) != lights.C + ENTER and (g.tap_id < 0 or g.pressed_on != lights.C + ENTER):return false
	if touch and e.canceled:
		g.clear_inputs()
	else:
		g.handle_press(e.index if touch else 99, e.position, e.pressed)
	return true

func _notification(what):
	# Another automated desktop trial can take focus mid-gesture. Return
	# focus to this sandbox only. Explicit test notifications still run.
	if automated and not injecting and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		get_parent().notification.call_deferred(NOTIFICATION_WM_WINDOW_FOCUS_IN)
		return
	if not ski:return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			pauses[what] = true
			ski.suspend()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			pauses.erase(NOTIFICATION_APPLICATION_PAUSED if what == NOTIFICATION_APPLICATION_RESUMED else NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			if pauses.is_empty():ski.resume()

func _exit_tree():
	if ski:ski.release()
	ski = null
	lights = null
