extends "res://tools/bay33/drive/play.gd"

const Rules=preload("res://scripts/features/bay33/drive/rules/drive.gd")
var peak=0
var saves=0
var original={}
var disk=false

func shot(label):
 if not visual:return
 # Flush the main and reflected views without advancing physics between them.
 for i in 3:
  g.ui.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)
 var img=root.get_texture().get_image()
 var name="q%d-%s-%s"%[coast.quality,"zh" if g.language.chinese else "en",label]
 check(img!=null and img.save_jpg(out+name+".jpg",.94)==OK,"capture "+name)
 var draws=coast.stage.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var reflection=coast.stage.reflection
 var mirror=reflection.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) if reflection else 0
 print("Drive shot ",name," draws=",draws," mirror=",mirror," nodes=",get_node_count())
 check(draws>0,"rendered town "+name)
 peak=maxi(peak,draws)

func census(phase):
 var views=root.find_children("*","SubViewport",true,false).size()
 var nodes=get_node_count()
 print("Drive ",phase," nodes=",nodes," views=",views)
 return [nodes,views]

func settle():
 for i in 3:await process_frame

func road_audit():
 # World routes every half metre with a complete footprint. Keep north of
 # the planters at the South Harbor entrance, then follow Bay.bend.
 var total=0
 for row in coast.stage.district.ZS:
  var blocked=[]
  for n in range(10,281):
   var x=n*.5
   var shift=1.28*(1.-smoothstep(12.,23.,x)) if row==12. else 0.
   var p=Roads.Bay.along(Vector2(x,row-shift))
   var slope=Roads.Bay.bend(x+.5)-Roads.Bay.bend(x-.5)
   var reason=m.rules.blocked(coast,p,-PI*.5-atan(slope))
   total+=1
   if reason!="":blocked.append([p,reason])
  check(blocked.is_empty(),"row "+str(row)+" blocked="+str(blocked))
 for x in [32.,68.,104.,140.]:
  var blocked=[]
  for n in range(-156,25):
   var p=Roads.Bay.along(Vector2(x,n*.5))
   var reason=m.rules.blocked(coast,p,0.)
   total+=1
   if reason!="":blocked.append([p,reason])
  check(blocked.is_empty(),"column "+str(x)+" blocked="+str(blocked))
 print("Drive swept ",total," samples on 4 curved rows and 4 links")
 check(total==1808 and coast.guide.NAMES.size()==33,"roads and original destinations")
 var forbidden=[Vector2(9.04,0),Vector2(-8.35,-29),Vector2(-16,-48),Vector2(86,-33),
  Vector2(1,-85),Vector2(1,20),Vector2(15,0),Vector2(-71,168),Vector2(210,-50)]
 for span in Roads.Bay.SPANS:forbidden.append(span[0].lerp(span[1],.5))
 for v in forbidden:
  check(not Roads.road(v) and m.rules.blocked(coast,v,0.)!="","off limits "+str(v))
 check(m.rules.blocked(coast,Vector2(8.,12.),-PI*.5)=="Obstacle","planters remain solid")
 check(m.rules.blocked(coast,Vector2(5.16,-10.5),0.)=="Traffic","parked SUV or car")
 check(m.rules.blocked(coast,Vector2(5.42,-57.5),0.)=="Pump","pump edge")
 check(m.rules.blocked(coast,BAY,0.)=="","clear central bay")
 check(m.rules.inside(BAY,0.) and not m.rules.inside(BAY,deg_to_rad(10.)),"straight only")
 check(not m.rules.inside(BAY+Vector2(0.,2.),0.) and not m.rules.inside(BAY+Vector2(.5,0.),0.),"full footprint only")
 check(not m.rules.inside(BAY+Vector2(.4,0.),.1),"one corner outside despite centre inside")

func snapshot():
 return [g.s.cash,m.rules.fuel,m.rules.dirt,m.rules.progress,
  g.s.extensions.lights.drive.duplicate(true),m.car.paint,m.engine,m.grip]

