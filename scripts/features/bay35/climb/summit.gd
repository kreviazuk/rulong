extends RefCounted

# The street and its position-save hook stay alive underneath the activity.
# Reuse the postcard's exact gate instead of adding a new world coordinate.
var _stage
var _views := []
var _outdoors := false
var _companions := false

static func available(g) -> bool:
	if not is_instance_valid(g) or g.sim == null or not g.sim.is_solo():
		return false
	var f = g.venues.coast
	return f != null and f.active and is_instance_valid(f.stage) and g.page == f.PAGE \
		and f.mode in ["walk", "menu"] and f.guide.destination < 0 and not f.stroll.active() \
		and g.venues.sun.spot(f) == g.venues.sun.SUMMIT and g.get_node_or_null("CloudPeakWall") == null

func hold(g) -> bool:
	if not available(g):
		return false
	var f = g.venues.coast
	_stage = f.stage
	for view in [_stage.viewport, _stage.reflection]:
		if is_instance_valid(view):
			_views.append([view, view.render_target_update_mode])
	_outdoors = f.integrated and not f.outdoors._paused
	_companions = f.integrated and not f.companions.paused
	_clear(g)
	freeze(g)
	return true

func _clear(g):
	g.clear_inputs()
	g.pressed_on = ""
	g.dragged = false

func current(g) -> bool:
	if not is_instance_valid(g) or not is_instance_valid(_stage):
		return false
	var f = g.venues.coast
	return f.active and f.stage == _stage and g.page == f.PAGE

func freeze(g):
	var f = g.venues.coast
	_stage.set_rendering(false)
	if f.integrated:
		if not f.outdoors._paused:
			f.outdoors.suspend()
		if not f.companions.paused:
			f.companions.suspend(g, f)

func restore(g):
	if current(g):
		var f = g.venues.coast
		_clear(g)
		if _outdoors:
			f.outdoors.resume()
		if _companions:
			f.companions.resume()
		for pair in _views:
			if is_instance_valid(pair[0]) and not pair[0].is_queued_for_deletion():
				pair[0].render_target_update_mode = pair[1]
		g.ui.queue_redraw()
	_views.clear()
	_stage = null
	_outdoors = false
	_companions = false
