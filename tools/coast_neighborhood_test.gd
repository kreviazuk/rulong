extends "res://tools/coast_first_date_test.gd"

const Family=preload("res://scripts/features/neighborhood_book.gd")
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const Conversation=preload("res://scripts/features/world_player.gd")
const Z="screen/neighborhood/"
const OUT_DIR="res://output/neighborhood/"

func capture(label):
 if not visual:return
 for i in 7:await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(OUT_DIR+label+".png")==OK,"capture "+label)

func choose(id):
 if not await tap(Z+id):return false
 if not check(g.venues.neighborhood.mode=="confirm","offer "+id):return false
 if id=="baby" and not await tap(Z+"name:1"):return false
 if not await tap(Z+"yes"):return false
 if not check(g.venues.neighborhood.mode=="done" and g.sim.valid(g.s),"finish "+id):return false
 var after=g.s.duplicate(true)
 g.activate(Z+"yes")
 check(g.s==after,"no double claim "+id)
 return true

func open_family():
 return await actions([H+"menu",H+"daily","screen/daily/people"])

func life_in_town():
 var n=g.venues.people.neighbors
 var c=g.venues.coast
 var old=g.s.duplicate(true)
 for day in 4:
  g.s.day=day+1
  g.s.time=915
  for id in DateBook.ADULTS:
   var friend=Clock.partner(g.s.day,id)
   if friend>0:check(Clock.partner(g.s.day,friend)==id and n.place(g,id)==n.place(g,friend),"paired stop")
 g.s.day=1
 g.s.time=780
 check(n.place(g,4)=="inn" and n.activity(g,4)=="Working","back at work")
 g.s.time=915
 c.neighbors._schedule(g,c.stage.district)
 check(n.place(g,20)=="library","social stop")
 check(c.neighbors.paths.has(1),"Mia can leave the terrace after work")
 g.s.time=1230
 check(n.place(g,20) in Clock.NIGHT.map(func(row):return row[0]),"evening outing")
 g.s.time=1390
 c.neighbors._schedule(g,c.stage.district)
 check(n.place(g,20)=="home" and c.neighbors.paths[20].indoors,"homeward bound")
 g.s.time=old.time
 check(g.s==old,"clock does not claim rewards")
 g.sim.rent()
 if not await open_family():return false
 await frame()
 check(g.hitboxes.filter(func(b):return b[1].begins_with(Z+"who:")).size()==19,"all adults")
 await capture("neighbors")
 if not await tap(Z+"who:20"):return false
 await capture("day")
 if not await choose("visit"):return false
 await capture("visit")
 if not await tap(Z+"back") or not await choose("invite"):return false
 if not await tap(Z+"home"):return false
 await frame()
 if not check(c.mode=="home" and c.home.stage.guest_id==LILY,"guest comes home"):return false
 await capture("company")
 if not await tap(H+"guest") or not await choose("talk"):return false
 if not await tap(Z+"back") or not await choose("bye"):return false
 if not await actions([Z+"back","back"]):return false
 await frame()
 if not check(c.home.stage.guest_id==-1,"guest leaves"):return false
 if not await tap(H+"back"):return false
 await frame()
 return check(c.mode=="walk","back to street")

func prepare_date():
 if not outing_with(LILY,1) or not outing_with(LILY,2):return false
 if not Story.mark_read(g.sim,LILY) or Story.respond(g.sim,LILY,1).is_empty():return false
 next_day()
 next_day()
 if not Story.mark_read(g.sim,LILY) or Story.collect(g.sim,LILY,Story.Lines.get_story(LILY).place).is_empty():return false
 g.sim.reward(LILY,15)
 if not DateBook.express(g.sim,LILY,true) or not DateBook.book(g.sim,LILY,g.s.day):return false
 if not DateBook.wait_until(g.sim,LILY) or not DateBook.finish(g.sim,LILY,0,true):return false
 return DateBook.decide(g.sim,LILY,true)

