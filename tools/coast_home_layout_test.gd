extends "res://tools/first_day_test.gd"

const Layout=preload("res://scripts/features/coast_home_layout.gd")
const SHOTS="res://output/coast_home_layout/"
var h
var editor

func unload():
 h=null
 editor=null
 await super.unload()
 # The visual runner disables the render loop. Idle frames free scene nodes
 # but don't present pending renderer work on a restart or on final shutdown.
 if visual:RenderingServer.force_draw(false)

func shot(id):
 if not visual:return
 for n in ceili(maxf(0.,g.expires-g.time)/.06):g._process(.06)
 for n in 10:g._process(.06)
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(SHOTS+id+".png")==OK,"capture "+id)

func press(pos,down):
 var e=InputEventScreenTouch.new()
 e.index=2
 e.position=pos
 e.pressed=down
 g._input(e)

func drag(pos):
 var e=InputEventScreenDrag.new()
 e.index=2
 e.position=pos
 g._input(e)

func actions(ops):
 for op in ops:
  if not (await tap(H+op)):return false
 return true

func enter_home():
 # A checkpoint saved in the apartment now resumes directly in roam mode.
 if g.venues.coast.mode!="home" and not (await actions(["menu","lodging","home"])):return false
 h=g.venues.coast.home
 editor=h.editor
 return check(h.mode=="roam" and h.stage.family.family.size()==1,"solo room")

func inspect_room():
 check(grid_matches(h.nav),"preview and walking grid use identical clearance")
 for id in editor.items:
  var pos=editor.items[id]
  var center=Layout.center(id,pos)
  var item=h.stage.furniture.pieces[id]
  check(item.visible and Vector2(item.position.x,item.position.z).is_equal_approx(center),"actual furniture "+id)
  check(id=="rug" or not h.nav.allowed(center),"blocks movement "+id)
 for target in [Layout.EXIT,Layout.GALLEY]:
  var route=h.nav.route(Layout.ENTRY,target)
  var from=Layout.ENTRY
  for dest in route:
   check(h.nav.clear_line(from,dest),"access segment")
   from=dest
  check(from.is_equal_approx(target),"kitchen and exit remain reachable")

func grid_matches(nav):
 for x in range(nav.REGION.position.x,nav.REGION.end.x):
  for y in range(nav.REGION.position.y,nav.REGION.end.y):
   if nav.allowed(Vector2(x,y)*nav.STEP)==nav.grid.is_point_solid(Vector2i(x,y)):return false
 return true

func checks_on_save():
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and disk.valid(disk.s),"primary load")
 var items=Layout.read(disk.s)
 check(items==editor.items,"restored layout")
 for invalid in [[0,0,0],[0,11,0],[26,0,0],[16,15,0],[38,3,2],[1.2,1,2],[3,7,-1],[10,9,4],[0,0],["0",0,2],null,{},items.bed]:
  var bad=disk.s.duplicate(true)
  bad.extensions[Layout.KEY].items.pot=invalid
  check(not disk.valid(bad),"reject bad location "+str(invalid))
 var unknown=disk.s.duplicate(true)
 unknown.extensions[Layout.KEY].items.unknown=[3,5,0]
 check(not disk.valid(unknown),"reject unknown")
 var fake=disk.s.duplicate(true)
 fake.extensions[Layout.KEY].items.piano=[0,21,0]
 check(not disk.valid(fake),"no unpaid piano")
 var blocked=disk.s.duplicate(true)
 blocked.extensions[Layout.KEY].items=Layout.DEFAULT.duplicate(true)
 blocked.extensions[Layout.KEY].items.toaster=[12,6,0]
 check(not disk.valid(blocked),"blocked galley rejected")
 var expired=disk.s.duplicate(true)
 expired.rent=0
 check(disk.valid(expired) and Layout.read(expired)==items,"expiry preserves furniture")
 var legacy=disk.s.duplicate(true)
 legacy.extensions.erase(Layout.KEY)
 legacy.extensions.decor.placed={"rug":[2,2,0],"plant":[3,2,0],"chair":[4,2,2]}
 var before=legacy.duplicate(true)
 var migrated=Layout.read(legacy)
 check(legacy==before and not migrated.has("bed") and migrated.has("chair") and migrated.has("plant"),"import respects old storage without migration")
 check(Layout.passable(migrated),"legacy room accessible")
 check(disk.valid(legacy),"existing saves readable")
 var family=disk.s.duplicate(true)
 family.extensions.erase("life_path")
 check(not Layout.valid(family),"solo plan isolated")

