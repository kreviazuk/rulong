extends RefCounted

const Book = preload("rules/book.gd")
const Context = preload("context.gd")
const Door = preload("art/door.gd")
const Sheet = preload("feedback/panel.gd")
const PREFIX = "visitors:"
const SOURCES = ["home", "family", "phone"]
const NOTICE_SECONDS = 12.
const COMMANDS = {
	"notice":["open", "later"],
	"offer":["accept", "defer", "decline", "later", "hint"],
	"result":["close", "inside", "hint"],
	"reply":["read", "later", "hint"],
	"expired":["cancel", "later", "hint"]
}

# Before registration only the preview host supplies a serializable copy.
# No call to Desk.open and no write of an unknown key to the permanent slot.
var data = {}
var persist = Callable()
var panel = ""
var event = {}
var choice = ""
var elapsed = 0.
var hint = false
var error = ""
var targets = {}
var door
var _ui = Sheet.new()
var _game: WeakRef
var _life: WeakRef
var _paused = false
var _saving = false
var _previous = []
var _surface = ""
var _world: WeakRef
var _request = {}
var _quiet_until = -1.
var _poll = 0.

func attach(g, f):
	release()
	if f != g.venues.coast or not g.sim.is_solo() or g.sim.source == "blocked":
		return
	if not _life or _life.get_ref() != g.sim:
		var record = g.s.extensions.get("lights", {}).get(Book.KEY, {})
		if not Book.valid(record, g.s):
			return
		data = record.duplicate()
		_life = weakref(g.sim)
	_game = weakref(g)

func _attached(g, f) -> bool:
	return _game != null and _game.get_ref() == g and _life.get_ref() == g.sim and f == g.venues.coast

func busy() -> bool:
	return panel != "" and panel != "notice"

# A read-only projection for other consumers. It never opens or resolves mail.
func latest() -> Dictionary:
	var sim = _life.get_ref() if _life else null
	if not sim or not Book.valid(data, sim.s):
		return {}
	return data.duplicate()

func _clear_gesture():
	_ui.cancel()
	targets.clear()

func _leave(g):
	_clear_gesture()
	if door:
		door.release()
		door = null
	Context.restore(_previous)
	if g:
		if busy():
			g.clear_inputs()
			g.hitboxes.clear()
		g.ui.queue_redraw()
	_world = null
	_surface = ""
	panel = ""
	event = {}
	error = ""
	choice = ""
	elapsed = 0.

func release():
	_leave(_game.get_ref() if _game else null)
	_game = null
	_request = {}
	_paused = false
	_quiet_until = -1.
	_poll = 0.
	persist = Callable()

func suspend():
	_paused = true
	_clear_gesture()
	if door:
		door.suspend()

func resume():
	_paused = false
	if door:
		door.resume()
	var g = _game.get_ref() if _game else null
	if g:
		g.ui.queue_redraw()

func _show(g, f, item, notice):
	_leave(g)
	event = item
	hint = g.language.chinese
	if notice:
		panel = "notice"
		return
	_surface = Context.surface(g, f)
	_world = weakref(Context.stage(f))
	_previous = Context.freeze(g, f)
	panel = item.phase
	if panel == "offer":
		door = Door.new()
		door.mount(g, f, event)

func _candidate(g):
	if _request.get("day") != g.s.day:
		_request = {}
	return Book.next_event(g.sim, data, _request.get("story", ""), _request.get("id", -1))

# Host buttons can specify just the source. Explicit story/id are also
# available for a particular contact and the reproducible preview.
func open(g, f, context = {}) -> bool:
	if not _attached(g, f) or _paused or _saving or busy() or not context is Dictionary:
		return false
	if context.get("source", "home") not in SOURCES:
		return false
	var story = context.get("story", "")
	var id = context.get("id", -1)
	if (story != "" and story not in Book.STORIES) or (id != -1 and not Book.Visits.D._adult(id)):
		return false
	if _request.get("day") == g.s.day and _request.get("story") == story and id == -1:
		id = _request.id
	if story != "" or id != -1:
		_request = {"day":int(g.s.day), "story":story, "id":id}
	_quiet_until = -1.
	_poll = 0.
	if not Context.available(g, f):
		_leave(g)
		return false
	var item = _candidate(g)
	if item.is_empty():
		_request = {}
		_leave(g)
		return false
	_show(g, f, item, context.get("notice", false))
	return true