func grow():
 if not check(prepare_date(),"friend becomes partner"):return false
 if not await open_family() or not await tap(Z+"who:20") or not await choose("live"):return false
 check(not DateBook.decide(g.sim,LILY,false),"cannot lose a shared home on the photo page")
 if not await tap(Z+"back"):return false
 check(not Family.finish(g.sim,LILY,"ask"),"spend a night together first")
 next_day()
 if not await choose("ask"):return false
 await capture("proposal")
 next_day()
 if not await tap(Z+"back") or not await choose("wed"):return false
 await capture("wedding")
 check(Family.family(g.s).step=="married" and not DateBook.decide(g.sim,LILY,false),"marriage persists")
 check("married on day" in Conversation._date(g,LILY,"are we married").pair[0],"wedding memory")
 check("not married" in Conversation._date(g,1,"are we married").pair[0],"only spouses share these memories")
 var workday=g.s.duplicate(true)
 workday.time=830
 check(Family.guest(workday)==-1,"spouse out in town")
 workday.time=1150
 check(Family.guest(workday)==LILY,"spouse comes home")
 if not await tap(Z+"back"):return false
 g.s.meals=1
 if not await choose("share"):return false
 check(g.s.meals==0 and Family.Daily.points(g.s,"cooking")>0,"shared meal and skill")
 next_day()
 g.sim.rent()
 if not await tap(Z+"back") or not await choose("baby"):return false
 check(not Family.finish(g.sim,LILY,"birth"),"wait two days")
 g.venues.neighborhood.stage.release()
 await restart()
 check(Family.family(g.s).name=="Sky","name survives reload")
 next_day()
 next_day()
 if not await open_family() or not await tap(Z+"who:20") or not await choose("birth"):return false
 await capture("arrival")
 check(Family.child_age(g.s)==0,"welcome baby")
 check("Sky" in Conversation._date(g,LILY,"do we have kids").pair[0],"child dialogue")
 for age in [0,3,7,14,18]:
  while Family.child_age(g.s)<age:next_day()
  if not g.sim.housed():
   g.s.cash+=200
   g.sim.rent()
  var care=Family.care(g.s)
  if not await tap(Z+"back") or not await choose(care):return false
  check(not Family.finish(g.sim,LILY,care),"daily limit")
  if age==7:await capture("study")
 if not check(Family.family(g.s).bond==25,"age appropriate activities"):return false
 for patch in [{"who":16},{"name":""},{"step":"living"},{"born":1},{"engaged":0},{"care":g.s.day+1}]:
  var broken=g.s.duplicate(true)
  broken.extensions.neighborhood.family.merge(patch,true)
  check(not g.sim.valid(broken),"bad family record")
 var forbidden=g.s.duplicate(true)
 forbidden.extensions.daily.parents=[LILY]
 check(DateBook.phase(forbidden,LILY)=="locked" and not DateBook.valid(forbidden),"parent cannot date heir")
 var reloaded=JSON.parse_string(JSON.stringify(forbidden))
 check(DateBook.phase(reloaded,LILY)=="locked" and not DateBook.valid(reloaded),"parent locked after JSON round trip")
 reloaded.extensions.daily.parents=[1 if LILY!=1 else 2]
 check(DateBook.valid(reloaded),"unrelated adults can date after succession")
 reloaded.extensions.daily.parents=["invalid"]
 check(not DateBook.valid(reloaded),"malformed family link fails safely")
 if not await tap(Z+"home"):return false
 await frame()
 return check(g.venues.coast.home.stage.visitors.size()==2,"spouse and child at home")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 visual="--visual" in args
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
 await start_game()
 if check(await life_in_town(),"friends"):check(await grow(),"family")
 g.venues.neighborhood.stage.release()
 await unload()
 clean()
 print("Coast neighborhood: ",checks," checks, failures=",failures)
 quit(mini(1,failures))
