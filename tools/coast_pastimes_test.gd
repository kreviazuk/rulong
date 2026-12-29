extends "res://tools/first_day_test.gd"

const P="screen/pastimes/"
const DIR="res://output/pastimes/"
var f
var c

func photo(label):
 if not visual:return
 await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(DIR+label+".png")==OK,"capture "+label)

func taps(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func visit(kind):
 if not await taps([H+"menu",H+"daily","screen/daily/hobbies"]):return false
 await photo("hub")
 return await tap(P+kind)

func follow_route(kind):
 if not await tap(P+"go"):return false
 if not check(g.page==c.PAGE and c.guide.destination>=0,"start route to "+kind):return false
 for n in 3500:
  g._process(.061)
  if c.guide.destination<0:break
 if not check(c.primary(g)=="pastime" and f.location(g,kind),"walk to "+kind+" at "+str(c.point)):return false
 for i in 14:g._process(.05)
 await frame()
 if not check(g.hitboxes.size()==2,"minimal HUD"):return false
 if not await tap(H+"pastime"):return false
 return check(f.mode==kind and f.outside,"play on location")

func play():
 var old=g.s.duplicate(true)
 if not await visit("garden"):return false
 g.activate(P+"seed:1")
 check(g.s==old,"no planting off site")
 if not await tap(P+"back"):return false
 if not await tap(P+"pet"):return false
 if not await taps([P+"switch",P+"adopt",P+"feed",P+"pat"]):return false
 var r=f.read(g.s)
 var dog=r.dog
 check(dog.id==1 and dog.bond==5 and dog.feed==g.s.day and dog.pat==g.s.day,"adopt, feed, pet")
 var before=g.s.duplicate(true)
 for op in ["adopt","pat","feed","cast","pick","sing","water"]:g.activate(P+op)
 check(before==g.s,"no repeat care or unrelated actions")
 await photo("puppy")
 if not await taps([P+"follow",P+"follow",P+"back",P+"song",P+"verse",P+"sing"]):return false
 f.tick(g,1.31)
 for n in 6:
  if not await tap(P+"beat"):return false
  g.activate(P+"beat")
  if n==2:await photo("verse")
  if n<5:f.tick(g,1.31+(n+1)*f.BEAT-f.timer)
 f.tick(g,.61)
 if not check(not f.singing and r.rounds==1 and r.best==6 and f.Daily.points(g.s,"music")>=2,"beat once per word"):return false
 var skill=f.Daily.points(g.s,"music")
 if not await tap(P+"verse"):return false
 var id="verse-"+str(f.verse)
 for spam in [false,true]:
  g.activate(P+"sing")
  for i in 324:
   if spam and i%15==0:g.activate(P+"beat")
   f.tick(g,1./60.)
  check(not f.singing and f.hits.is_empty() and not f.Learn.has(g.s,id),"no credit for silence or rapid taps")
  check(f.Daily.points(g.s,"music")==skill and r.best==6,"no music points for rapid taps")
 if not await taps([P+"back",P+"garden"]):return false
 if not await follow_route("garden"):return false
 if not check(dog.walk==1 and dog.meters==50 and dog.bond==9,"walk fifty metres in the street"):return false
 var meals=g.s.meals
 for i in 3:
  if not await taps([P+"bed:"+str(i),P+"seed:"+str(i),P+"water"]):return false
  before=g.s.duplicate(true)
  for op in ["water","pick","seed:2"]:g.activate(P+op)
  check(g.s==before,"no overwriting or same-day harvest")
 if not check(g.sim.sleep_at(3),"sleep to grow vegetables"):return false
 await photo("garden")
 for day in 3:
  if not await taps([P+"bed:"+str(day),P+"pick"]):return false
  check(r.harvests==day+1 and not r.plots.has(str(day)),"harvest")
  for n in range(day+1,3):
   if not await taps([P+"bed:"+str(n),P+"water"]):return false
  if day<2:check(g.sim.sleep_at(3),"sleep again")
 check(g.s.meals==meals+6 and r.plots.is_empty(),"all crops become usable meals")
 if not await tap(P+"back"):return false
 for n in 30:g._process(.04)
 check(is_instance_valid(f.walk.pup) and f.walk.pup.visible,"visible walking dog")
 await photo("walk")
 if not await visit("fish") or not await follow_route("fish"):return false
 if not await tap(P+"cast"):return false
 if not await tap(P+"pull"):return false
 check(r.casts==1 and not r.has("landed"),"early reel")
 if not await tap(P+"cast"):return false
 f.tick(g,5.)
 check(r.casts==2 and not r.has("landed"),"fish escaped")
 if not await tap(P+"cast"):return false
 f.tick(g,f.bite)
 await photo("bite")
 if not await tap(P+"pull"):return false
 check(r.landed==1 and r.casts==3 and r.fish.has("3") and g.s.meals==meals+7,"timed catch and ingredients")
 await photo("fishing")
 before=g.s.duplicate(true)
 g.activate(P+"pull")
 check(g.s==before and g.sim.valid(g.s),"single settlement")
 var reload=Life.new(true,slot,true)
 check(reload.source=="primary" and reload.valid(reload.s) and f.read(reload.s).get("landed")==1,"restore hobbies")
 for patch in [{"plots":{"0":{"day":1}}},{"fish":{"0":180}},{"best":7},{"dog":{"id":2}},{"casts":0},{"rounds":-1}]:
  var damaged=g.s.duplicate(true)
  damaged.extensions.pastimes.merge(patch,true)
  check(not reload.valid(damaged),"reject malformed records")
 g.s.time=1435.
 g.activate(P+"cast")
 check(not f.fishing,"no game over midnight")
 if not await tap(P+"back"):return false
 g.s.rent=g.s.day
 c.enter_home(g)
 await frame()
 check(f.walk.pup.visible and f.walk.pup.get_parent()==c.home.stage and c.home.nav.allowed(f.walk.pos),"puppy comes home")
 await photo("home")
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
 launch()
 g.s.pace=false
 f=g.venues.pastimes
 c=g.venues.coast
 await frame()
 check(await play(),"four pastimes")
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Pastimes: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
