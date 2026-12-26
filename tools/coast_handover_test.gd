extends "res://tools/visit_test.gd"

const Book=preload("res://scripts/features/handover_book.gd")
const C="screen/donki/"
const SHOTS="res://output/handover/"
var store
var f
var coast
var outcome=0

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SHOTS+label+".png")==OK,"shot "+label)

func actions(ids):
 for id in ids:
  if not await tap(C+id):return false
 return true

func open_store():
 launch()
 g.s.pace=false
 await frame()
 store=g.venues.donki
 coast=g.venues.coast
 f=store.shift
 g.activate(C+"start")
 if not check(g.page==coast.PAGE and f.staff.is_empty(),"no task from the street"):return false
 if not await walk_to_door(22,"door:22"):return false
 await frame()
 return check(g.donki_free() and f.staff.size()==3 and store.studio.meshes.size()==64,"actual store and three employees")

func leave():
 if not await tap(C+"exit"):return false
 await frame()
 return check(g.page==coast.PAGE and coast.primary(g)=="door:22" and f.staff.is_empty() and not is_instance_valid(store.hall),"release staff and return at the same door")

func restart():
 if not await leave():return false
 store=null
 coast=null
 f=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 return await open_store() and check(g.sim.source=="primary","reload latest save")

func routes():
 var stops=[store.MAT]
 stops.append_array(f.VISITS)
 for i in 8:stops.append(store.goal(i,store.MAT))
 for id in 3:
  check(store.blocked(f.POINTS[id]) and not store.blocked(f.VISITS[id]),"staff has a clear approach "+str(id))
 for a in stops:
  for b in stops:
   if a==b:continue
   var path=store.route(a,b)
   if not check(not path.is_empty() and path[-1].distance_to(b)<.02,"connected "+str(a)+" -> "+str(b)):return false
   var here=a
   for stop in path:
    if not store._clear(here,stop):return check(false,"path crossed a shelf or person")
    here=stop
 return true

func arrive_at(id):
 if not check(store.dest==store.sections.size()+id and not g.path.is_empty(),"walking to "+str(id)):return false
 for i in 180:
  if store.dest<0:break
  g._process(.05)
  if store.blocked(g.pos):return check(false,"blocked while approaching staff")
 for i in 12:g._process(.05)
 return check(g.donki_free() and store.dest<0 and f.nearby(g)==id,"arrival does not start conversation")

func meet(id,scene):
 var pos=g.pos
 if not await tap(C+"use"):return false
 await frame()
 if not check(store.mode=="handover" and f.who==id and f.scene==scene and pos==g.pos,"nearby encounter "+scene):return false
 var eye=g.cam.unproject_position(f.staff[id].global_position+Vector3.UP*1.47)
 check(eye.x>72 and eye.x<g.view.x-f.UI.WIDTH-g.margin-60 and eye.y>40 and eye.y<g.view.y-55,"clear portrait "+scene)
 for b in g.hitboxes:
  if not Rect2(Vector2.ZERO,g.view).encloses(b[0]):return check(false,"clipped choice "+b[1])
 return true

func counter():
 if not await actions(["map","counter"]):return false
 return arrive_at(0)

func first_meeting():
 if not routes():return false
 await photo("shop")
 var before=g.s.duplicate(true)
 g.activate(C+"start")
 g.activate(C+"solve")
 check(before==g.s and g.donki_free(),"stale story commands ignored")
 var target=f.staff[0].global_position+Vector3.UP*1.4
 var px=g.cam.unproject_position(target)
 if not check(Rect2(Vector2.ZERO,g.view).has_point(px) and g.get_hit(px)=="" and f.picked(g,px)==0,"Reed visible at entrance"):return false
 touch_at(px,true)
 touch_at(px,false)
 if not await tap(C+"use"):return false
 check(store.dest<0 and g.path.is_empty() and g.donki_free(),"stop walking")
 if not await counter():return false
 await photo("counter")
 if not await meet(0,"meet"):return false
 if not await actions(["listen","close"]):return false
 if not check(g.s==before and g.donki_free() and g.hero.node.visible,"decline with no change"):return false
 if not await meet(0,"meet"):return false
 if not await actions(["recognize","translate"]):return false
 await photo("reed")
 if not await tap(C+"start"):return false
 g.activate(C+"start")
 g.activate(C+"solve")
 g.activate(C+"deliver")
 if not check(Book.read(g.s).started and not Book.read(g.s).solved and f.scene=="brief","cannot skip the coworkers"):return false
 await photo("brief")
 return true

