extends "res://tools/visit_test.gd"
# --headless --audio-driver Dummy -s tools/coast_walk_test.gd -- --smoke --coast
const Routes=preload("res://scripts/features/lights/walk_book.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Story=Routes.N.Date.Stories
const C="screen/lights/"
const T="screen/daily/"
var out="res://output/together/"
var coast
var host

func capture(label):
 await frame()
 if not visual:return
 for i in 2:await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(out+label+".png")==OK,"capture "+label)

func click(x,y):
 var p=host.origin(g)+Vector2(x,50+y)
 touch_at(p,true)
 touch_at(p,false)

func enter():
 if coast.mode!="home" and not await tap(H+"menu"):return false
 if not await tap(H+"daily") or not await tap(T+"lights"):return false
 return true

func setup():
 launch()
 coast=g.venues.coast
 host=g.venues.lights
 g.s.pace=false
 await frame()

func travel():
 for i in 4400:
  if coast.mode=="stroll":break
  if coast.mode=="walk" and coast.guide.destination<0:break
  g._process(.066)
 if not check(coast.mode=="stroll","arrival "+str(coast.point)):return false
 var a=coast.stroll.escort.adult
 if not check(a!=null and a.body.visible and coast.stage.cam.is_position_in_frustum(a.body.position+Vector3.UP),"companion at destination"):return false
 return true

func family_setup():
 var sim=g.sim
 sim.s.cash+=650
 sim.reward(20,10)
 sim.sleep_at(3)
 for kind in [1,2]:
  check(Friends.plan(sim,20,kind,g.s.day),"plan")
  check(not Friends.finish(sim,20,kind,Friends.PLACES[kind],true).is_empty(),"outing")
  sim.sleep_at(3)
 check(Story.mark_read(sim,20) and not Story.respond(sim,20,1).is_empty(),"story")
 for i in 2:sim.sleep_at(3)
 check(Story.mark_read(sim,20) and not Story.collect(sim,20,Story.Lines.get_story(20).place).is_empty(),"keepsake")
 sim.reward(20,15)
 var date=Routes.N.Date
 if not check(date.express(sim,20,true) and date.book(sim,20,g.s.day) and date.wait_until(sim,20) and date.finish(sim,20,0,true) and date.decide(sim,20,true),"relationship"):return false
 sim.rent()
 for op in ["live","ask","wed","baby"]:
  if not check(Routes.N.finish(sim,20,op,"Sky"),op):return false
  sim.sleep_at(3)
 sim.sleep_at(3)
 if not check(Routes.N.finish(sim,20,"birth"),"birth"):return false
 for i in 12:sim.sleep_at(3)
 sim.rent()
 return check(sim.housed() and sim.valid(g.s),"real family and age")

