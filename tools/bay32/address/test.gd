extends "res://tools/coast_test.gd"

# --headless --audio-driver Dummy -s tools/bay32/address/test.gd -- --smoke --coast
# Add --visual (OpenGL, windowed) to capture the actual player camera and UI.
const Host=preload("res://tools/bay32/address/host.gd")
const Rules=preload("res://scripts/features/bay32/address/rules/rules.gd")
const Residents=Rules.Residents
const Moving=Rules.Moving
const Visit=Rules.Visit
const Calls=Rules.Calls
const OUTPUT="res://docs/screenshots/bay32/address/"
var module
var lights
var crossed=false
var arrivals=0
var pictures=0

class NoDisk extends "res://scripts/life.gd":
 # Exercise the same failure flag as the save writer without opening any file.
 func save():
  saved=false

class Errors extends Logger:
 var found=false
 func _log_error(_fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:found=true

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 var errors=Errors.new()
 OS.add_logger(errors)
 g=Host.new()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.background=false
 f=g.venues.coast
 module=f.address
 lights=g.venues.lights
 check(g.testing and g.slots==null and not g.sim.local and g.language.path=="","in-memory game and locale")
 if visual:check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))==OK,"screenshot directory")
 var saved_home=g.s.home.duplicate()
 await frame()
 check(await exercise()==true,"complete route, visit, move and rebuild")
 check(g.s.home==saved_home and not g.s.extensions.get("lights",{}).has("bay32_address"),"old map coordinates and extension schema")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"final JSON round trip")
 var old=module.container
 if lights.opened:lights.release(g)
 f.close(g)
 await process_frame
 check(not is_instance_valid(old) and _views()==0,"final street, porch and room viewports released")
 g.queue_free()
 for i in 3:await process_frame
 if errors.found:
  failed+=1
  printerr("FAIL script or shader errors")
 OS.remove_logger(errors)
 print("Bay32 address: ",checks," checks, arrivals=",arrivals,", crossed=",crossed,", pictures=",pictures,", failures=",failed)
 quit(mini(1,failed))

func _views():
 var count=0
 for child in g.get_children():
  if child is SubViewport:count+=1
 return count

func _at(cmd):
 for button in g.hitboxes:
  if button[1]!=cmd:continue
  var p=button[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(button[0]) and g.get_hit(p)==cmd,"reachable control "+cmd)
  return p
 check(false,"missing "+cmd+" in "+str(g.hitboxes.map(func(b):return b[1])))
 return null

func _press(cmd):
 await frame()
 var p=_at(cmd)
 if p==null:return false
 touch(1,p,true)
 touch(1,p,false)
 return true

func _room(op,value=null):
 await frame()
 for item in lights.desk.game.hot:
  if item[1]!=op or item[2]!=value:continue
  check(Rect2(0,0,1000,450).encloses(item[0]),"indoor bounds "+op)
  var p=lights.origin(g)+Vector2(0,50)+item[0].get_center()
  touch(2,p,true)
  touch(2,p,false)
  return true
 check(false,"missing indoor action "+op)
 return false

func _snap(label):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 var size=DisplayServer.window_get_size()
 var file="%dx%d-%s.jpg"%[size.x,size.y,label]
 check(image!=null and image.get_size()==size and image.save_jpg(OUTPUT+file,.95)==OK,"full frame "+file)
 pictures+=1

func _load_sample(view):
 if not is_instance_valid(view):return [0,0]
 return [view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]

func _measure(label):
 if not visual:return
 # Identical game time and camera, toggling only this card's container.
 for visible in [false,true]:
  module.container.visible=visible
  for i in 3:
   await process_frame
   RenderingServer.force_draw(false)
  var primary=_load_sample(f.stage.viewport)
  check(primary[0]>0 and primary[1]>0,"nonempty street render")
  print("ADDRESS PERF ",label," quality=",f.quality," porches=",visible," draws/triangles street=",primary," reflection=",_load_sample(f.stage.reflection))

func _listed(id):
 var units=[]
 for door in module.doors:
  for row in door.people:
   if row.id==id:units.append(row.unit)
 return units

