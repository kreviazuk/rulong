extends Node

# Only in the trial process. Keep the installed Gallery, its five stops
# and Fossil Lab intact. Row four of the Tour sheet is unused in 0.34.1.
const Activity = preload("res://scripts/features/bay35/dubbing/main.gd")
const OPEN = "screen/visit/dubbing:open"

var g
var game
var scripted := false
var voice
var background := false
var unfocused := false
var saved := {}


func attach(owner, automatic):
	g = owner
	scripted = automatic
	g.venues.screens.visit.run = draw
	g.venues.screens.visit.command = command
	g.venues.screens.visit.close = back
	set_process(not scripted)


func at_tour():
	var visit = g.venues.visit
	return g.page == visit.PAGE and visit.active() and visit.focus < 0 and g.room == 13 \
		and visit.selected_room == 13 and g.sim.is_solo() and not g.workshop.busy()


func draw(_owner):
	if game != null: return
	g.venues.visit.draw(g)
	if at_tour():
		g.button(22, 313, 805, 70, Activity.entry_label(g), OPEN, g.TEAL, "sound", 19, true)


func command(_owner, op):
	if game != null: return
	if op != "dubbing:open":
		g.venues.visit.command(g, op)
		return
	if not g.testing or not at_tour(): return
	saved = {
		"running": g.is_processing(), "input": g.is_processing_input(), "focus": g.focus,
		"visible": g.ui.visible, "disabled": g.get_viewport().disable_3d,
	}
	# No learning.tick, camera movement, store activity or clock in the booth.
	g.set_process(false)
	g.set_process_input(false)
	g.get_viewport().disable_3d = true
	g.ui.hide()
	g.clear_inputs()
	g.pressed_on = ""
	g.hitboxes.clear()
	g.focus = -1
	game = Activity.new()
	game.start(self)
	if voice != null: game.voice = voice
	game.mount(self, g)
	if background or unfocused: game.suspend()


func back(_owner):
	if game == null: g.venues.visit.back(g)
	elif not game.back(): close_dubbing()


func close_dubbing():
	if game == null: return
	game.release()
	game = null
	g.get_viewport().disable_3d = saved.disabled
	g.ui.visible = saved.visible
	g.focus = saved.focus
	g.clear_inputs()
	g.pressed_on = ""
	g.set_process(saved.running)
	g.set_process_input(saved.input)
	g.ui.queue_redraw()
	saved.clear()


func _process(dt):
	if game != null:
		g.view = get_viewport().get_visible_rect().size
		game.tick(self, minf(dt, .067))


func _input(event):
	if game == null: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back(g)


func _notification(what):
	# Automation injects both notifications explicitly, independent of which
	# desktop window happens to be foreground during concurrent test runs.
	if not scripted: lifecycle(what)


func lifecycle(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED: background = true
		NOTIFICATION_APPLICATION_RESUMED: background = false
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: unfocused = true
		NOTIFICATION_WM_WINDOW_FOCUS_IN: unfocused = false
		_: return
	if game == null: return
	if background or unfocused: game.suspend()
	else: game.resume()
