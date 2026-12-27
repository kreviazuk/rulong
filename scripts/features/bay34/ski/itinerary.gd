extends RefCounted

# Both the original Sky Tickets desk and the newer terminal can own this
# destination. Keep that very desk alive, including its camera and itinerary.
const Trips = preload("res://scripts/features/lights/trips.gd")
const Terminal = preload("res://scripts/features/bay33/terminal/main.gd")
const FROSTPINE := 2
var _desk
var _owner
var _view: SubViewport
var _mode: int

static func arrived(h) -> bool:
	if h == null or h.key != "trips" or h.sim == null or not h.sim.is_solo():
		return false
	if h.sim.source == "blocked" or h.sim.choosing or not is_same(h.sim.s, h.s):
		return false
	var d = h.data
	return d is Dictionary and (h.game is Trips or h.game is Terminal) and d.get("d") == FROSTPINE \
		and d.get("p") in [3, 4] and is_same(h.s.extensions.get("lights", {}).get("trips"), d) \
		and Trips.valid(d, h.s)

static func available(g) -> bool:
	if not is_instance_valid(g) or g.venues.lights == null:
		return false
	var lights = g.venues.lights
	return lights.opened and g.page == lights.PAGE and lights.desk.sim == g.sim \
		and arrived(lights.desk) and g.get_node_or_null("FrostpineLift") == null

func hold(h, g) -> bool:
	if not available(g) or h != g.venues.lights.desk or not g.sim.valid(g.s):
		return false
	_desk = h
	_owner = h.game
	var trips = _owner.flight.trips if _owner is Terminal else _owner
	if trips.world:
		_view = trips.world.viewport
		_mode = _view.render_target_update_mode
	g.clear_inputs()
	g.pressed_on = ""
	g.dragged = false
	g.venues.lights.suspend()
	freeze()
	return true

func current(g) -> bool:
	if _desk == null or not is_instance_valid(g):
		return false
	var lights = g.venues.lights
	return lights.opened and g.page == lights.PAGE and lights.desk == _desk and _desk.game == _owner \
		and _desk.data.get("d") == FROSTPINE and _desk.data.get("p") in [3, 4]

func freeze():
	# The host can receive a focus-in notification while another view covers it.
	if _owner is Terminal and not _owner.paused:
		_owner.suspend()
	if is_instance_valid(_view) and _view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func restore(g):
	if current(g):
		g.clear_inputs()
		if _owner is Terminal and g.venues.lights._terminal_pauses.is_empty():
			_owner.resume()
		if is_instance_valid(_view) and not (_owner is Terminal and _owner.paused):
			_view.render_target_update_mode = _mode
	_desk = null
	_owner = null
	_view = null
