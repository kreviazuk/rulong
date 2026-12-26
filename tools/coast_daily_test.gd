extends "res://tools/coast_neighborhood_test.gd"

const B=preload("res://scripts/features/daily_book.gd")
const Events=preload("res://scripts/features/daily_events.gd")
const End=preload("res://scripts/features/daily_legacy.gd")
const T="screen/daily/"
const HERE="res://output/daily/"

func snap_daily(label):
 if not visual:return
 for step in 3:await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(HERE+label+".png")==OK,"capture "+label)

func rules():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var old=sim.s.duplicate(true)
 check(sim.valid(old) and not old.extensions.has("daily") and B.age(old)==22,"new and legacy saves without a daily payload")
 check(B.value(old,"hunger")==78 and B.read(old).is_empty(),"reading the menu alone does not write")
 var split=Life.new(false)
 split.choose_start("solo")
 for i in 180:split.advance(1)
 sim.advance(180)
 check(B.state(split).needs==B.state(sim).needs,"time slicing produces identical needs")
 check(B.value(sim.s,"energy")==sim.s.energy and B.value(sim.s,"hunger")==58,"one energy source and hunger over time")
 var before=B.value(sim.s,"social")
 sim.mastered(1,0)
 check(B.value(sim.s,"social")>before,"English practice is social")
 sim.advance(600)
 check(B.mood(sim.s)=="Hungry","urgent need has priority")
 var frozen=sim.s.duplicate(true)
 sim.s.time=1439
 var cash=sim.s.cash
 for i in 6:check(Events.care(sim,i)!="" and sim.s.cash==cash,"late activity costs nothing")
 sim.s.time=frozen.time
 B.exercise(sim,1.5)
 for i in 119:B.exercise(sim,1.5)
 check(B.points(sim.s,"sport")>0 and B.read(sim.s).metres==0.,"running trains sport")
 sim.sleep_at(3)
 check(B.age(sim.s)==22 and B.value(sim.s,"energy")==100,"rest and birthday clock")
 sim.sleep_at(3)
 check(B.age(sim.s)==23 and sim.valid(sim.s),"second morning advances age")
 var ages={}
 for d in range(1,90):
  sim.s.day=d
  ages[Events.today(sim.s)[0]]=true
 check(ages.size()==Events.ROWS.size(),"all events including birthdays")
 var single=Life.new(false)
 single.choose_start("solo")
 var person=B.state(single)
 single.s.day=96
 check(B.age(single.s)==69 and not End.inherit_home(single),"cannot hand off early")
 single.s.day=97
 person.gig=single.s.day
 single.s.bank=137
 single.s.extensions.pastimes={"dog":{"id":1,"day":2,"follow":true,"bond":55,"meters":0,"log":0,"walk":0,"pat":0,"feed":0}}
 var birthday=Events.today(single.s)
 check(B.age(single.s)==70 and birthday[0]==8 and Events.respond(single,false)=="","milestone birthday")
 check(End.inherit_home(single) and B.name_of(single.s)=="River" and B.age(single.s)==18,"successor without children")
 check(single.s.bank==137 and single.s.extensions.pastimes.dog.bond==55 and single.valid(single.s),"bank and pet survive")
 check(B.read(single.s).gig==97 and Events.today(single.s)==birthday and Events.respond(single,true)!="","same day no extra jobs or invitations")
 single.s.day+=104
 check(End.inherit_home(single) and B.read(single.s).archive.size()==2 and B.name_of(single.s)=="Casey","third generation without a child")
 check(single.valid(JSON.parse_string(JSON.stringify(single.s))),"three generations in JSON")
 var family_sim=Life.new(false)
 family_sim.choose_start("family")
 family_sim.advance(60)
 B.benefit(family_sim,{"fun":15},"sport")
 family_sim.sleep_at(3)
 check(not family_sim.s.extensions.has("daily") and not End.inherit_home(family_sim),"legacy family keeps its own clock")
 var a=sim.s.duplicate(true)
 for patch in [{"skills":{"coding":26}},{"nature":"1"},{"name":""},{"parents":[16]},{"start":0},{"response":5,"choice":0},{"letter":9},{"metres":180},{"needs":{}},{"archive":[{}]},{"earned":[2,2]}]:
  var broken=a.duplicate(true)
  broken.extensions.daily.merge(patch,true)
  check(not sim.valid(broken),"reject invalid daily fields "+str(patch))

