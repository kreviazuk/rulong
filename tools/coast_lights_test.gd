extends "res://tools/visit_test.gd"
# --headless -s tools/coast_lights_test.gd -- --smoke --coast
const C="screen/lights/"
const F="screen/festival/"
const T="screen/daily/"
var shots="res://output/lights/"
var host

func capture(label):
 await frame()
 if not visual:return
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(shots+label+".png")==OK,"screenshot "+label)

func click(x,y):
 var p=host.origin(g)+Vector2(x,50+y)
 touch_at(p,true)
 touch_at(p,false)

func advance(n):
 for i in n:g._process(1./30.)

func exercise():
 launch()
 var c=g.venues.coast
 var pos=c.point
 host=g.venues.lights
 await frame()
 if not await tap(H+"menu") or not await tap(H+"daily"):return false
 await capture("daily")
 if not await tap(T+"lights"):return false
 await capture("directory")
 if not check(host.opened and c.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"suspend street"):return false
 for key in host.Book.MODULES:
  if not await tap(C+key):return false
  if not check(host.desk.key==key,"open "+key):return false
  await capture(key)
  var d=host.desk.data
  match key:
   "residents":
    click(82,38)
    await capture("bulletin")
    check(host.desk.game.logs and d.people.size()==19,"street bulletin")
   "planner":
    click(75,39)
    click(68,100)
    click(232,158)
    click(553,273)
    await capture("traits")
    click(78,41)
    g.s.meals=1
    click(70,260)
    click(425,329)
    click(785,401)
    advance(59)
    check(d.queue.size()==1 and d.traits.size()==3,"complete one action")
    host.suspend()
    advance(80)
    check(d.queue.size()==1,"stop when out of focus")
    await capture("queue")
   "clubs":
    click(263,35)
    for i in 3:click(61+i*91,134)
    await capture("party")
    click(724,375)
    click(416,37)
    click(432,367)
    check(d.party==g.s.day and d.story==g.s.day,"gathering and story")
    click(89,37)
    click(585,386)
    var f=g.venues.festival
    if not check(g.page==f.PAGE and f.id=="mini" and f.source=="club","direct play"):return false
    click(854,398)
    advance(120)
    var a=f.stage.game
    for n in 1250:
     if f.stage.done:break
     var boost=not a.warning and a.energy>.1
     if boost!=a.boost:touch_at(f.origin(g)+Vector2(844,410),boost)
     advance(1)
    touch_at(f.origin(g)+Vector2(844,410),false)
    if not check(f.stage.done,"real club round") or not await tap(F+"lobby"):return false
    if not check(host.desk.key=="clubs" and g.page==host.PAGE,"back to club"):return false
    var cash=g.s.cash
    click(808,383)
    click(808,383)
    check(g.s.cash==cash+18 and d.wins.get("mini")==1,"one prize only")
    for id in range(1,10):
     click(110+216*(id%2),111+70*(id/2))
     click(580,387)
     if not check(f.id==host.desk.game.KEYS[id],"play "+str(id)):return false
     if not await tap(F+"pause") or not await tap(F+"lobby"):return false
   "build":
    var scene=host.desk.game.stage
    if not check(scene and is_instance_valid(scene.viewport),"build preview attached"):return false
    for i in 54:
     var point=scene.FIELD.position+scene.project(i)
     check(point.distance_to(host.desk.game.Art.pos(i))<1.,"floor matches touch cell "+str(i))
    click(872,414)
    click(630,305)
    if not check(d.get("owned",false),"buy villa"):return false
    click(780,402)
    click(423,206)
    advance(50)
    await capture("villa")
   "family":
    click(727,196)
    click(111,97)
    click(241,78)
    await capture("evening")
    click(371,97)
   "kids":
    check(host.desk.game.playroom.host==g,"family classroom attached")
    click(230,385)
    click(727,190)
    if host.desk.game.lesson>=0:
     for i in 2:click(690,220+70*host.desk.game.pieces.find(i))
     await capture("school")
   "business":
    check(host.desk.game.stage.host==g,"side job attached")
    click(242,37)
    click(104,150)
    click(745,371)
    click(887,214)
    click(355,162)
    await capture("cafe")
    check(d.stores.size()==1,"open shop")
   "town":
    check(host.desk.game.arena.host==g,"festival attached")
    click(816,372)
    click(825,302)
    click(260,39)
    click(814,353)
    await capture("settlers")
    click(415,35)
    click(818,356)
    advance(13)
    await capture("spring")
  if not check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid after "+key):return false
  if not await tap(C+"back"):return false
 if not await tap(C+"back") or not await tap("back"):return false
 if not check(g.page==c.PAGE and c.mode=="walk" and pos==c.point and c.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street restored"):return false
 g.sim.sleep_at(4)
 var saved=JSON.parse_string(JSON.stringify(g.s.extensions.lights))
 host=null
 await unload()
 launch()
 await frame()
 host=g.venues.lights
 if not check(g.sim.source=="primary" and g.s.extensions.get("lights")==saved,"reload all chapters"):return false
 g.sign_lease()
 for op in ["menu","lodging","home","daily"]:
  if not await tap(H+op):return false
 if not await tap(T+"lights"):return false
 for key in host.Book.MODULES:
  if not await tap(C+key):return false
  await frame()
  if key=="residents":
   click(70,40)
   await capture("news")
  if key=="clubs":
   click(579,386)
   if not await tap(F+"pause") or not await tap(F+"lobby"):return false
   click(455,43)
   await capture("story")
  if not await tap(C+"back"):return false
 if not await tap(C+"back") or not await tap("back"):return false
 c=g.venues.coast
 return check(c.mode=="home" and c.home.mode=="roam" and c.home.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS and g.sim.valid(g.s),"return to apartment")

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
 if "--tablet" in flags:shots="res://output/lights_tablet/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
 check(await exercise(),"eight chapters")
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast lights: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
