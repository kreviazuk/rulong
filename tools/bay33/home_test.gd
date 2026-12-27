extends "res://tools/bay33/kitchen/play.gd"

# Run the shipping scene and the actual Lights stack with a temporary disk
# slot. No preview host, manually patched registry or synthetic save writer.
const Draft=preload("res://scripts/features/bay33/interior/rules/draft.gd")
const MOVED=23

func run():
 expanded=true
 suite_name="Home integration"
 capture_dir="user://bay33/home/"
 await super.run()

func _capture(label):
 if not visual:return
 for i in 3:await _frame()
 var image=root.get_texture().get_image()
 if check(image!=null and image.save_jpg(output+label+".jpg",.94)==OK,"capture "+label):shots+=1

func _press_room(room,id):
 await _frame()
 if not check(lights.desk.game==room and room.hot.has(id),"room control "+id):return false
 var box=room.hot[id]
 if not check(box.has_area() and Rect2(Vector2.ZERO,g.view).encloses(box),"visible "+id):return false
 _tap(box.get_center())
 return true

func _exit_activity(view,previous):
 lights.tick(g,.04)
 await _frame()
 await _frame()
 return check(lights.desk==previous and not is_instance_valid(view) and lights.finger<0 and g.tap_id<0,"return to "+previous.key+" and release child")

func _persisted():
 var cold=g.Life.new(true,slot,true)
 if not check(cold.source=="primary" and cold.valid(cold.s),"read primary save"):return false
 var data=cold.s.extensions.lights
 if not check(data.has(Draft.KEY) and data.build.cells[MOVED][1]==3 and data.build.cells[STOVE][1]==0,"saved stove"):return false
 return check(data[Draft.KEY].walls[0]==2 and data[Draft.KEY].floors[0]==1 and cold.s.meals==g.s.meals and cold.s.cash==g.s.cash,"saved finishes, kitchen stock and cash")

func _renovate():
 await _capture("home-toolbar")
 if not await _navigate(lights.C+"interior"):return false
 if not check(lights.desk.key=="interior","room from Home Life"):return false
 var room=lights.desk.game
 var before=_json()
 if not await _press_room(room,"room:3"):return false
 for i in 32:lights.tick(g,.05)
 await _frame()
 var a=room.stage.project(STOVE)
 var b=room.stage.project(MOVED)
 if not check(room.field.has_point(a) and room.field.has_point(b),"projected stove drag"):return false
 _touch(a,true)
 _drag(a.lerp(b,.5))
 _drag(b)
 _touch(b,false)
 if not check(room.draft.plan.cells[MOVED][1]==3 and lights.finger<0,"stove moved"):return false
 for id in ["swatches","walls:2","floors:1","undo","redo"]:
  if not await _press_room(room,id):return false
 if not check(_json()==before and room.draft.cost==14,"preview has no side effects"):return false
 await _capture("room-before-payment")
 var bytes=FileAccess.get_file_as_bytes(slot)
 g.sim.path=slot+"/denied.json"
 var tapped=await _press_room(room,"commit")
 g.sim.path=slot
 if not tapped or not check(room.issue=="save" and not g.sim.saved and room.draft.dirty,"failed write is retryable"):return false
 if not check(_json()==before and FileAccess.get_file_as_bytes(slot)==bytes,"money, furniture and disk unchanged on failure"):return false
 if not await _press_room(room,"commit"):return false
 if not check(room.mode=="walk" and g.s.cash==before.cash-14,"one settlement / "+room.issue):return false
 if not _persisted() or not await _press_room(room,"exit"):return false
 if not await _exit_activity(room.stage.viewport,h):return false
 return check(home.stage.furniture.has(MOVED) and not home.stage.furniture.has(STOVE) and _counts()[1]==baseline[1],"live room synchronized")

func _welcome_guest():
 var visitors=g.venues.social33.visitors
 if not check(visitors.open(g,f,{"source":"family","story":"visit","id":GUEST}),"visitor arrival at the renovated house"):return false
 for id in ["accept","close"]:
  await _frame()
  if not check(visitors.targets.has(id),"visitor control "+id+" / "+visitors.error):return false
  _tap(visitors.targets[id].get_center())
 await _frame()
 if not check(not visitors.busy() and Visits.visitor(g.s)==GUEST,"guest stayed at the house"):return false
 return check(g.s.extensions.lights[visitors.Book.KEY].choice=="accept" and _persisted(),"visitor decision and house saved together")

func _builder():
 if not await _home_button("plan"):return false
 var builder=lights.desk
 await _capture("builder-toolbar")
 if not check(builder.key=="build","floor plan from Home Life"):return false
 if not await _navigate(lights.C+"interior"):return false
 if not check(lights.desk.key=="interior","room from floor plan"):return false
 var room=lights.desk.game
 if not check(room.draft.plan.cells[MOVED][1]==3 and room.draft.finish.walls[0]==2,"retained after dinner"):return false
 if not await _press_room(room,"exit") or not await _exit_activity(room.stage.viewport,builder):return false
 if not await _navigate(lights.C+"back"):return false
 return check(lights.desk==h and home.world.plan.cells[MOVED][1]==3,"return from floor plan")

func _trails():
 for op in ["back","explore","city","ranch"]:
  if not await _navigate(lights.C+op):return false
 var yard=lights.desk
 if not check(yard.key=="ranch" and yard.game.mode=="paddock","Pony Club"):return false
 await _frame()
 await _capture("paddock-toolbar")
 var before=_json()
 var counts=_counts()
 for i in 2:
  if not await _navigate(lights.C+"trails"):return false
  if not check(lights.desk.key=="trails","forest entrance"):return false
  var game=lights.desk.game
  for id in ["horse","practice","start","pause","exit"]:
   await _frame()
   var box=game.hud.rect(id)
   if not check(box.has_area(),"trail control "+id):return false
   _tap(box.get_center()+lights.origin(g))
   if id=="start":
    for j in 8:lights.tick(g,.05)
    if not check(game.phase=="ride","ride started"):return false
    if i==0:await _capture("horse-practice")
   if id=="pause" and not check(game.paused,"ride paused"):return false
  if not await _exit_activity(game.viewport,yard):return false
  if not check(_json()==before and _counts()==counts and _pose()==street_pose,"ride released without state changes"):return false
 return _persisted()

func _suite():
 if not await _renovate() or not await _welcome_guest() or not await _enter(MOVED):return false
 if not check(k.state.guest==GUEST,"guest carried to 3D Kitchen"):return false
 var food=g.s.meals
 var wear=home.world.plan.wear[1]
 if not await _begin("steak"):return false
 var recipe=k.state.phase
 if not await _navigate(lights.C+"stories"):return false
 if not check(lights.desk.key=="stories" and k.paused and k.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"recipe suspended for Life Stories"):return false
 if not await _navigate(lights.C+"back"):return false
 if not check(lights.desk==h and not k.paused and home.kitchen==k and k.state.phase==recipe,"same recipe after Life Stories"):return false
 if not await _prep("steak") or not await _cook("steak",false):return false
 if not await _serve("steak",food,wear):return false
 if not check(str(GUEST) in k.state.diners,"visitor joined dinner"):return false
 if not await _leave():return false
 if not check(Visits.leave(g.sim,GUEST),"wave goodbye to the dinner guest"):return false
 if not _persisted() or not await _builder():return false
 return await _trails()
