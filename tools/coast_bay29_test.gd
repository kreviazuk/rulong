extends "res://tools/coast_stories_test.gd"

const Gazette=preload("res://scripts/features/lights/gazette.gd")
const Context=preload("res://scripts/features/world_context.gd")

func around():
 return await enter() and await tap(C+"explore") and await tap(C+"city")

func directory():
 for i in 6:
  if host.desk.key=="":return check(host.city,"back to Around Town")
  if not await tap(C+"back"):return false
 return check(false,"cannot leave "+host.desk.key)

func guided(site):
 if not await press("guide",site):return false
 for step in 3600:
  if g.page!=coast.PAGE:break
  g._process(.066)
 return check(host.desk.key=="gazette" and host.desk.game.view=="live" and coast.point.distance_to(coast.bulletin.meeting(coast,site))<1.3,"event route "+str(site)+" at "+str(coast.point))

func paper():
 if not await tap(C+"gazette"):return false
 await capture("paper")
 if not await press("tab",3) or not await press("open","review"):return false
 await capture("vote")
 if not await press("confirm"):return false
 if not await press("tab",1) or not await guided(15):return false
 await capture("rescue")
 for i in 2:
  if not await press("move",Gazette.cue(g.s,host.desk.game.at,i)):return false
 if not check(host.desk.data.street==1,"pet reunited"):return false
 if not await tap(C+"back"):return false
 var park=coast.guide.goal(coast.stage.district,15)
 coast.point=park+Vector2(3.85,1.43)
 coast.stage.orbit=.08
 coast.stage.zoom=6.8
 coast.stage.elevation=.25
 coast.stage.update(0.,coast.point,0.,false,true)
 await capture("park")
 coast.point=park
 if not check(is_instance_valid(coast.bulletin.booth) and coast.primary(g)=="pastime","park built and garden still open"):return false
 g.s.time=1180
 await frame()
 if not check(coast.stage.blackout and coast.stage.lights.all(func(pair):return pair[0].light_energy==0.),"blackout cuts the lights"):return false
 coast.jump(g,0)
 await capture("blackout")
 if not check(coast.primary(g)=="cafe","outage leaves cafe door clear"):return false
 if not await around() or not await tap(C+"gazette") or not await press("tab",4) or not await guided(0):return false
 await capture("grid")
 for i in 9:
  if not Gazette.blackout(g.s):break
  if not await press("move",Gazette.hint(Gazette.grid_for(g.s))):return false
 if not await tap(C+"back"):return false
 await capture("relit")
 if not check(not coast.stage.blackout and coast.stage.lights.any(func(pair):return pair[0].light_energy>0.),"lights restored at night"):return false
 return true

func messages():
 if not await tap(C+"phone"):return false
 var id=host.desk.game.who
 if not await press("reply",0):return false
 await capture("message")
 if not await press("reply",1) or not await press("tab",1):return false
 if not await press("post",1) or not await press("tab",2):return false
 await capture("delivery")
 if not await press("buy",1) or not await press("tab",3):return false
 if visual and not await press("photo"):return false
 await capture("album")
 if visual and not check(host.desk.data.album.size()==1,"real viewport photo"):return false
 var drinks=g.s.coffee
 var memory=Context.answer(g,id-1,"Do you remember my message?")
 if not check(memory.has("pair"),"message in local conversation"):return false
 if not await directory():return false
 if not g.sim.sleep_at(3):return false
 if not await tap(C+"phone") or not await press("tab",2) or not await press("claim"):return false
 if not check(g.s.coffee==drinks+1 and host.desk.data.order.is_empty(),"parcel delivered once"):return false
 if not check(Context.answer(g,id-1,"Do you remember my message?")!=memory,"follow-up the next day"):return false
 return await directory()