func fail_save():
 saves+=1
 return false

func interrupted():
 var before=snapshot()
 var old_cash=g.s.cash
 g.s.cash=7
 for code in [KEY_F,KEY_H]:
  stroke(code)
  check(m.service=="" and g.s.cash==7 and m.hint=="Not enough cash","insufficient funds "+str(code))
 g.s.cash=old_cash
 check(snapshot()==before,"no service changes for short wallet")
 stroke(KEY_H)
 advance(22)
 check(m.service=="wash" and m.ratio>0. and snapshot()==before,"no early debit")
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var pos=coast.point
 key(KEY_W)
 advance(6)
 check(m.paused and m.service=="" and snapshot()==before and pos==coast.point,"pause cancels unpaid wash")
 check(coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street sleeps")
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 advance(3)
 check(not m.paused and not m.throttle and coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume without stale inputs")
 stroke(KEY_F)
 advance(6)
 button("cancel")
 check(snapshot()==before and m.service=="","explicit cancel")
 stroke(KEY_H)
 g.back()
 check(snapshot()==before and m.service=="" and m.driving,"back during service cancels first")
 m.save_override=fail_save
 for code in [KEY_F,KEY_H]:
  stroke(code)
  stroke(code)
  advance(90)
  check(snapshot()==before and m.service=="" and m.hint=="Save failed","failed save restored cash and vehicle")
 check(saves==2,"repeated key presses cannot double commit")
 m.save_override=Callable()
 var state={"fuel":m.rules.fuel,"dirt":m.rules.dirt,"progress":m.rules.progress}
 check(Rules.valid(JSON.parse_string(JSON.stringify(state)),g.s),"session JSON")
 for item in [["fuel",-1],["fuel",101],["fuel",NAN],["dirt",1.1],["progress",2],["progress",8],["progress",1.5],["progress",true]]:
  var bad=state.duplicate()
  bad[item[0]]=item[1]
  check(not Rules.valid(bad,g.s),"reject "+str(item))
 check(m.rules.can_service(g,"free")=="Invalid service","unknown service denied")

func layout():
 var areas=m.buttons(g)
 for op in areas:
  check(Rect2(Vector2.ZERO,g.view).encloses(areas[op]),"reachable "+op)
  for other in areas:
   if str(op)<str(other):check(not areas[op].intersects(areas[other]),"separate "+op+" / "+other)

func manoeuvres():
 touch("go",6,true)
 touch("right",7,true)
 advance(5)
 check(m.throttle and m.steer>0. and coast.heading<0. and g.joystick_id<0 and g.tap_id<0 and g.held.is_empty(),"pedal and wheel isolated")
 stroke(KEY_R)
 check(m.rules.gear==1 and m.hint=="Stop first","no shift while moving")
 touch("right",7,false,true)
 advance(5)
 check(m.throttle and is_zero_approx(m.steer),"cancel one pointer")
 var drag=InputEventScreenDrag.new()
 drag.index=6
 drag.position=m.buttons(g).brake.get_center()
 g._input(drag)
 advance(14)
 check(m.brake and not m.throttle and m.speed==0. and m.rules.gear==1,"slide to brake without reversing")
 touch("brake",6,false)
 var start=m.camera
 var click_event=InputEventMouseButton.new()
 click_event.position=m.buttons(g).camera.get_center()
 click_event.button_index=MOUSE_BUTTON_LEFT
 for down in [true,false]:
  click_event.pressed=down
  g._input(click_event)
 check(m.camera==(start+1)%3,"mouse camera")
 stroke(KEY_C)
 check(m.camera==2,"keyboard high view")
 stroke(KEY_C)
 touch("go",2,true)
 touch("left",3,true)
 g.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 advance(5)
 check(not m.paused and not m.throttle and m.steer==0. and m.speed==0.,"focus loss cleared both owners")

# Boundary fixtures below deliberately place the player and one real resident.
# The acceptance route and the assist run use only events from the café.
func place(at,yaw=0.):
 m.rules.relocate()
 m.speed=0.
 m.steer=0.
 coast.point=at
 coast.heading=yaw
 coast.stage.update(0.,at,yaw,false,true)

func hazards():
 var j=coast.stage.traffic.junction
 place(Vector2(4.72,-19.))
 j.phase=j.WALK
 j.elapsed=0.
 key(KEY_W)
 advance(43)
 var nose=coast.point.y-Roads.LENGTH
 check(m.speed==0. and m.hint=="Red light" and nose>=Roads.CROSSING+2.47 and nose<Roads.CROSSING+2.6,"stop before red "+str(nose))
 await shot("red")
 j.phase=j.GREEN
 j.elapsed=0.
 advance(17)
 key(KEY_W,false)
 check(coast.point.y< -26. and m.speed>0.,"green resumes")
 place(Vector2(4.72,-25.))
 var actor=coast.town.actors[0].body
 var old=actor.transform
 var shown=actor.visible
 m.speed=3.
 key(KEY_W)
 for i in 15:
  actor.visible=true
  actor.position=Vector3(6.24-i*.12,0.,-29.)
  advance(1)
  if m.hint=="Pedestrians" and m.speed==0.:break
 check(m.speed==0. and m.hint=="Pedestrians" and coast.point.y-Roads.LENGTH> -28.61,"yield to crossing resident")
 actor.transform=old
 actor.visible=shown
 advance(8)
 key(KEY_W,false)
 check(m.speed>0.,"resident clear")
 var distances=[]
 # Keep both runs on an empty shoulder away from the pedestrian crossing.
 var at=Vector2(4.72,-35.5)
 for light in [0,2]:
  coast.preview=light
  coast.sync_light(g)
  place(at)
  m.speed=8.
  key(KEY_S)
  advance(20)
  key(KEY_S,false)
  distances.append(at.distance_to(coast.point))
  check(m.speed==0. and m.car.beam.visible==(light==2),"dry and rain lights")
 check(distances[1]>distances[0]+.4,"wet braking distance")
 print("Drive stops red nose=",nose," dry/rain m=",distances)
 coast.preview=0
 coast.sync_light(g)
 place(Vector2(3.37,-59.))
 stroke(KEY_R)
 check(m.rules.distance_to_obstacle(coast,coast.point,0.)<2.8,"bollard in sensor range")
 touch("go",8,true)
 advance(43)
 touch("go",8,false)
 check(m.hint=="Bollard" and m.speed==0. and coast.point.y+Roads.LENGTH< -54.62 and not m.rules.docked,"rear corner caught by post")
 stroke(KEY_T)
 check(m.rules.gear==1 and m.rules.blocked(coast,coast.point,coast.heading)=="" and coast.point.x!=3.37,"recover to legal lane")
 m.rules.fuel=.001
 key(KEY_W)
 advance(16)
 key(KEY_W,false)
 check(m.speed==0. and m.rules.fuel==0. and m.hint=="Empty tank","empty tank coasts to stop")
 stroke(KEY_P)
 await frame()
 check(coast.mode=="walk" and coast.stage.can_stand(coast.point,coast.heading) and not Roads.road(coast.point),"empty tank cannot trap driver")

func assisted():
 stroke(KEY_G)
 check(m.assist.active,"steering assist engaged")
 key(KEY_W)
 for i in 850:
  advance(1)
  if i==90:await shot("assist")
  if coast.point.y< -60. and m.speed==0.:break
 key(KEY_W,false)
 print("Drive assist forward ",coast.point," yaw=",coast.heading," v=",m.speed," hint=",m.hint)
 if not check(m.speed==0. and m.rules.aligned(coast.point,coast.heading),"assist stops aligned"):return false
 stroke(KEY_R)
 key(KEY_W)
 for i in 140:
  advance(1)
  if m.rules.docked:break
 key(KEY_W,false)
 print("Drive assist parked ",coast.point," yaw=",coast.heading," v=",m.speed," hint=",m.hint)
 return check(m.rules.docked and m.speed==0.,"assist reverse")

func quality(level):
 var old=coast.stage
 var car=m.car
 coast.quality=level
 coast.rebuild(g)
 await settle()
 check(not is_instance_valid(old) and not is_instance_valid(car) and not m.driving and coast.mode=="walk","safe rebuild "+str(level))
 check(coast.stage.quality==level and coast.stage.can_stand(coast.point,coast.heading),"new stage ready")
 coast.jump(g,0)
 return await take_car()

func drive_away():
 var cash=g.s.cash
 var from=coast.point
 button("shift")
 if not check(m.rules.gear==1 and m.rules.docked,"D selected before moving"):return false
 key(KEY_W)
 advance(22)
 key(KEY_W,false)
 key(KEY_S)
 advance(14)
 key(KEY_S,false)
 check(not m.rules.docked and m.rules.progress==7 and m.speed==0. and coast.point.y<from.y-3.,"leave after both services")
 stroke(KEY_P)
 await frame()
 return check(coast.mode=="walk" and coast.stage.can_stand(coast.point,coast.heading) and not Roads.road(coast.point) and g.s.cash==cash,"free curb stop after departure")

func shopping_street():
 # Reset to the original café stop and wait for a northbound gap. From
 # pickup onward only key events drive the right turn and the shopping bend.
 coast.preview=0
 coast.sync_light(g)
 coast.jump(g,0)
 for i in 140:
  if m.rules.blocked(coast,Vector2(1.86,0.),0.)=="":break
  advance(1)
 if not drive.open(g,coast,{}):return false
 var held={}
 var east=false
 var error=0.
 var captured=false
 var radius=4.8/(1.72+.15*m.grip)
 for i in 1050:
  var x=coast.point.x
  var z=coast.point.y
  if z<=-18.+radius+.25:east=true
  var target=-PI*.5 if east else 0.
  if x>=4.25:
   target-=clampf(atan2(-18.+Roads.Bay.bend(x+3.4)-z,3.4),-.48,.48)
  if x>7.:error=maxf(error,absf(z+18.-Roads.Bay.bend(x)))
  var turn=coast.heading-target-.12*m.steer*absf(m.steer)
  var stop=x>=46.
  var inputs={KEY_W:m.speed<3.5 and not stop,KEY_S:stop,KEY_D:turn>.018,KEY_A:turn<-.018}
  for k in inputs:
   if inputs[k]!=held.get(k,false):key(k,inputs[k])
  held=inputs
  advance(1)
  if x>34. and not captured:
   captured=true
   await shot("shops")
  if stop and m.speed==0.:break
 for k in held:
  if held[k]:key(k,false)
 print("Drive shops ",coast.point," metres=",m.metres," lateral error=",error," last hint=",m.hint)
 coast.preview=2
 coast.sync_light(g)
 return check(coast.point.x>=46. and error<1. and m.speed==0.,"turn right and follow bent shopping street")

func curb_sweep():
 # Ordinary parking snaps to the curb, unlike a completed reverse manoeuvre.
 # At every half metre near the pump, reject a parked body over any fixture.
 for i in range(-126,-100):
  if not drive.open(g,coast,{}):return check(false,"pickup during curb sweep")
  place(Vector2(BAY.x,i*.5))
  stroke(KEY_P)
  var safe=coast.mode=="walk" and coast.stage.can_stand(coast.point,coast.heading)
  if is_instance_valid(m.car):
   var p=Vector2(m.car.position.x,m.car.position.z)
   var half=Roads.bounds(m.car.rotation.y)
   var box=Rect2(p-half,2.*half)
   safe=safe and not box.intersects(Rect2(BAY-Rules.HALF,2.*Rules.HALF))
   safe=safe and not box.intersects(Rect2(Rules.PUMP-Rules.PUMP_HALF,2.*Rules.PUMP_HALF))
   for post in Rules.POSTS:safe=safe and not box.grow(Rules.POST_RADIUS).has_point(post)
  check(safe,"curb parking clear of pump and posts at "+str(i*.5))
 return drive.open(g,coast,{})

func exercise():
 if not await take_car(true):return false
 check(m.car.paint==2 and m.grip==1 and m.engine==1,"actual upgrades in street")
 original=g.s.extensions.lights.drive.duplicate(true)
 layout()
 road_audit()
 if not await route():return false
 layout()
 await shot("services")
 interrupted()
 if not await service():return false
 await shot("clean")
 var paid=snapshot()
 stroke(KEY_F)
 stroke(KEY_H)
 check(paid==snapshot() and m.service=="" and original==g.s.extensions.lights.drive,"no duplicate charge, paint and tuning intact")
 if disk:
  var cold=Life.new(true,slot)
  # Nested JSON values load as floats. Compare against the same round-trip.
  check(cold.source=="primary" and cold.s.cash==g.s.cash and cold.s.extensions.lights.drive==JSON.parse_string(JSON.stringify(original)),"reopen actual guest save")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))) and not g.s.extensions.lights.has("bay33_drive"),"unchanged schema")
 if not await leave_and_return():return false
 if not await take_car():return false
 manoeuvres()
 await hazards()
 # The actual language switch works with smoke preferences in memory.
 if not await tap(H+"menu") or not await tap(H+"language") or not await tap(H+"menu"):return false
 check(g.language.chinese and g.language.path=="","Chinese from street")
 if not await quality(0):return false
 if not await assisted():return false
 coast.preview=2
 advance(8)
 layout()
 await shot("night")
 if not await service():return false
 if not await drive_away() or not await shopping_street() or not curb_sweep():return false
 if not await quality(2):return false
 # Repeat the final approach in rain at high detail, including both services.
 place(BAY+Vector2(0,-4.5))
 button("shift")
 touch("go",6,true)
 advance(42)
 touch("go",6,false)
 key(KEY_S)
 advance(10)
 key(KEY_S,false)
 if not check(m.rules.docked,"high detail rain reverse"):return false
 return await service()