func _directory():
 var d=f.stage.district
 check(f.guide.NAMES.size()==33 and d.buildings.size()==70 and f.stage.has_node("ClockOverlook"),"unaltered stops, buildings and lookout")
 check(module.container.get_parent()==f.stage and module.container.find_children("*","CollisionObject3D",true,false).is_empty(),"local, nonblocking geometry")
 var saved=f.point
 for i in f.guide.NAMES.size():
  f.point=f.guide.goal(d,i)
  check(module.nearby(g,f).is_empty(),"station action remains exclusive "+str(i))
 f.point=Vector2(142.5,-26)
 check(module.nearby(g,f).is_empty(),"east arcade lookout remains clear")
 f.point=saved
 var before=g.s.duplicate(true)
 var units=[]
 for id in Residents.IDS:
  var row=module.address(g,id)
  if row.is_empty():
   check(false,"missing resident "+str(id))
   continue
  check(row.id==id and row.name==g.sim.PEOPLE[id] and row.home==id%2,"legacy home "+str(id))
  check(row.unit not in units and _listed(id)==[row.unit],"unique doorplate "+str(id))
  units.append(row.unit)
  var plot=d.plots[row.index]
  check(plot.id<0 and plot.model.begins_with("cottage") and row.target.distance_to(Vector2(142.5,-26))>5,"residential facade "+row.unit)
  check(f.stage.can_stand(row.target,atan2(row.normal.x,row.normal.z)) and d.entrance(row.target)<0,"walkable porch "+row.unit)
  check(module.address(g,float(id))==row,"JSON numeric ID "+str(id))
 check(units.size()==19 and Residents.IDS.find(16)<0,"all 19, skipping Ruby")
 for id in [-1,0,16,21,1.5,"1",null,true]:
  check(module.address(g,id).is_empty() and not Rules.eligibility(g,id).ok,"reject bad ID "+str(id))
  check(not module.navigate(g,f,id) and module.routing<0,"no fallback route "+str(id))
 check(g.s==before and Residents.world(g.s).is_empty(),"directory read does not opt into town simulation")
 check(not module.activate(g,f,"address:ring:1"),"remote ring rejected")

func _schedule():
 var id=1
 var t=g.s.time
 var bond=g.sim.greet(id)
 var goal=Rules.eligibility(g,id).goal
 g.s.friends[str(id)]=goal-1
 check(not Rules.eligibility(g,id).ok and Rules.eligibility(g,id).reason=="friendship","just below existing friendship gate")
 g.s.friends[str(id)]=goal
 check(Rules.eligibility(g,id).ok,"exact friendship threshold")
 g.s.friends[str(id)]=bond
 for pair in [[479,"night"],[480,"ready"],[780,"away"],[960,"away"],[1260,"night"]]:
  g.s.time=pair[0]
  check(Rules.eligibility(g,id).reason==pair[1],"daily schedule at "+str(pair[0]))
 g.s.time=t

func _performers():
 # Exercise every character model with the real street camera. Avatar and
 # camera placement here is independent of the continuous walking checks.
 var stage=f.stage
 var pose=[f.point,f.heading,stage.orbit,stage.elevation,stage.zoom,f.guide.dismount]
 var snapshot=g.s.duplicate(true)
 var previous=null
 var porches=module.porches
 for id in Residents.IDS:
  var row=module.address(g,id)
  f.point=row.target
  if not module.ring_unit(g,f,row.unit):
   check(false,"no answer at "+row.unit)
   continue
  stage.update(0.,f.point,f.heading,false,true)
  check(not is_instance_valid(previous),"old actor released before "+row.name)
  if not porches.host or not porches.responding:
   check(false,"missing actor "+row.name)
   g.back()
   continue
  var body=porches.host.body
  var leaf=porches.active.site.leaf
  for i in 11:module.tick(g,f,.05)
  var start=body.position
  for i in 15:module.tick(g,f,.05)
  check(porches.host_id==id and body.is_visible_in_tree() and stage.cam.is_position_in_frustum(body.global_position+Vector3.UP),"host on camera "+row.name)
  check(absf(leaf.rotation.y)>1. and body.position.distance_to(start)>.1,"opened door and stepped out "+row.name)
  g.back()
  check(module.panel=="" and not body.visible and is_zero_approx(leaf.rotation.y),"said goodbye and closed door "+row.name)
  previous=body
 f.point=pose[0]
 f.heading=pose[1]
 stage.orbit=pose[2]
 stage.elevation=pose[3]
 stage.zoom=pose[4]
 f.guide.dismount=pose[5]
 stage.update(0.,f.point,f.heading,false,true)
 check(g.s==snapshot and not lights.opened,"nineteen greetings without changes to the save")

