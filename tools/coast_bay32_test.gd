extends "res://tools/coast_test.gd"

# Exercise the new shortcuts through actual hit boxes in both languages.
func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 seed(3200)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 check(g.testing and not g.sim.local and g.slots==null and g.language.path=="","in memory")
 check(f.integrated and f.mode=="walk","production coast")
 var start=f.point
 var funds=g.s.cash
 for chinese in [false,true]:
  await tap(C+"menu")
  if g.language.chinese!=chinese:await tap(C+"language")
  check(g.language.chinese==chinese and (g.language.display("Bay Life")!="Bay Life")==chinese,"localized menu")
  await capture("clock")
  await tap(C+"bay32")
  await capture("life")
  await tap(C+"back")
  check(f.mode=="menu","back to clock")
  await tap(C+"bay32")
  await tap(C+"reduce_motion")
  check(f.reduced_motion!=chinese,"motion toggled")
  for route in ["go_liner","go_yacht"]:
   await tap(C+route)
   check(f.mode=="walk" and f.guide.destination==(32 if route=="go_liner" else 27),"walk to "+route)
   await tap(C+"stop")
   check(f.guide.destination<0,"stop route")
   f.point=start
   await tap(C+"menu")
   await tap(C+"bay32")
  await tap(C+"go_villa")
  var lights=g.venues.lights
  check(g.page==lights.PAGE and lights.desk.key=="build","builder from coast")
  await tap(lights.C+"villa")
  check(lights.desk.key=="villa","open yard from default lot")
  await capture("villa")
  await tap(lights.C+"back")
  check(lights.desk.key=="build","yard to building")
  await tap(lights.C+"back")
  await tap(lights.C+"back")
  await tap("back")
  check(g.page==f.PAGE and f.mode=="walk" and g.s.cash==funds,"back without purchasing")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"save after touring")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Bay Life shortcuts: ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

func capture(label):
 if not visual:return
 for i in 4:await frame()
 var path="user://"+label+("-zh" if g.language.chinese else "-en")+".png"
 check(root.get_texture().get_image().save_png(path)==OK,"capture "+path)
