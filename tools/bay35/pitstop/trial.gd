extends Node

# Local preview only. The original Garage tour has five stops, leaving the
# last tile of row three free. No new street action or persistent Desk key.
const Activity = preload("res://scripts/features/bay35/pitstop/main.gd")
const OPEN = "screen/visit/pitstop:open"

var g
var ui
var game
var scripted := false
var spoken: Array[String] = []
var _disabled := false
var _processing := false
var _focus := -1
var _background := false
var _unfocused := false

func attach(owner_game, automated: bool):
	g = owner_game
	ui = g.ui
	scripted = automated
	set_process(not scripted)
	g.venues.screens.visit.run = draw
	g.venues.screens.visit.command = command
	g.venues.screens.visit.close = back
	g.venues.inputs.push_front(self)

func at_tour() -> bool:
	var visit = g.venues.visit
	return g.testing and g.sim.is_solo() and g.room == 7 and g.site == 7 and g.venues.key_at(7) == "garage" \
		and g.page == visit.PAGE and visit.active() and visit.selected_room == 7 and visit.focus < 0 \
		and visit.floor_plan.stops.size() == 5

func draw(_owner):
	if game != null:
		game.draw(self)
		return
	g.venues.visit.draw(g)
	if at_tour():
		g.button(431, 233, 396, 70, Activity.entry_label(g), OPEN, g.GOLD, "cab", 19, true)

func command(_owner, op):
	if game != null: return
	if op != "pitstop:open":
		g.venues.visit.command(g, op)
		return
	if not at_tour(): return
	_processing = g.is_processing()
	_disabled = g.get_viewport().disable_3d
	_focus = g.focus
	g.set_process(false)
	g.get_viewport().disable_3d = true
	g.focus = -1
	g.clear_inputs()
	g.pressed_on = ""
	g.hitboxes.clear()
	game = Activity.new()
	game.start(self)
	game.mount(self, g)
	if _background or _unfocused: game.suspend()
	ui.queue_redraw()

# The automated and manual preview never call system speech.
func pitstop_voice(line: String):
	spoken.append(line)

func back(_owner):
	if game == null:
		g.venues.visit.back(g)
		return
	game.back()
	if game.closed: leave()

func leave():
	if game == null: return
	game.release()
	game = null
	g.get_viewport().disable_3d = _disabled
	g.focus = _focus
	g.clear_inputs()
	g.pressed_on = ""
	g.hitboxes.clear()
	g.set_process(_processing)
	ui.queue_redraw()

func _process(dt):
	if game == null: return
	g.view = g.get_viewport().get_visible_rect().size
	if not game.paused: game.tick(self, dt)
	if game.closed: leave()
	ui.queue_redraw()

func capture_input(_owner, event):
	if game == null: return false
	game.capture_input(g, g.venues.coast, event)
	if game.closed: leave()
	return true

func _notification(what):
	# Other desktop windows may take focus while CI runs. Scripted runs inject
	# paired life-cycle signals through the same handler as the manual preview.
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

func _exit_tree():
	if game != null: game.release()
