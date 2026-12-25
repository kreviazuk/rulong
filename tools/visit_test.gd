extends "res://tools/store_door_test.gd"
# --headless --script res://tools/visit_test.gd -- --smoke --coast

func touch_at(pixel,down):
 var e=InputEventScreenTouch.new()
 e.index=3
 e.position=pixel
 e.pressed=down
 g._input(e)

func free_walk(plan):
 await frame()
 var start=g.pos
 var stick=g.joy_origin()+Vector2(0,-40)
 touch_at(stick,true)
 for n in 4:g._process(.05)
 touch_at(stick,false)
 if not check(g.pos.y<start.y-.4 and g.joystick_id<0 and not plan.blocked(g.pos),"walk with joystick"):return false
 for n in 15:g._process(.06)
 await frame()
 var target=Vector2(.6,5.05)
 var pixel=g.cam.unproject_position(g.at(target,.04))
 if not check(g.get_hit(pixel)=="" and plan.picked(g.cam,pixel)<0 and not plan.blocked(target),"clear floor for tap"):return false
 touch_at(pixel,true)
 touch_at(pixel,false)
 if not check(not g.path.is_empty(),"tap floor to walk"):return false
 for n in 80:
  if g.path.is_empty():break
  g._process(.05)
  if plan.blocked(g.pos):return check(false,"floor collision at "+str(g.pos))
 return check(g.path.is_empty() and g.pos.distance_to(target)<.15,"reach tapped floor")

func inspect_stop(v,i):
 var plan=v.floor_plan
 var label=plan.stops[i].en
 for n in 360:
  if g.page==v.PAGE and v.focus==i:break
  g._process(.05)
  if plan.blocked(g.pos):return check(false,"collision on way to "+label+" at "+str(g.pos))
 if not check(g.page==v.PAGE and v.focus==i and plan.seen.has(i) and not g.hero.node.visible,"inspect "+label):return false
 if not check(g.pos.distance_to(plan.targets[i])<.42 and g.path.is_empty(),"arrive at "+label):return false
 for n in 16:g._process(.06)
 var center=g.at(plan.anchors[i],plan.heights[i]*.5)
 if not check(g.cam.is_position_in_frustum(center),"camera facing "+label):return false
 var pixel=g.cam.unproject_position(center)
 if not check(pixel.y>64 and pixel.y<g.view.y-120,"caption clear of "+label):return false
 return check(plan.picked(g.cam,pixel)==i,"clear view of "+label)

func tap_counter(v):
 await frame()
 var plan=v.floor_plan
 var pixel=g.cam.unproject_position(g.at(plan.anchors[0],plan.heights[0]*.5))
 if not check(g.get_hit(pixel)=="" and plan.picked(g.cam,pixel)==0,"counter in reach"):return false
 touch_at(pixel,true)
 touch_at(pixel,false)
 if not check(v.dest==0 and g.visit_free(),"counter tap separate from clerk"):return false
 var stick=g.joy_origin()+Vector2(35,0)
 touch_at(stick,true)
 g._process(.05)
 touch_at(stick,false)
 if not check(v.dest<0 and g.path.is_empty(),"take over from automatic walk"):return false
 g.display("")
 g.pad("confirm",true)
 g.pad("confirm",false)
 if not check(g.page==v.PAGE and v.focus==-1,"controller follows guide button"):return false
 g.back()
 return true

func guided_walk(v):
 var plan=v.floor_plan
 if not check(not plan.stops.is_empty() and plan.seen.is_empty(),"new guide"):return false
 if not (await tap("visit_map")):return false
 for i in plan.stops.size():
  if not (await tap(v.C+"go:"+str(i))) or not inspect_stop(v,i):return false
  if i+1<plan.stops.size() and not (await tap(v.C+"guide")):return false
 if not check(plan.seen.size()==plan.stops.size(),"visited every stop"):return false
 if not (await tap(v.C+"next")) or not inspect_stop(v,0):return false
 g.back()
 if not check(g.page==v.PAGE and v.focus==-1,"back to guide"):return false
 g.back()
 if not check(g.visit_free() and g.hero.node.visible,"back to hall"):return false
 if not (await tap("visit_use")) or not inspect_stop(v,0):return false
 if not (await tap(v.C+"resume")):return false
 return check(g.visit_free() and g.hero.node.visible,"resume walking")

func look_around(v):
 await frame()
 var p=g.view*.5
 var start=g.pos
 var zoom=v.zoom
 var angle=g.orbit
 touch_at(p,true)
 g.handle_drag(3,p+Vector2(36,0))
 touch_at(p+Vector2(36,0),false)
 if not check(g.orbit<angle and g.path.is_empty(),"drag to turn camera"):return false
 touch_at(p,true)
 g.handle_press(4,p+Vector2(60,0),true)
 g.handle_drag(4,p+Vector2(100,0))
 g.handle_press(4,p+Vector2(100,0),false)
 touch_at(p,false)
 if not check(v.zoom<zoom and g.pos==start and g.path.is_empty(),"pinch without walking"):return false
 if not (await tap("visit_chat")):return false
 var learning=g.venues.learning
 if not check(g.page==learning.PAGE and learning.mode=="chat" and learning.place==g.room,"talk to local staff"):return false
 learning.leave(g)
 return check(g.visit_free() and g.pos==start and g.hero.node.visible,"return from chat")

func mission_roundtrip(v):
 var saved=g.pos
 var orbit=g.orbit
 if not (await tap("site_more")) or not check(g.site_expanded,"open more menu"):return false
 if not (await tap("mission")):return false
 if not check(g.page=="explore" and not v.active() and is_instance_valid(g.activity_root),"switch to mission"):return false
 g.back()
 await frame()
 return check(g.visit_free() and g.pos.is_equal_approx(saved) and is_equal_approx(g.orbit,orbit) and not g.scene_room.visible,"return to same spot")

func visit_room(key):
 var id=Life.KEY.find(key)
 if not check(id>=0,"venue key "+key):return false
 if id in [4,10]:
  if not (await walk_to_door(id,"door:"+str(id))):return false
 else:g.enter(id)
 var v=g.venues.visit
 if not check(g.visit_free() and v.selected_room==id and g.room==id and not g.scene_room.visible,"enter "+key):return false
 if not (await tap_counter(v)):return false
 if not (await free_walk(v.floor_plan)):return false
 if not (await guided_walk(v)):return false
 if not (await look_around(v)):return false
 if not (await mission_roundtrip(v)):return false
 if not (await leave_store(id)):return false
 return check(not is_instance_valid(v.hall) and v.floor_plan==null,"release "+key)

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.s.time=540
 var cash=g.s.cash
 var plans=JSON.parse_string(FileAccess.get_file_as_string("res://data/visits.json"))
 var completed=0
 if check(plans is Dictionary and plans.size()==Life.KEY.size()-2 and plans.has("bakery") and plans.has("florist"),"visit manifest"):
  for key in plans:
   if not (await visit_room(key)):break
   completed+=1
  check(completed==plans.size(),"complete all venues")
 check(g.s.cash==cash and g.sim.valid(g.s) and not g.sim.local,"no purchase or save")
 await unload()
 print("Visit tests: ",completed," venues, ",checks," checks, failures=",failures)
 quit(mini(1,failures))