func tick(g, f, dt):
	if not _attached(g, f) or _paused or g.get_tree().paused:
		return
	elapsed += dt
	if busy():
		# A quality rebuild or an external page change invalidates this camera.
		if not _world.get_ref() or _world.get_ref() != Context.stage(f) or _surface != Context.surface(g, f):
			_leave(g)
			return
		if door:
			door.tick(dt)
		return
	if not Context.available(g, f):
		if panel == "notice":
			_leave(g)
		_poll = 0.
		return
	if _quiet_until > int(g.s.day) * 1440. + g.s.time:
		return
	_poll -= dt
	if _ui.pointer != -1:
		return
	if panel == "notice" and elapsed >= NOTICE_SECONDS:
		back(g, f)
		return
	if _poll > 0. or not Context.idle(g):
		return
	_poll = 1.
	var item = _candidate(g)
	if item.is_empty():
		_request = {}
		if panel == "notice":
			_leave(g)
	elif panel == "" or item != event:
		_show(g, f, item, true)

func back(g, f) -> bool:
	if not _attached(g, f) or panel == "" or _saving:
		return false
	if panel != "result":
		# Later keeps the same caller. Reopen immediately via a secondary
		# action or let the unobtrusive reminder return an hour later.
		_request = {"day":int(g.s.day), "story":event.story, "id":event.id}
		_quiet_until = int(g.s.day) * 1440. + minf(1440., g.s.time + 60.)
	_leave(g)
	return true

func command(g, f, id) -> bool:
	if not _attached(g, f) or _paused or _saving or panel == "":
		return false
	if not id is String or not id.begins_with(PREFIX):
		return false
	var op = id.trim_prefix(PREFIX)
	if op == "back":
		return back(g, f)
	if op == "language":
		g.toggle_language()
		hint = g.language.chinese
		_clear_gesture()
		return true
	if op not in COMMANDS[panel]:
		return false
	if op in ["later", "close"]:
		return back(g, f)
	if op == "inside":
		if choice != "accept" or event.story != "visit":
			return false
		if _surface != Context.surface(g, f) or _world.get_ref() != Context.stage(f):
			_leave(g)
			return true
		if Book.Visits.visitor(g.s) != event.id or Book.Calls.active(g.s) != event.id:
			error = Book.STALE
			return true
		var who = event.id
		_leave(g)
		# Use the same tea, hobbies and keepsakes as a visit arranged by
		# the player. Opening the room itself doesn't advance the clock.
		var lights = g.venues.lights
		if not lights.opened:
			g.venues.daily.open(g)
			lights.open(g)
		if lights.opened:
			lights.push_page(g, "calls", who)
		return true
	if op == "hint":
		hint = not hint
		g.ui.queue_redraw()
		return true
	if op == "open":
		# Never substitute a different neighbor under the player's finger.
		var item = Book.next_event(g.sim, data, event.story, event.id)
		if item != event or not Context.available(g, f):
			_leave(g)
		else:
			_show(g, f, item, false)
		return true
	_clear_gesture()
	g.ui.queue_redraw()
	if _surface != Context.surface(g, f) or _world.get_ref() != Context.stage(f) or not Context.available(g, f):
		error = Book.STALE
		return true
	# A disk-backed host must bind the registered record and legacy changes
	# to one write. Saving only the legacy side would lose a declined invite.
	if g.sim.local and persist.is_null():
		error = Book.UNSAVED
		return true
	_saving = true
	error = Book.decide(g.sim, data, event, op, persist)
	_saving = false
	if error != "":
		return true
	_request = {}
	_poll = 1.
	if op == "read" and event.choice == "defer":
		var due = Book.next_event(g.sim, data)
		if not due.is_empty():
			_show(g, f, due, false)
			return true
	if op in ["read", "cancel"]:
		_leave(g)
		return true
	panel = "result"
	choice = op
	elapsed = 0.
	door.decide(op)
	if choice == "accept" and event.story == "visit":
		Context.arrive(g, f, event.id)
	return true

# A page can change between two input events, before the next tick.
# Only the surface that drew the reminder owns those hit boxes.
func notice_visible(g, f) -> bool:
	return panel == "notice" and Context.available(g, f)

func draw(g, f) -> bool:
	if not _attached(g, f) or panel == "":
		return false
	if panel == "notice":
		if not notice_visible(g, f):
			_clear_gesture()
			return false
		_surface = Context.surface(g, f)
	var origin = g.origin
	g.origin = Vector2.ZERO
	targets.clear()
	_ui.draw(g, self)
	g.origin = origin
	return busy()

func capture_input(g, f, e) -> bool:
	if not _attached(g, f) or panel == "":
		return false
	if panel == "notice" and (not notice_visible(g, f) or _surface != Context.surface(g, f)):
		_clear_gesture()
		return false
	if _paused:
		return busy()
	var blocking = busy()
	var handled = _ui.capture(g, f, self, e)
	return blocking or handled
