extends "res://tools/coast_test.gd"

const OUT="res://output/coast_0214/"
func capture(label,orbit):
 if not visual:return
 var stage=f.stage
 stage.zoom=3.
 stage.elevation=.13
 stage.orbit=orbit
 stage._camera(f.point,f.heading,1.)
 for i in 2:
  await process_frame
  RenderingServer.force_draw(false)
 check(stage.viewport.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 var stage=f.stage
 var rig=stage.family
 var a=rig.family[0]
 var obstacles=stage.obstacles.size()
 f.heading=0.
 f.point=Vector2(8.61,1.22)
 stage.update(.04,f.point,f.heading,false,true)
 rig.set_travel("bike")
 var bike=rig.cycle
 check(bike.visible and bike.wheels.size()==2 and stage.obstacles.size()==obstacles,"bike rides without registering obstacles")
 await capture("cycle_side",-1.57)
 await capture("cycle_face",-2.43)
 var gap=0.
 var spin=bike.roll
 for step in 90:
  f.heading+=.036
  f.point+=Vector2.UP.rotated(-f.heading)*.128
  rig.tick(.021,f.point,f.heading,true,stage.cam.position)
  check(a.body.transform.is_equal_approx(bike.transform),"follow turn %d"%step)
  for i in 2:
   var mirror=Vector3(-1 if i==0 else 1,1,1)
   var grip=contact(a,rig.L_ARM if i==0 else rig.R_ARM,rig.RIGHT_PALM*mirror)
   gap=maxf(gap,grip.distance_to(bike.to_global(bike.GRIP*mirror)))
   var ankle=a.rig.get_bone_global_pose(a.bone[rig.L_LEG+2 if i==0 else rig.R_LEG+2])
   var sole=a.rig.to_global(ankle*Vector3(0,-.119,-.092))
   gap=maxf(gap,sole.distance_to(bike.pedals[i].to_global(Vector3(0,.017,0))))
 check(gap<.002,"handle and pedal contact through turns "+str(gap))
 check(bike.roll!=spin,"wheels turn")
 spin=bike.roll
 for i in 90:rig.tick(.05,f.point,f.heading,false,stage.cam.position)
 check(bike.roll==spin and a.body.transform.is_equal_approx(bike.transform),"idle on saddle")
 rig.set_visible(false)
 check(not bike.visible,"bike hidden in photo")
 rig.set_visible(true)
 check(bike.visible,"bike restored")
 rig.set_travel("run")
 check(not bike.visible and a.rig.get_bone_pose_position(a.bone[rig.L_LEG])==a.rig.get_bone_rest(a.bone[rig.L_LEG]).origin,"dismount restores hips")
 f.heading=0.
 f.point=Vector2(8.61,1.55)
 stage.update(.14,f.point,f.heading,true,true)
 var air=false
 var stance=false
 var captured=false
 for i in 80:
  f.point.y-=rig.RUN_STRIDE/80.
  rig.tick(.005,f.point,f.heading,true,stage.cam.position)
  var h=minf(a.rig.get_bone_global_pose(a.bone[rig.L_LEG+2]).origin.y,a.rig.get_bone_global_pose(a.bone[rig.R_LEG+2]).origin.y)
  air=air or h>.17
  stance=stance or h<.12
  check(h>=.118 and h<.28,"running gait %d"%i)
  if not captured and a.phase>.88:
   await capture("running",-2.)
   captured=true
 check(air and stance,"running has flight and planted phases")
 rig.set_travel("walk")
 check(a.rig.get_bone_pose_rotation(a.bone[rig.ROOT]).is_equal_approx(Quaternion.IDENTITY),"walk upright")
 rig.set_travel("bike")
 check(bike==rig.cycle and stage.obstacles.size()==obstacles,"reuse bike")
 # A switchback pitches the frame and both feet with the wheel contacts.
 var hill=Vector2(-104,-118.33)
 for heading in [1.44,-1.70]:
  stage.update(.05,hill,heading,true,true)
  check(absf(bike.rotation.x)>.07 and bike.transform.is_equal_approx(a.body.transform),"rider on grade")
  for wheel in bike.wheels:
   var hub=wheel.global_position
   var floor_y=stage.ground_height(Vector2(hub.x,hub.z))
   check(absf(hub.y-floor_y-bike.RADIUS)<.018,"wheel contact on grade")
 rig.set_travel("walk")
 stage.update(.05,hill,f.heading,false,true)
 check(absf(a.body.rotation.x)<.001,"stand upright after a hillside dismount")
 stage.update(.05,f.point,f.heading,false,true)
 stage.set_companion(true)
 rig.set_travel("bike")
 rig.tick(.02,f.point,f.heading,false,stage.cam.position)
 check(rig.travel_style=="walk" and not bike.visible and grip_gap()<.002,"family holds hands on foot")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast cycle tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))
