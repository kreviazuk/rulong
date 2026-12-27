extends RefCounted

# Only the existing door can share its slot. Story prompts, appointments and
# stop-navigation commands keep priority. Never query the combined action list.
const Calls = preload("res://scripts/features/lights/call_book.gd")
const Dates = preload("res://scripts/features/first_date_book.gd")
const Book = preload("rules/book.gd")

static func office(g):
	var lights = g.venues.lights
	return lights.opened and g.page == lights.PAGE and lights.desk.key == "cases" \
		and lights.desk.game != null and lights.desk.game.index < 0 and lights.finger < 0

static func available(g, f):
	if not f.active or g.room >= 0 or f.mode != "walk" or not is_instance_valid(f.stage):
		return false
	if f.stroll.active() or f.commons.on_site or f.motor.driving:
		return false
	if f.guide.destination >= 0 or f.guide.arrival >= 0 or f.guide.story != "" or f.guide.story_arrival != "":
		return false
	if f.companions.aiming or f.companions.lens.portrait or f.companions.address.panel != "":
		return false
	var social = g.venues.social33
	if social and (social.busy() or social.visitors.panel != ""):
		return false
	if Calls.active(g.s) > 0 or g.venues.first_date.near(g):
		return false
	var date = Dates.active(g.s)
	if date.get("step") == "booked" and date.day == g.s.day and g.s.time >= Dates.START and g.s.time <= Dates.LAST:
		return false
	return office(g) or (g.page == f.PAGE and not g.venues.lights.opened)

static func at_door(g, f, site):
	if g.page != f.PAGE or not available(g, f) or not site in f.stage.district.ENTRIES:
		return false
	return f.stage.district.entrance(f.point) == site and f.primary(g) == "door:" + str(site) \
		and f.point.distance_to(f.guide.goal(f.stage.district, site)) <= 2.4

static func spots(f, data):
	var result = []
	if not is_instance_valid(f.stage):
		return result
	for i in Book.CASES.size():
		if not Book.record(data, i).active:
			continue
		var file = Book.CASES[i]
		for stop in file.sites:
			var here = {"case_id": i, "site": stop, "pos": f.guide.goal(f.stage.district, stop),
				"items": [], "witness": ""}
			for item in file.items:
				if item.site == stop:
					here.items.append(item)
			for w in file.witnesses:
				if w.site == stop:
					here.witness = w.name
			result.append(here)
	return result

# In Case Files the street has already been frozen. In the street it may
# have a reflection, or no second view at all. Restore each owner's mode.
static func freeze(f):
	var previous = []
	for view in [f.stage.viewport, f.stage.reflection]:
		if is_instance_valid(view):
			previous.append([weakref(view), view.render_target_update_mode])
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return previous

static func unfreeze(previous):
	for row in previous:
		var view = row[0].get_ref()
		if view and not view.is_queued_for_deletion():
			view.render_target_update_mode = row[1]
	previous.clear()
