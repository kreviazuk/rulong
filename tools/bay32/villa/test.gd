extends "res://tools/bay32/villa/play.gd"

const Transactions=preload("res://tools/bay32/villa/transactions.gd")
const Paths=preload("res://scripts/features/bay32/villa/paths.gd")
const PHOTOS="res://docs/screenshots/bay32/villa/"
var failures=0
var checks=0
var visual=false
var v
var street_pose
var initial_views
var captures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func frame():
 # Desktop QA may be unfocused. Suspend assertions drive the Desk directly.
 if host.paused:host.resume_villa()
 g._process(1./30.)
 await process_frame
 RenderingServer.force_draw(false)
 if host.paused:host.resume_villa()

func steps(n):
 for i in n:host.tick(g,.05)

func snap(label):
 if not visual:return
 for i in 3:await frame()
 var img=root.get_texture().get_image()
 if not check(img!=null and img.get_size()==root.size,"native capture "+label):return
 var name=PHOTOS+"%dx%d_%s.jpg"%[img.get_width(),img.get_height(),label]
 check(img.save_jpg(name,.94)==OK,"save "+label)
 captures+=1
 var viewport=v.stage.viewport
 print("VILLA_VIEW ",label," quality=",coast.quality," pixels=",viewport.size," field=",v.field,
  " visible_calls=",viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " shadow_calls=",viewport.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " visible_primitives=",viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
  " frame_calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func touch(p,kind,id=1):
 var event
 if kind=="move":event=InputEventScreenDrag.new()
 else:
  event=InputEventScreenTouch.new()
  event.pressed=kind=="down"
  event.canceled=kind=="cancel"
 event.index=id
 event.position=p
 g._input(event)

func click(p):
 touch(p,"down")
 touch(p,"up")

func origin():return host.origin(g)+Vector2(0,50)

func toolbar(op):
 await frame()
 var id=host.C+op
 for box in g.hitboxes:
  if box[1]!=id:continue
  var p=box[0].get_center()
  if not check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"toolbar hit "+op):return false
  click(p)
  return true
 return check(false,"missing toolbar "+id+" on "+host.desk.key)

func tap(id):
 await frame()
 if not check(host.desk.key=="villa" and v.hot.has(id),"missing "+id+" on "+v.page+" "+str(v.hot.keys())):return false
 var rect=v.hot[id]
 if not check(v.field.encloses(rect) and rect.has_area(),"button fits "+id):return false
 click(origin()+rect.get_center())
 return true

