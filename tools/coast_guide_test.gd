extends "res://tools/coast_test.gd"

const OUT="res://output/coast_0214/"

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
 await tap(C+"menu")
 await snap("menu")
 await tap(C+"guide")
 await frame()
 var routes=[]
 for hit in g.hitboxes:
  if hit[1].begins_with(C+"route:"):routes.append(hit[1].get_slice(":",1).to_int())
 routes.sort()
 check(f.guide.NAMES.size()==20 and f.guide.PARK==15 and f.guide.BEACH==16,"fifteen venues and five outdoor stops")
 check(routes==range(20),"one map shows all twenty destinations once")
 g.activate(C+"route:20")
 check(f.mode=="guide" and f.guide.destination==-1,"ignore an out-of-range destination")
 await snap("map")
 await tap(C+"route:10")
 check(f.guide.destination==10 and f.at_cafe(),"route starts without jumping")
 await tap(C+"stop")
 check(f.guide.destination==-1,"cancel")
 await tap(C+"menu")
 await tap(C+"bike")
 check(not g.s.bike and f.guide.destination==7,"find the garage without paying")
 takeover()
 for id in [10,4,2,8,11,7,15,14,12,13,3,1,5,6,9,16,17,19,18,0]:
  if id==4:
   await tap(C+"menu")
   await tap(C+"run")
  if id==15:
   g.s.bike=true
   g.s.ride_on=true
  await tap(C+"menu")
  await tap(C+"guide")
  var start=f.point
  await tap(C+"route:"+str(id))
  check(f.point==start and f.guide.destination==id and not f.guide.enter_on_arrival,"guide to entrance "+str(id))
  var safe=true
  var walked=false
  for j in 2600:
   if f.guide.destination==-1:break
   var p=f.point
   g._process(.065)
   if f.point.distance_to(p)>.46 or f.stage._blocked(f.point):safe=false
   if absf(f.point.x)<6.5 and (f.mode!="cross" or f.stage.traffic.blocks(f.point)):safe=false
   if f.mode=="walk" and p!=f.point:walked=true
  var target=f.guide.goal(f.stage.district,id)
  check(safe and walked and f.guide.destination==-1 and f.point.distance_to(target)<.26,"arrive %d at %s actual %s"%[id,target,f.point])
  for j in 20:g._process(.045)
  if id in [10,15,14,16,0]:await snap("route_"+str(id))
  if id<15:
   check(g.nearest()==id and g.room<0,"at original doorway "+str(id))
   check(f.primary(g)==("cafe" if id==0 else "door:"+str(id)),"ready to enter "+str(id))
  else:check(g.nearest()==-1 and g.room<0,"outdoor destination "+str(id))
 await tap(C+"menu")
 await tap(C+"guide")
 await tap(C+"route:10")
 check(f.guide.destination==10 and f.stage.travel=="bike","start a route while cycling")
 takeover()
 check(g.cycling() and f.stage.travel=="bike","manual takeover keeps bicycle")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast guide tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func takeover():
 var stick=g.joy_origin()
 touch(1,stick,true)
 drag(1,stick+Vector2(0,-41.))
 g._process(.05)
 touch(1,stick,false)
 check(f.guide.destination==-1,"manual takeover")

func snap(label):
 if not visual:return
 for i in 3:await frame()
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)
