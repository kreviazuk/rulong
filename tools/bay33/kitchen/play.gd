extends SceneTree

# Interactive by default. --auto drives the same touch targets as a player.
# Without the smoke flags the shipping scene would open a real save.
const Bridge=preload("res://scripts/features/bay33/kitchen/bridge.gd")
const House=preload("res://scripts/features/lights/hearth_book.gd")
const Visits=House.Visits
const QA_DIR="res://docs/screenshots/bay33/kitchen/"
const GUEST=1
const STOVE=6
var args=OS.get_cmdline_user_args()
var g
var f
var lights
var h
var home
var k
var street_pose
var street_size
var baseline
var slot=""
var scratch
var checks=0
var failures=0
var shots=0
var visual=false
var expanded=false
var output=""
var capture_dir=QA_DIR
var suite_name="Kitchen"
var logger=Errors.new()

class Errors extends Logger:
 var found=false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   found=true

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if ok:return true
 failures+=1
 printerr("FAIL kitchen: ",label)
 return false

func _json():
 return JSON.parse_string(JSON.stringify(g.s))

func _counts():
 return [get_node_count(),g.find_children("*","SubViewport",true,false).size()]

func _pose():
 return [f.point,f.heading,f.stage.orbit,f.stage.elevation,f.stage.zoom,g.room,g.pos]

func _focus():
 # Only automated runs suppress external window competition. The explicit
 # pause test uses desk.step() without drawing until it requests resume.
 if (expanded or "--auto" in args) and home and h==lights.desk and h.game==home and home.suspended:
  home.refocus()

func _frame():
 _focus()
 # Redrawing a control should not change how much a steak cooks.
 g.ui.queue_redraw()
 await process_frame
 _focus()
 RenderingServer.force_draw(false)

func _advance(seconds):
 for i in ceili(seconds*20.):h.step(.05)

func _snap(label):
 if not visual:return
 for i in 3:await _frame()
 var image=root.get_texture().get_image()
 if not check(image!=null and image.get_size()==DisplayServer.window_get_size(),"native pixels "+label):return
 if check(image.save_jpg(output+label+".jpg",.94)==OK,"capture "+label):shots+=1
 var view=k.stage.viewport
 var draws=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var tris=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 var total=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 print("KITCHEN ",label," q=",f.quality," size=",view.size," draws=",draws," primitives=",tris," frame_draws=",total," nodes/views=",_counts())
 check(draws>0 and tris>0,"real world rendered "+label)

func _touch(p,down,cancel=false,index=4):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.position=p
 e.pressed=down
 e.canceled=cancel
 g._input(e)

func _drag(p,index=4):
 var e=InputEventScreenDrag.new()
 e.index=index
 e.position=p
 g._input(e)

func _tap(p):
 _touch(p,true)
 _touch(p,false)

func _point(p):
 return lights.origin(g)+Vector2(0,50)+p

func _navigate(id):
 await _frame()
 for pair in g.hitboxes:
  if pair[1]!=id:continue
  var pos=pair[0].get_center()
  if not check(g.get_hit(pos)==id and Rect2(Vector2.ZERO,g.view).has_point(pos),"visible "+id):return false
  _tap(pos)
  return true
 return check(false,"route "+id+" on "+g.page)

func _home_button(op,value=null):
 await _frame()
 for button in home.panel.hot:
  if button[1]==op and button[2]==value:
   _tap(_point(button[0].get_center()))
   return true
 return check(false,"Home Life "+op+" "+str(value)+" in "+home.mode)

func _press(id):
 await _frame()
 if not check(k.hot.has(id),"control "+id+" in "+str(k.state.get("phase"))+" "+str(k.hot.keys())):return false
 var target=k.hot[id]
 var screen=Rect2(Vector2.ZERO,g.view)
 if not check(target.has_area() and screen.encloses(Rect2(_point(target.position),target.size)),"fits "+id):return false
 _tap(_point(target.get_center()))
 return true

func _swipe(up=false):
 var center=_point(k.field.get_center())
 var delta=Vector2(0,48 if up else -48)
 _touch(center+delta,true)
 _drag(center)
 _drag(center-delta)
 _touch(center-delta,false)

