extends "res://tools/coast_stories_test.gd"

const Roads=preload("res://scripts/features/coast_motor_roads.gd")

func open_shop():
 return await enter() and await tap(C+"explore") and await tap(C+"city") and await tap(C+"drive")

func pedal(op,id,down):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=coast.motor.buttons(g)[op].get_center()
 e.pressed=down
 g._input(e)

func frames(count):
 for i in count:g._process(.05)

func geometry():
 for z in coast.stage.district.ZS:
  for x in range(8,142,3):
   var v=Roads.Bay.along(Vector2(x,z))
   check(Roads.road(v),"bent streets "+str(v))
   var slope=Roads.Bay.bend(x+.5)-Roads.Bay.bend(x-.5)
   var cause=Roads.blocked(coast.stage,v,-PI*.5-atan(slope))
   if x==8 and z==12.:
    check(cause=="Obstacle","South Harbor planters")
    check(Roads.blocked(coast.stage,v-Vector2(0,1.28),-PI*.5)=="","room north of planters")
   else:check(cause=="","centre at "+str(v)+" "+cause)
 for x in [32.,68.,104.,140.]:
  for z in range(-78,13,2):
   var v=Roads.Bay.along(Vector2(x,z))
   check(Roads.road(v) and Roads.blocked(coast.stage,v,0.)=="","inner road "+str(v))
 for v in [Vector2(-16,-48),Vector2(9,0),Vector2(80,-33),Vector2(1,-85),Vector2(15,0),Vector2(148,-86)]:
  check(not Roads.road(v),"pedestrian district "+str(v))
 check(Roads.blocked(coast.stage,Vector2(5.16,-10.5),0.)=="Traffic","parked collision")
 check(Roads.blocked(coast.stage,Vector2(-5.9,0),PI*.5)=="Curb","shore collision")
 check(Roads.pedestrian(Vector2.ZERO,0.,[Vector2(1,1)]),"yield beside a resident")
 check(not Roads.pedestrian(Vector2.ZERO,0.,[Vector2(1.6,1)]),"room to pass")

func circuit():
 if not await open_shop():return false
 var game=host.desk.game
 var circuit=game.circuit
 if not check(circuit and circuit.viewport.own_world_3d,"3D workshop"):return false
 var track=circuit.world.get_node_or_null("SeasideTrack")
 check(track and track.global_position==Vector3.ZERO,"circuit ground stays in world space")
 for marker in circuit.signs:check(marker.get_child(0).mesh.get_aabb().size.x<12.,"gate mesh has only its two flags")
 await capture("garage")
 if not await press("paint",2) or not await press("tune","eng") or not await press("tune","grip"):return false
 await capture("sun")
 check(circuit.car.paint==2 and host.desk.data.eng==1 and host.desk.data.grip==1,"paint and mods")
 if not await press("drive",1):return false
 frames(14)
 await capture("track")
 check(game.trial and game.cx>265 and circuit.car.position.distance_to(circuit.point(game.cx,game.cy,.031))<.02,"rendered lap position")
 if not await press("view"):return false
 await capture("chase")
 check(game.chase and circuit.cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"chase view")
 if not await press("pause"):return false
 var x=game.cx
 frames(18)
 check(game.cx==x and game.mode=="pause","paused physics")
 if not await press("garage"):return false
 var cash=g.s.cash
 var clock=g.s.time
 if not await press("street"):return false
 await frame()
 check(not circuit.viewport and g.s.cash==cash and g.s.time==clock,"no extra street charge, circuit released")
 return check(g.page==coast.PAGE and coast.mode=="motor" and coast.motor.driving and not coast.stage.family.show_pair,"street car")