func _walk(id,start=true):
 var target=module.address(g,id).target
 var origin=f.point
 if start and not module.navigate(g,f,id):
  check(false,"route unavailable "+str(id))
  return false
 check(f.point==origin and module.routing==id,"route begins at current position "+str(id))
 var safe=true
 for i in 2400:
  if module.routing<0:break
  var p=f.point
  g._process(.065)
  if p.distance_to(f.point)>.46 or f.stage._blocked(f.point):safe=false
  if absf(f.point.x)<6.5:
   crossed=true
   if f.mode!="cross" or f.stage.traffic.blocks(f.point):safe=false
 var arrived=module.routing<0 and f.mode=="walk" and f.point.distance_to(target)<.35
 check(safe and arrived,"legal walk to %d, expected %s reached %s"%[id,target,f.point])
 if arrived:
  arrivals+=1
  var near=module.nearby(g,f)
  check(near.has_all(["id","label","distance"]) and near.id.begins_with("address:") and near.distance>=0.,"one nearby action at "+str(id))
 return arrived

func _cancelled(cmd):
 await frame()
 var p=_at(cmd)
 if p==null:return
 touch(3,p,true)
 var e=InputEventScreenTouch.new()
 e.index=3
 e.position=p
 e.canceled=true
 g._input(e)
 touch(3,p,false)
 check(g.tap_id<0,"cancelled touch cleared")
 touch(4,p,true)
 var clock=g.time
 g.focus_lost()
 for i in 8:g._process(.05)
 check(g.time==clock and g.tap_id<0,"background freezes clock and clears input")
 g.background=false
 touch(4,p,false)

func _doorbell(id):
 var p=module.bell_position(g,f,id)
 check(Rect2(Vector2.ZERO,g.view).has_point(p),"projected 3D bell inside screen")
 touch(5,p,true)
 var cancel=InputEventScreenTouch.new()
 cancel.index=5
 cancel.position=p
 cancel.canceled=true
 g._input(cancel)
 touch(5,p,false)
 check(module.panel=="" and f.next_point==null,"cancelled intercom press")
 touch(5,p,true)
 var outside=p+Vector2(-110,75)
 drag(5,outside)
 touch(5,outside,false)
 check(module.panel=="" and f.next_point==null,"slide away does not ring or walk")
 p=module.bell_position(g,f,id)
 touch(5,p,true)
 touch(5,p,false)
 check(module.panel=="bell" and module.who==id,"direct 3D bell press")
 g.back()
 for i in 12:g._process(.05)

func _ring(id,show_units=false):
 var near=module.nearby(g,f)
 if near.is_empty():
  check(false,"missing bell "+str(id))
  return false
 if not await _press(near.id):return false
 if show_units:
  check(module.panel=="units","manual approach lists flats")
  await _snap("units")
 if module.panel=="units" and not await _press("address:ring:"+str(id)):return false
 check(module.panel=="bell" and module.who==id,"correct resident answers "+str(id))
 for i in 24:g._process(.05)
 return module.panel=="bell" and module.who==id

func _stale_invitation():
 # A press released after closing time or a change of address is stale.
 var time=g.s.time
 g.s.time=1260
 check(not module.choose(g,f,"address:enter") and not lights.opened and Calls.active(g.s)<0,"check hours again on the threshold")
 check(module.intent<0 and not module.answer.ok and not module.porches.responding,"invalidate earlier permission")
 check(module.choose(g,f,"address:later") and module.reminders.get(1)==false,"wait for an unavailable host")
 g.back()
 g.s.time=time
 for i in 6:g._process(.05)
 check(module.reminders.get(1)==true and g.sim.PEOPLE[1] in g.message,"one reminder once the host is available")
 if not await _ring(1) or not await _press("address:intent:0"):return false
 Residents.setup(g.sim)
 var resident=Moving.person(g.s,1)
 var previous=resident.home
 var old=module.address(g,1).unit
 resident.home=2
 check(not module.choose(g,f,"address:enter") and module.panel=="" and not lights.opened,"move between intent and entry invalidates bell")
 check(old not in _listed(1) and g.s.time==time and Visit.read(g.s).is_empty(),"stale invitation spends nothing")
 resident.home=previous
 g._process(.05)
 return await _ring(1) and await _press("address:intent:0")

func _failed_visit():
 var before=g.s.duplicate(true)
 var live=g.sim
 var fault=NoDisk.new(false)
 fault.s=g.s
 fault.local=true
 g.sim=fault
 var entered=module.choose(g,f,"address:enter")
 g.sim=live
 check(not entered and not fault.saved and not lights.opened,"save failure keeps player outside")
 check(g.s==before and is_same(g.s,g.sim.s),"save failure restores the existing state object")

