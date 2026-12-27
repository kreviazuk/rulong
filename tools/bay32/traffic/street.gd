extends "res://tools/coast_test.gd"

# Shared by the interactive preview and regression. Use the real coast, its
# own subviewport and HUD. All time and camera overrides live in the fixture.
const Traffic=preload("res://scripts/features/bay32/traffic/main.gd")
const POINTS=[
 [Vector2(-54,44),PI-.16,.01], # Wheel boarding point
 [Vector2(-63,52),PI-.09,.01],
 [Vector2(142.5,-26),-PI*.5,-.048],
 [Vector2(0,14),PI-.35,.035],
 [Vector2(-63,52),PI-.09,.01], # Deck inspection lens only
 [Vector2(142.5,-26),-PI*.5,-.048] # Raised lens by the flower boxes
]
const TIMES=[630,1030,1095,1155,1268]
const SKIES=["Clear","Light rain","Light snow"]

# --tour normally starts the unrelated town screenshot walkthrough.
class StreetGame:
 extends "res://scripts/main.gd"
 func showcase():pass

var layer=Traffic.new()
var view_id=0
var sky=0
var outage=false
var minutes=1268
var pan=Vector2.ZERO
var scale_fov=1.
var east_source
var south_source
var original_count=0

func boot():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast. --visual requires a graphics device.")
  quit(2)
  return false
 seed(3203)
 if "--tour" in args:
  g=StreetGame.new()
  g.name="MapleBay"
 else:g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 check(g.testing and not g.sim.local and not g.slots and g.language.path=="","memory-only street")
 mount_traffic()
 return true

func mount_traffic():
 var horizon=f.stage.get_node("CoastHorizon")
 east_source=horizon.get_node("East").material_override
 south_source=horizon.get_node("South").material_override
 original_count=horizon.get_child_count()
 layer.attach(g,f)
 select_view(view_id)

func select_view(index):
 view_id=index
 pan=Vector2.ZERO
 scale_fov=1.
 var view=POINTS[index]
 f.point=view[0]
 f.heading=view[1]
 f.stage.orbit=view[1]
 f.stage.elevation=view[2]
 f.stage.zoom=8.
 f.show(g,"photo")
 step(0.)

func set_sky(time_of_day,weather=0,blackout=false):
 minutes=time_of_day
 sky=weather
 outage=blackout
 step(0.)

func step(dt):
 var s=f.stage
 g.view=root.get_visible_rect().size
 s.resize(g.view)
 g.s.time=minutes
 var hour=2 if minutes<360 or minutes>=1170 else (1 if minutes>=1020 or minutes<405 else 0)
 s.weather_light(2 if outage else hour,SKIES[sky],1,outage)
 s.horizon.set_time(minutes)
 s.district.night_lights(s,minutes)
 s.update(dt,f.point,f.heading,false,true)
 _lens(s)
 layer.tick(g,f,dt)
 g.ui.queue_redraw()

func _lens(s):
 var cam=s.cam
 if view_id in [0,4,5]:
  var target=Vector3(-75,11.2,176)
  if view_id==0:
   # Follow the seaward window of the actual, rotating street gondola.
   # The standalone ride activity has a different world and is untouched.
   var cabin=s.get_node("SkyWheel/Gondola4")
   cam.position=cabin.global_position+Vector3(0,-1.07,1.43)
   cam.fov=rad_to_deg(2.*atan(.65*s.viewport.size.y/s.viewport.size.x))
  elif view_id==4:
   cam.position=Vector3(-45,17,162)
   target=Vector3(-62,10.5,177.6)
   cam.fov=31.
  else:
   cam.position=Vector3(144,4.2,-26)
   target=Vector3(210,14,-12)
   cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(32.))*s.viewport.size.y/s.viewport.size.x))
  cam.look_at(target)
  if s.lens_filter:
   s.lens_filter.set_shader_parameter("focus_m",cam.position.distance_to(target))
   s.lens_filter.set_shader_parameter("bay_view",1.)
 cam.fov=clampf(cam.fov*scale_fov,13.,77.)
 cam.rotation+=Vector3(pan.y,pan.x,0)
 if s.reflection and (view_id in [0,4,5] or pan!=Vector2.ZERO or scale_fov!=1.):
  s.mirror.position=cam.position*Vector3(1,-1,1)
  s.mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  s.mirror.fov=cam.fov
 if s.shower and s.shower.visible:s.shower.position=cam.position-cam.basis.z*10.

func rebuild(level):
 layer.release()
 f.quality=level
 f.rebuild(g)
 mount_traffic()

func reenter():
 layer.release()
 f.close(g)
 f.open(g)
 mount_traffic()

func finish(label):
 layer.release()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print(label,": ",checks," checks, failures=",failed)
 quit(mini(1,failed))