func daily():
 # Two ordinary letters. Birthday RSVPs have their own on-site flow.
 g.s.extensions.seasons.seed=1
 if not await tap(H+"menu"):return false
 await snap_daily("menu")
 if not await tap(H+"daily"):return false
 await snap_daily("today")
 if not await actions([T+"profile",T+"next",T+"nature:1",T+"wish:3"]):return false
 await snap_daily("profile")
 if not await tap(T+"save"):return false
 check(B.name_of(g.s)=="Sam" and B.read(g.s).nature==1,"selected character")
 for i in 6:
  if i==1:g.s.energy=55
  else:B.state(g.sim).needs[B.NEEDS[i]]=32
  var start=B.value(g.s,B.NEEDS[i])
  if not await tap(T+"need:"+str(i)):return false
  if i==0:await snap_daily("care")
  if not await tap(T+"act"):return false
  if not check(B.value(g.s,B.NEEDS[i])>start and g.venues.daily.mode=="home","recover "+B.NEEDS[i]):return false
 if not await tap(T+"event"):return false
 var invitation=Events.today(g.s)
 await snap_daily("event")
 var meet=g.sim.greet(invitation[1])
 if not await actions([T+"listen",T+"yes"]):return false
 check(g.sim.greet(invitation[1])==meet+2,"reply changes friendship")
 var after=g.s.duplicate(true)
 g.activate(T+"yes")
 check(after==g.s and g.sim.valid(g.s),"cannot claim twice")
 if not await actions([T+"back",T+"skills"]):return false
 for i in 5:
  if not await actions([T+"pick:"+str(i),T+"practice"]):return false
  var now=g.s.time
  if not await tap(T+"do:2"):return false
  check(g.s.time==now and g.venues.daily.step==0,"wrong order has no cost")
  if not await actions([T+"tip",T+"do:1"]):return false
  if i==4:await snap_daily("project")
  if not await actions([T+"do:2",T+"do:3"]):return false
  if not check(B.points(g.s,B.SKILLS[i])>=2 and g.s.time==now+20,"complete skill "+str(i)):return false
 B.benefit(g.sim,{},"coding",22)
 await snap_daily("skills")
 var cash=g.s.cash
 if not await actions([T+"gig",T+"do:1",T+"do:2",T+"do:3"]):return false
 if not check(g.s.cash==cash+36 and B.level(g.s,"coding")==5,"advanced commission pays once"):return false
 g.activate(T+"gig")
 check(g.venues.daily.mode=="skills","no second commission")
 if not await tap("back"):return false
 var xp=g.s.xp
 if not await tap(T+"claim"):return false
 check(g.s.xp==xp+30 and not B.claim(g.sim),"one award per aspiration")
 if not await tap("back"):return false
 await restart()
 if not check(Events.today(g.s)==invitation,"daily event persists"):return false
 if not check(B.name_of(g.s)=="Sam" and B.level(g.s,"coding")==5,"profile and levels persist"):return false
 if not check(B.earned(g.s,3) and not B.claim(g.sim),"no repeat rewards after reload"):return false
 next_day()
 if not await actions([H+"menu",H+"daily",T+"event",T+"no",T+"back","back"]):return false
 return check(B.read(g.s).choice==2 and g.sim.valid(g.s),"declining a new event")

func generations():
 g.s.cash=2100
 g.sim.buy_home(g.sim.apartment_quote())
 if not check(prepare_date(),"real dating prerequisites"):return false
 for op in ["live","ask","wed","baby"]:
  if not check(Family.finish(g.sim,LILY,op,"Sky"),"family stage "+op):return false
  next_day()
 next_day()
 if not check(Family.finish(g.sim,LILY,"birth"),"have a child"):return false
 var born=g.s.day
 g.s.day=born+21
 if not check(not End.inherit_home(g.sim),"minor cannot take over"):return false
 g.s.day=born+100
 if not await actions([H+"menu",H+"daily",T+"legacy"]):return false
 await snap_daily("family")
 var saved=g.s.duplicate(true)
 if not await actions([T+"pass",T+"back"]):return false
 check(g.s==saved,"cancel succession leaves everything")
 if not await actions([T+"pass",T+"inherit"]):return false
 if not check(B.name_of(g.s)=="Sky" and B.age(g.s)==18 and B.read(g.s).archive.size()==1,"child becomes player"):return false
 check(g.s.cash==saved.cash and g.sim.owns_home() and g.s.book==saved.book,"property cash and study stay")
 check(B.read(g.s).archive[0].memories.has("first_date") and not g.s.extensions.has("first_date"),"dating history archived")
 check(g.s.extensions.life_path.partner=="single" and B.level(g.s,"coding")==0,"new life")
 if not await tap(T+"legacy"):return false
 await snap_daily("album")
 await restart()
 return check(B.age(g.s)==18 and B.read(g.s).parents[0]==LILY and Life.FirstDate.phase(g.s,LILY)=="locked" and g.sim.valid(g.s),"lineage reloaded")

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
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HERE))
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 await start_game()
 rules()
 if check(await daily(),"daily roundtrip"):check(await generations(),"family succession")
 await unload()
 clean()
 print("Daily life: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
