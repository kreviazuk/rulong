extends SceneTree
const Book=preload("res://scripts/features/market_recipes.gd")
const Catalog=Book.Catalog
const C="screen/market_pantry/"
const OUT="user://market_kitchen/"
var g
var checks=0
var failures=0
var visual=false

func _init():
 run.call_deferred()

func check(ok,note):
 checks+=1
 if not ok:
  printerr("FAIL ",note)
  failures+=1
 return ok

func refresh():
 g.time+=.41
 g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)

func photo(id):
 if not visual:return
 await refresh()
 var image=root.get_texture().get_image()
 check(image and image.save_png(OUT+str(id)+".png")==OK,"capture")

func press(id):
 for box in g.hitboxes:
  if box[1]!=C+id:continue
  var pos=box[0].get_center()
  if not check(g.get_hit(pos)==box[1] and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"hit "+id):return false
  g.activate(box[1])
  await refresh()
  return true
 return check(false,"missing "+id)

func dishes():
 var pantry=g.venues.market_pantry
 var stage=pantry.stage
 var market=g.sim.extension_state("market")
 market.merge({"day":int(g.s.day),"sold":{},"bag":{}})
 g.enter(1)
 for id in Book.RECIPES.size():
  var row=Book.RECIPES[id]
  g.s.energy=35
  for item in row.items:market.bag[item]=1
  pantry.recipes(g)
  await refresh()
  if not await press("dish:"+str(id)):return
  var before=JSON.stringify(g.s)
  var start=g.s.time
  var viewport
  if g.venues.coast:
   if not check(stage.view and stage.view.own_world_3d and stage.nodes.has("china"),"3D plate"):return
   viewport=weakref(stage.view)
   check(stage.nodes[2].visible,"full preview")
   await photo(id)
   if not await press("rotate:-1"):return
   check(stage.plate.rotation.y<0.,"inspect dish")
   if not await press("preview"):return
   check(not stage.nodes[0].visible,"clear preview")
   g.activate(C+"place:"+str(stage.ORDER[id][1]))
   check(stage.count==0,"wrong layer ignored")
   for j in 3:
    if not await press("place:"+str(stage.ORDER[id][j])):return
    check(stage.nodes[j].visible and stage.meshes[j].get_surface_count()>0,"ingredient "+str(j))
   if id%2==0:
    if not await press("preview"):return
    if not await press("place:"+str(stage.ORDER[id][0])):return
   check(JSON.stringify(g.s)==before,"preview free")
  else:check(not stage.view,"classic layout")
  if not await press("cook"):return
  check(g.s.time==start+15 and g.s.energy==35+row.energy,"unchanged time and energy")
  for item in row.items:check(not Catalog.owned(g.s,item),"deduct "+item)
  g.activate(C+"cook")
  check(g.s.time==start+15 and g.s.energy==35+row.energy,"no duplicate")
  g.back()
  await refresh()
  check(not stage.view and (not viewport or not viewport.get_ref()),"release")
  check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid JSON")
 pantry.recipes(g)
 g.activate(C+"dish:0")
 await refresh()
 var old=g.s.time
 g.activate(C+"cook")
 check(g.s.time==old,"missing ingredients")
 for item in Book.RECIPES[0].items:market.bag[item]=1
 g.s.energy=100
 g.Life.Daily.state(g.sim).needs.hunger=100
 g.activate(C+"cook")
 check(g.s.time==old and market.bag.size()==3,"full")
 g.display("site")
 pantry.tick(g,.03)
 check(not stage.view,"nonstandard exit")

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags:
  quit(2)
  return
 visual="--visual" in flags and DisplayServer.get_name()!="headless"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.time=490
 g.s.pace=false
 # Render the street sky before entering the apartment in manual draw mode.
 if visual:await refresh()
 await dishes()
 if visual:await refresh()
 g.queue_free()
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Market kitchen: ",checks," checks, failures=",failures)
 quit(mini(1,failures))