func metro():
 if not await tap(C+"metro"):return false
 for i in 30:g._process(.05)
 await capture("metro")
 for idx in [1,4,3,2]:
  if not await press("walk",idx):return false
  for i in 65:g._process(.05)
  if not await press("enter"):return false
  if idx==1 or idx==4:
   if not check(host.desk.key==("cinema" if idx==1 else "lanes"),"shop opens"):return false
   if idx==1:
    for act in [["film",2],["guest",1],["seat",8],["pay",null],["walk_in",null]]:
     if not await press(act[0],act[1]):return false
    for i in 75:g._process(.05)
    if not check(host.desk.game.theater.seated,"walk to row B"):return false
    await capture("seats")
    if not await press("watch") or not await press("next") or not await press("end",1) or not await press("leave"):return false
   if not await tap(C+"back"):return false
  elif idx==3:
   var loaves=g.s.bread
   if not await press("buy",2) or not await press("return"):return false
   if not check(g.s.bread==loaves+1,"bakery purchase"):return false
 var cash=g.s.cash
 if not await press("stop",2) or not await press("ride"):return false
 await capture("train")
 for i in 56:g._process(.05)
 if not await press("exit"):return false
 return check(g.page==coast.PAGE and coast.point==coast.guide.goal(coast.stage.district,15) and g.s.cash==cash-4,"metro fare and street exit")

func sports():
 if not await tap(C+"league"):return false
 await capture("league")
 if not await press("start"):return false
 if not check(host.desk.key=="lanes","bowling from league") or not await tap(C+"back"):return false
 if not await press("event",3) or not await press("start"):return false
 if not check(g.page==g.venues.festival.PAGE and g.venues.festival.id=="kart","kart from league"):return false
 g.venues.festival.exit_to_world(g)
 if not await press("tab",1):return false
 for j in [4,5,6]:
  if not await press("event",j) or not await press("start"):return false
  for n in 10:g._process(.05)
  await capture(["tennis","boxing","skate"][j-4])
  host.suspend()
  if not await press("quit"):return false
 if not await directory() or not await tap(C+"drive"):return false
 if not await press("drive",1):return false
 for n in 14:g._process(.05)
 await capture("drive")
 host.suspend()
 if not await press("garage") or not await directory():return false
 if not await tap(C+"ranch"):return false
 await capture("pony")
 if not await press("race"):return false
 for n in 60:g._process(.05)
 await capture("race")
 host.suspend()
 if not await press("home"):return false
 return await directory()

func explore_more():
 for key in ["chapters","letters","parcels","trips","marina","craft"]:
  if not await tap(C+key):return false
  await capture(key)
  match key:
   "chapters":
    if not await press("major",0) or not await press("room",1) or not await press("enroll"):return false
    if not await press("class"):return false
    await capture("college")
   "letters":
    if not await press("story",1) or not await press("choose",0):return false
    await capture("story")
   "parcels":
    if not await press("open",0) or not await press("buy",0):return false
    await capture("cottage")
   "trips":
    if not await press("go",0):return false
    await capture("luggage")
   "craft":
    for j in [2,3,1]:
     if not await press("tab",j):return false
     if j==1:
      if not await press("begin") or not await press("gear",1):return false
      for n in 76:g._process(.05)
     await capture(["clay","rail","capsule","digger"][j])
   "marina":
    if not await press("spot",2) or not await press("bait",2) or not await press("cast"):return false
    await capture("boat")
  if not await directory():return false
  if not check(g.sim.valid(g.s),"valid after "+key):return false
 return true

func exercise():
 await setup()
 g.s.cash=2000
 if not await around():return false
 await capture("directory")
 if not await paper() or not await around() or not await messages():return false
 if not await metro() or not await around() or not await sports() or not await explore_more():return false
 g.sim.save()
 host.release(g)
 coast=null
 host=null
 await unload()
 await setup()
 await frame()
 if not check(g.sim.source=="primary" and is_instance_valid(coast.bulletin.booth),"park after restart"):return false
 if not await around() or not await tap(C+"phone") or not await press("tab",3):return false
 if visual and not check(host.desk.game.view!=null,"photo loaded from save"):return false
 return check(g.sim.valid(g.s),"combined save")
func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/bay29_tablet/" if "--tablet" in flags else "res://output/bay29/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"around town")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast 0.29: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
