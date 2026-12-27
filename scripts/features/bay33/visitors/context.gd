extends RefCounted

# A visitor is an overlay, never a new street mode or an owner of a Lights desk.
const Calls = preload("res://scripts/features/lights/call_book.gd")

static func surface(g, f) -> String:
	if not f.active or g.room >= 0 or f.motor.driving or f.stroll.active() or f.commons.on_site:
		return ""
	if not is_instance_valid(stage(f)):
		return ""
	var lights = g.venues.lights
	if lights.opened:
		if g.page != lights.PAGE or lights.finger >= 0 or not lights.desk.game:
			return ""
		var game = lights.desk.game
		match lights.desk.key:
			"phone":
				if game.tab == 0 and not (game.tip or game.remember or game.sharing):
					return "phone"
			"family":
				if game.ask == "" and game.outing < 0:
					return "family"
			"hearth":
				if game.mode in ["home", "welcome"]:
					var actor = lights.desk.data.actors.get("me", {})
					if actor.get("queue", []).is_empty():
						return "hearth"
		return ""
	if g.page != f.PAGE:
		return ""
	if f.mode == "home":
		var h = f.home
		if h.mode == "roam" and h.selected < 0 and not h.editor.trial and h.walking_to == "":
			return "home"
	elif f.mode == "walk":
		if f.guide.destination >= 0 or f.guide.story != "" or f.guide.story_arrival != "":
			return ""
		if f.companions.aiming or f.companions.lens.portrait or f.companions.address.panel != "":
			return ""
		return "walk"
	return ""

static func available(g, f) -> bool:
	return not surface(g, f).is_empty() and Calls.active(g.s) < 1 and Calls.pending(g.s) == ""

static func idle(g) -> bool:
	return g.tap_id < 0 and g.pinch_id < 0 and g.joystick_id < 0 and g.held.is_empty()

static func stage(f):
	return f.home.stage if f.mode == "home" else f.stage

# Restore exactly what the owner was rendering. In particular the phone
# already has a paused street behind it and low quality has no reflection.
static func freeze(g, f) -> Array:
	var previous = []
	var world = stage(f)
	if is_instance_valid(world):
		for view in [world.viewport, world.reflection]:
			_pause_view(view, previous)
	if surface(g, f) == "hearth":
		_pause_view(g.venues.lights.desk.game.stage.viewport, previous)
	g.clear_inputs()
	g.hitboxes.clear()
	return previous

static func _pause_view(view, previous):
	if is_instance_valid(view):
		previous.append([weakref(view), view.render_target_update_mode])
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED

static func restore(previous):
	for item in previous:
		var view = item[0].get_ref()
		if view and not view.is_queued_for_deletion():
			view.render_target_update_mode = item[1]
	previous.clear()

# Refresh the real residents before the first frame back. Street walking
# paths normally take time to reach home, but this guest is already inside.
static func arrive(g, f, who):
	if f.mode == "home" and is_instance_valid(f.home.stage):
		var h = f.home
		if h.stage.furniture != null:
			h.stage.update_guests(g, h.nav, h.editor.trial, 0.)
	elif is_instance_valid(f.stage):
		f.neighbors.update(g, f, 0.)
		var walker = f.neighbors.paths.get(who)
		if walker and walker.indoors:
			walker.route.clear()
			walker.pos = walker.anchor
			if f.neighbors.actors.has(who):
				f.neighbors.actors[who].body.visible = false
