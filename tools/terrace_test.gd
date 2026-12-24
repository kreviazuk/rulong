extends "res://tools/coast_test.gd"

# Fixed clock and isolated game. Capture the same playable scene across the day.
const OUT="res://output/coast_0213/"
func take(label):
 for i in 3:await frame()
 if visual:check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

func inspect(subject,test_table,label):
 var previous=f.point
 var px=f.stage.cam.unproject_position(subject)*g.view/Vector2(f.stage.viewport.size)
 touch(3,px,true)
 touch(3,px,false)
 check(f.mode=="detail" and (f.closeup.table>=0)==test_table,label+" hit")
 if f.mode!="detail":return
 for i in 10:g._process(.04)
 await take(label)
 check(g.hitboxes.is_empty() and f.point==previous and f.next_point==null and g.s.time==480,label+" uninterrupted")
 check(f.stage.family.family[0].body.visible!=test_table,label+" visibility")
 var centre=g.view*.5
 touch(2,centre,true)
 touch(2,centre,false)
 await frame()
 check(f.mode=="walk" and f.stage.family.family[0].body.visible and f.point==previous and is_equal_approx(f.stage.cam.fov,f.stage.DEFAULT_FOV),label+" back")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 check(f.stage.family.family.size()==1 and not g.sim.has_child(),"solo arrival")
 check(f.stage.mia.body.is_inside_tree() and f.stage.mia.body.visible,"Mia at the door")
 check(f.stage.garden.halos!=null and f.stage.lens_filter!=null,"terrace lighting")
 for i in [0,2,1]:
  f.preview=i
  f.sync_light(g)
  await take(["terrace","apricot","lanterns"][i])
  check(f.stage.hours==i and g.s.time==480,"preview keeps original time")
  check(f.stage.garden.halos.visible==(i>0),"garden lights")
  check(g.hitboxes.size()<=2 and f.at_cafe(),"uncluttered entrance")
 f.preview=0
 f.sync_light(g)
 await frame()
 await inspect(f.stage.family.family[0].body.position+Vector3.UP*1.37,false,"portrait")
 await inspect(f.stage.tables[1].to_global(Vector3(.02,.82,.09)),true,"brunch")
 if "--brief" not in args:
  await inspect(f.stage.tables[0].to_global(Vector3(.02,.82,.09)),true,"left_table")
  f.preview=0
  f.jump(g,0)
  f.stage.zoom=3.
  f.stage.elevation=.08
  f.stage.orbit=-1.35
  f.stage.update(0.,f.point,f.heading,false,true)
  await take("alex")
  f.jump(g,1)
  await take("crossing")
  f.jump(g,2)
  await take("bay")
  f.jump(g,0)
  for level in [0,2]:
   f.quality=level
   f.rebuild(g)
   await take("quality"+str(level))
   check(f.stage.can_stand(f.point,f.heading) and (f.stage.lens_filter!=null)==(level>0),"quality "+str(level))
 f.close(g)
 g.queue_free()
 for n in 3:await process_frame
 print("Terrace tests: ",checks," checks, failures=",failed)
 quit(0 if failed==0 else 1)