func _visit():
 var id=1
 var before=g.s.duplicate(true)
 if not await _press(C+"menu") or not await _press(C+"people"):return false
 check(module.panel=="contacts" and f.mode=="address","clock opens address directory")
 await frame()
 for person in Residents.IDS:
  check(_at("address:select:"+str(person))!=null,"contact "+str(person))
 if not await _press("address:select:20") or not await _press("address:select:1"):return false
 await _snap("contacts")
 await _cancelled("address:go:1")
 check(module.panel=="contacts" and module.routing<0,"cancel before routing")
 if not await _press("address:go:1") or not _walk(id,false):return false
 for i in 12:g._process(.05)
 check(g.s.time==before.time and g.s.cash==before.cash and Visit.read(g.s).is_empty(),"walking is free")
 await frame()
 await _snap("door")
 check(g.hitboxes.size()==2,"clock and single nearby action")
 var point=f.point
 var stale=module.nearby(g,f).id
 f.point=f.STOPS[0][1]
 check(not module.activate(g,f,stale) and module.panel=="","bell rechecks distance")
 f.point=point
 _doorbell(id)
 if not await _ring(id,true):return false
 check(module.porches.responding and module.porches.host_id==id and module.porches.host.body.visible,"animated host on real porch")
 await _snap("welcome")
 await _measure("welcome")
 if not await _press("address:intent:0"):return false
 for i in 10:g._process(.05)
 await _cancelled("address:enter")
 check(not lights.opened and Calls.active(g.s)<0 and g.s.time==before.time,"no entry or reward on cancel")
 if not await _stale_invitation():return false
 _failed_visit()
 check(module.reminders.has(id),"a failed visit keeps the reminder")
 if not await _ring(id) or not await _press("address:intent:1"):return false
 g.toggle_language()
 await _snap("invitation-zh")
 g.toggle_language()
 if not await _press("address:enter"):return false
 if not lights.opened or lights.desk.key!="calls":return false
 check(not module.reminders.has(id),"successful entry clears the reminder")
 var until=Calls.read(g.s).until
 var room=lights.desk.game
 check(Calls.active(g.s)==id and until==g.s.time+120 and g.s.time==before.time+30,"one visit opens two hours")
 check(g.sim.greet(id)==before.friends[str(id)]+2 and Visit.used(g.s,id,Visit.OPS.find("visit")),"one friendship reward")
 check(Residents.HOMES[module.address(g,id).home] in room.place and room.who==id,"correct 3D interior")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED and _views()==2,"only the indoor viewport renders")
 check(not module.choose(g,f,"address:enter") and g.s.time==before.time+30,"ignore repeated enter")
 if not await _room("start",0) or not await _room("pick",1):return false
 var clock=lights.desk.time
 g.focus_lost()
 for i in 8:g._process(.05)
 check(lights.desk.time==clock and lights.finger<0,"no indoor playback while suspended")
 g.background=false
 if not await _room("cancel"):return false
 check(Calls.read(g.s).bits==0 and g.s.time==before.time+30,"interrupted tea has no cost")
 if not await _room("start",0) or not await _room("pick",1):return false
 for i in 300:
  g._process(.05)
  if room.elapsed>.65:break
 check(room.elapsed>.65,"two characters met at tea")
 await _snap("tea")
 for i in 120:
  if room.pick<0:break
  g._process(.05)
 check(Calls.read(g.s).bits==1 and g.s.time==before.time+45,"tea completes once")
 var inside=room.stage.viewport
 if not await _press(lights.C+"back"):return false
 await frame()
 check(not is_instance_valid(inside) and f.point==point and _views()==1 and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"return to exact doorstep")
 var ledger=JSON.parse_string(JSON.stringify(g.s))
 check(g.sim.valid(ledger) and Calls.active(ledger)==id and Calls.read(ledger).bits==1,"JSON preserves active visit")
 ledger.time=until
 check(Calls.active(ledger)<0,"two-hour window excludes endpoint")
 g.s.time=until-1
 check(Rules.eligibility(g,id).free,"one minute left is a free re-entry")
 var time=g.s.time
 var friend=g.sim.greet(id)
 var logbook=Visit.read(g.s).log.duplicate(true)
 if not await _ring(id) or not await _press("address:intent:0"):return false
 for i in 10:g._process(.05)
 if not await _press("address:enter") or not lights.opened:return false
 check(Calls.read(g.s).until==until and Calls.read(g.s).bits==1 and g.s.time==time and g.sim.greet(id)==friend and Visit.read(g.s).log==logbook,"free return retains tea and deadline")
 if not await _room("leave") or not await _room("end"):return false
 await frame()
 check(f.point==point and not lights.opened and Calls.active(g.s)<0 and not Rules.eligibility(g,id).ok,"explicit goodbye ends the visit")
 return true

