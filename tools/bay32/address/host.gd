extends "res://scripts/main.gd"

# A test-only injection into the real game. Keep venue registration, input,
# cameras and the existing House Visit desk. No project singleton or save.
class Street extends "res://scripts/features/coast.gd":
 var address=load("res://scripts/features/bay32/address/main.gd").new()

 func rebuild(g):
  if is_instance_valid(stage):release()
  super.rebuild(g)
  address.attach(g,self)

 func tick(g,dt):
  super.tick(g,dt)
  if is_instance_valid(stage):address.tick(g,self,dt)

 func release():
  address.release()
  super.release()

 func capture_input(g,e):
  if address.capture_input(g,self,e):return true
  if active and g.page==PAGE and mode=="walk":
   var key=e is InputEventKey and e.pressed and not e.echo
   var pad=e is InputEventJoypadButton and e.pressed
   if (key and e.keycode in [KEY_ENTER,KEY_SPACE]) or (pad and e.button_index==JOY_BUTTON_A):
    var near=address.nearby(g,self)
    if not near.is_empty():
     address.activate(g,self,near.id)
     return true
   if (key and e.keycode in [KEY_ESCAPE,KEY_B]) or (pad and e.button_index==JOY_BUTTON_B):
    if address.back(g,self):return true
  return super.capture_input(g,e)

class Registry extends "res://scripts/venues.gd":
 func install(feature):
  if feature.get_script()==preload("res://scripts/features/coast.gd"):feature=Street.new()
  super.install(feature)

var background=false
var preview=false

func _init():
 seed(3209)
 venues=Registry.new(Life.KEY)
 sim=Life.new(false)
 sim.choose_start("solo")
 sim.extension_state("seasons").seed=3209
 sim.s.pace=false
 # Give the preview a circle of friends. Time still passes for real actions.
 for id in Life.Lights.Residents.IDS:sim.reward(id,12)

func paint():
 var f=venues.coast
 if f!=null and page==f.PAGE and is_instance_valid(f.stage):
  origin=Vector2.ZERO
  hitboxes.clear()
  if f.address.draw(self,f):return
 super.paint()

func activate(id):
 var f=venues.coast
 if page==f.PAGE and is_instance_valid(f.stage):
  if id==f.CMD+"people" and f.mode=="menu":
   f.address.contacts(self,f)
   return
  if id.begins_with("address:"):
   f.address.choose(self,f,id)
   return
 super.activate(id)

func back():
 var f=venues.coast
 if page==f.PAGE and is_instance_valid(f.stage) and f.address.back(self,f):return
 super.back()

func _input(e):
 if background:return
 var f=venues.coast
 if page==f.PAGE and is_instance_valid(f.stage):
  if preview and f.mode=="walk" and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
   if f.address.routing<0 and f.guide.destination<0 and not f.stroll.active() and not f.commons.on_site:
    shutdown()
    return
  if f.mode=="address" and e is InputEventScreenTouch and e.canceled:
   clear_inputs()
   f.address.suspend(self,f)
   return
  if f.mode in ["walk","menu"] and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_C:
   f.address.contacts(self,f)
   return
 super._input(e)

func _process(delta):
 if not background:super._process(delta)

func focus_lost():
 background=true
 clear_inputs()
 var f=venues.coast
 if f!=null and is_instance_valid(f.stage):f.address.suspend(self,f)
 if venues.lights!=null:venues.lights.suspend()

func _notification(what):
 # The automated suite drives frames itself and simulates loss of focus
 # explicitly, so another desktop window cannot pause it unpredictably.
 if what==NOTIFICATION_WM_CLOSE_REQUEST and preview:
  shutdown()
  return
 if not is_processing():return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:focus_lost()
 elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:background=false

func shutdown():
 if is_queued_for_deletion():return
 set_process(false)
 set_process_input(false)
 if venues.lights.opened:venues.lights.release(self)
 venues.coast.close(self)
 queue_free()