func play():
 g.s.pace=false
 if not (await enter_home()):return false
 check(editor.trial and not g.s.extensions.has(Layout.KEY),"unrented trial")
 await shot("01_trial")
 if visual:
  h.paths[0]=h.nav.route(h.stage.spots[0],Vector2(-1.57,-.62))
  for n in 65:g._process(.05)
  h.stage.orbit=.55
  h.stage.elevation=.65
  h.stage.zoom=4.62
  if not (await tap(H+"view")):return false
  await shot("01_worktops")
  g.back()
 var old=g.s.duplicate(true)
 if not (await actions(["furnish","tab:1","piece:lamp","put","finish"])):return false
 check(editor.items.has("lamp") and g.s==old,"trial never saves or charges")
 if not (await tap(H+"back")):return false
 g.sign_lease()
 if not check(g.sim.housed(),"lease"):return false
 if not (await enter_home()):return false
 check(not editor.trial and not editor.items.has("lamp"),"trial discarded")
 inspect_room()
 await shot("02_home")
 if not (await tap(H+"furnish")):return false
 await shot("03_catalog")
 check(h.mode=="furnish" and h.stage.editing,"placement mode")
 check(grid_matches(Layout.Nav.new()),"original family floor still matches movement")
 check(h.stage.furniture.pieces.size()==34 and Layout.FOX not in h.stage.furniture.pieces,"base catalogue without arcade prize")
 for corner in [Vector2i.ZERO,Layout.FLOOR.size]:
  check(editor.area(g).has_point(editor._pixel(g,h.stage,corner)),"floor inside work area")
 for group in Layout.PAGES:
  for id in group:
   var word=Layout.english(id)
   check(word==Layout.info(id)[0] and word.replace(" ","").is_valid_ascii_identifier(),"English furniture label "+id)
   if id in h.living.ACTIONS or id in Layout.KITCHEN:
    check(h.living.label(id).begins_with(word+" · "),"English interaction "+id)
   check(h.stage.furniture.pieces[id].mesh.get_surface_count()==1,"batched model "+id)
   for turn in 4:
    var pos=Layout.locate(editor.items,id,turn)
    check(Layout.clear(editor.items,id,pos),"placeable "+id+" "+str(turn))
 if not (await tap(H+"piece:pot")):return false
 var before_listen=g.s.duplicate(true)
 if not await tap(H+"listen"):return false
 check(editor.pick=="pot" and g.s==before_listen,"listening preserves preview and save")
 for i in 4:
  if not (await tap(H+"turn")):return false
 check(editor.cursor==Layout.DEFAULT.pot,"rotation round trip")
 var target=editor._pixel(g,h.stage,Vector2(1.5,1))
 press(target,true)
 press(target,false)
 check(editor.problem=="No space here","overlap identified before confirmation")
 if not (await tap(H+"put")):return false
 check(editor.pick=="pot" and not g.s.extensions.has(Layout.KEY),"kitchen wall blocks invalid move")
 await shot("04_overlap")
 g.back()
 check(h.mode=="furnish" and editor.pick=="","first back cancels only")
 if not (await tap(H+"piece:toaster")):return false
 editor.move(h,Vector2i(12,6))
 if not (await actions(["turn","turn","turn"])):return false
 check(Layout.clear(editor.items,editor.pick,editor.cursor) and editor.problem=="Path blocked","warn about sealed galley before confirmation")
 check(h.nav.route(Layout.ENTRY,Layout.GALLEY).size()>0,"trial leaves live route unchanged")
 await shot("04_blocked")
 if not (await tap(H+"put")):return false
 check(editor.pick=="toaster" and not g.s.extensions.has(Layout.KEY),"reject island that blocks galley")
 g.back()
 var from=h.stage.screen(g,Vector3(-4.35,.96,-1.35))
 var delta=editor._pixel(g,h.stage,Vector2(8,15))-editor._pixel(g,h.stage,Vector2(3,6))
 press(from,true)
 drag(from+delta)
 press(from+delta,false)
 if not check(editor.pick=="pot" and editor.cursor==[8,15,0],"touch pick and drag pot"):return false
 check(editor.problem=="","clear preview after moving")
 if not (await tap(H+"turn")):return false
 check(editor.cursor[2]==1,"quarter turn")
 await shot("05_move")
 if not (await tap(H+"put")):return false
 if not check(g.s.extensions.has(Layout.KEY),"placed item saved"):return false
 var changed=editor.items.pot.duplicate()
 check(changed[2]==1 and changed!=Layout.DEFAULT.pot,"moved and rotated")
 if not (await actions(["piece:pot","store"])):return false
 check(editor.message.begins_with("Soup pot stored"),"stored item in English")
 check(not editor.items.has("pot") and not h.stage.furniture.pieces.pot.visible,"storage removes mesh")
 if not (await actions(["piece:coffee","put","piece:oven","put"])):return false
 if not (await actions(["tab:1","piece:lamp"])):return false
 var cash=g.s.cash
 g.s.cash=0
 if not (await tap(H+"put")):return false
 check(editor.pick=="lamp" and not Layout.owned(g.s,"lamp"),"insufficient cash")
 g.s.cash=cash
 if not (await actions(["put","piece:lamp","store","piece:lamp","put"])):return false
 check(g.s.cash==cash-18 and Layout.owned(g.s,"lamp"),"purchase once")
 check(editor.message.begins_with("Floor lamp placed"),"placed item in English")
 await shot("06_paid")
 if not (await tap(H+"tab:2")):return false
 await shot("06_bedroom")
 if not (await actions(["piece:bed","turn","cancel","tab:3"])):return false
 await shot("07_hobbies")
 g.back()
 check(h.mode=="roam" and not h.stage.editing and editor.items.bed==Layout.DEFAULT.bed,"cancel and walk")
 inspect_room()
 checks_on_save()
 var state=editor.items.duplicate(true)
 g.back()
 # Model an actual displayed frame between rebuilding and leaving the scene.
 if visual:await frame()
 await unload()
 launch()
 g.s.pace=false
 if not (await enter_home()):return false
 check(editor.items==state and g.sim.source=="primary","restart keeps placement")
 inspect_room()
 h.paths[0]=h.nav.route(h.stage.spots[0],Layout.GALLEY)
 for n in 180:
  g._process(.05)
  if h.paths[0].is_empty():break
 check(h.stage.spots[0].is_equal_approx(Layout.GALLEY),"walk to kitchen")
 g.s.energy=47
 g.s.meals=1
 var start=g.s.time
 await shot("08_kitchen")
 if not (await tap(H+"use")):return false
 check(g.s.meals==0 and g.s.time==start+45 and g.s.energy==87,"real meal")
 g.activate(H+"use")
 check(g.s.meals==0 and g.s.time==start+45 and g.s.energy==87,"no free meal")
 if not (await actions(["time","time","time"])):return false
 await shot("09_evening")
 h.paths[0]=h.nav.route(h.stage.spots[0],Vector2(3.38,-.58))
 for n in 200:
  g._process(.05)
  if h.paths[0].is_empty():break
 if not check(h.nearby()=="bed","bed can be approached"):return false
 if not (await tap(H+"use")):return false
 check(g.s.energy==100 and g.s.time==start+90,"rest capped at full energy")
 g.activate(H+"use")
 check(g.s.time==start+90,"no repeated full-energy rest")
 await shot("10_bedroom")
 g.back()
 if visual:await frame()
 g.enter(1)
 check(g.choices_for(1).any(func(entry):return entry[1]=="ext/home/furnish"),"apartment lobby entry")
 g.activate("ext/home/furnish")
 if visual:await frame()
 if not check(g.room<0 and g.venues.coast.mode=="home" and h.editor.items==state,"lobby opens the same apartment"):return false
 g.back()
 if visual:await frame()
 g.enter(1)
 g.activate("ext/home/residence")
 if not (await tap("screen/services/furnish")):return false
 if visual:await frame()
 if not check(g.room<0 and g.venues.coast.mode=="home" and h.editor.items==state,"housing service entry"):return false
 g.back()
 if visual:await frame()
 check(g.venues.coast.mode=="walk" and g.venues.coast.active,"return to the promenade")
 return check(g.sim.valid(g.s),"valid final state")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 visual="--visual" in args
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 print("Apartment test viewport: ",root.get_visible_rect().size)
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 launch()
 check(await play(),"personal apartment")
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast home layout: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
