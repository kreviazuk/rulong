extends Control

# Standalone adapter. The existing door owns the only street hit target.
# The station hall still goes through Coast._enter and the normal visit UI.
const Bus = preload("res://scripts/features/bay35/bus/main.gd")
const DOOR = "screen/coast/door:14"
const HALL = "bus:hall"
const BOARD = "bus:board"
const CLOSE = "bus:close"

var g
var f
var activity
var automated := false
var menu := false
var zones := {}
var _finger := -1
var _pressed := ""
var _running := false
var _listening := false
var _unfocused := false
var _background := false
var _paper := StyleBoxFlat.new()
var _gold := StyleBoxFlat.new()
var _mint := StyleBoxFlat.new()

func setup(game, auto):
 g = game
 f = game.venues.coast
 automated = auto
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _paper.bg_color = g.PAPER
 _gold.bg_color = g.GOLD
 _mint.bg_color = g.MINT
 for style in [_paper, _gold, _mint]:
  style.set_corner_radius_all(20)
  style.shadow_color = Color("172f443a")
  style.shadow_size = 5
  style.shadow_offset = Vector2(0, 3)

func available():
 if not f.active or g.page != f.PAGE or f.mode != "walk" or not is_instance_valid(f.stage): return false
 if not g.sim.is_solo() or f.stroll.active() or f.commons.on_site or g.venues.lights.opened: return false
 return f.guide.destination < 0 and g.nearest() == 14 and f.action(g) == "door:14"

func _draw():
 zones.clear()
 if not menu: return
 var c := size * .5
 draw_rect(Rect2(Vector2.ZERO,size), Color("09263780"))
 draw_style_box(_paper, Rect2(c - Vector2(205,114),Vector2(410,228)))
 draw_string(g.FONT,c + Vector2(-140,-63),g.language.display(g.Life.ZH[14]),HORIZONTAL_ALIGNMENT_CENTER,280,24,g.INK)
 zones[CLOSE] = Rect2(c + Vector2(146,-103),Vector2(46,46))
 var close = zones[CLOSE].get_center()
 for direction in [-1,1]:
  var v := Vector2(8,8*direction)
  draw_line(close-v,close+v,g.INK,3,true)
 _button(HALL,c+Vector2(-175,-39),Bus.station_label(g),_mint)
 _button(BOARD,c+Vector2(-175,31),Bus.entry_label(g),_gold)

func _button(id,where,label,style):
 var box := Rect2(where,Vector2(350,56))
 zones[id] = box
 draw_style_box(style,box)
 draw_string(g.FONT,where+Vector2(0,35),label,HORIZONTAL_ALIGNMENT_CENTER,350,19,g.INK)

func _dispatch(id):
 if id == CLOSE:
  leave()
  return
 if activity or not available(): return
 if id == DOOR and not menu:
  _running = g.is_processing()
  _listening = g.is_processing_input()
  g.clear_inputs()
  g.set_process(false)
  g.set_process_input(false)
  menu = true
 elif menu and id == HALL:
  leave()
  g.activate(DOOR)
 elif menu and id == BOARD:
  menu = false
  activity = Bus.new()
  activity.start(self)
  activity.mount(self,g)
 zones.clear()
 queue_redraw()

func leave():
 if not menu and not activity: return
 if activity: activity.release()
 activity = null
 menu = false
 _finger = -1
 zones.clear()
 g.clear_inputs()
 g.set_process(_running)
 g.set_process_input(_listening)
 g.ui.queue_redraw()
 queue_redraw()

func _hit(p):
 if menu:
  for id in zones:
   if zones[id].has_point(p): return id
 elif g.get_hit(p) == DOOR and available(): return DOOR
 return ""

func _input(e):
 if not is_instance_valid(g): return
 var key = e is InputEventKey and e.pressed and not e.echo
 if key and e.keycode == KEY_F8:
  leave()
  get_tree().quit()
  return
 if activity or menu: get_viewport().set_input_as_handled()
 if activity:
  activity.capture_input(g,f,e)
  if activity.leaving: leave()
  return
 if key:
  if menu and e.keycode == KEY_ESCAPE: leave()
  elif e.keycode in [KEY_ENTER,KEY_SPACE] and available():
   get_viewport().set_input_as_handled()
   _dispatch(BOARD if menu else DOOR)
  return
 var id := -1
 if e is InputEventScreenTouch: id = e.index
 elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT: id = 99
 else: return
 if e.pressed and not e.canceled and _finger < 0:
  _pressed = _hit(e.position)
  if _pressed != "":
   _finger = id
   get_viewport().set_input_as_handled()
 elif id == _finger and (e.canceled or not e.pressed):
  _finger = -1
  get_viewport().set_input_as_handled()
  if not e.canceled and _hit(e.position) == _pressed: _dispatch(_pressed)

func _process(dt):
 if not automated: advance(dt)

func advance(dt):
 if not activity: return
 activity.tick(self,dt)
 if activity.leaving: leave()

func _notification(what):
 if not automated and is_instance_valid(g): focus_event(what)

func _back(current):
 if activity != current or (not activity and not menu): return
 # Android Back also reaches main.gd, which opens the clock while walking.
 if g.page == f.PAGE and f.mode == "menu": f.back(g)
 if activity: activity.back()
 if menu or activity.leaving: leave()

func focus_event(what):
 match what:
  NOTIFICATION_APPLICATION_PAUSED: _background = true
  NOTIFICATION_APPLICATION_RESUMED: _background = false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT: _unfocused = true
  NOTIFICATION_WM_WINDOW_FOCUS_IN: _unfocused = false
  NOTIFICATION_WM_GO_BACK_REQUEST:
   if activity or menu: _back.call_deferred(activity)
   return
  _: return
 _finger = -1
 if activity:
  if _background or _unfocused: activity.suspend()
  else: activity.resume()
