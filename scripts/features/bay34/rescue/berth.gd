extends Node

# Trial adapter installed by play.gd. Only this instance of the Lights page
# gets an extra offer. Leave the Quay desk alive so Resume is lossless.
const Activity = preload("main.gd")
const Desk = preload("res://scripts/features/lights/desk.gd")
const ACTION = "rescue:desk"
const OFFER = Rect2(518, 2, 162, 44)

var desk
var game
var speaker = Callable()
var stop_speaker = Callable()
var _previous = {}
var _hall
var _race_view
var _race_update
var _pauses = {}
var _automated = false

func install(g):
	var v = g.venues
	var screen = v.screen_for(v.lights.PAGE)
	if is_inside_tree() or screen.is_empty() or is_instance_of(screen.run.get_object(), get_script()):
		return
	_previous = screen.duplicate()
	screen.merge({"run":paint, "command":command, "close":back}, true)
	_automated = g.testing and ("--auto" in OS.get_cmdline_user_args() or "--visual" in OS.get_cmdline_user_args())
	v.inputs.push_front(self)
	v.tickers.append(self)
	g.add_child(self)

static func origin(g):
	return ((g.view - Vector2(1000, 500)) * .5).round()

static func offer_rect(g):
	return Rect2(origin(g) + OFFER.position, OFFER.size)

func available(g):
	var lights = g.venues.lights
	var f = g.venues.coast
	return game == null and lights.opened and g.page == lights.PAGE and lights.quay_id == 27 \
		and lights.Harbor.offer(lights) == "yacht" and not lights.desk.game.game.done \
		and f.active and f.mode == "walk" and g.room < 0 and f.primary(g) == "quay:27" \
		and g.sim.is_solo() and is_same(g.s, g.sim.s) and g.sim.source != "blocked" and not g.sim.choosing

func paint(g):
	if game:
		g.ui.draw_set_transform(origin(g))
		game.draw(desk)
		g.ui.draw_set_transform(Vector2.ZERO)
		return
	_previous.run.call(g)
	if not available(g):
		return
	# The original bar reserves everything past Free sailing for the clock.
	# Redistribute only that region, preserving the actual day, time and cash.
	var lights = g.venues.lights
	g.origin = origin(g)
	g.ui.draw_rect(g.rect(512, 0, 488, 50), Color("153849"))
	g.button(OFFER.position.x, OFFER.position.y, OFFER.size.x, OFFER.size.y,
		Activity.label(g.language.chinese), lights.C + ACTION, g.MINT, "", 17, true)
	var label = g.sim.day_label() + "    " + g.sim.time_label() + "      $" + str(g.s.cash)
	if lights.desk.time < lights.desk.until:
		label = lights.desk.message
	g.txt(label, 838, 24, 17, Color("ffdb8d"), 1, 290)

func command(g, op):
	if game:
		if op == "back":
			back(g)
	elif op == ACTION:
		board(g)
	else:
		_previous.command.call(g, op)

func board(g):
	var lights = g.venues.lights
	if not available(g) or lights.finger >= 0 or g.tap_id >= 0:
		return
	_hall = lights.desk.game
	lights.suspend()
	_race_view = _hall.game.scene.view
	if is_instance_valid(_race_view):
		_race_update = _race_view.render_target_update_mode
		_race_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_reset_inputs(g)
	desk = Desk.new()
	desk.sim = g.sim
	desk.s = g.s
	desk.ui = g.ui
	desk.begin(Activity, {})
	game = desk.game
	game.speaker = speaker
	game.stop_speaker = stop_speaker
	game.mount(desk, g)

func _reset_inputs(g):
	g.clear_inputs()
	g.dragged = false
	g.pressed_on = ""
	g.focus = -1
	g.hitboxes.clear()
	g.ui.queue_redraw()

func tick(g, dt):
	if game == null:
		return
	var lights = g.venues.lights
	if g.page != lights.PAGE or lights.desk.game != _hall or not lights.opened:
		unmount(g)
		return
	if not game.paused:
		desk.step(dt)
	if game.leaving:
		unmount(g)

func capture_input(g, e):
	if game == null or g.page != g.venues.lights.PAGE:
		return false
	game.capture_input(g, g.venues.coast, e)
	if game.leaving:
		unmount(g)
	return true

func back(g):
	if game == null:
		_previous.close.call(g)
	else:
		game.back()
		if game.leaving:
			unmount(g)

func unmount(g):
	if game == null:
		return
	game.release()
	game = null
	desk = null
	_pauses.clear()
	var lights = g.venues.lights
	if lights.opened and _hall == lights.desk.game and _hall.mode == "paused":
		if is_instance_valid(_race_view):
			_race_view.render_target_update_mode = _race_update
		_hall.back(lights.desk)
		if g.page == lights.PAGE:
			_reset_inputs(g)
	_hall = null
	_race_view = null

func _notification(what):
	if game == null:
		return
	# Automated rendering can run behind a second editor window.
	if what == NOTIFICATION_APPLICATION_PAUSED or (not _automated and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT):
		_pauses[what] = true
		game.suspend()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_pauses.erase(NOTIFICATION_APPLICATION_PAUSED if what == NOTIFICATION_APPLICATION_RESUMED else NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		if _pauses.is_empty() and game.paused:
			game.resume()

func _exit_tree():
	var g = get_parent()
	if not is_instance_valid(g):
		return
	unmount(g)
	var v = g.venues
	v.inputs.erase(self)
	v.tickers.erase(self)
	var screen = v.screen_for(v.lights.PAGE)
	if screen.get("run") == paint:
		screen.merge(_previous, true)
	_previous.clear()
