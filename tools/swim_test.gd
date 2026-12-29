extends "res://tools/coast_test.gd"

# Headless, isolated outdoor scene. Cross both foam lines with exactly the
# same motion code that handles the joystick. Never mount a second world.
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 root.size=Vector2i(1544,696)
 await process_frame
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 for i in 3:await frame()
 var stage=f.stage
 var s=stage.swim
 check(s.enabled and s.contains(s.SHORE) and not s.wet(s.SHORE),"main channel overlaps dry beach")
 check(stage.can_stand(s.EAST,0.) and not s.wet(s.EAST),"other channel overlaps dry beach")
 check(s.deep(s.BUOY) and stage.can_stand(s.BUOY,0.),"swimmer can reach marker")
 check(stage._blocked(s.BUOY) and not stage.district.contains(s.BUOY),"water excluded from pedestrian graph")
 for p in [Vector2(-24.06,-66.38),Vector2(-31.54,-65.51),Vector2(-18.6,-64.),Vector2(-27.,s.PIER_Z),Vector2(-48,-92)]:
  check(not stage.can_stand(p,0.),"reef, pier and mooring remain clear "+str(p))
 for p in [Vector2(-31,-69),Vector2(-21.5,-68.6),Vector2(-34,-87),Vector2(-25,-82),Vector2(-20,-89)]:
  check(s.deep(p),"water at patrol site "+str(p))
 stage.travel="bike"
 check(not stage.can_stand(s.BUOY,0.),"bike stays ashore")
 stage.travel="walk"
 s.allowed=false
 check(not stage.can_stand(s.BUOY,0.),"no crossing while guided")
 s.allowed=true
 var actor=stage.family.family[0]
 var rig=actor.rig
 var before=stage.get_child_count()
 stage.orbit=0.
 for beach in [s.SHORE,s.EAST]:
  var end=Vector2(beach.x,s.BUOY.y)
  var p=beach
  var gap=0.
  var heading=0.
  var safe=true
  var min_face=INF
  var near=INF
  var far=-INF
  for target in [end,beach]:
   var steps=0
   while p.distance_to(target)>.09 and steps<370:
    steps+=1
    var move=stage.walk(p,heading,p.direction_to(target),.04)
    if p==move[0]:break
    gap=maxf(gap,absf(stage.ground_height(p)-stage.ground_height(move[0])))
    p=move[0]
    heading=move[1]
    stage.update(.04,p,heading,true)
    if s.deep(p):
     var eye=actor.body.global_transform*(rig.get_bone_global_pose(actor.bone[1])*Vector3(0.,.31,-.27))
     min_face=minf(min_face,eye.y-s.SEA)
     var palm=rig.get_bone_global_pose(actor.bone[9])*(Vector3.DOWN*.18)
     near=minf(near,palm.z)
     far=maxf(far,palm.z)
     if not stage.cam.is_position_in_frustum(eye):safe=false
   check(p.distance_to(target)<=.09,"reach "+str(target)+" from "+str(beach)+", got "+str(p))
   if target==end:
    for i in 49:stage.update(.04,p,heading,false)
    check(s.marks._wake.visible and not s.marks._drops.visible,"treading with ripples and no spray")
    stage.family.set_visible(false)
    stage.update(.04,p,heading,false)
    check(not s.marks._wake.visible and not s.marks._drops.visible,"hidden on boat")
    stage.family.set_visible(true)
  check(safe and min_face>.13,"face stays above water and in view "+str(min_face))
  check(far-near>.18,"arm sweep "+str(far-near))
  check(gap<.16,"continuous bank "+str(gap))
  check(not s.marks._wake.visible and is_equal_approx(actor.body.position.y,.15),"dry again")
  check(rig.get_bone_pose_rotation(actor.bone[0]).is_equal_approx(Quaternion.IDENTITY),"restore walking torso")
 # At the northern edge the mountain camera must not apply its height
 # correction a second time, or the swimmer disappears above the frame.
 stage.update(.04,s.BUOY,0.,false,true)
 var near_focus=stage.focus.y
 var outer=Vector2(s.BUOY.x,-98.1)
 stage.update(.04,outer,0.,false,true)
 check(s.deep(outer) and absf(stage.focus.y-near_focus)<.08,"consistent outer bay camera")
 check(stage.cam.position.y<8.,"no inland mountain probes on water")
 check(stage.get_child_count()==before,"no per-stroke nodes")
 check(g.page==f.PAGE and f.mode=="walk" and f.stage==stage,"same coast")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("White Beach swimming: ",checks," checks, failures=",failed)
 quit(mini(1,failed))