func buttons(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func check_edges():
 var top=origin()+v.field.position
 var end=origin()+v.field.end
 var pixels=Vector2(v.stage.viewport.size)
 print("VILLA_FIELD window=",root.size," view=",g.view," field=",v.field," pixels=",pixels)
 check(top.is_equal_approx(Vector2(0,50)) and end.is_equal_approx(g.view),"field fills window below toolbar")
 check(v.field.size.is_equal_approx(Vector2(g.view.x,g.view.y-50)),"field follows aspect ratio")
 check(absf(pixels.aspect()-v.field.size.aspect())<.006,"render target preserves aspect")
 check(v.stick_center==Vector2(85,v.field.size.y-85),"stick follows lower edge")
 for edge in [Vector2(2,52),Vector2(g.view.x-2,52),Vector2(2,g.view.y-2),g.view-Vector2(2,2)]:
  touch(edge,"down",61)
  check(host.finger==61 and g.tap_id<0,"capture field corner "+str(edge))
  touch(g.view*.5,"down",62)
  touch(g.view*.5,"up",62)
  check(host.finger==61,"second pointer cannot release first")
  touch(edge,"cancel",61)
  check(host.finger<0 and v.pressed=="","release field corner")
 touch(Vector2(6,15),"down",63)
 check(host.finger<0 and g.tap_id==63,"toolbar remains outside courtyard")
 touch(Vector2(6,15),"cancel",63)

func enter(source,quality):
 await frame() # flush the last room's queued viewport before counting
 initial_views=g.find_children("*","SubViewport",true,false).size()
 coast.quality=quality
 if not check(host.desk.key==source,"from "+source):return false
 if not await toolbar("villa"):return false
 if not check(host.desk.key=="villa","enter from "+source):return false
 v=host.desk.game
 await frame()
 check_edges()
 check(v.stage.viewport.own_world_3d and v.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"active private viewport")
 check(v.spec.quality==quality and v.stage.sun.shadow_enabled==(quality>0),"graphics profile %d"%quality)
 check(not g.s.extensions.lights.has("villa") and not g.s.extensions.lights.has("bay32_villa"),"no unknown keys")
 return true

func leave(source,at_door=false):
 var viewport=v.stage.viewport
 if at_door:
  if not await tap("home"):return false
 elif not await toolbar("back"):return false
 await frame()
 await frame()
 check(not is_instance_valid(viewport) and g.find_children("*","SubViewport",true,false).size()==initial_views,"viewport released")
 check([coast.point,coast.heading]==street_pose,"street pose unchanged")
 v=null
 return check(host.desk.key==source and g.page==host.PAGE,"returned to "+source)

func go(id):
 if v.page!="":
  if not await tap("back"):return false
 if not await buttons(["tour","go_"+id]):return false
 var start=v.pos
 for i in 280:
  if v.pos.distance_to(Paths.STOPS[id])<.025:break
  steps(1)
  if not Paths.LIMITS.has_point(v.pos) or Paths.WATER.has_point(v.pos) or Paths.BED.has_point(v.pos):
   return check(false,"crossed an obstacle while walking to "+id)
 if not check(v.nearby()==id,"walk "+str(start)+" to "+id+" ended "+str(v.pos)+" near "+str(v.nearby())):return false
 return true

func paths():
 var graph=Paths.new()
 for mask in 4:
  graph.layout({"pool":bool(mask&1),"garden":bool(mask&2),"items":[17,18,21,24,8,17,18]})
  var points=Paths.STOPS.values()+[Vector2(-11.48,13.4),Vector2(11.48,13.4)]
  for a in points:
   for b in points:
    if a==b:continue
    var route=graph.path(a,b)
    var ok=not route.is_empty() and route.back()==b
    var prev=a
    for p in route:
     if not graph.free_at(p) or not graph.clear_line(prev,p):ok=false
     prev=p
    check(ok,"route %d %s -> %s"%[mask,a,b])
 check(not graph.free_at(Vector2(0,-.1)) and not graph.free_at(Vector2(0,14.1)),"facade and sea limits")
 check(graph.path(Paths.DOOR,Vector2(6,6)).is_empty() and not graph.free_at(Vector2(-7,6)),"no path inside facilities")

func run():
 if not isolated():return
 visual="--visual" in args
 if visual and DisplayServer.get_name()=="headless":
  printerr("Use a graphics device with --visual")
  quit(2)
  return
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PHOTOS))
 Transactions.run(check)
 Transactions.actions(check)
 Transactions.unavailable_slot(check)
 Transactions.disk(check)
 paths()
 if not check(boot(true,true),"isolated family life"):
  quit(1)
  return
 g.set_process(false)
 g.set_process_input(false)
 street_pose=[coast.point,coast.heading]
 var started_zh=g.language.chinese
 if started_zh:g.toggle_language()
 check(g.language.path=="" and not g.language.chinese,"isolated English preference")
 if await toolbar("build"):
  if check(host.desk.key=="build" and host.desk.data.is_empty(),"unowned build room"):
   check(await tour(),"walkthrough completed")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid whole save at exit")
 host.street(g)
 check(g.page==coast.PAGE and coast.mode=="walk" and [coast.point,coast.heading]==street_pose,"street returned")
 check(coast.stage.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED,"street resumed")
 if g.language.chinese!=started_zh:g.toggle_language()
 check(g.language.chinese==started_zh and g.language.path=="","session language restored")
 await shutdown()
 print("Villa ",checks," checks, captures=",captures,", failures=",failures)
 quit(mini(1,failures))

