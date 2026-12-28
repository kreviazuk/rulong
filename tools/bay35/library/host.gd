extends Node

# Preview only. Keep the original tour, path finding, button hit testing and
# game back dispatcher. Add one action to the inspected Loan desk.
const Main = preload("res://scripts/features/bay35/library/main.gd")
const ENTRY = "screen/visit/library:open"

var g
var f
var activity
var automated := true
var spoken := []
var _speaking := false
var _background := false
var _unfocused := false
var _processing := false
var _listening := false
var _disabled_3d := false

func attach(game, auto: bool):
 g = game
 f = g.venues.coast
 automated = auto
 g.ui.draw.connect(_entry)
 g.venues.screens.visit.command = _command
 g.venues.screens.visit.close = _back

func available() -> bool:
 var visit = g.venues.visit
 return not activity and g.room == 9 and g.page == visit.PAGE and g.sim.is_solo() \
  and visit.active() and visit.selected_room == 9 and visit.focus == 0 \
  and visit.floor_plan.nearest(g.pos) == 0 and visit.floor_plan.stops[0].en == "Loan desk"

func _entry():
 if available():
  g.button(g.view.x - g.margin - 330, 16, 198, 46, Main.entry_label(g), ENTRY, g.GOLD, "moon", 17, true)

func _command(game, op):
 if op != "library:open":
  if not activity: g.venues.visit.command(game, op)
  return
 if not available(): return
 _processing = g.is_processing()
 _listening = g.is_processing_input()
 _disabled_3d = get_viewport().disable_3d
 g.clear_inputs()
 g.set_process(false)
 g.set_process_input(false)
 g.ui.hide()
 get_viewport().disable_3d = true
 activity = Main.new()
 activity.start(self)
 activity.mount(self, g)
 if _background or _unfocused: activity.suspend()

func _back(game):
 if not activity:
  g.venues.visit.back(game)
 elif not activity.back():
  close()

func close():
 if not activity: return
 var retiring = activity
 activity = null
 silence()
 retiring.release()
 get_viewport().disable_3d = _disabled_3d
 g.clear_inputs()
 g.set_process(_processing)
 g.set_process_input(_listening)
 g.ui.show()
 g.ui.queue_redraw()

func _input(e):
 if not activity: return
 get_viewport().set_input_as_handled()
 if not _background and not _unfocused:
  activity.capture_input(g, f, e)

func _process(dt):
 if not automated: advance(dt)

func advance(dt):
 if not activity or _background or _unfocused: return
 g.view = get_viewport().get_visible_rect().size
 activity.tick(self, dt)
 if activity: activity.draw(self)

# The game still owns its platform notifications and saves at focus loss.
# This adapter only pauses the new activity and respects overlapping reasons.
func focus_event(what):
 match what:
  NOTIFICATION_APPLICATION_PAUSED: _background = true
  NOTIFICATION_APPLICATION_RESUMED: _background = false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = true
  NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
  _: return
 if not activity: return
 if _background or _unfocused: activity.suspend()
 else: activity.resume()

func _notification(what):
 if not automated and is_instance_valid(g): focus_event(what)

func speak(line: String) -> bool:
 if automated:
  spoken.append(line)
  return true
 # The preview must always use --smoke to isolate saves. That also disables
 # g.speak, so manual play explicitly requests a local English voice.
 var voices = DisplayServer.tts_get_voices_for_language("en")
 if voices.is_empty(): return false
 DisplayServer.tts_speak(line, voices[0], 80, 1., .9, 0, true)
 _speaking = true
 return true

func silence():
 if _speaking and not automated: DisplayServer.tts_stop()
 _speaking = false

func _exit_tree():
 silence()
 if activity:
  activity.release()
  activity = null
