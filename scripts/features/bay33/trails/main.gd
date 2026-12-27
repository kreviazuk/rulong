extends RefCounted

# A temporary Desk stacked above the paddock. It borrows the current pony and
# a trail bike. No extension, town vehicle, time or wallet is changed here.
const Ranch=preload("res://scripts/features/lights/ranch.gd")
const Track=preload("track.gd")
const Ride=preload("rules/ride.gd")
const Stage=preload("art/stage.gd")
const Hud=preload("feedback/hud.gd")
const Controls=preload("feedback/controls.gd")
const Dust=preload("feedback/dust.gd")
const CANVAS=Vector2(1000,500)
const TARGETS={"horse":35.0,"bike":30.0}

var track=Track.new()
var run=Ride.new()
var hud=Hud.new()
var controls=Controls.new()
var phase="closed"
var vehicle="horse"
var mode="practice"
var leaving=true
var paused=false
var side=false
var left_handed=false
var chinese=false
var field=Rect2(Vector2.ZERO,CANVAS)
var quality=1
var pony=""
var level=0
var bond=0
var target=0.
var best=0.
var record=false
var viewport:SubViewport
var scene
var _dust
var _coat=0
var _ranch={}
var _times={}
var _game
var _window:Window
var _desk

static func entrance(zh:bool)->String:
 return Hud.entrance(zh)

func start(h):
 release()
 _ranch=h.s.get("extensions",{}).get("lights",{}).get("ranch",{}).duplicate(true)
 _coat=clampi(int(_ranch.get("coat",0)),0,2)
 pony=Ranch.NAMES[_coat]
 level=int(_ranch.get("level",0))
 bond=int(_ranch.get("bond",0))
 _times.clear()
 vehicle="horse"
 mode="practice"
 side=false
 leaving=false
 _begin("select")

func _begin(next):
 controls.clear()
 phase=next
 paused=false
 best=_times.get(vehicle,0.)
 target=TARGETS[vehicle]
 record=false
 run.begin(track,vehicle,mode,_ranch)
 if _dust!=null:_dust.clear()
 _render(true)
 _sync(0.)

func mount(h,g):
 if leaving:return
 _unmount()
 _game=g
 _desk=weakref(h)
 _window=g.get_window()
 _window.focus_exited.connect(suspend)
 _window.focus_entered.connect(_refocus)
 chinese=g.language.chinese
 quality=clampi(int(g.venues.coast.quality),0,2)
 viewport=SubViewport.new()
 viewport.name="ForestTrails"
 viewport.own_world_3d=true
 viewport.handle_input_locally=false
 viewport.gui_disable_input=true
 if quality>0:viewport.msaa_3d=Viewport.MSAA_2X
 g.add_child(viewport)
 _resize()
 var world=Node3D.new()
 viewport.add_child(world)
 var camera=Camera3D.new()
 world.add_child(camera)
 camera.current=true
 scene=Stage.new()
 scene.mount(world,camera,g,track,quality,_coat)
 if quality>0 and not g.venues.coast.reduced_motion:
  _dust=Dust.new()
  world.add_child(_dust)
 _render(not paused)
 _sync(0.)

func _resize():
 var size=_game.get_viewport().get_visible_rect().size
 var area=Rect2(-((size-CANVAS)*.5).round(),size)
 if field!=area:
  field=area
  controls.clear()
 var scale=[.86,1.28,1.6][quality]
 var pixels=Vector2i((field.size*scale).round())
 if viewport.size!=pixels:viewport.size=pixels

func _render(enable):
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if enable else SubViewport.UPDATE_DISABLED

func _unmount():
 controls.clear()
 if is_instance_valid(_window):
  if _window.focus_exited.is_connected(suspend):_window.focus_exited.disconnect(suspend)
  if _window.focus_entered.is_connected(_refocus):_window.focus_entered.disconnect(_refocus)
 _render(false)
 if scene!=null:scene.release()
 if is_instance_valid(viewport):viewport.queue_free()
 _dust=null
 scene=null
 viewport=null
 _game=null
 _desk=null
 _window=null

func release():
 leaving=true
 _unmount()
 _ranch.clear()
 phase="closed"
 paused=false
 hud.hot.clear()

func suspend():
 if leaving:return
 controls.clear()
 paused=true
 _render(false)
 hud.layout(self)

func _refocus():
 # Require an explicit resume before starting the stopwatch again.
 if phase!="ride":resume()

