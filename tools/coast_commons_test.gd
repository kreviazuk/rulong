extends "res://tools/coast_openhouse_test.gd"
# Use the real directory, outdoor guide, 3D household and save slots.
const Fair=preload("res://scripts/features/lights/commons_book.gd")

func walk_to(station):
 for i in 4800:
  if coast.guide.destination<0 and coast.mode=="walk":break
  g._process(.065)
 for i in 7:g._process(.05)
 var target=coast.commons.approach(coast,Fair.read(g.s),station)
 return check(coast.point.distance_to(target)<.37 and coast.guide.destination<0,"walk to "+str(station)+" at "+str(coast.point)+" expected "+str(target))

# A date can overlap two stations at White Beach. Only the short
# interaction radius of the active station should take priority.
func check_beach_date():
 var ext=g.s.extensions
 var saved=ext.get("first_date")
 ext.first_date={"active":{"who":20,"step":"booked","day":g.s.day}}
 check(g.venues.first_date.near(g) and coast.primary(g)=="fair","use the booth during a beach date")
 var saved_pos=coast.point
 coast.point=coast.stage.district.BEACH+Vector2(0,2)
 check(coast.primary(g)=="beach_date","date remains available away from the booth")
 coast.point=saved_pos
 if saved==null:ext.erase("first_date")
 else:ext.first_date=saved

func check_stand_footprint():
 var saved=coast.point
 var fair=coast.commons
 for i in 3:
  var d={"spot":i,"levels":[0,0,0],"design":[0,0,0],"parts":[-1,-1,-1]}
  coast.point=fair.center(coast,i)
  fair.rebuild(coast,d,true)
  check(coast.stage.can_stand(coast.point,coast.heading) and not coast.stage.can_stand(fair.center(coast,i),coast.heading),"safe footing when the booth opens at "+str(i))
  fair.clear(coast)
 coast.point=saved

func drop_off(i):
 var d=Fair.read(g.s)
 if not await tap(H+"fair_to:"+str(i)) or not walk_to(i):return false
 if i==2 and d.spot==1:check_beach_date()
 if not check(coast.primary(g)=="fair" and coast.commons.nearby(g,coast)==i,"reach counter "+str(i)):return false
 if not await tap(H+"fair"):return false
 var pick=(int(d.want)>>i)&1
 if i==0:
  await capture("supply_"+str(d.spot))
  if not await tap(H+"fair_cancel") or not await tap(H+"fair"):return false
 if not await tap(H+"fair_"+str(pick)):return false
 await frame()
 if not check(d.carry==2*i+pick and is_instance_valid(coast.commons.box),"picked up the basket"):return false
 if i==0:await capture("carry_"+str(d.spot))
 if not await tap(H+"fair_to:3") or not walk_to(3):return false
 if d.spot==1 and i==0:check_beach_date()
 if not await tap(H+"fair"):return false
 return check(d.parts[i]==pick and d.carry==-1,"delivered "+str(i))

func community(spot):
 if not await enter():return false
 if spot==0:await capture("directory")
 if not await tap(C+"commons") or not await press("site",spot):return false
 if spot==0:await capture("list")
 if not await press("go") or not walk_to(3):return false
 if not check(coast.commons.crew.size()==3,"all three neighbors on the street"):return false
 await capture("plaza_"+str(spot))
 var before=g.s.time
 for i in 3:
  if not await drop_off(i):return false
  if spot==0 and i==0:
   g.sim.save()
   coast=null
   host=null
   await unload()
   await setup()
   if not check(g.sim.source=="primary" and Fair.progress(Fair.read(g.s))==1,"partial fair resumed"):return false
   if not await enter() or not await tap(C+"commons") or not await press("go") or not walk_to(3):return false
 if not await tap(H+"fair"):return false
 if spot==0:await capture("open")
 var cash=g.s.cash
 if not await tap(H+"fair_"+str(spot%2)):return false
 for t in 39:g._process(.05)
 if not check(coast.commons.crew.size()==3,"the crew stays to celebrate"):return false
 await capture("fair_"+str(spot))
 var d=Fair.read(g.s)
 if not check(d.levels[spot]==1 and g.s.cash==cash+27*(spot%2) and g.s.time==before+33,"one payout per fair"):return false
 if not await tap(H+"fair_cancel"):return false
 return check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid neighborhood")

func household():
 g.sim.reward(20,18)
 if not family_setup():return false
 if not await enter() or not await tap(C+"hearth"):return false
 await frame()
 click(853,316)
 if not check(host.desk.game.world.plan.owned,"own a house"):return false
 if not await tap(C+"back") or not await tap(C+"roots"):return false
 if not await preload("res://tools/legacy_roots.gd").exercise(self):return false
 if not await tap(C+"routines") or not await preload("res://tools/legacy_routines.gd").exercise(self):return false
 if not await tap(C+"tensions") or not await preload("res://tools/legacy_tensions.gd").exercise(self):return false
 if not await tap(C+"back") or not await tap(C+"hearth"):return false
 await capture("home")
 if not await tap(C+"roots") or not await tap(C+"back"):return false
 return check(host.desk.key=="hearth" and not host.desk.game.suspended and g.sim.valid(g.s),"household tabs return to live home")

func exercise():
 await setup()
 check_stand_footprint()
 for spot in 3:
  if spot>0:g.sim.sleep_at(3)
  if not await community(spot):return false
 return await household()

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/commons_tablet/" if "--tablet" in flags else "res://output/commons/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"bay commons")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast bay commons: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
