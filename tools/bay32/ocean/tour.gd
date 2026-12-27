extends Node

# The smoke game suppresses slots, preferences and speech. Both the playable
# tour and the repeatable tests drive this very same street/lifecycle adapter.
const Ocean=preload("res://scripts/features/bay32/ocean/main.gd")
const STOPS=["west","island","south","pier"]
var g
var f
var ocean=Ocean.new()
var stage
var view={}
var stopped=false
var closed=false
var manual=false

func open(controlled=false):
 manual=controlled
 set_process(not manual)
 set_process_input(not manual)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.preview=0
 f.sync_light(g)
 _bind()

func _bind():
 if stage==f.stage and is_instance_valid(stage):return
 ocean.release()
 stage=f.stage
 if is_instance_valid(stage):ocean.attach(g,f)

func visit(i):
 g.clear_inputs()
 f.guide.clear()
 f.show(g,"walk")
 _bind()
 if i==3:
  f.jump(g,2)
 else:
  view=ocean.showcase(STOPS[i])
  f.point=view.eye
  var d=view.target-view.eye
  f.heading=atan2(-d.x,-d.y)
  stage.orbit=f.heading
  stage.zoom=9. if g.view.aspect()<1.6 else 7.5
  stage.elevation=.1
  stage.update(0.,f.point,f.heading,false,true)
 ocean.tick(g,f,0.)

func light(index):
 f.preview=index
 f.sync_light(g)

func finish():
 if closed:return
 closed=true
 g.clear_inputs()
 ocean.release()
 f.close(g)
 g.queue_free()
 stage=null
 if not manual:get_tree().quit()

func _notification(what):
 if not is_instance_valid(g) or closed:return
 # Automated captures may run alongside other windows. Only explicit app
 # pause / resume drives their background test, never desktop focus order.
 if manual and what not in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]:return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  stopped=true
  g.clear_inputs()
  ocean.suspend()
 elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
  stopped=false
  ocean.resume()
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:
  finish()

func _process(dt):
 if closed or stopped:return
 dt=minf(.067,dt)
 g._process(dt)
 if stage!=f.stage:_bind()
 if is_instance_valid(stage):ocean.tick(g,f,dt)

func _input(e):
 if closed or stopped:return
 if e is InputEventKey and e.pressed and not e.echo and g.page==f.PAGE and f.mode in ["walk","photo"]:
  if e.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
   visit(e.keycode-KEY_1)
   return
  if e.keycode==KEY_T:
   light((f.preview+1)%3)
   return
  if e.keycode==KEY_ESCAPE:
   finish()
   return
 # The real menu can rebuild the stage synchronously on pointer release.
 if f.mode=="options" and g.pressed_on.begins_with(f.CMD+"level:") and (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed:
  ocean.release()
  stage=null
 g._input(e)
 if stage!=f.stage:_bind()
