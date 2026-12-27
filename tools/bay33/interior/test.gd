extends "res://tools/bay33/interior/play.gd"

const Transactions=preload("res://tools/bay33/interior/transactions.gd")
const PHOTOS="res://docs/screenshots/bay33/interior/"
var visual=false
var captures=0
var street_pose
var before_views

func views():
 return g.find_children("*","SubViewport",true,false).size()

func usage(label):
 print("INTERIOR_NODES ",label," nodes=",get_node_count()," viewports=",views(),
  " interior=",g.find_children("InteriorView","SubViewport",true,false).size())

func photo(label):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 if not check(image!=null and image.get_size()==root.size,"native screenshot "+label):return
 var path=PHOTOS+"%dx%d_%s.jpg"%[image.get_width(),image.get_height(),label]
 check(image.save_jpg(path,.95)==OK,"saved "+path)
 captures+=1
 var vp=m.stage.viewport
 print("INTERIOR_VIEW ",label," quality=",m.quality," pixels=",vp.size,
  " visible_calls=",vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " shadow_calls=",vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " primitives=",vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
  " frame_calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func open_activity(quality):
 coast.quality=quality
 await frame()
 before_views=views()
 usage("room")
 if not await enter():return false
 usage("mounted")
 check(views()==before_views+1 and m.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"one active interior viewport")
 check(coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street paused")
 check(host.trail.back().game.stage.viewport.render_target_update_mode!=SubViewport.UPDATE_ALWAYS,"previous room paused")
 check(m.stage.sun.shadow_enabled==(quality>0),"quality profile")
 var pixels=Vector2(m.stage.viewport.size)
 check(absf(pixels.aspect()-m.field.size.aspect())<.008,"correct field aspect ratio")
 for i in Plan.SIZE:
  check(m.stage.pick(m.stage.project(i))==i,"project and pick cell "+str(i))
 for id in m.hot:
  check(Rect2(Vector2.ZERO,g.view).encloses(m.hot[id]),"button fits "+str(id))
 return true

func released(source):
 await frame()
 await frame()
 usage("released")
 check(views()==before_views and not is_instance_valid(m.stage.viewport),"private viewport released")
 check(street_pose==[coast.point,coast.heading],"street position and heading preserved")
 m.release()
 return check(host.desk.key==source and g.page==host.PAGE,"return to "+source)

func preview():
 # Pick Garden Villa in the real builder. Preview edits stay off the deed.
 var origin=host.origin(g)+Vector2(0,50)
 click(origin+Vector2(245,28))
 var before=g.s.duplicate(true)
 if not await open_activity(0):return false
 check(not m.draft.owned and m.draft.plan==Plan.create(1),"selected unowned lot")
 await photo("preview_low_en")
 if not await buttons(["swatches","walls:1"]):return false
 check(m.draft.dirty and not m.command(host.desk,"commit") and m.issue=="preview","cannot buy from preview")
 check(host.desk.writes==0 and g.s==before,"no preview writes")
 g.back()
 if not check(m.prompt,"Back requests confirmation"):return false
 if not await buttons(["cancel","exit","discard"]):return false
 if not await released("build"):return false
 check(g.s==before and host.desk.game.site==1,"discard entire unpurchased draft")
 click(origin+Vector2(34,28))
 click(origin+Vector2(872,30))
 click(origin+Vector2(630,305))
 return check(host.desk.data.get("owned",false) and g.s.cash==before.cash-Plan.SITES[0][1],"buy original beach lot once")

func old_house():
 var l=g.s.extensions.lights
 l.hearth=Draft.H.initial(g.s)
 l.hearth.speed=0
 l.hearth.quality["55"]=2
 l.hearth.turns["55"]=2
 l.build.cells[55][1]=29
 l.build.wear[2]=1
 l.build.cells[47][1]=8
 g.s.extensions.home_layout={"items":Life.Furnish.DEFAULT.duplicate(true)}
 g.s.extensions.apartment={"floor":1,"wall":2}
 for k in ["build","hearth"]:l[k]=JSON.parse_string(JSON.stringify(l[k]))
 host.desk.data=l.build
 host.desk.game.start(host.desk)
 return check(g.sim.valid(g.s),"old home, apartment and yard valid")

func keyboard(key):
 var event=InputEventKey.new()
 event.keycode=key
 event.pressed=true
 g._input(event)
 event.pressed=false
 g._input(event)

func mouse(at,kind):
 var event
 if kind=="move":
  event=InputEventMouseMotion.new()
  event.button_mask=MOUSE_BUTTON_MASK_LEFT
 else:
  event=InputEventMouseButton.new()
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=kind=="down"
 event.position=at
 g._input(event)

func shelf():
 if not await open_activity(0):return false
 var before=g.s.duplicate(true)
 var start=m.hot["item:2"].get_center()
 var target=m.stage.project(23)
 mouse(start,"down")
 mouse(start.lerp(target,.55),"move")
 mouse(target,"move")
 check(m.hover==23 and m.item==2 and m.issue=="" and not m.draft.dirty,"mouse previews a sofa straight from the shelf")
 mouse(target,"up")
 if not check(m.source==23 and m.draft.plan.cells[23][1]==2 and m.draft.cost==Draft.price(2),"release into a legal cell"):return false
 keyboard(KEY_R)
 keyboard(KEY_2)
 await frame()
 target=m.stage.project(23)
 mouse(target,"down")
 mouse(target,"up")
 var d=m.draft
 if not check(m.level==1 and d.plan.cells[23][1]==0 and d.plan.cells[77][1]==2 and d.home.turns.get("77")==1,"carry rotated sofa upstairs"):return false
 check(d.cost==Draft.price(2) and g.s==before,"moving between floors does not buy a second piece")
 keyboard(KEY_Z)
 check(d.plan.cells[23][1]==2 and d.plan.cells[77][1]==0 and d.home.turns.get("23")==1 and d.can_redo(),"undo cross-floor move")
 if not await buttons(["exit","discard"]) or not await released("build"):return false
 return check(g.s==before,"discard leaves original home, apartment and funds unchanged")

func move_lamp(quality,src,dst):
 var cash=g.s.cash
 var time=g.s.time
 var h=host.desk
 if not await tap("level:2") or not await drag(src,dst):return false
 if not check(m.quality==quality and m.draft.dirty and m.draft.cost==0,"free basement layout at quality "+str(quality)):return false
 keyboard(KEY_1)
 if not await tap("commit"):return false
 var cells=g.s.extensions.lights.build.cells
 if not check(m.mode=="walk" and h.writes==1 and cells[108+src][1]==0 and cells[108+dst][1]==8,"move persisted at quality "+str(quality)):return false
 # The next frame puts Courtyard in the old confirmation slot.
 if not await tap("yard"):return false
 advance(12)
 return check(host.desk==h and g.s.cash==cash and g.s.time==time and h.writes==1 and m.destination=="","no charge or unintended exit on double tap")

func interruptions():
 var old=g.s.duplicate(true)
 keyboard(KEY_3)
 check(m.level==2 and not m.draft.dirty,"keyboard basement")
 keyboard(KEY_1)
 check(m.level==0,"keyboard ground floor")
 var shelf_pos=m.hot["item:2"].get_center()
 mouse(shelf_pos,"down")
 mouse(shelf_pos,"up")
 check(m.item==2,"mouse picks sofa")
 keyboard(KEY_ESCAPE)
 check(m.item==0 and host.desk.key=="interior","Escape deselects first")
 var p=m.stage.project(6)
 var q=m.stage.project(23)
 touch(p,"down",41)
 touch(q,"move",41)
 touch(q,"down",42)
 touch(q,"up",42)
 check(host.finger==41 and g.tap_id==-1,"second finger cannot release a piece")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var time=m.elapsed
 for i in 6:host.desk.step(.05)
 check(m.paused and m.elapsed==time and host.finger==-1 and m.hover==-1,"background cancels drag and freezes clock")
 check(m.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden rendering disabled")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 m.resume()
 touch(q,"up",41)
 check(not m.draft.dirty and g.s==old,"no drop after resume")
 if not await drag(6,23,true):return false
 check(not m.draft.dirty and host.finger<0,"cancelled drag")
 if not await drag(6,15):return false
 check(not m.draft.dirty and m.issue=="path","red conflict prevents blocked route")
 await photo("blocked_en")
 # Change graphics quality while the tool is open. Keep the same layout.
 for quality in [0,1,2]:
  coast.quality=quality
  await frame()
  check(m.quality==quality and m.stage.sun.shadow_enabled==(quality>0) and views()==before_views+1,"in-place quality "+str(quality))
 return check(m.draft.plan==old.extensions.lights.build and g.s==old,"interruptions preserve all data")

func decorate():
 if not await open_activity(2):return false
 var old=g.s.duplicate(true)
 if not await interruptions():return false
 if not await tap("language"):return false
 check(g.language.chinese and g.language.path=="","Chinese, in memory")
 if not await renovate():return false
 check(m.draft.cost==Draft.price(29)+Draft.price(27)+Draft.price(8)+14,"only new bedroom set and finishes billed")
 var bed=m.stage.pieces[23]
 var lamp=m.stage.pieces[14]
 var wardrobe=m.stage.pieces[25]
 var cover=bed.global_transform*bed.get_aabb()
 check(not cover.intersects(lamp.global_transform*lamp.get_aabb()) and not cover.intersects(wardrobe.global_transform*wardrobe.get_aabb()),"bed clear of lamp and wardrobe")
 check(m.selected==25 and wardrobe.get_child_count()==2 and absf(wardrobe.get_child(0).rotation.y)>.85,"wardrobe doors open")
 await photo("bedroom_zh")
 if not await buttons(["level:0","room:3","swatches"]):return false
 await photo("kitchen_zh")
 var h=host.desk
 var pay=m.hot.commit.get_center()
 touch(pay,"down")
 touch(pay,"cancel")
 check(h.writes==0 and g.s==old,"cancel payment")
 h.fail_save=true
 if not await tap("commit"):return false
 check(m.issue=="save" and h.writes==0 and g.s==old and m.draft.dirty,"restore full snapshot on save failure")
 h.fail_save=false
 if not await confirm():return false
 var saved=JSON.parse_string(h.saved_json)
 if not await leave("build") or not await released("build"):return false
 var l=g.s.extensions.lights
 check(l.build.cells[55][1]==29 and l.hearth.quality["55"]==2 and l.hearth.turns["55"]==2 and l.build.wear[2]==1,"legacy fittings")
 check(l.build.cells.slice(36,54)==old.extensions.lights.build.cells.slice(36,54) and l.hearth.theme==old.extensions.lights.hearth.theme,"yard and palette independent")
 check(g.s.extensions.home_layout==old.extensions.home_layout and g.s.extensions.apartment==old.extensions.apartment,"apartment independent")
 # Simulate a cold reload of the touched records with real JSON numbers.
 for key in ["build","hearth",Draft.KEY]:l[key]=saved.extensions.lights[key]
 host.desk.data=l.build
 host.desk.game.start(host.desk)
 return check(TempDesk.valid(g.sim,g.s) and l.build.cells[23][1]==3 and l.build.cells[6][1]==0 and l[Draft.KEY].walls[0]==2,"confirmed JSON plan")

func action(who,cell,op,pose,label):
 var h=host.desk
 if not await tap("actor:"+who) or not await tap("view"):return false
 advance(28)
 var old=g.s.duplicate(true)
 click(m.stage.project(cell))
 if not check(m.actor==who and m.selected==cell,"route "+who+" to "+str(cell)):return false
 if not await tap("view"):return false
 for i in 200:
  if not m.busy():break
  advance(1)
 if not check(m.arrived==cell and g.s==old,"arrive for free"):return false
 var writes=h.writes
 var lights=g.s.extensions.lights
 var previous=lights.hearth
 lights.hearth={}
 if not await tap("use"):return false
 advance(4)
 check(m.issue=="stale" and h.writes==writes and lights.hearth.is_empty(),"reject stale family snapshot")
 lights.hearth=previous
 h.fail_save=true
 if not await tap("use"):return false
 advance(4)
 check(m.issue=="save" and h.writes==writes and g.s==old and not m.busy(),"failed "+op+" changes no time, food or progress")
 h.fail_save=false
 if not await tap("use"):return false
 advance(20)
 var found=false
 for p in m.people:
  if p.key==who and p.pose==pose and p.target==cell:found=true
 if not check(found and m.receipt==op and h.writes==writes+1 and g.s.time>old.time,"household action "+op+" / "+m.issue):return false
 var paid=g.s.duplicate(true)
 check(not m.command(h,"use") and g.s==paid,"no double use")
 await photo(label)
 advance(100)
 return check(not m.busy() and g.s==paid and TempDesk.valid(g.sim,g.s),"finish once "+op)

func revisit():
 if not await toolbar("hearth"):return false
 var parent=host.desk
 if not await open_activity(1):return false
 check(parent.game.suspended and parent.game.world.plan.cells[23][1]==3,"Home Life sees moved stove")
 check(m.draft.finish.floors[0]==1 and not m.draft.dirty and not m.draft.can_undo(),"no undo across visits")
 var before=g.s.duplicate(true)
 if not await buttons(["level:2","swatches","floors:2","exit","discard"]):return false
 if not await released("hearth"):return false
 check(g.s==before and not parent.game.suspended,"owned discard returns to Home Life unchanged")
 if not await open_activity(1):return false
 if not await move_lamp(1,22,35):return false
 advance(28)
 var lens=m.stage.camera.size
 check(m.follow and m.stage.following,"camera follows actor")
 if not await tap("view"):return false
 advance(28)
 check(not m.follow and not m.stage.following and m.stage.camera.size>lens,"entire floor")
 await photo("overview_zh")
 if not await tap("view"):return false
 advance(28)
 check(m.follow and m.stage.following and absf(m.stage.camera.size-lens)<.1,"follow again")
 if not await action("p20",5,"2","sit","family_zh"):return false
 if not await tap("language"):return false
 var meals=g.s.meals
 if not await action("me",23,"3","work","cooking_en"):return false
 check(g.s.meals==meals-1 and not g.language.chinese,"one meal and English restored")
 if not await tap("yard"):return false
 for i in 240:
  if host.desk.key!="interior":break
  advance(1)
 await frame()
 if not check(host.desk.key=="villa","walk out into real courtyard"):return false
 var yard=host.desk.game
 yard.pause(false)
 check(yard.nearby()=="home" and yard.spec.cells[47][1]==8,"door aligned, original planter")
 if not check(yard.hot.has("home"),"courtyard home action"):return false
 click(host.origin(g)+Vector2(0,50)+yard.hot.home.get_center())
 if not await released("hearth"):return false
 return check(not parent.game.suspended and parent.game.world.plan.cells[23][1]==3,"Home Life resumes with new stove")

func tour():
 if not await toolbar("build") or not await preview():return false
 if not old_house() or not await shelf():return false
 if not await open_activity(0) or not await move_lamp(0,35,22):return false
 if not await leave("build") or not await released("build"):return false
 if not await decorate():return false
 return await revisit()

func run():
 if not isolated():return
 visual="--visual" in args
 if visual and DisplayServer.get_name()=="headless":
  printerr("Use a graphics device with --visual")
  quit(2)
  return
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PHOTOS))
 Transactions.run(check)
 if not check(boot(true,true),"isolated household"):
  quit(1)
  return
 g.set_process(false)
 g.set_process_input(false)
 street_pose=[coast.point,coast.heading]
 if g.language.chinese:g.toggle_language()
 check(await tour(),"full interior tour")
 host.street(g)
 check(g.page==coast.PAGE and [coast.point,coast.heading]==street_pose and coast.stage.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED,"return to same street")
 check(TempDesk.valid(g.sim,JSON.parse_string(JSON.stringify(g.s))),"final whole-save round trip")
 await shutdown()
 print("Interior ",checks," checks, captures=",captures,", failures=",failures)
 quit(mini(1,failures))
