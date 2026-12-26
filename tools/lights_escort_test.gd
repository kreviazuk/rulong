extends "res://tools/coast_test.gd"

# --headless --audio-driver Dummy -s tools/lights_escort_test.gd -- --smoke --coast
const Escort=preload("res://scripts/features/lights/escort.gd")
var group=Escort.new()
var slowest=0.
var total_time=0.
var frames=0
var jumps=0
var blocked=0
var outside=0

func position(actor):
 return Vector2(actor.body.position.x,actor.body.position.z)

func valid_foot(actor):
 if not actor or not is_instance_valid(actor.body) or not actor.body.visible:return false
 var p=position(actor)
 return p.distance_to(f.point)>.71 and absf(actor.body.position.y-f.stage.ground_height(p))<.005 and not f.stage._blocked(p) and not f.stage.traffic.blocks(p)

func in_frame(actor):
 return f.stage.cam.is_position_in_frustum(actor.body.position+Vector3.UP*actor.body.scale.y*1.16)

func pose(id,age):
 group.pose(g,f,id,age)
 check(valid_foot(group.adult) and in_frame(group.adult),"group photo with "+str(id))
 if age>=3:
  check(valid_foot(group.child) and in_frame(group.child),"child posing on ground")
  check(position(group.child).distance_to(position(group.adult))>.7,"separate positions")
  var player=f.stage.family.family[0]
  var a=f.stage.cam.unproject_position(group.adult.body.position+Vector3.UP)
  var b=f.stage.cam.unproject_position(group.child.body.position+Vector3.UP)
  var p=f.stage.cam.unproject_position(player.body.position+Vector3.UP)
  check(a.x<p.x and p.x<b.x,"framed on either side of player")
 else:check(group.child==null,"invitation without children")

func check_route(destination):
 f.guide.start(g,f,destination)
 for j in 2600:
  if f.guide.destination==-1:break
  var prev=[position(group.adult),position(group.child)]
  g._process(.065)
  var start=Time.get_ticks_usec()
  group.update(g,f,.065,20,8)
  var frame_ms=(Time.get_ticks_usec()-start)/1000.
  slowest=maxf(slowest,frame_ms)
  total_time+=frame_ms
  frames+=1
  for i in 2:
   var actor=group.adult if i==0 else group.child
   if position(actor).distance_to(prev[i])>Escort.CATCH_UP*.065+.001:jumps+=1
   if not valid_foot(actor):blocked+=1
   if not in_frame(actor):outside+=1
  if position(group.adult).distance_to(position(group.child))<.705:blocked+=1
 var target=f.guide.goal(f.stage.district,destination)
 check(f.guide.destination<0 and target.distance_to(f.point)<.26,"arrive "+str(destination))
 for i in 18:
  g._process(.045)
  group.update(g,f,.045,20,8)
 pose(20,8)

func postcards():
 # Exercise every destination and its own arrival lens, independently of
 # the timed walk. The guide owns the camera and never changes the ID.
 var place=f.point
 var heading=f.heading
 for destination in f.guide.NAMES.size():
  f.point=f.guide.goal(f.stage.district,destination)
  f.guide.destination=destination
  f.guide.advance(g,f,.04)
  f.stage.zoom=5.5
  f.stage.elevation=.16
  f.stage.update(0.,f.point,f.heading,false,true)
  f.neighbors.update(g,f,0.)
  var before=failed
  pose(1,6)
  if before!=failed:printerr("photo at ",destination," ",f.point)
 f.point=place
 f.heading=heading
 f.reset_lens(0)
 f.stage.update(0.,f.point,f.heading,false,true)
 f.neighbors.update(g,f,0.)

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 await frame()
 var original=g.s.duplicate(true)
 for id in Escort.ADULTS:
  pose(id,-1)
  check(group.adult.body.get_parent()==f.stage and group.adult.rig!=null,"native resident rig")
  check(f.stage.family.family.size()==1,"preserve original player rig")
 group.update(g,f,.04,16,-1)
 check(not group.adult and not group.child,"exclude child as adult")
 var small=0.
 for age in [3,8,12,13,17,22]:
  pose(20,age)
  var height=group.child.rig.get_bone_rest(group.child.bone[Escort.Motion.HEAD]).origin.y*group.child.body.scale.y
  check(height>=small,"age progression")
  small=height
 check(g.s==original,"walking visuals never change life data")
 postcards()
 pose(20,8)
 var phase=group.adult.phase
 var where=group.adult.body.transform
 group.update(g,f,0.,20,8)
 check(group.adult.phase==phase and group.adult.body.transform==where,"zero delta freezes posture")
 f.show(g,"menu")
 group.update(g,f,.1,20,8)
 check(group.adult.phase==phase and group.adult.body.transform==where,"menu freeze")
 f.show(g,"walk")
 f.running=true
 for id in [10,15,16,17,20]:
  check_route(id)
 check(group.adult.phase!=phase,"strides advance")
 print("Escort navigation ",frames," frames, jumps=",jumps," blocked=",blocked," outside=",outside," avg_ms=",total_time/maxi(1,frames)," max_ms=",slowest)
 check(blocked==0,"no wall or vehicle overlap")
 check(outside==0,"follow on camera")
 check(jumps==0,"continuous motion")
 for quality in [0,2]:
  f.quality=quality
  f.rebuild(g)
  await process_frame
  group.update(g,f,.04,1,8)
  check(group.adult.body.get_parent()==f.stage and group.child.body.get_parent()==f.stage,"rebuild party")
  pose(1,8)
 var rig=weakref(group.adult.body)
 group.clear()
 group.clear()
 await process_frame
 check(rig.get_ref()==null,"release walkers")
 f.close(g)
 g.queue_free()
 for n in 3:await process_frame
 print("Lights escort: ",checks," checks, failures=",failed)
 quit(mini(failed,1))
