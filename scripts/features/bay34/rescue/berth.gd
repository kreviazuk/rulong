extends RefCounted

# Retain the exact Harbor Dash lobby while the rescue boat is out.
const Activity = preload("main.gd")
const Desk = preload("res://scripts/features/lights/desk.gd")
const ACTION = "rescue:desk"
const OFFER = Rect2(518, 2, 162, 44)

var desk
var game
var speaker = Callable()
var stop_speaker = Callable()
var _hall
var _race_view
var _race_update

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
	g.ui.draw_set_transform(origin(g))
	game.draw(desk)
	g.ui.draw_set_transform(Vector2.ZERO)

func offer(g, label):
	var lights = g.venues.lights
	var h = lights.desk
	h.btn(518, 2, 162, 44, Activity.label(g.language.chinese), "a4e1cf", "173f48", 17)
	g.hit(offer_rect(g), lights.C + ACTION)
	h.text(label, 838, 24, 17, "ffdb8d", 290)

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
	game.back()
	if game.leaving:
		unmount(g)

func unmount(g):
	if game == null:
		return
	# Touch, Back and the controller all leave through this path. Only a
	# successful tow in this visit increments the mission counters.
	var earned = game.leaving and desk.sim == g.sim and game.completed.max() > 0
	game.release()
	game = null
	desk = null
	var lights = g.venues.lights
	if lights.opened and _hall == lights.desk.game and _hall.mode == "paused":
		if is_instance_valid(_race_view):
			_race_view.render_target_update_mode = _race_update
		_hall.back(lights.desk)
		if g.page == lights.PAGE:
			_reset_inputs(g)
	_hall = null
	_race_view = null
	if earned and g.venues.passport != null:
		g.venues.passport.settle(g, "rescue")

func release():
	if game:
		game.release()
	game = null
	desk = null
	_hall = null
	_race_view = null