func _shared_home():
 # Make a valid cohabiting save through the normal relationship gates, then
 # briefly show it in the same directory without advancing the preview game.
 var sim=g.Life.new(false)
 sim.choose_start("solo")
 sim.s.cash+=650
 var id=20
 var story=Visit.D.Stories
 sim.reward(id,10)
 sim.sleep_at(3)
 for kind in [1,2]:
  check(Rules.Friends.plan(sim,id,kind,sim.s.day),"plan an outing")
  check(not Rules.Friends.finish(sim,id,kind,Rules.Friends.PLACES[kind],true).is_empty(),"finish outing")
  sim.sleep_at(3)
 check(story.mark_read(sim,id) and not story.respond(sim,id,1).is_empty(),"write to partner")
 for i in 2:sim.sleep_at(3)
 check(story.mark_read(sim,id) and not story.collect(sim,id,story.Lines.get_story(id).place).is_empty(),"keepsake")
 sim.reward(id,15)
 check(Visit.D.express(sim,id,true) and Visit.D.book(sim,id,sim.s.day) and Visit.D.wait_until(sim,id) and Visit.D.finish(sim,id,0,true) and Visit.D.decide(sim,id,true),"dating")
 sim.rent()
 check(Visit.N.finish(sim,id,"live") and sim.valid(sim.s),"valid shared home")
 var live=g.sim
 var old=module.address(g,id)
 g.sim=sim
 g.s=sim.s
 module.tick(g,f,.05)
 var row=module.address(g,id)
 check(row.with_player and row.unit=="" and not row.has("target") and Rules.eligibility(g,id).reason=="together","cohabitant lives at player's home")
 check(_listed(id).is_empty() and not module.porches.buttons.has(id) and module.porches.buttons.size()==18,"no duplicate bell for partner")
 module.contacts(g,f)
 check(module.choose(g,f,"address:select:20") and not module.choose(g,f,"address:go:20") and module.routing<0,"partner listed with no route to former door")
 g.back()
 g.sim=live
 g.s=live.s
 module.tick(g,f,.05)
 check(_listed(id)==[old.unit] and module.porches.buttons.size()==19,"restoring single save restores one door")

func _family():
 Residents.setup(g.sim)
 var world=Residents.world(g.s)
 var a=int(world.order[0])
 var b=int(world.order[1])
 var old=Moving.person(g.s,b).home
 var home=Moving.person(g.s,a).home
 world.links[0].phase=2
 Moving.person(g.s,b).home=home
 g._process(.05)
 var one=module.address(g,a)
 var two=module.address(g,b)
 check(one.family.has(b) and two.family.has(a) and one.household==mini(a,b) and one.unit==two.unit,"cohabiting couple shares one unit")
 check(module.porches.buttons[a].pos==module.porches.buttons[b].pos,"one physical button for the household")
 Moving.person(g.s,b).home=(home+1)%4
 g._process(.05)
 one=module.address(g,a)
 two=module.address(g,b)
 check(one.family.has(b) and one.unit!=two.unit and one.home==home,"relatives can keep separate residences")
 world.links[0].phase=0
 Moving.person(g.s,b).home=old
 # Force all four home types, including the skipped ID, independently of pairing.
 var original=world.people.duplicate(true)
 for home_id in 4:
  for row in world.people:row.home=home_id
  g._process(.05)
  var units=[]
  for id in Residents.IDS:
   var row=module.address(g,id)
   check(not row.is_empty() and row.home==home_id and row.unit not in units and f.stage.can_stand(row.target,0.),"unique housing %d / %d"%[home_id,id])
   if not row.is_empty():units.append(row.unit)
 world.people=original
 g._process(.05)

func _pieces(id):
 return module.porches.buttons[id].site.node.get_node("PostAndIntercom").multimesh.instance_count