func _boot():
 seed(3315)
 g=load("res://main.tscn").instantiate()
 if expanded:
  # A unique OS temp file reserves a stem, never a player's slot.
  scratch=FileAccess.create_temp(FileAccess.WRITE,"maple-kitchen","tmp")
  if not check(scratch!=null,"allocate test directory"):return false
  slot=scratch.get_path_absolute()+".json"
  for suffix in ["",".bak",".writing"]:
   if FileAccess.file_exists(slot+suffix):
    slot=""
    return check(false,"slot collision")
  g.sim=g.Life.new(true,slot,true)
 else:g.sim=g.Life.new(false)
 if not check(g.sim.choose_start("solo") and g.sim.saved,"new solo fixture"):return false
 g.s=g.sim.s
 g.s.pace=false
 g.s.meals=8
 g.sim.reward(GUEST,10)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 lights=g.venues.lights
 if "--zh" in args:g.toggle_language()
 if "--low" in args:f.quality=0
 g._process(.04)
 await _frame()
 street_pose=_pose()
 street_size=_counts()
 if not check(g.testing and g.slots==null and g.language.path=="" and g.sim.local==expanded and g.sim.valid(_json()),"isolated life and locale"):return false
 for id in [f.CMD+"menu",f.CMD+"daily","screen/daily/lights",lights.C+"hearth"]:
  if not await _navigate(id):return false
 h=lights.desk
 if not check(h.key=="hearth","Home Life entered"):return false
 home=h.game
 if not check(home is Bridge,"live kitchen adapter"):return false
 if not await _home_button("buy"):return false
 if not await _home_button("speed",0):return false
 home.refresh(h,0.)
 await _frame()
 baseline=_counts()
 print("KITCHEN street nodes/views=",street_size," home=",baseline)
 return check(home.world.plan.owned and home.world.plan.cells[STOVE][1]==3 and g.sim.valid(_json()),"baseline kitchen")

func _enter(at=STOVE):
 # Derive the tap from the actual appliance mesh, including after a move.
 home.refresh(h,0.)
 await _frame()
 var stage=home.stage
 if not check(stage.furniture.has(at),"appliance at "+str(at)):return false
 var node=stage.furniture[at]
 var bounds=node.global_transform*node.get_aabb()
 var center=stage.room.camera.unproject_position(bounds.get_center())*.5
 var target=Vector2.INF
 # The returning cook can obscure the bottom half of the same stove.
 for offset in [Vector2.ZERO,Vector2(-16,0),Vector2(16,0),Vector2(-20,-10),Vector2(20,-10),Vector2(0,-15)]:
  var p=center+offset
  if stage.furniture_at(p)==at and stage.actor_at(p)=="":
   target=p
   break
 if not check(target.is_finite(),"tap appliance mesh "+str(at)):return false
 _tap(_point(target+Vector2(0,43)))
 if not check(home.mode=="use" and home.pick==at,"select appliance"):return false
 if not await _home_button("kitchen33",str(home.world.plan.cells[at][1])):return false
 return await _mounted(at)

func _mounted(at):
 await _frame()
 if not check(home.mode=="cook_along" and home.kitchen!=null,"Cook along from Home Life"):return false
 k=home.kitchen
 var v=k.stage.viewport
 check(is_instance_valid(v) and v.own_world_3d and _counts()[1]==baseline[1]+1,"one private viewport")
 check(home.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"room and street paused")
 return check(k.state.at==at and _pose()==street_pose,"correct tile and unchanged street")

func _leave(id="back"):
 var view=weakref(k.stage.viewport)
 if not await _press(id):return false
 await _frame()
 await _frame()
 var before=_json()
 check(view.get_ref()==null and not is_instance_valid(k.stage.viewport),"host freed the kitchen viewport")
 k.release()
 check(not k.command(h,"serve") and _json()==before and not is_instance_valid(k.stage.viewport),"stale serve after repeated release")
 var after=_counts()
 print("KITCHEN release via ",id," nodes/views=",after)
 check(view.get_ref()==null and after[1]==baseline[1],"release viewport")
 check(home.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"room rendering resumed")
 check(lights.finger==-1 and g.tap_id==-1 and _pose()==street_pose,"no stale input or street motion")
 return check(home.mode!="cook_along","back in Home Life")

