extends RefCounted

const Book = preload("rules/book.gd")
const Street = preload("street.gd")
const PREFIX = "mystery:"
var art = preload("art/scene.gd").new()
var ui = preload("feedback/panel.gd").new()

# The host supplies an atomic save callback. Never give a proposed extension
# to Desk.open or keep a live reference to its copy of the family ledger.
var persist = Callable()
var data = {}
var page = ""
var case_id = 0
var site = -1
var which = -1
var order = []
var angle = 0.
var hint = 0
var note = ""
var _host: WeakRef
var _life
var _generation = -1
var _world = 0
var _previous = []
var _surface = ""
var _paused = false
var _writing = false
var _board_origin = ""

func _same_life(g, f):
	return _host and _host.get_ref() == g and f == g.venues.coast and is_same(g.s, _life) \
		and is_same(g.sim.s, _life) and g.sim.is_solo() and g.sim.source != "blocked" and not g.sim.choosing \
		and g.s.extensions.get("daily", {}).get("archive", []).size() == _generation

func attach(g, f):
	if f != g.venues.coast:
		return false
	if not _same_life(g, f):
		if _host:
			release()
		if g.sim.source == "blocked" or g.sim.choosing or not g.sim.is_solo() or not is_same(g.s, g.sim.s):
			return false
		var saved = g.s.extensions.get("lights", {}).get(Book.KEY, {})
		if not Book.valid(saved, g.s):
			return false
		_host = weakref(g)
		_life = g.s
		_generation = g.s.extensions.get("daily", {}).get("archive", []).size()
		data = saved.duplicate(true)
	_sync(g, f)
	return true

func restore(g, saved):
	if not _same_life(g, g.venues.coast) or _writing or not Book.valid(saved, g.s):
		return false
	if page != "":
		_close(g)
	data = saved.duplicate(true)
	_sync(g, g.venues.coast, true)
	return true

func record():
	return Book.record(data, case_id)

func _change(g, op, value = -1):
	if _writing or _paused or not _same_life(g, g.venues.coast):
		return false
	var update = Book.change(data, case_id, op, value, g.s.day)
	if update == null:
		return false
	_writing = true
	var saved = persist.is_valid() and persist.call(update.duplicate(true)) == true
	_writing = false
	if not saved:
		note = "Could not save"
		return false
	data = update
	if op in ["accept", "pause", "send"]:
		_sync(g, g.venues.coast, true)
	return true

func _sync(g, f, force = false):
	var id = f.stage.get_instance_id() if is_instance_valid(f.stage) else 0
	if _world != id:
		if page != "":
			_close(g)
		_world = id
		force = true
	if force:
		if id:
			art.sync(g, f, Street.spots(f, data))
		else:
			art.release()

func tick(g, f, dt):
	if not _same_life(g, f):
		if _host:
			release()
		return false
	if _paused:
		return page != ""
	_sync(g, f)
	if page != "" and (g.page != _surface or not Street.available(g, f)):
		_close(g)
	if page in ["item", "talk"] or (page == "" and f.active and g.page == f.PAGE and f.mode == "walk"):
		art.tick(dt)
	return page != ""

func nearby(g, f):
	if page != "" or _paused or not _same_life(g, f) or not is_instance_valid(f.stage):
		return {}
	var stop = f.stage.district.entrance(f.point)
	if stop < 0:
		return {}
	for i in Book.CASES.size():
		if stop in Book.CASES[i].sites and Book.record(data, i).active and Street.at_door(g, f, stop):
			return {"id": PREFIX + "site:" + str(stop), "label": ui.t(g, "Inspect clues"),
				"distance": f.point.distance_to(f.guide.goal(f.stage.district, stop))}
	return {}

func activate(g, f, id):
	var candidate = nearby(g, f)
	if candidate.is_empty() or id != candidate.id:
		return false
	var stop = f.stage.district.entrance(f.point)
	for i in Book.CASES.size():
		if stop in Book.CASES[i].sites and Book.record(data, i).active:
			_enter(g, f)
			case_id = i
			site = stop
			_show("site")
			return true
	return false

func open(g, f, _context):
	if page != "" or _paused or not _same_life(g, f):
		return false
	if not Street.available(g, f):
		g.notice(ui.t(g, "Finish your outing first"))
		return false
	_enter(g, f)
	_show("desk")
	return true

func _enter(g, f):
	_sync(g, f)
	g.clear_inputs()
	g.hitboxes.clear()
	_surface = g.page
	_previous = Street.freeze(f)
	g.ui.queue_redraw()

func _show(target):
	if page in ["item", "talk"]:
		art.hide_item()
	ui.cancel()
	ui.hot.clear()
	page = target
	note = ""
	hint = 0
	which = -1
	angle = 0.
	if page in ["desk", "file", "mail"]:
		site = -1

func _close(g):
	_show("")
	site = -1
	_surface = ""
	Street.unfreeze(_previous)
	if g:
		g.clear_inputs()
		g.hitboxes.clear()
		g.ui.queue_redraw()

func back(g, f):
	if page == "" or not _same_life(g, f):
		return false
	if _paused or _writing:
		return true
	match page:
		"item", "talk": _show("site")
		"file", "mail": _show("desk")
		"board": _show(_board_origin)
		"solve", "send": _show("board")
		_: _close(g)
	return true