func resume():
 if leaving:return
 controls.clear()
 paused=false
 _render(true)
 hud.layout(self)

func _sync(dt):
 run.state.side=side
 run.state.reduced=_game!=null and _game.venues.coast.reduced_motion
 if _dust!=null and dt>0. and phase=="ride":_dust.update(track,run.state,dt)
 if scene!=null:scene.tick(run.state,dt,phase)
 hud.layout(self)

func tick(h,dt):
 if leaving or paused:return
 if _game!=null and quality!=_game.venues.coast.quality:
  mount(h,_game)
 if phase=="ride":
  var before=run.state.fault
  run.step(dt,controls.read())
  if run.state.finished:
   phase="finish"
   controls.clear()
   if mode=="time" and (best<=0. or run.state.elapsed<best):
    best=run.state.elapsed
    _times[vehicle]=best
    record=true
  elif before!=run.state.fault and run.state.fault!="" and run.state.fault!="fork":
   controls.clear()
 _sync(dt)

func draw(h):
 if leaving or not is_instance_valid(viewport):return
 _resize()
 chinese=_game.language.chinese
 h.ui.draw_texture_rect(viewport.get_texture(),field,false)
 hud.layout(self)
 hud.draw(h,self)

func back(h):
 if leaving:return false
 if phase=="ride":
  if paused:resume()
  else:suspend()
 elif phase=="finish":command(h,"select")
 else:command(h,"exit")
 return not leaving

func command(h,id:String):
 if leaving:return
 var failed=run.state.fault!="" and run.state.fault!="fork"
 match id:
  "back":back(h)
  "exit":
   if phase!="ride" or paused or failed:
    leaving=true
    controls.clear()
    _render(false)
  "confirm":
   if paused:resume()
   elif failed:command(h,"retry")
   elif phase=="select":_begin("ride")
   elif phase=="finish":_begin("select")
  "language","swap":
   if phase!="select" and not paused:return
   controls.clear()
   if id=="swap":left_handed=not left_handed
   elif _game!=null:
    _game.toggle_language()
    chinese=_game.language.chinese
   hud.layout(self)
  "horse","bike","practice","free","time":
   if phase!="select" or paused:return
   if id in ["horse","bike"]:vehicle=id
   else:mode=id
   _begin("select")
  "start","again":
   if (id=="start" and phase=="select") or (id=="again" and phase=="finish"):
    _begin("ride")
  "select":
   if paused or failed or phase=="finish":_begin("select")
  "pause":
   if phase=="ride":suspend()
  "resume":
   if paused:resume()
  "ridge","creek":
   if phase=="ride" and not paused and hud.hot.has(id):controls.choose(id)
  "view":
   if phase=="ride" and not paused:
    side=not side
    _sync(0.)
  "retry":
   if phase=="ride":
    run.retry()
    if _dust!=null:_dust.clear()
    resume()
    _sync(0.)

func _pointer(h,id,kind,p):
 var op=controls.pointer(id,kind,p,hud.hot)
 if op!="":command(h,op)

func input(h,kind,p):
 if leaving:return
 if kind=="cancel":controls.clear()
 else:_pointer(h,-2,kind,p)

# The host forwards raw events before the ordinary one-finger Desk path.
# Local Desk positions are centred in an expandable 1000 x 500 canvas.
func capture_input(g,_f,e)->bool:
 if leaving or _desk==null or g!=_game:return false
 var h=_desk.get_ref()
 if h==null:return false
 if e is InputEventKey:
  if phase=="select" and not paused and e.pressed and not e.echo:
   var direction=Controls.KEYS.get(e.keycode if e.keycode else e.physical_keycode,"")
   if direction in Controls.TURN:
    command(h,"horse" if direction=="left" else "bike")
    return true
   if direction in ["gas","brake"]:
    var modes=Hud.MODES.keys()
    var delta=-1 if direction=="gas" else 1
    command(h,modes[posmod(modes.find(mode)+delta,modes.size())])
    return true
  var op=controls.key(e)
  if op!="":command(h,op)
 elif e is InputEventScreenTouch:
  _pointer(h,e.index,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position+field.position)
 elif e is InputEventScreenDrag:
  _pointer(h,e.index,"move",e.position+field.position)
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  _pointer(h,-1,"down" if e.pressed else "up",e.position+field.position)
 elif e is InputEventMouseMotion and e.device!=-1:
  _pointer(h,-1,"move",e.position+field.position)
 return true