func _move():
 var d=Moving.begin(g.sim)
 if d.offer.is_empty():return false
 var o=d.offer
 var id=int(o.who)
 var old=module.address(g,id)
 if not _walk(id):return false
 var point=f.point
 var unboxed=_pieces(id)
 o.pick=0
 module.tick(g,f,.05)
 check(module.address(g,id).parcel and _pieces(id)>unboxed,"packing adds cardboard box geometry")
 o.pick=-1
 module.tick(g,f,.05)
 check(not module.address(g,id).parcel and _pieces(id)==unboxed,"cancel packing clears box")
 o.pick=0
 o.items=Moving.LOADS[int(o.van)].duplicate()
 g._process(.05)
 check(module.address(g,id).unit==old.unit and Rules.profile(g,id).packing,"offer and packing retain old door")
 var person=Moving.person(g.s,id)
 var money=person.money
 person.money=0
 var before=g.s.duplicate(true)
 check(not Moving.settle(g.sim,d,true) and g.s==before and module.address(g,id).unit==old.unit,"failed handover rolls back")
 person.money=money
 check(Moving.settle(g.sim,d,true) and not Moving.settle(g.sim,d,true),"one real Moving Day handover")
 for i in 4:g._process(.05)
 var now=module.address(g,id)
 check(now.moved and now.home==int(o.want) and now.unit!=old.unit and now.target!=old.target,"home and plaque changed")
 check(module.porches.buttons[id].site.node.name=="Porch_"+now.key,"new physical intercom")
 check(_listed(id)==[now.unit] and f.point==point and not module.choose(g,f,"address:ring:"+str(id)),"old plaque removed, stale ring ignored")
 var record=JSON.parse_string(JSON.stringify(g.s))
 var restored=Rules.profile({"s":record,"sim":g.sim},float(id))
 check(g.sim.valid(record) and restored.home==now.home and restored.moved and restored.previous_home==old.home,"resident index and moving log survive JSON")
 if not _walk(id):return false
 await _snap("new-home")
 var packed=_pieces(id)
 var day=g.s.day
 # Vary only the calendar to isolate the visual expiry from unrelated moves.
 g.s.day=day+1
 module.tick(g,f,.05)
 check(module.address(g,id).parcel and _pieces(id)==packed,"box remains for the next day")
 g.s.day=day+2
 module.tick(g,f,.05)
 check(not module.address(g,id).parcel and _pieces(id)<packed,"box removed after two days")
 g.s.day=day
 module.tick(g,f,.05)
 return true

func _quality(level):
 var old=module.container
 var stage=f.stage
 f.quality=level
 f.rebuild(g)
 await frame()
 check(not is_instance_valid(old) and not is_instance_valid(stage) and _views()==1,"release before rebuild "+str(level))
 check(module.container.get_parent()==f.stage and f.stage.find_children("AddressPorches","Node3D",true,false).size()==1,"one set of porches after rebuild")
 check(f.stage.quality==level and f.guide.NAMES.size()==33,"quality switch preserves guide")
 if level==0:check(f.stage.reflection==null,"no low-end reflection")

func exercise():
 _directory()
 _schedule()
 _performers()
 check(module.navigate(g,f,1),"start manual takeover")
 if not await _press("address:stop"):return false
 check(module.routing<0 and f.guide.destination<0 and f.mode=="walk","stop a route")
 if not await _visit():return false
 # Begin a real crossing from the existing west-side scenic stop.
 f.jump(g,2)
 if not _walk(17):return false
 check(crossed,"used the traffic signal")
 if not visual:
  for id in Residents.IDS:
   if id in [1,17]:continue
   if not _walk(id):return false
  check(arrivals==19,"walked to every resident")
 _shared_home()
 _family()
 if not await _move():return false
 await _quality(2)
 g.s.time=1300
 g.toggle_language()
 check(g.language.chinese and g.language.path=="","Chinese without a stored preference")
 if not _walk(1):return false
 var before=g.s.duplicate(true)
 if not await _ring(1):return false
 check(Rules.eligibility(g,1).reason=="night" and not module.choose(g,f,"address:enter"),"night caller cannot enter")
 await _snap("night-zh")
 await _measure("night")
 check(not lights.opened and g.s.time==before.time and g.s.friends==before.friends and Calls.read(g.s)==Calls.read(before),"no charge for an unanswered bell")
 if not await _press("address:later"):return false
 check(module.later and module.reminders.has(1) and not module.porches.responding,"marked for later, house stays closed")
 if module.panel!="":g.back()
 await _quality(0)
 g.s.time=555
 for i in 8:g._process(.05)
 await _snap("low-zh")
 module.contacts(g,f)
 await _snap("contacts-zh")
 g.back()
 check(f.mode=="walk" and module.panel=="" and g.language.chinese,"return from directory keeps locale")
 return true