func exercise():
 await setup()
 if not await enter():return false
 await capture("directory")
 if not await tap(C+"walk"):return false
 await capture("invite")
 click(690,40)
 await capture("friends")
 click(501,121)
 click(288,387)
 if not check(coast.guide.destination==15 and coast.stroll.who==1,"guided invitation"):return false
 for i in 28:g._process(.06)
 if not check(coast.stroll.escort.adult!=null and not coast.stage.mia.body.visible,"one Mia"):return false
 await capture("walk")
 if not await tap(H+"stop"):return false
 if not check(coast.guide.destination<0 and coast.primary(g)=="walk_resume","manual walk"):return false
 if not await tap(H+"walk_resume") or not await tap(H+"menu"):return false
 await capture("resume")
 # A paused appointment can still be resumed from the sea. Nobody should
 # be attached to the swimmer while the guide brings them to shore.
 coast.point=coast.stage.swim.BUOY
 if not await tap(H+"walk_continue"):return false
 for i in 18:g._process(.06)
 if not check(coast.guide.story=="coast:join" and not coast.stroll.active() and not coast.stage.family.walk_leader,"meet on shore first"):return false
 if not travel():return false
 await capture("park")
 if not await tap(H+"walk_angle"):return false
 await capture("closeup")
 var money=g.s.cash
 var bond=g.sim.greet(1)
 var time=g.s.time
 if not await tap(H+"walk_a"):return false
 g.activate(H+"walk_b")
 await capture("ending")
 var book=Routes.read(g.s)
 if not check(g.s.cash==money and g.sim.greet(1)==bond+2 and g.s.time==time+25 and book.cards.get("15",{}).get("seen")==1,"no double claim"):return false
 if visual:check(book.photos.size()==1,"saved street image")
 if not await tap(H+"walk_close") or not await enter():return false
 if not await tap(C+"residents"):return false
 click(172,117)
 if not await tap(C+"walk"):return false
 check(host.desk.game.who==2,"profile targets current resident")
 if not await tap(C+"back"):return false
 check(host.desk.game.index==1,"return to same resident")
 if not await tap(C+"back") or not await tap(C+"town"):return false
 click(814,371)
 click(813,307)
 if not check(host.desk.data.projects[0]==1,"build garden"):return false
 if not await tap(C+"walk"):return false
 check(host.desk.game.site==17,"garden route")
 click(291,381)
 if not check(coast.guide.destination==17 and coast.stroll.active(),"depart for island"):return false
 if not await tap(H+"menu"):return false
 check(not coast.stroll.active() and not Routes.route(g.s).is_empty(),"paused trip")
 g.sim.save()
 coast=null
 host=null
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and Routes.route(g.s).site==17 and not coast.stroll.active(),"reload paused trip"):return false
 if not await enter() or not await tap(C+"walk"):return false
 click(893,42)
 await capture("album")
 if visual:check(host.desk.game.texture!=null,"recovered photo")
 click(184,123)
 await capture("card")
 if not check(host.desk.game.full,"open full card"):return false
 g.back()
 if not check(not host.desk.game.full and host.desk.game.tab==2,"close card"):return false
 click(543,48)
 click(291,388)
 if not travel():return false
 check(coast.landmarks.levels[0]==1,"garden visible")
 await capture("island")
 if not await tap(H+"walk_b") or not await tap(H+"walk_close"):return false
 if not check(g.sim.greet(1)==bond+2 and Routes.read(g.s).cards.size()==2,"second story without repeated daily reward"):return false
 if not family_setup():return false
 for op in ["menu","lodging","home"]:
  if not await tap(H+op):return false
 if not await enter() or not await tap(C+"kids") or not await tap(C+"walk"):return false
 var f=host.desk.game
 if not check(f.who==20 and f.kid=="Sky","parent and child selected"):return false
 var dest=f.cell(16).get_center()
 click(dest.x,dest.y)
 await capture("family_invite")
 click(284,389)
 if not check(coast.mode=="walk" and coast.stroll.age==6,"leave apartment with child"):return false
 for i in 48:g._process(.062)
 await capture("family_walk")
 if not travel():return false
 if not check(coast.stroll.escort.child.body.visible,"child in scene"):return false
 await capture("family")
 if not await tap(H+"walk_b") or not await tap(H+"walk_close"):return false
 if not check(Routes.read(g.s).cards["16"].kid=="Sky" and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"family memory"):return false
 if visual:await landmarks()
 return true

func landmarks():
 # Use the same six locations as the guide and inspect both day and night.
 var c=coast
 var town=g.s.extensions.lights.town
 town.projects=[2,2,2,2,2,2]
 for i in 6:
  var id=c.landmarks.DESTINATIONS[i]
  c.point=c.guide.goal(c.stage.district,id)
  c.guide.frame_stop(c,id)
  c.preview=2 if i in [2,5] else 0
  if i==1:
   c.point=Vector2(-35.,-48.)
   c.stage.orbit=1.61
  c.stage.elevation=.06 if i>=2 else .15
  c.stage.zoom=8.85
  c.sync_light(g)
  c.show(g,"photo")
  c.stage.update(0.,c.point,c.heading,false,true)
  await capture(["garden","pier","terrace","clock","library","market"][i])

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if "--tablet" in flags:out="res://output/together_tablet/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"stroll session")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast walk: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
