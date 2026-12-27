extends Node

# Runtime-only adapter. The sixth position on Gallery's five-stop Tour is
# empty in v0.33. Keep the real museum page, visited stops and its camera.
const Desk = preload("res://scripts/features/lights/desk.gd")
const Book = preload("res://scripts/features/bay34/fossil/rules/book.gd")
const Activity = preload("res://scripts/features/bay34/fossil/main.gd")
const OPEN = "screen/visit/fossil:open"

var g
var desk
var game
var copy := {}
var scripted := false
var deny_save := false
var writes := 0
var _running := false
var _hero := false
var _focus := -1
var _background := false
var _unfocused := false

func prepare():
	g = load("res://main.tscn").instantiate()
	g.set_meta("workshop_preview",true)
	g.sim = g.Life.new(false)
	g.sim.choose_start("solo")
	add_child(g)
	g.s.pace = false
	if "--zh" in OS.get_cmdline_user_args(): g.toggle_language()
	# A temporary spawn at the street door. No teleport inside the museum.
	var coast = g.venues.coast
	coast.point = coast.guide.goal(coast.stage.district, 13)
	coast.guide.frame_stop(coast, 13)
	coast.stage.update(0., coast.point, coast.heading, false, true)
	g.venues.screens.visit.run = draw
	g.venues.screens.visit.command = command
	g.venues.screens.visit.close = back
	g.venues.inputs.push_front(self)

func _tour():
	var visit = g.venues.visit
	return g.room == 13 and g.page == visit.PAGE and visit.active() and visit.focus < 0 \
		and visit.selected_room == 13 and g.sim.is_solo()

func draw(_owner):
	if game != null:
		g.ui.draw_set_transform(game.origin)
		game.draw(desk)
		g.ui.draw_set_transform(Vector2.ZERO)
		return
	g.venues.visit.draw(g)
	if _tour():
		var label = Activity.entry_label(g)
		g.button(431, 233, 396, 70, label, OPEN, g.GOLD, "compass", 19, true)

func command(_owner, op):
	if game != null: return
	if op != "fossil:open":
		g.venues.visit.command(g, op)
		return
	if not _tour() or not g.testing or g.sim.local: return
	# Never open an unknown extension on the live Life or call Desk.open().
	if copy.is_empty(): copy = g.s.duplicate(true)
	var snapshot = copy.extensions.get("lights", {}).get(Book.KEY, {})
	desk = Desk.new()
	desk.sim = g.sim
	desk.s = g.s
	desk.ui = g.ui
	desk.key = Book.KEY
	desk.begin(Activity, {"fossil": snapshot, "save_fossil": _store})
	game = desk.game
	_running = not scripted
	_focus = g.focus
	_hero = g.hero.node.visible
	g.set_process(false)
	g.inside.visible = false
	g.hero.node.visible = false
	g.clear_inputs()
	g.pressed_on = ""
	g.hitboxes.clear()
	g.focus = -1
	game.mount(desk, g)
	if _background or _unfocused: game.suspend()
	g.ui.queue_redraw()

func _store(d):
	if deny_save or not Book.valid(d, g.s): return false
	var decoded = JSON.parse_string(JSON.stringify(d))
	if not Book.valid(decoded, g.s): return false
	copy.extensions.get_or_add("lights", {})[Book.KEY] = decoded
	writes += 1
	return true

func back(_owner):
	if game == null:
		g.venues.visit.back(g)
	else:
		game.back()
		if game.leaving: _leave()

func _leave():
	game.release()
	game = null
	desk = null
	g.inside.visible = true
	g.hero.node.visible = _hero
	g.focus = _focus
	g.clear_inputs()
	g.set_process(_running)
	g.ui.queue_redraw()

func _process(dt):
	if game == null: return
	g.view = g.get_viewport().get_visible_rect().size
	if not game.paused: desk.step(dt)
	if game.leaving: _leave()
	g.ui.queue_redraw()

func capture_input(_owner, event):
	if game == null: return false
	game.capture_input(g, g.venues.coast, event)
	if game.leaving: _leave()
	# No click-through or keyboard steering in the inactive visit.
	return true

func _notification(what):
	# Parallel desktop runs can steal each other's focus. Automated sessions
	# inject these signals in a fixed order through the very same handler.
	if not scripted: lifecycle(what)

func lifecycle(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED: _background = true
		NOTIFICATION_APPLICATION_RESUMED: _background = false
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = true
		NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
		_: return
	if game == null: return
	if _background or _unfocused: game.suspend()
	else: game.resume()

func close():
	if game != null: _leave()
	g.venues.friend_plans.stage.release()
	g.venues.coast.close(g)
	queue_free()