func preview():
 var before=g.s.duplicate(true)
 click(origin()+Vector2(245,28))
 check(host.desk.game.site==1 and host.desk.data.is_empty(),"select Garden Villa without buying")
 if not await enter("build",0):return false
 check(not v.spec.owned and v.stage.party.actors.has("p20"),"unowned family tour")
 check(v.spec.site==1 and not v.spec.pool and v.spec.cells==Plan.create(1).cells,"tour selected site without a pool")
 check(not v.walk_to(Vector2(16,12)) and not v.walk_to(Vector2.INF),"no travel outside terrace")
 check(not v.command(host.desk,"do_20") and not v.command(host.desk,"garage"),"recheck distance")
 if not await buttons(["tour","style","theme_2"]):return false
 check(v.selected_theme==2 and not v.command(host.desk,"apply"),"sample only")
 if not await tap("back"):return false
 if not await go("garden"):return false
 if not await tap("garden"):return false
 check(not v.command(host.desk,"do_sow") and g.s==before,"preview has no cost or progress")
 if not await go("home"):return false
 steps(20)
 await snap("low_en")
 if not await leave("build",true):return false
 check(g.s==before,"leaving preview is read-only")
 check(host.desk.game.site==1 and host.desk.game.plan==Plan.create(1),"same selection on return")
 click(origin()+Vector2(34,28))
 click(origin()+Vector2(872,414))
 click(origin()+Vector2(630,305))
 var plan=host.desk.data
 return check(plan.get("owned",false) and g.s.cash==before.cash-Plan.SITES[0][1],"real purchase once")

