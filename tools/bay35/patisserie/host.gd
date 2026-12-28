extends Node

# Preview-only wiring. Keep the real bakery, save hook and input dispatcher.
const Desk = preload("res://scripts/features/lights/desk.gd")
const Main = preload("res://scripts/features/bay35/patisserie/main.gd")
const PAGE = "screen/patisserie"
const ENTRY = "ext/bakery/patisserie"
var desk
var spoken = []
var automatic = false
var _saved = {}
var _speaking = false
var _paused = false
var _unfocused = false

func install(g, slot, auto):
	if not g.testing or g.slots != null or not g.sim.local or g.sim.path != slot:
		return false
	if not slot.begins_with("user://qa-patisserie-") or not g.sim.is_solo():
		return false
	automatic = auto
	g.add_child(self)
	set_process(false)
	g.venues.inputs.push_front(self)
	if not g.venues.add_screen("patisserie", paint, back, command):
		return false
	# The registry reserves colons. Translate this one menu key at the boundary.
	return g.venues.add_action("bakery", "patisserie", Main.entry_label(g), launch, available)

func available(g):
	g.venues.actions.bakery.patisserie.label = Main.entry_label(g)
	return g.sim.is_solo() and g.StoreHours.closed(g, 4) == ""

func launch(g):
	command(g, "patisserie:open")

func command(g, op):
	if op != "patisserie:open" or desk != null or g.page != "site" or not g.site_expanded:
		return
	if g.room != 4 or g.site != 4 or not available(g):
		return
	_saved = {"page": g.site_page, "expanded": g.site_expanded, "focus": g.focus,
		"process": g.is_processing(), "disabled": g.get_viewport().disable_3d}
	g.set_process(false)
	g.get_viewport().disable_3d = true
	g.display(PAGE)
	desk = Desk.new()
	desk.sim = g.sim
	desk.s = g.s
	desk.ui = g.ui
	# Only this transient dictionary is shared. Desk.open would allocate a save key.
	desk.begin(Main, {"patisserie_exit": leave.bind(g), "patisserie_speak": repeat_order})
	desk.game.mount(desk, g)
	set_process(not automatic)
	_focus()

func repeat_order(sentence):
	# Automated runs never enumerate devices or use the operating system's voice.
	if automatic:
		spoken.append(sentence)
		return true
	if desk == null or desk.game.paused or desk.game.muted or DisplayServer.get_name() == "headless":
		return false
	var voices = DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		return false
	DisplayServer.tts_speak(sentence, voices[0], 80, 1.0, 0.9, 0, true)
	_speaking = true
	return true

func _stop_voice():
	if _speaking:
		DisplayServer.tts_stop()
		_speaking = false

func back(_g):
	if desk != null:
		desk.game.back()

func leave(g):
	if desk == null:
		return
	set_process(false)
	_stop_voice()
	desk.game.release()
	desk = null
	g.get_viewport().disable_3d = _saved.disabled
	g.display("site")
	g.site_page = _saved.page
	g.site_expanded = _saved.expanded
	g.focus = _saved.focus
	g.set_process(_saved.process)

func _notification(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED: _paused = true
		NOTIFICATION_APPLICATION_RESUMED: _paused = false
		# A background test window may never gain desktop focus.
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = not automatic
		NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
		_: return
	_focus()

func _focus():
	if desk == null:
		return
	if _paused or _unfocused:
		_stop_voice()
		desk.game.suspend()
	else:
		desk.game.resume()

func capture_input(g, event):
	if desk == null or g.page != PAGE:
		return false
	desk.game.capture_input(g, g.venues.coast, event)
	return true

func _process(dt):
	if desk == null:
		return
	var g = get_parent()
	g.view = g.get_viewport().get_visible_rect().size
	if desk.game.muted:
		_stop_voice()
	desk.step(dt)
	g.ui.queue_redraw()

func paint(g):
	if desk != null:
		g.ui.draw_set_transform(Vector2.ZERO)
		desk.game.draw(desk)

func _exit_tree():
	_stop_voice()
	if desk != null:
		desk.game.release()
		desk = null
