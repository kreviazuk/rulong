extends "res://tools/visit_test.gd"

const Book=preload("res://scripts/features/picnic_book.gd")
const T="screen/daily/"
const P="screen/picnic/"
const SHOTS="res://output/picnic/"
const LILY=20
var f
var c

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SHOTS+label+".png")==OK,"photo "+label)

func actions(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func start_game():
 launch()
 g.s.pace=false
 f=g.venues.picnic
 c=g.venues.coast
 await frame()

func restart():
 check(g.sim.valid(g.s),"valid before restart")
 f=null
 c=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 await start_game()
 check(g.sim.source=="primary","loaded primary slot")

func tomorrow():
 check(g.sim.sleep_at(3),"night at the inn")
 g.venues.emit_event(g,"day_started",{"day":g.s.day})

func rsvp():
 g.s.extensions.seasons.seed=6
 var pick=Book.Events.today(g.s)
 if not check(pick==[4,LILY],"Lily invites Alex on opening day"):return false
 var cash=g.s.cash
 var now=g.s.time
 g.activate(H+"picnic")
 g.activate(P+"yes")
 if not check(g.page==c.PAGE and not g.s.extensions.has("picnic"),"no shortcut from the street"):return false
 if not await actions([H+"menu",H+"daily",T+"event"]):return false
 await photo("invite")
 if not check(f.mode=="open" and not f.translated,"English invitation first"):return false
 if not await actions([P+"listen",P+"translate",P+"yes"]):return false
 g.activate(P+"blow:1")
 if not await tap(P+"go"):return false
 check(f.message!="" and g.page==f.PAGE and not is_instance_valid(f.stage.viewport),"must choose a gift")
 if not await actions([P+"gift:0",P+"gift:2",P+"change",P+"tomorrow",P+"gift:1"]):return false
 await photo("tomorrow")
 var p=Book.current(g.s)
 check(p.day==2 and p.gift==1 and p.who==LILY and g.s.cash==cash and g.s.time==now,"change date and gifts for free")
 g.activate(P+"go")
 check(g.page==f.PAGE and c.guide.destination<0,"tomorrow stays locked")
 if not await actions(["back","back"]):return false
 await restart()
 if not check(Book.current(g.s)==p and g.sim.greet(LILY)==0,"restart remembers tomorrow"):return false
 tomorrow()
 if not await actions([H+"menu",H+"daily"]):return false
 await photo("daily")
 if not await actions([T+"event",T+"no",T+"back",T+"picnic"]):return false
 if not check(Book.Daily.read(g.s).letter==5 and Book.current(g.s)==p and f.line(g,p)==f.TODAY,"new letter and postponed party are independent"):return false
 if not await actions([P+"change","back",P+"translate"]):return false
 await photo("gift")
 var point=c.point
 if not await tap(P+"go"):return false
 if not check(g.page==c.PAGE and c.guide.destination==c.guide.PARK and c.point==point,"walk to the real park"):return false
 g.activate(H+"picnic")
 if not check(g.page==c.PAGE,"cannot join while walking"):return false
 for i in 2200:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 16:g._process(.05)
 await frame()
 await photo("park")
 return check(c.guide.destination<0 and c.point.distance_to(c.guide.goal(c.stage.district,c.guide.PARK))<.28 and c.primary(g)=="picnic" and g.hitboxes.size()==2,"one nearby park action")

func party():
 if not await actions([H+"picnic",P+"garden"]):return false
 check(g.venues.pastimes.mode=="garden","garden still reachable")
 g.back()
 if not await actions([H+"picnic",P+"go"]):return false
 if not check(f.mode=="party" and is_instance_valid(f.stage.viewport),"3D picnic at the park"):return false
 await photo("party")
 var before=g.s.duplicate(true)
 var blows=f.order.map(func(i):return P+"blow:"+str(i))
 await frame()
 for box in g.hitboxes:
  if box[1] in blows:
   check(box[0].size.x>=44 and box[0].size.y>=44,"finger-sized candle")
   for other in g.hitboxes:
    if other!=box:check(not other[0].intersects(box[0]),"separate touch targets")
 if not await actions([P+"listen",blows[1]]):return false
 if not check(f.message!="" and f.step==0 and g.s==before,"wrong color costs nothing"):return false
 if not await actions([blows[0],blows[1]]):return false
 g.activate(blows[1])
 if not check(f.step==2 and g.s==before,"no credit before the last flame"):return false
 g.back()
 await frame()
 if not check(f.stage.viewport==null and c.primary(g)=="picnic" and g.s==before,"leave without spending"):return false
 if not await actions([H+"picnic",P+"go",P+"translate",blows[0]]):return false
 await photo("candle")
 if not await actions([blows[1],blows[2]]):return false
 if not check(f.mode=="done" and Book.memory(g.s,LILY)==1,"host remembers the sunflower"):return false
 check(g.s.cash==before.cash-5 and g.s.time==before.time+45 and g.sim.greet(LILY)==2,"charged exactly once")
 for i in 11:g._process(.046)
 await photo("wish")
 var paid=g.s.duplicate(true)
 g.activate(blows[2])
 if not await tap(P+"back"):return false
 if not check(g.page==c.PAGE and c.primary(g)=="pastime" and g.s==paid,"restore garden and ignore double tap"):return false
 await restart()
 if not await actions([H+"menu",H+"daily",T+"picnic"]):return false
 if not check(f.mode=="done" and Book.current(g.s).state=="done" and Book.Daily.read(g.s).letter==5,"saved group photo alongside ordinary reply"):return false
 g.activate(blows[2])
 check(g.s.cash==paid.cash and g.s.time==paid.time and g.sim.greet(LILY)==2,"viewing the photo is free")
 return await actions(["back","back"])

func thanks():
 # Put Alex beside the real street actor for the first conversation after reload.
 var path=c.neighbors.paths[LILY]
 c.point=path.pos-Vector2(sin(path.facing),cos(path.facing))*1.88
 c.heading=path.facing+PI
 c.stage.update(0.,c.point,c.heading,false,true)
 c.neighbors.update(g,c,0.)
 if not await tap(H+"neighbor:20"):return false
 var neighbors=g.venues.people.neighbors
 if not check(neighbors.memory_kind(g,LILY)=="picnic" and neighbors.prompt(g)[0].contains("sunflower"),"Lily remembers the actual gift on the street"):return false
 await photo("thanks")
 g.back()
 await frame()
 check(not Book.recalled(g.s,LILY),"previewing the profile keeps the memory")
 if not await actions([H+"neighbor:20","screen/neighbors/go"]):return false
 g.time+=.3
 if not await tap("screen/neighbors/choose:0"):return false
 g.back()
 g.back()
 return check(Book.recalled(g.s,LILY) and not neighbors.has_memory(g,LILY),"first completed conversation consumes thanks")

func decline():
 tomorrow()
 check(Book.current(g.s).is_empty(),"postponed party ends after its date")
 for seed_value in range(1,200):
  g.s.extensions.seasons.seed=seed_value
  if Book.Events.today(g.s)[0]==4:break
 var cash=g.s.cash
 var now=g.s.time
 if not await actions([H+"menu",H+"daily",T+"event",P+"no"]):return false
 await photo("decline")
 g.activate(P+"yes")
 if not await actions(["back",T+"event"]):return false
 check(f.mode=="declined" and g.s.time==now and g.s.cash==cash and Book.memory(g.s,LILY)==1,"no charge, no reopening or lost memory")
 if not await actions(["back","back"]):return false
 await restart()
 return check(Book.current(g.s).state=="declined" and Book.recalled(g.s,LILY) and g.sim.valid(g.s),"decline and conversation survive reload")

func from_home():
 tomorrow()
 g.sign_lease()
 for seed_value in range(1,200):
  g.s.extensions.seasons.seed=seed_value
  if Book.Events.today(g.s)[0]==4:break
 if not await actions([H+"menu",H+"lodging",H+"home",H+"daily",T+"event",P+"yes",P+"gift:0"]):return false
 var start=c.point
 if not check(c.mode=="home" and c.stage==null,"book from apartment"):return false
 if not await actions(["back","back",H+"daily",T+"event",P+"go"]):return false
 if not check(c.mode=="walk" and c.point==start and c.guide.destination==c.guide.PARK and c.home.stage==null,"leave home for today's picnic without teleport"):return false
 # Render the rebuilt street and let the retired apartment viewport drain.
 for i in 3:await frame()
 return check(c.point!=start and c.guide.destination==c.guide.PARK,"walking after the apartment closes")

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 await start_game()
 if check(await rsvp(),"RSVP and route") and check(await party(),"picnic"):
  if check(await thanks(),"remember gift") and check(await decline(),"decline"):
   check(await from_home(),"walk from apartment")
 f.stage.release()
 f=null
 c=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast birthday picnic: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