func pointer():
 var start=v.pos
 var stick=origin()+v.stick_center
 touch(stick,"down")
 touch(stick+Vector2(51,0),"move")
 steps(4)
 touch(stick+Vector2(20,20),"cancel")
 var moved=v.pos
 steps(4)
 check(moved.distance_to(start)>.4 and v.pos==moved and host.finger<0,"joystick drag and cancel")
 var yaw=v.stage.yaw
 touch(origin()+Vector2(540,230),"down")
 touch(origin()+Vector2(618,236),"move")
 touch(origin()+Vector2(618,236),"up")
 steps(15)
 check(v.stage.yaw!=yaw and v.pos==moved,"orbit without walking")
 var target=Vector2(0,3.3)
 var p=v.stage.project(target,.03)
 check(v.stage.ground(p).distance_to(target)<.02,"ray projection")
 click(origin()+p)
 steps(24)
 check(v.pos.distance_to(target)<.025,"walk by ground tap")
 touch(stick,"down")
 touch(stick+Vector2(41,0),"move")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var frozen=[v.elapsed,v.pos,g.s.time]
 for i in 5:host.desk.step(.05)
 check(v.paused and host.finger==-1 and frozen==[v.elapsed,v.pos,g.s.time],"pause and cancel gesture")
 check(v.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden view paused")
 host.resume_villa()
 steps(5)
 check(v.pos==frozen[1] and v.elapsed>frozen[0] and v.stick==Vector2.ZERO,"resume without sticky movement")
 if not await tap("view"):return false
 check(v.stage.close,"close camera")
 steps(30)
 await snap("windows_en")
 if not await tap("view"):return false
 return check(not v.stage.close,"wide camera")

func perform(op,label=""):
 var before=g.s.time
 if not await tap("do_"+op):return false
 if not check(v.motion==op and g.s.time>before,"action "+op+" / "+v.message):return false
 var after=g.s.duplicate(true)
 check(not v.command(host.desk,"do_"+op) and g.s==after,"animation cannot charge twice "+op)
 if op=="18":
  for i in 55:
   if v.route.is_empty():break
   steps(1)
   if Paths.BED.has_point(v.pos):return check(false,"tree approach crossed a garden bed")
  check(v.route.is_empty() and v.pos.distance_to(Vector2(-9.,4.04))<.03,"stand at fruit tree")
 steps(24)
 if op=="20":
  var player=v.stage.player
  check(Paths.WATER.has_point(Vector2(player.x,player.z)),"swimmer enters water")
  var progress=v.progress
  host.suspend()
  for i in 6:host.desk.step(.05)
  check(v.progress==progress and g.s==after,"suspend mid-swim")
  host.resume_villa()
 if label!="":await snap(label)
 steps(120 if op=="18" else 85)
 return check(v.motion=="" and g.s==after and g.sim.valid(g.s),"one settlement "+op)

func yard_day():
 if not await enter("build",2):return false
 check(v.spec.owned and v.spec.pool and v.spec.garden and v.spec.garage and v.spec.car,"original fixtures")
 check(v.spec.theme==3 and v.spec.cells[55][1]==29,"old upstairs renovation")
 await snap("day_en")
 if not await pointer():return false
 if not await go("garden"):return false
 if not await buttons(["garden","crop_0"]):return false
 if not await perform("sow"):return false
 if not await tap("garden"):return false
 if not await perform("water","watering"):return false
 check(v.spec.plants==2 and g.s.extensions.lights.hearth.water==g.s.day,"crop persisted")
 var meals=g.s.meals
 if not await tap("garden"):return false
 if not await perform("18","orchard"):return false
 var tree=g.s.extensions.lights.build
 check(tree.water==g.s.day and tree.harvest==0 and g.s.meals==meals,"water the tree separately")
 if not await tap("garden"):return false
 var watered=g.s.duplicate(true)
 check(not v.command(host.desk,"do_18") and g.s==watered,"no second watering today")
 if not await go("pool"):return false
 if not await tap("pool"):return false
 if not await perform("20","swim"):return false
 if not await buttons(["family","as_p20"]):return false
 check(v.actor=="p20","controlling existing spouse")
 if not await go("garage"):return false
 if not await tap("garage"):return false
 var old=g.s.duplicate(true)
 check(not v.command(host.desk,"do_23") and old==g.s,"closed garage")
 if not await tap("door"):return false
 steps(25)
 if not await perform("23","garage"):return false
 check(v.garage_open and g.s.extensions.lights.hearth.actors.has("p20"),"family garage access")
 if not await buttons(["family","as_me"]):return false
 return true

func style_and_decor():
 if not await toolbar("villa_language"):return false
 check(g.language.chinese and g.language.path=="" and host.yard_name(g)!="Courtyard","Chinese in memory")
 var old=g.s.duplicate(true)
 if not await buttons(["tour","style","theme_1"]):return false
 steps(35)
 await snap("style_zh")
 check(v.page=="style" and v.selected_theme==1 and v.panel.chinese,"sea salt palette preview")
 check(old==g.s,"palette preview is free")
 if not await tap("apply"):return false
 check(v.spec.theme==1 and g.s.cash==old.cash and g.s.extensions.lights.build.style==0,"palette changes, lot stays")
 if not await go("decor"):return false
 var cash=g.s.cash
 var item=v.Life.REQUESTS[v.request][1]
 if not await buttons(["decor","slot_2","item_"+str(item)]):return false
 steps(21)
 await snap("decor_zh")
 check(g.s.cash==cash and v.spec.items[2]==0 and is_instance_valid(v.stage.preview),"live furnishing preview")
 check(v.yard.check(g.s,47,item)=="","empty grass tile on a restored plan")
 var point=origin()+v.hot.place.get_center()
 touch(point,"down")
 touch(point,"cancel")
 check(g.s.cash==cash and v.spec.items[2]==0,"cancel never purchases")
 if not await tap("place"):return false
 if not check(v.spec.items[2]==item and g.s.cash==cash-v.yard.cost(item),"one material payment / "+v.message):return false
 if not await buttons(["decor","undo"]):return false
 check(v.spec.items[2]==0 and g.s.cash==cash,"single refund")
 if not await buttons(["decor","slot_2","item_8","place"]):return false
 check(v.spec.items[2]==8 and g.s.cash==cash-3,"saved floor lamp")
 var minutes=g.s.time
 if not await buttons(["tour","light","back","view"]):return false
 # Look seaward from beside the actual planter, then use Wide to reset.
 touch(origin()+Vector2(706,250),"down")
 touch(origin()+Vector2(346,202),"move")
 touch(origin()+Vector2(346,202),"up")
 steps(72)
 check(v.spec.night==1 and v.stage.camera.global_basis.z.z<-.8,"sunset facing the sea")
 await snap("sunset_zh")
 if not await tap("view"):return false
 if not await go("home"):return false
 v.command(host.desk,"light")
 steps(72)
 check(v.spec.night==2 and g.s.time==minutes,"lighting preview free")
 await snap("night_zh")
 return await leave("build",true)

func revisit():
 var old=g.s.extensions.lights
 check(old.hearth.turns["55"]==2 and old.hearth.quality["55"]==2 and old.build.wear[2]==1,"old fittings preserved")
 check(old.build.cells[47][1]==8 and old.hearth.theme==1 and old.hearth.plant>0,"room sees yard progress")
 check(host.desk.game.plan==old.build,"Build shares layout")
 if not check(g.sim.sleep_at(4),"sleep in purchased home"):return false
 old.hearth.speed=0
 if not await toolbar("hearth"):return false
 var room=host.desk.game
 if not await enter("hearth",1):return false
 check(room.suspended and v.spec.plants==3 and v.spec.items[2]==8 and v.spec.night==0,"next day, shared yard")
 if not await go("garden"):return false
 var meals=g.s.meals
 if not await tap("garden"):return false
 steps(26)
 await frame()
 await snap("harvest_zh")
 check(v.hot.has("do_pick") and v.hot.has("do_sell"),"ripe choices")
 if not await perform("pick"):return false
 check(g.s.meals==meals+4 and old.hearth.water==0 and old.hearth.plant==0,"harvest delivered once")
 check(old.build.water==g.s.day-1 and old.build.harvest<old.build.water,"fruit ripened overnight")
 if not await tap("garden"):return false
 if not await perform("18"):return false
 check(g.s.meals==meals+5 and old.build.harvest==old.build.water,"exactly one extra meal from fruit")
 if not await leave("hearth"):return false
 check(not room.suspended and room.world.plan.cells[47][1]==8,"Home Life resumed")
 g.back()
 if not check(host.desk.key=="build","preserve navigation stack"):return false
 for cell in old.build.cells:
  if int(cell[1]) in [20,23]:cell[1]=0
  if cell[0]==6:cell[0]=1
 if not await enter("build",0):return false
 var before=g.s.duplicate(true)
 for kind in ["pool","garage"]:
  check(not v.spec[kind] and not v.command(host.desk,"go_"+kind) and not v.command(host.desk,kind),"removed "+kind)
 check(g.s==before,"no unlocked equipment inserted")
 return await leave("build")

func tour():
 if not await preview():return false
 var old=g.s.extensions.lights
 old.hearth=Host.Book.Hearth.initial(g.s)
 old.hearth.theme=3
 old.hearth.turns["55"]=2
 old.hearth.quality["55"]=2
 old.build.cells[55][1]=29
 old.build.wear[2]=1
 for key in ["build","hearth"]:old[key]=JSON.parse_string(JSON.stringify(old[key]))
 host.desk.data=old.build
 host.desk.game.start(host.desk)
 check(g.sim.valid(g.s),"legacy JSON renovation")
 if not await yard_day():return false
 if not await style_and_decor():return false
 return await revisit()