func _begin(id):
 if k.state.dish!=id and not await _press("dish:"+id):return false
 var old=_json()
 if not await _press("start"):return false
 if not check(k.state.phase=="prep" and k.state.dish==id,"start "+id+" "+str(k.state.error)):return false
 var r=h.data.actors[k.state.chef]
 check(r.queue.size()==1 and g.s.meals==old.meals,"one queued dish "+id)
 k.command(h,"start")
 check(r.queue.size()==1 and g.s.meals==old.meals,"double start ignored")
 return true

func _prep(id):
 for i in 16:
  if k.state.phase!="prep":break
  var n=k.state.cuts
  _swipe()
  _advance(.15)
  if k.state.phase=="prep" and not check(k.state.cuts==n+1,"one slice per swipe "+id):return false
  if visual and id=="steak" and i==1:
   _advance(.15)
   await _snap("steak-cut")
  await _frame()
 return check(k.state.phase=="pan","prep complete "+id)

func _gentle_cook(id):
 var pot=k.state.turn=="stir"
 var center=_point(k.field.get_center())
 if not check(k.state.turn==("stir" if pot else "remove") and k.hot.has("heat:1"),"appliance controls "+id):return false
 if not check(not k.hot.has("flip") and not k.hot.has("toss"),"no pan controls "+id):return false
 if not pot and not check(k.state.heat==0 and k.state.cooked==0.,"oven waits for temperature "+id):return false
 if not await _press("heat:"+str(k.state.ideal)):return false
 var seen=false
 for frame_index in 440:
  var s=k.state
  if s.phase!="pan":break
  if pot and s.can_stir:
   var art=k.stage.room
   var before=art.spoon.position
   check(not k.stage.pan.visible and art.pot_root.visible and art.bubbles[0].visible,"active simmer in stockpot "+id)
   var delta=Vector2(55,0)
   _touch(center-delta,true)
   _drag(center)
   _drag(center+delta)
   _touch(center+delta,false)
   _advance(.20)
   if not check(k.state.turns==s.turns+1 and k.state.action=="stir","one stir per swipe "+id):return false
   check(before.distance_to(art.spoon.position)>.03,"spoon follows swipe "+id)
   if not seen:await _snap(id+"-stir")
   seen=true
  elif not pot and s.cooked>=s.target:
   var art=k.stage.room
   check(not k.stage.pan.visible and art.oven_root.visible and art.door.rotation.x==0.,"closed oven "+id)
   check(k.stage.main.scale.y>.95 and k.stage.lens.is_position_in_frustum(k.stage.main.global_position),"baked goods visible "+id)
   await _snap(id+"-bake")
   _swipe()
   _advance(.55)
   check(art.door.rotation.x>1.5 and art.tray.position.z>.3 and art.mitts.visible,"extract tray "+id)
   await _snap(id+"-tray")
   if not check(k.state.phase=="plate" and k.state.action=="remove","pull down to remove tray "+id):return false
  else:h.step(.05)
 return check(k.state.phase=="plate" and k.state.turns==k.state.turn_need,"recipe finished "+id)

func _cook(id,burn=false):
 if k.state.turn in ["stir","remove"]:
  if not await _gentle_cook(id):return false
  return await _plate(id)
 if burn:
  if not await _press("heat:3"):return false
  for i in 500:
   if k.state.phase!="pan":break
   h.step(.05)
  if not check(k.state.phase=="burnt","overheat"):return false
  var before=g.s.meals
  await _snap("steak-burnt")
  if not await _press("retry"):return false
  if not check(k.state.phase=="pan" and g.s.meals==before,"rescue in same job"):return false
 if not await _press("heat:2"):return false
 var toss_seen=false
 for i in 700:
  var s=k.state
  if s.phase!="pan":break
  if s.turns<s.turn_need and s.sides[s.side]>=(.32 if s.turn_need==2 and s.turns==0 else .64):
   if s.turn=="flip":_tap(_point(k.field.get_center()))
   else:_swipe(true)
   _advance(.15)
   if not check(k.state.turns==s.turns+1,"turn "+id):return false
   if not toss_seen and id in ["steak","breakfast"]:
    if visual and id=="steak":
     _advance(.15)
     h.step(.02)
    await _snap(id+"-turn")
    toss_seen=true
   await _frame()
  h.step(.05)
 if not check(k.state.phase=="plate","both sides cooked "+id+" "+str(k.state)):return false
 return await _plate(id)

