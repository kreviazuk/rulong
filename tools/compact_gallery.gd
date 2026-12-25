extends "res://tools/coast_test.gd"
# Render the real walk camera and HUD with a temporary solo life.
const OUT="res://output/compact/"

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
 await shot("cafe_day")
 f.show(g,"guide")
 await shot("map")
 f.show(g,"walk")
 await pose("cafe_night",0,2)
 if "--quick" not in args:
  var stops=[[10,"flowers"],[4,"bakery"],[11,"restaurant"],[2,"market"],[1,"home"],[14,"station"]]
  if "--all" in args:
   stops.append_array([[3,"inn"],[5,"clinic"],[6,"school"],[7,"garage"],[8,"bank"],[9,"library"],[12,"post"],[13,"museum"]])
  for entry in stops:
   await pose(entry[1]+"_day",entry[0],0)
   if "--all" in args:await pose(entry[1]+"_night",entry[0],2)
  f.preview=0
  g.s.time=480
  f.sync_light(g)
  var d=f.stage.district
  for plot in d.plots:
   if plot.id==-1 and plot.address.z<0 and plot.address.x==80.:
    f.point=plot.position+Vector2(0,4.33)
    f.heading=0.
    f.stage.orbit=.21
    f.stage.zoom=8.5
    f.stage.elevation=.08
    f.stage.update(0.,f.point,0.,false,true)
    await shot("cottage_day")
    f.preview=2
    g.s.time=1230
    f.sync_light(g)
    f.stage.update(0.,f.point,0.,false,true)
    await shot("cottage_night")
    break
  await pose("lane_day",4,0,1.24)
  await pose("lane_night",4,2,1.24)
 if "--all" in args and "--quick" not in args:
  var html=FileAccess.open(OUT+"index.html",FileAccess.WRITE)
  html.store_string(FileAccess.get_file_as_string("res://tools/coast_study/compact.html"))
  html.close()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Small town gallery ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func pose(label,id,light,angle=0.):
 f.at_door(id)
 g.s.time=[480,1080,1230][light]
 f.preview=light
 f.sync_light(g)
 var s=f.stage
 s.orbit=f.lens_state[0]+angle
 s.elevation=f.lens_state[1]
 s.zoom=f.lens_state[2]
 s.update(0.,f.point,f.heading,false,true)
 await shot(label)

func shot(label):
 for i in 4:await frame()
 print("Rendering ",label," ",f.point," ",f.stage.cam.position)
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)
