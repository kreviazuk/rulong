extends "res://tools/bay32/villa/play.gd"

# Reuse the 0.32 in-memory marriage and purchase fixtures. No profile, slot,
# language preference or game file on the device is opened.
const Adapter=preload("res://tools/bay33/interior/host.gd")
const TempDesk=Adapter.PreviewDesk
const Draft=TempDesk.Draft
var checks=0
var failures=0
var m

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func boot(empty,with_family):
 seed(3314)
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 if not g.sim.choose_start("solo"):return false
 g.sim.s.pace=false
 g.sim.s.cash=1500
 if with_family and not household(g.sim):return false
 if not empty and not buy(g.sim):return false
 g.sim.s.meals=4
 root.add_child(g)
 if not g.testing or g.sim.local or g.slots!=null or g.language.path!="":return false
 coast=g.venues.coast
 host=Adapter.new()
 host.inject(g)
 if "--low" in args:coast.quality=0
 if "--zh" in args:g.toggle_language()
 g.venues.daily.open(g)
 host.open(g)
 return g.page==host.PAGE and g.sim.valid(g.s)

func frame():
 # Keep the deterministic runner active even when another window has focus.
 if host.desk.key=="interior" and host.desk.game.paused:host.desk.game.resume()
 g._process(1./30.)
 await process_frame
 RenderingServer.force_draw(false)
 if host.desk.key=="interior" and host.desk.game.paused:host.desk.game.resume()

func advance(n):
 for i in n:host.tick(g,.05)

func touch(p,kind,index=1):
 var event
 if kind=="move":event=InputEventScreenDrag.new()
 else:
  event=InputEventScreenTouch.new()
  event.pressed=kind=="down"
  event.canceled=kind=="cancel"
 event.index=index
 event.position=p
 g._input(event)

func click(p):
 touch(p,"down")
 touch(p,"up")

func toolbar(op):
 await frame()
 var key=host.C+op
 for box in g.hitboxes:
  if box[1]!=key:continue
  var p=box[0].get_center()
  if not check(g.get_hit(p)==key and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"toolbar "+key):return false
  click(p)
  return true
 return check(false,"missing toolbar "+op+" from "+host.desk.key)

func enter():
 if not await toolbar("interior"):return false
 if not check(host.desk.key=="interior","enter via room toolbar"):return false
 m=host.desk.game
 await frame()
 return check(m.quality==coast.quality and m.stage.viewport.own_world_3d,"own 3D world at quality "+str(m.quality))

func tap(id):
 await frame()
 if not check(host.desk.key=="interior" and m.hot.has(id),"button "+id+" among "+str(m.hot.keys())):return false
 var box=m.hot[id]
 if not check(box.has_area() and Rect2(Vector2.ZERO,g.view).encloses(box),"visible "+id):return false
 click(box.get_center())
 return true

func buttons(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func drag(src,dst,cancel=false):
 advance(32)
 await frame()
 var a=m.stage.project(src)
 var b=m.stage.project(dst)
 if not check(m.field.has_point(a) and m.field.has_point(b),"drag projected inside scene "+str([a,b,m.field])):return false
 touch(a,"down")
 touch(a.lerp(b,.5),"move")
 touch(b,"move")
 touch(b,"cancel" if cancel else "up")
 return check(host.finger==-1,"drag released")

func renovate():
 var before=g.s.duplicate(true)
 if not await tap("room:3"):return false
 if not await drag(6,23):return false
 if not check(m.draft.plan.cells[6][1]==0 and m.draft.plan.cells[23][1]==3,"stove moved by touch / "+m.issue):return false
 if not await buttons(["swatches","walls:2","floors:1","undo"]):return false
 check(m.draft.finish.walls[0]==2 and m.draft.finish.floors[0]==0,"undo only the floor")
 if not await buttons(["redo","catalog","level:1","room:2"]):return false
 check(m.level==1 and m.draft.finish.floors[0]==1,"redo after switching rooms")
 # Keep tile 24 clear for the original route to the piano. The lamp is
 # behind the headboard, with both wardrobe doors free to open.
 for piece in [[29,23],[8,14],[27,25]]:
  var item=piece[0]
  var tile=piece[1]
  if not await tap("item:"+str(item)):return false
  advance(20)
  var p=m.stage.project(tile)
  if not check(m.field.has_point(p) and m.stage.pick(p)==tile,"project "+Plan.STUFF[item]):return false
  click(p)
  if not check(m.draft.plan.cells[54+tile][1]==item,"bedroom "+Plan.STUFF[item]+" / "+m.issue):return false
  if item==29:
   # Try the alternate orientation, then restore the bed and focus on it.
   if not await buttons(["rotate","undo"]):return false
   click(m.stage.project(tile))
   if not await buttons(["view","view"]):return false
   if not check(m.stage.zoom==tile,"bedside view"):return false
 advance(24)
 if not check(g.s==before and m.draft.dirty,"preview does not alter the save"):return false
 return true

func confirm():
 var cash=g.s.cash
 var bill=m.draft.cost
 if not await tap("commit"):return false
 var h=host.desk
 if not check(m.mode=="walk" and bill>0 and g.s.cash==cash-bill and h.writes==1,"single settlement / "+m.issue):return false
 var after=g.s.duplicate(true)
 m.command(h,"commit")
 return check(g.s==after and h.writes==1 and TempDesk.valid(g.sim,JSON.parse_string(h.saved_json)),"repeat confirmation cannot charge twice")

func leave(source):
 var view=m.stage.viewport
 if not await tap("exit"):return false
 await frame()
 await frame()
 return check(host.desk.key==source and not is_instance_valid(view),"return to "+source)

func automatic(source):
 if m.draft.owned:
  if not await renovate() or not await confirm():return false
 if not await leave(source) or not await enter():return false
 if m.draft.owned:
  if not check(m.draft.plan.cells[23][1]==3 and m.draft.finish.walls[0]==2 and m.draft.finish.floors[0]==1,"reopen confirmed renovation"):return false
  if not await tap("walk"):return false
  if not check(m.command(host.desk,"cell:23"),"approach the stove"):return false
  advance(120)
  if not await tap("use"):return false
  advance(300)
  if not check(m.receipt=="3" and g.s.meals==3,"cook after re-entry"):return false
 return await leave(source)

func run():
 if not isolated():return
 var empty="--empty" in args
 var auto="--auto" in args
 if not check(boot(empty,"--solo" not in args and not empty),"isolated life"):
  quit(1)
  return
 g.set_process(false)
 g.set_process_input(false)
 var source="hearth" if "--hearth" in args else "build"
 if await toolbar(source) and await enter():
  if not auto:
   g.set_process(true)
   g.set_process_input(true)
   print("Interior ready. Use the room toolbar to re-enter after leaving.")
   return
  check(await automatic(source),"complete, exit and revisit")
 host.street(g)
 check(g.page==coast.PAGE and TempDesk.valid(g.sim,g.s),"return to coast")
 await shutdown()
 print("Interior play ",checks," checks, failures=",failures)
 quit(mini(1,failures))