func highway():
 var m=coast.motor
 check(m.car.paint==2 and m.engine==1 and m.grip==1,"tune follows the driver")
 await capture("avenue")
 for target in m.buttons(g).values():
  check(Rect2(Vector2.ZERO,g.view).encloses(target),"dashboard reachable")
 var old=coast.point
 pedal("go",5,true)
 frames(16)
 pedal("right",6,true)
 frames(4)
 check(m.throttle and m.steer>0. and coast.heading<0. and coast.point.distance_to(old)>1.,"two fingers")
 pedal("right",6,false)
 frames(3)
 check(m.throttle and m.steer==0.,"independent steering release")
 pedal("go",5,false)
 pedal("brake",5,true)
 frames(30)
 check(m.speed==0. and m.brake and m.rules.gear==1,"brake holds the car without reversing")
 pedal("brake",5,false)
 pedal("shift",5,true)
 pedal("shift",5,false)
 check(m.rules.gear==-1,"shift to reverse when stopped")
 pedal("go",5,true)
 frames(6)
 check(m.speed<0 and m.throttle,"accelerate in reverse")
 pedal("go",5,false)
 frames(30)
 check(m.speed==0. and not m.throttle and not m.brake,"coasting to stop")
 pedal("shift",5,true)
 pedal("shift",5,false)
 check(m.rules.gear==1,"shift back to drive")
 if not await tap(H+"camera"):return false
 await capture("hood")
 if not await tap(H+"camera"):return false
 await capture("high")
 if not await tap(H+"camera"):return false
 pedal("go",5,true)
 pedal("left",6,true)
 frames(4)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 frames(15)
 check(m.paused and not m.brake and not m.throttle and not m.steer and m.speed==0.,"focus loss clears pedals")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not m.paused,"resume with neutral controls")
 coast.preview=2
 frames(9)
 await capture("rain")
 check(m.car.beam.visible and coast.stage.rain,"lit rain")
 coast.preview=0
 if not await tap(H+"park"):return false
 await capture("walk")
 check(coast.mode=="walk" and coast.stage.family.show_pair and not m.driving and coast.stage.travel=="walk","walk restored")
 check(g.hitboxes.size()<=2,"one nearby action")
 check(coast.stage.can_stand(coast.point,coast.heading),"safe pavement")
 old=coast.point
 touch_at(g.joy_origin()+Vector2(0,-40),true)
 frames(9)
 touch_at(g.joy_origin()+Vector2(0,-40),false)
 check(coast.point.distance_to(old)>.25,"walk after parking")
 return true

func obstacles():
 var m=coast.motor
 coast.point=Vector2(8.3,-21.9)
 if not m.start(g,coast):return false
 var s=coast.stage
 var j=s.traffic.junction
 coast.point=Vector2(4.8,-23.)
 coast.heading=0.
 j.phase=j.WALK
 j.elapsed=0.
 pedal("go",1,true)
 frames(23)
 check(m.hint.begins_with("Red light") and coast.point.y>=-24.7,"red stops before crossing "+str(coast.point))
 j.phase=j.GREEN
 j.elapsed=0.
 frames(22)
 check(coast.point.y< -26.5,"green resumes")
 pedal("go",1,false)
 coast.point=Vector2(5.1,-4.8)
 coast.heading=0.
 m.speed=12.
 frames(10)
 check(m.speed==0. and coast.point.y> -6.4,"no tunneling through parked car")
 coast.point=Vector2(-5.15,12.)
 coast.heading=PI
 pedal("go",2,true)
 frames(32)
 pedal("go",2,false)
 check(coast.point.y<15.99 and m.speed==0.,"avenue end")
 coast.back(g)
 coast.point=Roads.Bay.along(Vector2(49,-18))
 if not m.start(g,coast):return false
 await capture("shops")
 check(absf(coast.point.x-49.)<8.8,"summon near a shopping street")
 g.back()
 await frame()
 return check(coast.mode=="walk" and coast.stage.can_stand(coast.point,coast.heading),"back to sidewalk")

func exercise():
 await setup()
 # This route exercises the activity after certification. Admission is tested separately.
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("wheels"),3)
 geometry()
 if not await circuit() or not await highway() or not await obstacles():return false
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"JSON safe")
 g.sim.save()
 coast=null
 host=null
 await unload()
 await setup()
 if not await open_shop():return false
 check(host.desk.data.paint==2 and not coast.motor.driving,"paint saved, no car left running")
 host.release(g)
 return true

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="user://coast_motors_tablet/" if "--tablet" in flags else "user://coast_motors/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"round trip")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast Motors: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
