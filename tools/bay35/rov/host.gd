extends Control

# Local adapter only. Leave the real street action, fishing, snorkeling,
# tide pools and watersports in charge of their own screens.
const ROV = preload("res://scripts/features/bay35/rov/main.gd")
const PAGE = "screen/rov"
const ENTRY = "rov:station"
var g
var f
var p
var ui:
 get: return self
var activity
var automated = false
var station = Rect2()
var spoken = []
var voice_enabled = false
var _voice_checked = false
var _voice_id = ""
var _speaking = false
var _finger = -1
var _background = false
var _unfocused = false
var _running = false
var _listening = false
var _button = StyleBoxFlat.new()

func setup(game, auto):
 g = game
 f = g.venues.coast
 p = g.venues.pastimes
 automated = auto
 var flags = OS.get_cmdline_user_args()
 voice_enabled = not automated and "--auto" not in flags and "--voice" in flags \
  and DisplayServer.get_name() != "headless" and get_tree().get_script().resource_path == "res://tools/bay35/rov/play.gd"
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _button.set_corner_radius_all(15)
 _button.bg_color = g.NAVY
 _button.shadow_size = 3
 _button.shadow_color = Color("10304042")
 _button.shadow_offset = Vector2(0, 2)
 if auto: g.set_process(false)
 return g.venues.add_screen("rov", _paint, _back, _command)

func available():
 return not activity and g.page == p.PAGE and p.outside and p.mode == "fish" and not p.fishing \
  and g.sim.is_solo() and f.guide.destination < 0 and p.location(g, "fish")

func _draw():
 station = Rect2()
 if activity:
  activity.draw(self)
 elif available():
  # Inside the illustration, clear of title, time and every original hitbox.
  var origin = ((size - Vector2(926, 466)) * .5).round()
  station = Rect2(origin + Vector2(172, 160), Vector2(171, 45))
  draw_style_box(_button, station)
  var label = ROV.entry_label(g)
  var font = g.FONT
  var px = 17
  while px > 11 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 154:
   px -= 1
  var baseline = station.get_center().y + .5 * (font.get_ascent(px) - font.get_descent(px))
  draw_string(font, Vector2(station.position.x, round(baseline)), label, HORIZONTAL_ALIGNMENT_CENTER, station.size.x, px, g.CREAM)

func _paint(_game):
 queue_redraw()

func _back(_game):
 if activity:
  activity.back()
  if activity.closed: leave()

func _command(game, id):
 if id == "back": _back(game)

func speak(line):
 # Automated sessions and default previews never query the system's voices.
 spoken.append(line)
 if not voice_enabled or not activity or line.is_empty(): return
 if not _voice_checked:
  _voice_checked = true
  for id in DisplayServer.tts_get_voices_for_language("en"):
   if "network" not in id.to_lower():
    _voice_id = id
    break
 if _voice_id.is_empty(): return
 if DisplayServer.tts_is_speaking() and not _speaking: return
 DisplayServer.tts_speak(line, _voice_id, 80, 1., .93, 35, _speaking)
 _speaking = true

func stop_speech():
 if not voice_enabled or not _speaking: return
 if DisplayServer.tts_is_speaking(): DisplayServer.tts_stop()
 _speaking = false

func enter():
 if not available(): return
 _running = g.is_processing()
 _listening = g.is_processing_input()
 g.set_process(false)
 g.set_process_input(false)
 g.display(PAGE)
 g.pressed_on = ""
 _finger = -1
 activity = ROV.new()
 activity.start(self)
 activity.mount(self, g)
 if activity.closed: leave()
 queue_redraw()

func leave():
 if not activity: return
 activity.release()
 activity = null
 _finger = -1
 g.display(p.PAGE)
 g.set_process(_running)
 g.set_process_input(_listening)
 queue_redraw()

func _input(e):
 if not is_instance_valid(g): return
 var key = e is InputEventKey and e.pressed and not e.echo
 if key and e.keycode == KEY_F8:
  get_viewport().set_input_as_handled()
  leave()
  get_tree().quit()
  return
 if activity:
  get_viewport().set_input_as_handled()
  activity.capture_input(g, f, e)
  if activity.closed: leave()
  return
 if not available(): return
 if key and e.keycode == KEY_ENTER:
  get_viewport().set_input_as_handled()
  enter()
  return
 var id = -1
 if e is InputEventScreenTouch: id = e.index
 elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != -1: id = 99
 else: return
 if e.pressed and not e.canceled and _finger < 0 and g.tap_id < 0 and station.has_point(e.position):
  get_viewport().set_input_as_handled()
  _finger = id
 elif id == _finger and (not e.pressed or e.canceled):
  get_viewport().set_input_as_handled()
  _finger = -1
  if not e.canceled and station.has_point(e.position): enter()

func _process(dt):
 if voice_enabled and _speaking and not DisplayServer.tts_is_speaking(): _speaking = false
 if not automated: advance(dt)
 queue_redraw()

func advance(dt):
 if not activity: return
 activity.tick(self, dt)
 if activity.closed: leave()

func _notification(what):
 if not automated and is_instance_valid(g): focus_event(what)

func focus_event(what):
 match what:
  NOTIFICATION_APPLICATION_PAUSED: _background = true
  NOTIFICATION_APPLICATION_RESUMED: _background = false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = true
  NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
  _: return
 _finger = -1
 if activity:
  if _unfocused or _background: activity.suspend()
  else: activity.resume()