func _plate(id):
 if not await _press("plate"):return false
 if visual and id=="steak":
  _advance(.4)
  await _snap("steak-plating")
  _advance(.35)
 else:_advance(.75)
 if id in ["steak","breakfast"]:await _snap(id+"-plate")
 return check(k.state.phase=="ready","plated "+id)

func _invite():
 if not check(k.state.guests.any(func(guest):return guest.id==GUEST),"friend eligible"):return false
 var t=g.s.time
 if not await _press("invite:"+str(GUEST)):return false
 var cost=Visits.TIMES[Visits.OPS.find("invite")]
 if not check(Visits.visitor(g.s)==GUEST and k.state.guest==GUEST and g.s.time==t+cost,"one real invitation"):return false
 k.command(h,"invite:"+str(GUEST))
 return check(Visits.visitor(g.s)==GUEST and g.s.time==t+cost,"double invite does not dismiss guest")

func _serve(id,food,wear):
 if not await _press("serve"):return false
 _advance(1.)
 if not check(k.state.phase=="served","served "+id+" "+str(k.state.error)):return false
 check(g.s.meals==food-(2 if id=="party" else 1) and home.world.plan.wear[1]==wear+1,"one debit "+id)
 check(h.data.actors[k.state.chef].queue.is_empty(),"queue consumed "+id)
 var result=_json()
 k.command(h,"serve")
 check(_json()==result and g.sim.valid(result),"duplicate serving ignored and JSON valid "+id)
 if id=="steak":await _snap("dinner")
 return true

func _tour():
 for id in ["steak","breakfast"]:
  if not await _enter():return false
  var food=g.s.meals
  var wear=home.world.plan.wear[1]
  if id=="steak":
   if k.state.zh and not await _press("language"):return false
   await _snap("menu")
  else:
   if not await _press("language"):return false
   check(k.state.zh and g.language.chinese,"Chinese UI")
  if not await _begin(id) or not await _prep(id) or not await _cook(id,id=="steak"):return false
  if id=="steak" and not await _invite():return false
  if not await _serve(id,food,wear):return false
  if id=="steak":check(k.state.diners.size()>1,"neighbor at the table")
  else:check(k.state.diners.size()==1,"breakfast for one")
  if not await _leave():return false
  if id=="steak":
   check(Visits.leave(g.sim,GUEST),"say goodbye")
   f.quality=0
 return true

func _suite():
 return await _tour()

func _exit_to_street():
 for i in 9:
  if g.page==f.PAGE:break
  g.back()
 await _frame()
 await _frame()
 check(g.page==f.PAGE and f.mode=="walk" and not lights.opened,"return to coast")
 check(_pose()==street_pose and _counts()[1]==street_size[1] and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street lens, position and views restored")
 print("KITCHEN restored street nodes/views=",_counts())

func _shutdown():
 if is_instance_valid(g):
  if lights and lights.opened:lights.release(g)
  if f:f.close(g)
  if g.sim:g.sim.local=false
  g.queue_free()
 for i in 3:await process_frame
 if slot!="":
  for suffix in ["",".bak",".writing"]:
   if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
 scratch=null

func run():
 if "--smoke" not in args or "--coast" not in args:
  printerr("Requires -- --smoke --coast for an isolated life.")
  quit(2)
  return
 OS.add_logger(logger)
 visual=expanded and "--visual" in args
 if visual:
  var size=DisplayServer.window_get_size()
  output=capture_dir+"%dx%d/"%[size.x,size.y]
  if DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))!=OK:
   quit(2)
   return
 var started=await _boot()
 if started and not expanded and "--auto" not in args:
  if await _enter() and not logger.found and failures==0:
   g.set_process(true)
   g.set_process_input(true)
   OS.remove_logger(logger)
   print("Kitchen ready. Back returns to Home Life. Tap the stove and 3D Kitchen to return.")
   return
  check(false,"interactive setup")
 elif started:
  if check(await _suite()==true,"complete "+suite_name):await _exit_to_street()
  check(g.sim.valid(_json()),"whole life survives JSON")
 await _shutdown()
 check(not logger.found,"no engine, script or shader errors")
 OS.remove_logger(logger)
 print(suite_name," ","test" if expanded else "auto",": ",checks," checks, captures=",shots,", failures=",failures)
 quit(mini(1,failures))
