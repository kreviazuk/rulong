extends RefCounted

# An airport activity. The host owns the entry, event dispatch and the
# decision to return. Flight and training data live only for this visit.
const Flight=preload("rules/flight.gd")
const Course=preload("course.gd")
const Stage=preload("art/stage.gd")
const Controls=preload("feedback/controls.gd")
const Hud=preload("feedback/hud.gd")
var stage=Stage.new()
var hud=Hud.new()
var field=Rect2()
var leaving=false
var paused=false
var guided=true
var cockpit=false
var _flight=Flight.new()
var _course=Course.new()
var _controls=Controls.new()
var _game
# The street owns the lesson. Resolve it through the game node so a scene
# change during a flight cannot keep both RefCounted objects alive.
var _coast:
 get:return _game.venues.coast if is_instance_valid(_game) else null
var _street
var _quality=1
var _active=false
var _views=[]
var _resume_street=false
var _wind=.6
var _hold=0.
var _help=false
var _frame={}

static func entry_label(g)->String:
 return Hud.entry_label(g.language.chinese)

func start(h):
 release()
 var data=h.data if h!=null and h.get("data") is Dictionary else {}
 _active=true
 leaving=false
 paused=false
 guided=true
 cockpit=false
 _wind=float(data.get("wind",.6))
 _hold=float(data.get("occupied",-1.))
 if not is_finite(_hold):_hold=-1.
 _restart()

func _restart():
 _controls.clear(true)
 _help=false
 _flight.reset(_wind)
 _course=Course.new()
 hud.reset()
 _sync(0.)

func mount(h,g):
 if not _active:start(h)
 if _game!=null:_unmount()
 _game=g
 if not _coast.active or not is_instance_valid(_coast.stage):
  leaving=true
  return
 if _hold<0.:
  # Reserve the runway for the duration of the lesson. A service already
  # using it must clear before taxi. Do not advance its clock off camera.
  var service=_coast.outdoors.air.snapshot()
  var busy=service.get("phase","") in ["taxi_out","takeoff","approach","landing","rollout","taxi_in"]
  _hold=3. if busy else 0.
 _game.clear_inputs()
 _mount_scene()
 _sync(0.)

func _mount_scene():
 _street=_coast.stage
 _views.clear()
 for view in [_street.viewport,_street.reflection]:
  if is_instance_valid(view):_views.append([view,view.render_target_update_mode])
 _street.set_rendering(false)
 _resume_street=_coast.integrated and not _coast.outdoors._paused
 if _resume_street:_coast.outdoors.suspend()
 _quality=clampi(_coast.quality,0,2)
 field=Rect2(Vector2.ZERO,_game.get_viewport().get_visible_rect().size)
 stage.mount(_game,_quality,field.size)
 _freeze()

func _unmount():
 stage.release()
 for v in _views:
  if is_instance_valid(v[0]) and not v[0].is_queued_for_deletion():
   v[0].render_target_update_mode=v[1]
 _views.clear()
 if _resume_street and _coast!=null and _coast.active:_coast.outdoors.resume()
 _resume_street=false
 _street=null

func release():
 _active=false
 _controls.clear(true)
 if _game!=null:
  _unmount()
  if is_instance_valid(_game):_game.clear_inputs()
 _game=null
 _frame={}
 _help=false
 paused=false
 hud.reset()

func _freeze():
 if is_instance_valid(stage.viewport):
  stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if paused or _help or leaving else SubViewport.UPDATE_ALWAYS

func suspend():
 if not _active:return
 paused=true
 _controls.clear()
 _freeze()

func resume():
 if not _active:return
 paused=false
 if _resume_street:_coast.outdoors.suspend()
 _freeze()

func _sync(dt):
 var previous=_frame.get("phase","")
 _frame=_flight.sample()
 if _frame.phase!=previous and _frame.phase in ["retry","parked"]:
  _controls.clear(true)
 if _frame.warning=="occupied" and _hold<=0.:_frame.warning=""
 _course.track(_frame)
 _frame.merge({"guided":guided,"cockpit":cockpit,"blocked":_hold>0.,"hold":_hold,
  "seen":_course.seen,"goal":_course.goal,"target":_course.target,"quality":_quality,
  "throttle":_controls.throttle,"stick":_controls.stick,"brake":_controls.brake,
  "help":_help,"paused":paused})
 if not is_instance_valid(stage.viewport):return
 hud.layout(field,_game.margin,_frame)
 hud.update(_frame,dt)
 if not _help and not paused:stage.update(_frame,dt)

func tick(_h,dt):
 if not _active or leaving or paused or not is_instance_valid(_game):return
 if not is_finite(dt) or dt<0.:return
 if not _coast.active or not is_instance_valid(_coast.stage):
  leaving=true
  _freeze()
  return
 if _street!=_coast.stage or _quality!=_coast.quality:
  _controls.clear()
  _unmount()
  _mount_scene()
 var size=_game.get_viewport().get_visible_rect().size
 if field.size!=size:
  field.size=size
  _controls.clear()
  stage.resize(size)
 if _help:
  hud.layout(field,_game.margin,_frame)
  return
 dt=minf(dt,.25)
 _controls.tick(dt)
 var axes={"throttle":_controls.throttle,"brake":_controls.brake,
  "roll":_controls.stick.x,"pitch":_controls.stick.y,"guided":guided}
 # The clearance may expire between frames. Split at expiry so a slower
 # renderer never has to wait an extra frame to start taxiing.
 var held=minf(_hold,dt)
 if held>0.:_flight.step(held,axes,true)
 if dt>held:_flight.step(dt-held,axes,false)
 _hold=maxf(0.,_hold-dt)
 if _hold<.000001:_hold=0.
 _sync(dt)

func snapshot()->Dictionary:
 if not _active:return {}
 var s=_frame.duplicate()
 s.paused=paused
 s.throttle=_controls.throttle
 s.stick=_controls.stick
 s.brake=_controls.brake
 return s

func draw(h):
 if not _active or leaving or not is_instance_valid(stage.viewport):return
 h.ui.draw_texture_rect(stage.viewport.get_texture(),field,false)
 hud.draw(h.ui,_frame,_game.language.chinese,stage)

func back():
 if _active and not paused and not leaving:_command("exit")

func _command(op):
 if op=="":return
 if op=="help" or (op=="exit" and _help):
  _help=not _help
  _controls.clear()
 elif op=="language":_game.toggle_language()
 elif op=="exit":
  leaving=true
  _controls.clear()
 elif _help:return
 elif op=="guide":guided=not guided
 elif op=="camera":cockpit=not cockpit
 elif op=="reset":_restart()
 elif op=="go" and _flight.go_around():_controls.throttle=1.
 _freeze()
 if not leaving:_sync(0.)

func capture_input(_g,_f,e)->bool:
 if not _active:return false
 if not paused and not leaving:
  if _frame.phase in ["parked","retry"] and e is InputEventKey and e.keycode not in [KEY_ESCAPE,KEY_F1,KEY_L,KEY_R]:return true
  if _help and e is InputEventKey and e.keycode not in [KEY_ESCAPE,KEY_F1,KEY_L]:return true
  _command(_controls.capture(hud.active_zones,e))
 return true

func input(_h,kind,p):
 if not _active or paused or leaving:return
 if kind=="cancel":
  _controls.clear()
  return
 _command(_controls.touch(hud.active_zones,kind,p,0))
