extends Node

# Trial-only routing. Keep station 19 and its two production services intact.
# No new Life extension, no replacement Desk, no copy of the airport actions.
const Activity = preload("res://scripts/features/bay35/baggage/main.gd")
const OPEN = "baggage:open"
var g
var f
var game
var automated := false
var utterances := []
var ui:
 get: return g.ui
var sim:
 get: return g.sim
var s:
 get: return g.s
var _running := false
var _focus := -1
var _background := false
var _unfocused := false

func attach(owner_game, scripted):
 g = owner_game
 f = g.venues.coast
 automated = scripted
 g.add_child(self)
 g.venues.inputs.push_front(self)
 g.venues.screens.coast.run = _paint
 g.venues.screens.coast.command = _command
 g.venues.screens.coast.close = _back
 set_process(not automated)

func eligible():
 return f.mode == "airport" and f.transport.near(g, f) and g.testing

func _paint(_g):
 if game != null:
  game.draw(self)
  return
 f.draw(g)
 if eligible():
  # Below the entire existing 600 x 180 panel, using its local origin.
  g.button(0, 192, 600, 58, Activity.entry_label(g), f.CMD + OPEN, g.PAPER, "compass", 20, true)

func _speak(line):
 utterances.append(line)

func _command(_g, op):
 if game != null: return
 if op != OPEN:
  f.command(g, op)
  return
 if not eligible(): return
 _running = g.is_processing()
 _focus = g.focus
 g.set_process(false)
 g.clear_inputs()
 g.hitboxes.clear()
 g.pressed_on = ""
 g.focus = -1
 game = Activity.new()
 game.start(self)
 if automated: game.speaker = _speak
 game.mount(self, g)
 if _background or _unfocused: game.suspend()
 g.ui.queue_redraw()

func _back(_g):
 if game == null:
  f.back(g)
  return
 game.back()
 if game.leaving: leave()

func _process(dt):
 if game == null: return
 g.view = g.get_viewport().get_visible_rect().size
 if not game.paused: game.tick(self, minf(dt, .067))
 if game.leaving: leave()
 g.ui.queue_redraw()

func capture_input(_g, event):
 if game == null: return false
 game.capture_input(g, f, event)
 if game.leaving: leave()
 return true

func _notification(what):
 # Automated runs use deterministic foreground/background event sequences.
 if not automated: lifecycle(what)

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

func leave():
 if game == null: return
 game.release()
 game = null
 g.clear_inputs()
 g.pressed_on = ""
 g.hitboxes.clear()
 g.focus = _focus
 g.set_process(_running)
 g.ui.queue_redraw()

func _exit_tree():
 if game != null: game.release()