func clue(id):
 var tess=id==1
 var scene="tess" if tess else "finn"
 var op="deli" if tess else "travel"
 var wrong="miss12" if tess else "miss50"
 if not await tap(C+f.WALK[id]) or not arrive_at(id):return false
 if not await meet(id,scene):return false
 if not f.translated and not await tap(C+"translate"):return false
 var before=g.s.duplicate(true)
 if not await actions(["listen",wrong]):return false
 if not check(f.message=="retry" and g.s==before,"misunderstanding is free "+scene):return false
 await photo(scene)
 if not await tap(C+op):return false
 g.activate(C+op)
 var disk=Life.new(true,slot,true)
 return check(f.scene==scene+"_note" and Book.read(disk.s)[op] and disk.source=="primary","saved one clue "+op)

func decision():
 if not await tap(C+"to_reed") or not arrive_at(0) or not await meet(0,"reason"):return false
 await photo("reason")
 var before=g.s.duplicate(true)
 if not await tap(C+"miss_job"):return false
 if not check(before==g.s and f.message=="retry","no reward for a wrong motive"):return false
 if not await tap(C+"solve"):return false
 await photo("truth")
 if not await tap(C+"choice"):return false
 await photo("choice")
 if not await tap(C+["reserve","deliver"][outcome]):return false
 var final=g.s.duplicate(true)
 g.activate(C+["deliver","reserve"][outcome])
 g.activate(C+"thanks")
 check(g.s==final and Book.read(g.s).ending==outcome and not Book.boat(g.s),"one irreversible choice, no early boat")
 check(g.s.cash==500 and g.s.shift==0 and g.s.time==480 and g.sim.valid(g.s),"separate from wages, purchases and work")
 await photo(["reserve","deliver"][outcome])
 if not await tap(C+"close") or not await meet(0,"plan"):return false
 g.back()
 if not await actions(["map","shelf:6","item:0","turn:-1"]):return false
 g.back()
 g.back()
 return check(g.donki_free() and g.s==final,"shop still works")

func letter():
 if not await leave():return false
 if not check(g.sim.sleep_at(3),"next morning"):return false
 g.venues.emit_event(g,"day_started",{"day":g.s.day})
 if not await tap(H+"door:22"):return false
 if not await counter() or not await meet(0,"letter"):return false
 check(f.note==f.Lines.LETTERS[outcome],"reply matches the supper plan")
 if not await tap(C+"translate"):return false
 await photo(["pickup_note","pier_note"][outcome])
 if not await tap(C+"thanks"):return false
 await photo("boat")
 var done=g.s.duplicate(true)
 if not await actions(["truth","boat"]):return false
 if not await actions(["letter","close","use"]):return false
 g.activate(C+"thanks")
 check(done==g.s and f.scene=="boat","reread without a second award")
 g.back()
 var saved=Life.new(true,slot,true)
 return check(saved.source=="primary" and Book.boat(saved.s) and Book.read(saved.s).ending==outcome,"paper boat on disk")

func story():
 if not await open_store():return false
 if outcome==0:
  if not await first_meeting() or not await clue(1):return false
  g.back()
  if not await restart() or not await counter() or not await meet(0,"brief"):return false
  if not check(f.choices.size()==1 and f.choices[0][0]=="to_finn","resume missing clue only"):return false
  if not await clue(2):return false
 else:
  if not await counter() or not await meet(0,"meet") or not await actions(["recognize","start"]):return false
  if not await clue(2) or not await clue(1):return false
 if not await decision() or not await letter():return false
 return await leave()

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
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 for id in 2:
  outcome=id
  var ok=check(await story(),"ending "+str(id))
  store=null
  coast=null
  f=null
  await unload()
  clean()
  if visual:RenderingServer.force_draw(false)
  if not ok:break
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast handover: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