func run():
 visual="--visual" in flags
 if visual and DisplayServer.get_name()=="headless":
  quit(2)
  return
 if not await boot():return
 var base=ProjectSettings.globalize_path("user://")
 # Disk tests and shots only in a sandboxed HOME. The interactive host
 # stays memory-only, even if run outside the QA wrapper.
 if base.begins_with("/private/tmp/") or base.begins_with("/tmp/"):
  if files().any(func(p):return FileAccess.file_exists(p)):
   quit(2)
   return
  disk=true
  g.sim.path=slot
  g.sim.local=true
  g.sim.save()
  check(g.sim.saved and g.sim.source=="primary","isolated disk save")
 if visual:
  var size=DisplayServer.window_get_size()
  out=base.path_join("drive/%dx%d/"%[size.x,size.y])
  if not disk or DirAccess.make_dir_recursive_absolute(out)!=OK:
   printerr("Use a temporary HOME in /private/tmp for screenshots")
   quit(2)
   return
  print("Drive captures ",out)
 print("Drive test disk=",disk," view=",g.view)
 var before=census("before driving")
 check(await exercise(),"all drive exercises")
 var during=census("before release")
 var car=m.car
 drive.release()
 drive.release()
 await settle()
 var after=census("after release")
 check(not is_instance_valid(car) and not coast.motor.driving and coast.mode=="walk" and coast.motor!=m,"release restores legacy motor")
 check(after[1]==during[1] and after[1]==before[1],"no extra viewport")
 print("Drive peak visible draws=",peak)
 if disk:
  g.sim.local=false
  clean()
 await finish("Bay33 drive")
