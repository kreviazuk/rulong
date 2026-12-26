extends "res://tools/visit_test.gd"
# --headless -s tools/coast_festival_test.gd -- --smoke --coast
const Catalog=preload("res://scripts/features/festival/catalog.gd")
const C="screen/festival/"
var f
var shots="res://output/festival/"

func capture(label):
 await frame()
 if not visual:return
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(shots+label+".png")==OK,"screenshot "+label)

func pointer(p,kind,index=3):
 var e
 if kind=="move":e=InputEventScreenDrag.new()
 else:
  e=InputEventScreenTouch.new()
  e.pressed=kind=="down"
  e.canceled=kind=="cancel"
 e.index=index
 e.position=f.origin(g)+Vector2(0,50)+p
 g._input(e)

func click(x,y):
 pointer(Vector2(x,y),"down")
 pointer(Vector2(x,y),"up")

func advance(n):
 for i in n:g._process(1./30.)

func example(id):
 var h=f.stage
 var a=h.game
 match id:
  "mini":
   click(854,398)
   advance(120)
   await capture("racing")
   for i in 1250:
    if h.done:break
    var boost=not a.warning and a.energy>.1
    if boost!=a.boost:pointer(Vector2(844,360),"down" if boost else "up")
    advance(1)
   pointer(Vector2(844,360),"up")
   if not check(h.done and a.cups==1,"first tournament trophy") or not await tap(C+"retry"):return false
  "kart":
   click(855,116)
   await capture("garage")
   click(820,64)
   click(500,385)
   advance(119)
   pointer(Vector2(520,250),"down")
   advance(3)
   await capture("island")
   pointer(Vector2(520,250),"up")
  "hide":
   click(660,395)
   advance(10)
   await capture("hiding")
  "gull":
   click(550,305)
   advance(49)
   await capture("chase")
  "cart":
   click(500,402)
   advance(68)
   await capture("downhill")
  "night":
   click(500,250)
   pointer(Vector2(420,205),"down")
   advance(8)
   await capture("fish")
   pointer(Vector2(420,205),"up")
  "ghost":
   click(480,410)
   await capture("attic")
  "golf":
   var p=Vector2(833,157)
   pointer(p,"down")
   await capture("aim")
   pointer(p,"cancel")
   pointer(p,"down")
   pointer(p,"up")
   advance(30)
  "tide":
   for j in 8:
    var spot=a.spots.filter(func(s):return s.id==j and not s.open)[0].pos
    click(spot.x,spot.y)
    if j==0:await capture("scoop")
    var limit=0
    while a.pointer()<.47 and limit<50:
     advance(1)
     limit+=1
    click(852,342)
    if j==6:
     click(855,58)
     click(866,300)
     var item=a.decor
     pointer(item,"down")
     pointer(Vector2(239,316),"move")
     pointer(Vector2(239,316),"up")
     check(h.data.x==239 and h.data.meals==1,"feed and drag ship")
     advance(78)
     await capture("tank")
     click(880,394)
   check(h.done and h.score>0 and a.discovered(h.data)==8,"finish real catches")
   await capture("score")
   var old=Catalog.read(g.s,id).duplicate(true)
   h.finish(0,"again")
   if not check(Catalog.read(g.s,id)==old and old.rounds==1 and old.best==h.score,"settled once"):return false
   if not await tap(C+"retry"):return false
   check(f.stage.game.turns==8 and f.stage.data.counts==old.data.counts,"fresh round keeps collection")
  "auction":
   click(148,163)
   await capture("inspect")
   for i in 26:
    if a.mode=="open":break
    var price=a.offer if a.lead<0 else a.offer+20
    if h.data.cash<price:break
    click(860,233)
    advance(30)
   if a.mode=="open":
    for p in a.BOXES:click(p.x,p.y)
    await capture("unpack")
    click(864,353)
    if not check(h.done and not h.data.has("lot"),"stock entire warehouse"):return false
    if not await tap(C+"retry"):return false
    click(847,105)
    await capture("shop")
    click(847,383)
   click(860,387)
   if not check(h.done,"earn auction tickets") or not await tap(C+"retry"):return false
 return true

