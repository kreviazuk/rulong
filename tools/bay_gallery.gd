extends "res://tools/coast_test.gd"
# Render the real walk camera and HUD with a temporary solo life.
const OUT="res://output/bay/"

func run():
 var args=OS.get_cmdline_user_args()
 if not ("--smoke" in args and "--coast" in args and DisplayServer.get_name()!="headless"):
  quit(2)
  return
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 if f.quality!=2 and "--normal" not in args:
  await frame()
  f.quality=2
  f.rebuild(g)
 f.jump(g,0)
 await shot("opening")
 f.show(g,"guide")
 await shot("map")
 f.show(g,"walk")
 for hour in [0,2]:
  var d=f.stage.district
  await pose("red_bridge",Vector2(-33.8,-51.45),1.17,-.047,8.95,hour)
  await pose("garden",d.bay.GOALS[0],.05,.13,8.3,hour)
  var hills=d.bay.highlands
  await pose("pine_bridge",Vector2(-66,-87),.21,.052,7.,hour)
  await pose("pass",Vector2(-70,-113),0.,.04,7.,hour)
  await pose("ascent",Vector2(-123,-144),-1.56,.16,6.8,hour)
  await pose("summit",hills.SUMMIT,-1.91,.38,9.,hour)
  await pose("pyramid",hills.PLAZA,0.,-.09,9.,hour)
  await pose("lighthouse",d.bay.GOALS[1],1.64,-.069,9.,hour)
  await pose("airport",d.bay.GOALS[2],PI*.5,.115,9.,hour)
  await pose("plane",Vector2(-106,-51.7),2.34,.185,7.4,hour)
  await pose("arch",Vector2(-73,-60.7),2.18,.16,7.6,hour)
  await pose("beach",d.BEACH,1.37,.2,8.4,hour)
  await pose("pier",Vector2(-33.9,-33.5),2.49,.13,6.5,hour)
  await pose("marine",Vector2(-64,-10.45),1.09,.2,7.3,hour)
  await pose("flowers",d.door(10),0.,.19,8.85,hour)
  await pose("cafe",d.door(0),-PI*.5,.12,7.55,hour)
  await overview(hour)
  await overview(hour,true)
 var html=FileAccess.open(OUT+"index.html",FileAccess.WRITE)
 html.store_string(FileAccess.get_file_as_string("res://tools/coast_study/bay.html"))
 html.close()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Bay gallery ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func pose(label,pos,angle,pitch,distance,hour):
 f.point=pos
 f.heading=angle
 g.s.time=480 if hour==0 else 1230
 f.preview=hour
 f.sync_light(g)
 var s=f.stage
 check(not s._blocked(pos),label+" legal viewpoint")
 s.orbit=angle
 s.elevation=pitch
 s.zoom=distance
 s.update(0.,pos,angle,false,true)
 await shot(label+("_day" if hour==0 else "_night"))

func overview(hour,mountains=false):
 var s=f.stage
 var fog=s.env.fog_enabled
 s.env.fog_enabled=false
 var filter=s.cam.get_child(0)
 filter.visible=false
 var saved=[]
 for obj in s.find_children("*","GeometryInstance3D",true,false):
  if obj.global_position.x>8:continue
  if obj.visibility_range_end==0.:continue
  saved.append([obj,obj.visibility_range_end])
  obj.visibility_range_end=0.
 for pair in s.lights:pair[0].visible=hour>0
 s.bounce.visible=true
 s.bounce.light_energy=.43 if hour==0 else .13
 var camera=s.cam.transform
 var clip=Vector2(s.cam.near,s.cam.far)
 s.cam.set_orthogonal(126. if mountains else 83.,.075,580.)
 var target=Vector3(-106,6,-163) if mountains else Vector3(-69,0,-35)
 s.cam.position=target+(Vector3(-8.,145.,192.) if mountains else Vector3(20.,138.,91.))
 s.cam.look_at(target)
 s.mat(11).set_shader_parameter("use_mirror",false)
 for j in 3:
  await process_frame
  RenderingServer.force_draw(false)
 check(s.viewport.get_texture().get_image().save_png(OUT+("range" if mountains else "islands")+("_day" if hour==0 else "_night")+".png")==OK,"overview")
 s.mat(11).set_shader_parameter("use_mirror",true)
 for pair in saved:pair[0].visibility_range_end=pair[1]
 filter.visible=true
 s.env.fog_enabled=fog
 s.lamp_clock=0.
 s.cam.set_perspective(s.DEFAULT_FOV,clip.x,clip.y)
 s.cam.transform=camera

func shot(label):
 for i in 4:await frame()
 print("Rendering ",label," ",f.point," ",f.stage.cam.position)
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)
