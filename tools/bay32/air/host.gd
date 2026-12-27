extends Node

# Adapter for the real street. Only the demo has the tracking camera and keys.
const Air=preload("res://scripts/features/bay32/air/main.gd")
const WATCH=Vector2(-126.75,-30.)
const RUNWAY=Vector2(-120.,-30.)
var air=Air.new()
var g
var f
var stage
var follow=false
var automated=false
var background=false
var unfocused=false

func mount(game,automation=false):
 g=game
 f=g.venues.coast
 automated=automation
 g.s.pace=false
 f.preview=0
 f.sync_light(g)
 place(WATCH)
 sync_stage()

func place(spot):
 g.clear_inputs()
 f.guide.clear()
 f.next_point=null
 f.point=spot
 f.heading=-PI*.5
 stage_pose()

func stage_pose():
 var s=f.stage
 s.orbit=-PI*.5
 s.elevation=.16
 s.zoom=5.8
 s.update(0.,f.point,f.heading,false,true)

func detach():
 if is_instance_valid(stage) and stage.tree_exiting.is_connected(_leaving):
  stage.tree_exiting.disconnect(_leaving)
 air.release()
 stage=null

func sync_stage():
 if is_instance_valid(stage) and stage==f.stage:return
 detach()
 if f.active and is_instance_valid(f.stage):
  stage=f.stage
  air.attach(g,f)
  stage.tree_exiting.connect(_leaving,CONNECT_ONE_SHOT)
  if unfocused or background:air.suspend()

func _leaving():
 stage=null
 air.release()

func _exit_tree():
 detach()

func _notification(what):
 # Automation may run in a second, unfocused test window. Exercise these
 # same handlers explicitly in the suite without requiring a window manager.
 if not automated and is_instance_valid(g):focus_event(what)

func focus_event(what):
 match what:
  NOTIFICATION_APPLICATION_PAUSED:background=true
  NOTIFICATION_APPLICATION_RESUMED:background=false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT:unfocused=true
  NOTIFICATION_WM_WINDOW_FOCUS_IN:unfocused=false
  _:return
 var stopped=background or unfocused
 if stopped:
  g.clear_inputs()
  air.suspend()
 else:air.resume()
 if not automated:g.set_process(not stopped)

func advance(dt):
 sync_stage()
 if not stage:return
 var tracking=follow and g.page==f.PAGE and f.mode=="walk"
 if tracking:_track(air.snapshot())
 air.tick(g,f,dt)
 if tracking:_track(air.snapshot())

func _track(state):
 # Stay west of the stand and terminal even during the taxi turn. The
 # runway heading at lift-off and touchdown already matches this bearing.
 var offset=Vector3(-5.6,2.85,6.35)
 if state.grounded:offset=offset.rotated(Vector3.UP,-state.yaw)
 else:offset*=1.+.2*smoothstep(2.,18.,state.position.y)
 frame_plane(state,offset,.68)

# Use the stage's own lens, depth treatment, water reflection and weather.
# Rotate the camera offset with heading only so the horizon remains level.
func frame_plane(state,offset,lead=0.):
 var p=state.position
 var heading=Basis(Vector3.UP,state.yaw)
 var focus=p+Vector3.UP*.95+heading*Vector3.FORWARD*lead
 var eye=p+heading*offset
 var cam=stage.cam
 cam.position=eye
 cam.look_at(focus)
 cam.fov=40.
 if stage.lens_filter:stage.lens_filter.set_shader_parameter("focus_m",eye.distance_to(focus))
 if stage.shower:stage.shower.position=eye-cam.basis.z*10.
 if stage.reflection:
  var mirror=stage.mirror
  mirror.position=eye*Vector3(1,-1,1)-Vector3.UP*1.68
  mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  mirror.fov=cam.fov
 stage.district.sight(eye,focus)