func draw(g, f):
	if page == "" or not _same_life(g, f) or not is_instance_valid(f.stage):
		return false
	var origin = g.origin
	g.origin = Vector2.ZERO
	# Keep the desk and witness in the same frame on a tablet. Slide the
	# frozen image under the notebook without changing the street camera.
	var left = 0.
	if page == "site":
		var width = ui.site_left(g)
		var door = f.guide.goal(f.stage.district, site)
		# The station witness stands further left to clear the conductor.
		var center = Vector3(door.x - (.32 if site == 14 else 0.), 1., door.y)
		var camera = f.stage.cam
		var focus = g.view.x * .5
		if not camera.is_position_behind(center):
			focus = camera.unproject_position(center).x * g.view.x / f.stage.viewport.size.x
		left = roundf(clampf(width * .5 - focus, width - g.view.x, 0.))
	g.ui.draw_texture_rect(f.stage.viewport.get_texture(), Rect2(Vector2(left, 0), g.view), false)
	ui.draw(g, self)
	g.origin = origin
	return true

func capture_input(g, f, e):
	if page == "" or not _same_life(g, f):
		return false
	if not _paused and not _writing and g.page == _surface:
		ui.input(g, self, e)
		g.ui.queue_redraw()
	return true

func suspend():
	_paused = true
	if ui.pressed == ui.TURN:
		angle = ui.angle
		art.turn(angle)
	ui.cancel()
	art.suspend()

func resume():
	_paused = false
	art.resume()

func release():
	if page != "":
		_close(_host.get_ref() if _host else null)
	art.release()
	ui.cancel()
	ui.hot.clear()
	data = {}
	persist = Callable()
	_host = null
	_life = null
	_world = 0
	_generation = -1
	_paused = false
	order.clear()

func rotate_to(radians):
	if page == "item" and not _paused:
		angle = wrapf(radians, -PI, PI)
		art.turn(angle)

func turned():
	return page == "item" and absf(angle) >= deg_to_rad(125.)

func swap(a, b):
	if page != "board" or _paused or record().sorted or a == b or not order.has(a) or not order.has(b):
		return
	var first = order.find(a)
	var second = order.find(b)
	order[first] = b
	order[second] = a
	note = ""

func _board():
	_board_origin = page
	order = Book.CASES[case_id].order.duplicate() if record().sorted else [0, 1, 2, 3]
	_show("board")

func _visit(g, f, stop):
	if stop not in Book.CASES[case_id].sites or not record().active:
		return
	if not Street.available(g, f):
		note = "Finish your outing first"
		return
	# Only a deliberate walk releases the original desk. Back/Close never
	# rebuild a legacy screen or disturb the player's current position.
	_close(g)
	if Street.office(g):
		g.venues.lights.street(g)
	if Street.at_door(g, f, stop):
		activate(g, f, PREFIX + "site:" + str(stop))
	else:
		f.guide.start(g, f, stop)

func _scene_action(g, f, op, index):
	if not record().active or not Street.at_door(g, f, site):
		note = "Visit this door again"
		return
	var file = Book.CASES[case_id]
	match op:
		"door":
			var original = "door:" + str(site)
			_close(g)
			f.command(g, original)
		"item":
			if index in range(file.items.size()) and file.items[index].site == site:
				_show("item")
				which = index
				art.show_item(g, file.items[index])
				art.turn(0.)
		"talk":
			if index in range(file.witnesses.size()) and file.witnesses[index].site == site:
				if record().bits & (16 << index) or _change(g, "talk", index):
					_show("talk")
					which = index
					art.show_witness(g, case_id, which)

func _collect(g, f):
	if not turned() or which < 0 or not record().active:
		return
	if Book.CASES[case_id].items[which].site != site or not Street.at_door(g, f, site):
		note = "Visit this door again"
		return
	var r = record()
	if (r.bits & (1 << which) and r.review != which) or _change(g, "item", which):
		_show("site")

func _deduce(g, op, index):
	var r = record()
	match op:
		"sort":
			if r.bits == Book.ALL_CLUES and not r.sorted:
				if order != Book.CASES[case_id].order:
					note = "Check the times"
				else:
					_change(g, "sort", order)
		"card":
			if r.sorted and not r.circled:
				if index != Book.CASES[case_id].conflict:
					note = "Check the statement"
				else:
					_change(g, "circle", index)
		"next":
			if r.circled and r.review < 0:
				_show("send" if r.solved else "solve")

func choose(g, command):
	var f = g.venues.coast
	if page == "" or _paused or _writing or not _same_life(g, f) or g.page != _surface:
		return
	if not command.begins_with(PREFIX) or (command != PREFIX + "back" and not ui.hot.has(command)):
		return
	var op = command.get_slice(":", 1)
	var arg = command.get_slice(":", 2)
	var index = int(arg) if arg.is_valid_int() else -1
	note = ""
	match op:
		"close": _close(g)
		"back": back(g, f)
		"lang": g.toggle_language()
		"hint": hint = (hint + 1) % 3
		"file", "review": _show("file")
		"board":
			if page in ["file", "site"] and record().active:
				_board()
		_:
			match page:
				"desk":
					if op == "case" and index in range(Book.CASES.size()):
						case_id = index
						_show("mail" if record().ending else "file")
				"file":
					match op:
						"accept": _change(g, "accept")
						"pause":
							if _change(g, "pause"):
								_show("desk")
						"go": _visit(g, f, index)
						"next":
							if record().solved:
								_board()
								_show("send")
				"site": _scene_action(g, f, op, index)
				"item":
					if op == "flip":
						rotate_to(0. if turned() else PI)
					elif op == "take":
						_collect(g, f)
				"board": _deduce(g, op, index)
				"solve":
					if op == "solve" and _change(g, op, index) and record().solved:
						_show("send")
				"send":
					if op == "send" and _change(g, op, index):
						_show("mail")
				"mail":
					if op == "read":
						_change(g, op)
