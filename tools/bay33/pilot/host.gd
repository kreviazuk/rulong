extends Control

# Test-only adapter for the future airport action. Keep the live street
# running until the user explicitly boards from station 19.
const Pilot=preload("res://scripts/features/bay33/pilot/main.gd")
const AIRPORT=19
var g
var f
var pilot
var data={}
var automated=false
var entry=Rect2()
var _finger=-1
var _running=false
var _listening=false
var _background=false
var _unfocused=false
var _badge=StyleBoxFlat.new()
var ui:
 get:return self

func setup(game,automation):
 g=game
 f=g.venues.coast
 automated=automation
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _badge.bg_color=g.GOLD
 _badge.set_corner_radius_all(26)
 _badge.set_border_width_all(1)
 _badge.border_color=g.CREAM
 _badge.shadow_color=Color("172c3f55")
 _badge.shadow_size=3
 _badge.shadow_offset=Vector2(0,2)
 # Seed only the walking start. Never alter street coordinates while flying.
 f.point=f.guide.goal(f.stage.district,AIRPORT)
 f.guide.frame_stop(f,AIRPORT)
 f.stage.update(0.,f.point,f.heading,false,true)
 g.clear_inputs()
 if automated:g.set_process(false)

func available():
 if not f.active or g.page!=f.PAGE or f.mode!="walk" or not is_instance_valid(f.stage):return false
 if f.stroll.active() or f.guide.destination>=0 or not g.sim.is_solo():return false
 if f.point.distance_to(f.guide.goal(f.stage.district,AIRPORT))>3.:return false
 return f.action(g) in ["","airport"]

func _draw():
 entry=Rect2()
 if pilot:
  pilot.draw(self)
 elif available():
  entry=Rect2(size.x-g.margin-207,size.y-78,207,52)
  draw_style_box(_badge,entry)
  var center=entry.get_center()
  var origin=center+Vector2(-74,0)
  var icon=PackedVector2Array()
  for p in [Vector2(0,-14),Vector2(2,-10),Vector2(2,-4),Vector2(12,3),Vector2(12,6),
    Vector2(2,3),Vector2(1,9),Vector2(5,12),Vector2(5,14),Vector2(0,13),Vector2(-5,14),
    Vector2(-5,12),Vector2(-1,9),Vector2(-2,3),Vector2(-12,6),Vector2(-12,3),Vector2(-2,-4),Vector2(-2,-10)]:
   icon.append(origin+p.rotated(.53))
  draw_colored_polygon(icon,g.INK)
  draw_string(g.FONT,center+Vector2(-60,6),Pilot.entry_label(g),HORIZONTAL_ALIGNMENT_CENTER,145,18,g.INK)

func _board():
 if pilot or not available():return
 _finger=-1
 _running=g.is_processing()
 _listening=g.is_processing_input()
 g.clear_inputs()
 g.set_process(false)
 g.set_process_input(false)
 pilot=Pilot.new()
 pilot.start(self)
 pilot.mount(self,g)
 queue_redraw()

func leave():
 if not pilot:return
 pilot.release()
 pilot=null
 _finger=-1
 g.clear_inputs()
 g.set_process(_running)
 g.set_process_input(_listening)
 g.ui.queue_redraw()
 queue_redraw()

func _input(e):
 if not is_instance_valid(g):return
 if e is InputEventKey and e.pressed and e.keycode==KEY_F8:
  leave()
  get_tree().quit()
  return
 if pilot:
  get_viewport().set_input_as_handled()
  pilot.capture_input(g,f,e)
  if pilot.leaving:leave()
  return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE,KEY_ENTER] and available():
  get_viewport().set_input_as_handled()
  _board()
  return
 var id=-1
 if e is InputEventScreenTouch:id=e.index
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1:id=99
 else:return
 if e.pressed and not e.canceled and _finger<0 and entry.has_point(e.position) and available():
  _finger=id
  get_viewport().set_input_as_handled()
 elif id==_finger and (not e.pressed or e.canceled):
  _finger=-1
  get_viewport().set_input_as_handled()
  if not e.canceled and entry.has_point(e.position):_board()

func _process(dt):
 if not automated:advance(dt)
 queue_redraw()

func advance(dt):
 if not pilot:return
 pilot.tick(self,dt)
 if pilot.leaving:leave()

func _notification(what):
 # An unattended renderer may lack window focus. The tests send both
 # notification streams explicitly to exercise overlapping interruptions.
 if not automated and is_instance_valid(g):focus_event(what)

func _system_back(lesson):
 if not pilot or pilot!=lesson:return
 # The public root also observes device Back while _input is disabled.
 # Undo its street menu and send this request to the active lesson.
 if g.page==f.PAGE and f.mode=="menu":f.back(g)
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=KEY_ESCAPE
 pilot.capture_input(g,f,e)
 if pilot.leaving:leave()

func focus_event(what):
 match what:
  NOTIFICATION_WM_GO_BACK_REQUEST:
   if pilot:_system_back.call_deferred(pilot)
   return
  NOTIFICATION_APPLICATION_PAUSED:_background=true
  NOTIFICATION_APPLICATION_RESUMED:_background=false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT:_unfocused=true
  NOTIFICATION_WM_WINDOW_FOCUS_IN:_unfocused=false
  _:return
 _finger=-1
 if pilot:
  if _unfocused or _background:pilot.suspend()
  else:pilot.resume()
