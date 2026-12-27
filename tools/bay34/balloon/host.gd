extends Control

# Test-only wiring for a second-level action at the actual island. Existing
# street offers (e.g. a booked camp) always get the one nearby action first.
const Balloon=preload("res://scripts/features/bay34/balloon/main.gd")
const ISLAND=17
const PARK="balloon:park"
const BOARD="balloon:board"
const CLOSE="balloon:close"
var g
var f
var ui:
 get:return self
var sim:
 get:return g.sim
var s:
 get:return g.s
var data={}
var activity
var automated=false
var menu=false
var zones={}
var _finger=-1
var _pressed=""
var _running=false
var _listening=false
var _unfocused=false
var _background=false
var _badge=StyleBoxFlat.new()
var _panel=StyleBoxFlat.new()

func setup(game,auto):
 g=game
 f=g.venues.coast
 automated=auto
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for style in [_badge,_panel]:
  style.bg_color=g.GOLD if style==_badge else g.PAPER
  style.set_corner_radius_all(25)
  style.shadow_color=Color("1b253c44")
  style.shadow_size=5
  style.shadow_offset=Vector2(0,3)
 # Only seed the walking start. All flight controls and returns go through
 # the same viewport and command handlers in manual and unattended runs.
 f.point=f.guide.goal(f.stage.district,ISLAND)
 f.guide.frame_stop(f,ISLAND)
 f.stage.update(0.,f.point,f.heading,false,true)
 g.clear_inputs()
 if auto:g.set_process(false)

func available():
 if not f.active or g.page!=f.PAGE or f.mode!="walk" or not is_instance_valid(f.stage):return false
 if not g.sim.is_solo() or f.stroll.active() or f.commons.on_site or g.venues.lights.opened:return false
 if f.guide.destination>=0 or f.point.distance_to(f.guide.goal(f.stage.district,ISLAND))>2.25:return false
 return f.action(g)==PARK

func _draw():
 zones.clear()
 if activity:
  activity.draw(self)
  return
 if not available():return
 var place=g.language.display(f.guide.NAMES[ISLAND])
 if not menu:
  _button(PARK,Rect2(size.x-g.margin-231,size.y-78,231,52),place)
  return
 draw_rect(Rect2(Vector2.ZERO,size),Color("0b253d6d"))
 var center=size*.5
 draw_style_box(_panel,Rect2(center-Vector2(201,86),Vector2(402,172)))
 draw_string(g.FONT,center+Vector2(-153,-29),place,HORIZONTAL_ALIGNMENT_CENTER,306,23,g.INK)
 zones[CLOSE]=Rect2(center+Vector2(143,-64),Vector2(44,44))
 var close=zones[CLOSE].get_center()
 for k in [-1,1]:
  var v=Vector2(8,8*k)
  draw_line(close-v,close+v,g.INK,3,true)
 _button(BOARD,Rect2(center+Vector2(-170,-1),Vector2(340,58)),Balloon.entry_label(g))

func _button(id,rect,label):
 zones[id]=rect
 draw_style_box(_badge,rect)
 draw_string(g.FONT,rect.position+Vector2(0,rect.size.y*.5+6),label,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,19,g.INK)

func _dispatch(id):
 if id==CLOSE:
  leave()
  return
 if activity or not available():return
 if id==PARK and not menu:
  _running=g.is_processing()
  _listening=g.is_processing_input()
  g.clear_inputs()
  g.set_process(false)
  g.set_process_input(false)
  menu=true
 elif id==BOARD and menu:
  menu=false
  activity=Balloon.new()
  activity.start(self)
  activity.mount(self,g)
 zones.clear()
 queue_redraw()

func leave():
 if not activity and not menu:return
 if activity:activity.release()
 activity=null
 menu=false
 _finger=-1
 zones.clear()
 g.clear_inputs()
 g.set_process(_running)
 g.set_process_input(_listening)
 g.ui.queue_redraw()
 queue_redraw()

func _input(e):
 if not is_instance_valid(g):return
 var key=e is InputEventKey and e.pressed and not e.echo
 if key and e.keycode==KEY_F8:
  leave()
  get_tree().quit()
  return
 if activity or menu:get_viewport().set_input_as_handled()
 if activity:
  activity.capture_input(g,f,e)
  if activity.leaving:leave()
  return
 if key:
  if menu and e.keycode==KEY_ESCAPE:leave()
  elif e.keycode in [KEY_ENTER,KEY_SPACE] and available():
   get_viewport().set_input_as_handled()
   _dispatch(BOARD if menu else PARK)
  return
 var id=-1
 if e is InputEventScreenTouch:id=e.index
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:id=99
 else:return
 if e.pressed and not e.canceled and _finger<0:
  for action in zones:
   if zones[action].has_point(e.position) and available():
    _finger=id
    _pressed=action
    get_viewport().set_input_as_handled()
    return
 elif id==_finger and (e.canceled or not e.pressed):
  _finger=-1
  get_viewport().set_input_as_handled()
  if not e.canceled and zones.get(_pressed,Rect2()).has_point(e.position):_dispatch(_pressed)

func _process(dt):
 if not automated:advance(dt)
 queue_redraw()

func advance(dt):
 if not activity:return
 activity.tick(self,dt)
 if activity.leaving:leave()

func _notification(what):
 if not automated and is_instance_valid(g):focus_event(what)

func _back(current):
 if activity!=current or (not activity and not menu):return
 # The public game root receives Android Back even with _input disabled.
 if g.page==f.PAGE and f.mode=="menu":f.back(g)
 leave()

func focus_event(what):
 match what:
  NOTIFICATION_APPLICATION_PAUSED:_background=true
  NOTIFICATION_APPLICATION_RESUMED:_background=false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT:_unfocused=true
  NOTIFICATION_WM_WINDOW_FOCUS_IN:_unfocused=false
  NOTIFICATION_WM_GO_BACK_REQUEST:
   if activity or menu:_back.call_deferred(activity)
   return
  _:return
 _finger=-1
 if activity:
  if _background or _unfocused:activity.suspend()
  else:activity.resume()