func exercise():
 launch()
 g.s.pace=false
 f=g.venues.festival
 var coast=g.venues.coast
 var pos=coast.point
 var money=g.s.cash
 await frame()
 g.activate(H+"festival")
 if not check(g.page==coast.PAGE and coast.mode=="walk","only from menu"):return false
 if not await tap(H+"menu"):return false
 await capture("menu")
 if not await tap(H+"festival"):return false
 await capture("lobby")
 if not check(g.page==f.PAGE and g.hitboxes.size()==12 and coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"all ten tickets and frozen street"):return false
 var old_time=g.s.time
 g.activate(C+"play:invalid")
 if not check(f.id=="","reject unknown game"):return false
 for id in Catalog.GAMES:
  if id=="auction":seed(14)
  if not await tap(C+"play:"+id):return false
  check(f.id==id and not f.stage.done and f.stage.game!=null,id+" start")
  g.activate(C+"play:cart")
  check(f.id==id,id+" reject stale commands")
  await capture(id)
  if not await example(id):return false
  if not await tap(C+"pause"):return false
  var before=f.stage.time
  advance(15)
  check(f.paused and f.stage.time==before and g.s.time==old_time,id+" pause")
  if not await tap(C+"resume"):return false
  pointer(Vector2(567,335),"down")
  pointer(Vector2(410,80),"down",6)
  pointer(Vector2(410,80),"up",6)
  check(f.finger==3,id+" single gesture")
  pointer(Vector2(567,335),"cancel")
  check(f.finger==-1,id+" cancel touch")
  g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
  check(f.paused or f.stage.done,id+" background pause")
  if not await tap(C+"lobby"):return false
  check(g.sim.valid(g.s) and g.s.cash==money and not f.stage.game,id+" clear game instance")
 await capture("records")
 if not await tap(C+"cabinet") or not await tap(C+"tank"):return false
 click(858,396)
 if not check(f.id=="" and f.cabinet,"inspection returns to cabinet"):return false
 if not await tap(C+"back") or not check(not f.cabinet,"back to lobby"):return false
 g.back()
 await frame()
 if not check(g.page==coast.PAGE and coast.mode=="walk" and coast.point==pos and coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume same street"):return false
 var saved=g.s.extensions.festival.duplicate(true)
 g.sim.save()
 f=null
 await unload()
 launch()
 g.s.pace=false
 f=g.venues.festival
 await frame()
 if not check(g.sim.valid(g.s) and g.s.extensions.festival==JSON.parse_string(JSON.stringify(saved)) and g.sim.source=="primary" and g.s.cash==money,"reload whole collection"):return false
 if not await tap(H+"menu") or not await tap(H+"festival") or not await tap(C+"play:tide"):return false
 click(845,57)
 if not check(f.stage.game.mode=="tank" and f.stage.game.discovered(f.stage.data)==8,"revisit all eight creatures"):return false
 await capture("collection")
 g.back()
 if not check(f.paused,"Android back pauses"):return false
 g.back()
 if not check(not f.paused,"Android back resumes"):return false
 if not await tap(C+"pause") or not await tap(C+"lobby") or not await tap(C+"back"):return false
 await frame()
 if not check(g.page==g.venues.coast.PAGE and g.sim.valid(g.s),"leave festival"):return false
 return await connections()

func connections():
 g.sign_lease()
 for op in ["menu","lodging","home"]:
  if not await tap(H+op):return false
 await frame()
 var c=g.venues.coast
 var home=c.home
 var pos=home.stage.spots[0]
 if not await tap(H+"cabinet"):return false
 await capture("cabinet")
 if not check(f.cabinet and f.source=="home","apartment collection") or not await tap(C+"tank"):return false
 await capture("aquarium")
 var food=f.stage.data.food
 click(846,310)
 if not check(f.stage.data.food==food-1 and f.stage.data.meals==2,"feed from home"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 if not check(c.mode=="home" and home.mode=="roam" and home.stage.spots[0]==pos and home.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"return to same apartment"):return false
 if not await tap(H+"back"):return false
 await frame()
 c.guide.start(g,c,c.guide.BEACH)
 for n in 3500:
  if c.guide.destination<0:break
  g._process(.065)
 if not await tap(H+"pastime"):return false
 var p=g.venues.pastimes
 if not await tap(p.C+"cast"):return false
 g.activate(p.C+"tide")
 if not check(p.fishing and g.page==p.PAGE,"no collecting while fishing"):return false
 if not await tap(p.C+"pull"):return false
 await capture("beach")
 if not await tap(p.C+"tide"):return false
 if not check(f.source=="beach" and f.id=="tide" and f.stage.data.meals==2,"shared collection at low tide"):return false
 if not await tap(C+"pause") or not await tap(C+"lobby"):return false
 if not check(g.page==p.PAGE and p.mode=="fish","return to beach"):return false
 if not await tap(p.C+"back"):return false
 await frame()
 return check(g.page==c.PAGE and c.mode=="walk" and g.sim.valid(g.s),"leave beach")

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
 if "--tablet" in flags:shots="res://output/festival_tablet/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
 check(await exercise(),"open and play all ten")
 f=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast festival: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
