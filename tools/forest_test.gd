extends "res://tools/coast_test.gd"

# Isolated town instance, no real slots, no map teleport. Follow both
# banks on the same stage and sample the mounted pose during a jump.
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 root.size=Vector2i(1024,768) if "--tablet" in args else Vector2i(1544,696)
 await process_frame
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 if "--low" in args:
  f.quality=0
  f.rebuild(g)
 for i in 3:await frame()
 var stage=f.stage
 var woods=stage.district.forest
 check(is_instance_valid(woods.root) and woods.root.get_parent()==stage,"forest in existing town")
 check(woods._trees.size()>120,"layered grove")
 print("Trees ",woods._trees.size(),"  loop ",woods.route.size()," waypoints")
 check(not woods.contains(woods.SIGN),"trail sign is solid")
 check(woods.contains(woods.GATE) and woods.contains(woods.STABLE),"gate and stable clear")
 check(not woods.contains(Vector2(80,-132)) and not woods.contains(Vector2(112,-106)),"creek and barn solid")
 for z in woods.BRIDGES:
  check(woods.contains(Vector2(80,z)) and not woods.contains(Vector2(80,z+2.1)),"bridge edge")
 for t in woods._trees:check(not woods.contains(t[0]),"tree collision")
 check(not woods.near(Vector2(104,-79)) and not woods.mount(woods.GATE),"no remount from street")
 var guide=f.guide
 guide._build(stage)
 var a=guide._nearest(guide.goal(stage.district,14))
 var b=guide._nearest(woods.STABLE)
 var route=guide.grid.get_point_path(a,b)
 print("Station path ",route.size()," points ",a," to ",b)
 check(not route.is_empty(),"station connects")
 for at in route:check(stage.can_stand(at,0.),"path on actual walking surface "+str(at))
 stage.angle=0.
 stage.orbit=0.
 var p=Vector2(104,-78.1)
 var heading=0.
 var peak=0.
 for i in 330:
  var next=stage.walk(p,heading,Vector2.UP,.04)
  var prev=p
  p=next[0]
  heading=next[1]
  peak=maxf(peak,absf(stage.ground_height(p)-stage.ground_height(prev)))
  if i%8==0:stage.update(.04,p,heading,true,i==0)
  if p.y<=-106.:break
 print("Walk to stable ",p," largest height step ",peak)
 check(p.distance_to(woods.STABLE)<.17 and peak<.05,"walk through gate")
 check(woods.near(p) and woods.mount(p),"mount beside the stall")
 if woods.riding:
  var avatar=stage.family.family[0].body
  stage.update(.04,p,heading,false,true)
  check(not avatar.visible and woods.rider.rider.body.visible,"only mounted hero visible")
  check(woods.rider.legs.size()==4 and woods.rider.reins.size()==2,"four articulated legs and reins")
  var first=woods.rider.legs[0][2].position
  var highest=0.
  var stride=0.
  var leaps=0
  var frames=0
  var visible=true
  var stopped=false
  stage.elevation=.34
  stage.zoom=8.35
  for target in woods.LOOP:
   for i in 400:
    var gap=p.distance_to(target)
    if gap<.65:break
    for log_at in woods.LOGS:
     if log_at.distance_to(p)<3.66 and p.direction_to(target).dot(p.direction_to(log_at))>.5:
      if woods.jump():leaps+=1
    var axis=p.direction_to(target).rotated(stage.angle)*clampf(gap*.16,.28,1.)
    var ride=woods.walk(stage,p,heading,axis,.04)
    heading=ride[1]
    p=ride[0]
    woods.lap.update(g,woods,p,.04)
    highest=maxf(highest,woods.jump_height)
    frames+=1
    stage.orbit=heading
    if frames%4==0:
     stage.update(.16,p,heading,true,true)
     stride=maxf(stride,woods.rider.legs[0][2].position.distance_to(first))
     var face=woods.rider.rider.body.to_global(Vector3(0.,1.57,0.))
     if not stage.cam.is_position_in_frustum(face):visible=false
   if p.distance_to(target)>=.65:
    print("Stuck at ",p," to ",target)
    stopped=true
    break
  print("Ride ",p," leaps ",leaps," height ",highest," stride ",stride," frames ",frames)
  check(not stopped and p.distance_to(woods.LOOP[0])<.66,"complete loop")
  check(leaps==2 and highest>1. and stride>.33,"two logs cleared and hooves moving")
  check(visible,"mounted hero remains in frame")
  check(woods.lap.best>0 and woods.lap.complete>0,"ride counted past both bridges in order")
  woods.dismount()
  stage.update(.04,p,heading,false)
  check(avatar.visible and not woods.rider.rider.body.visible,"restore walker")
  check(woods.near(p) and woods.mount(p),"remount by trail")
  for i in 96:
   var ride=woods.walk(stage,p,heading,Vector2.RIGHT.rotated(stage.angle),.04)
   p=ride[0]
   heading=ride[1]
  print("Stopped before first log at ",p)
  check(p.x>116.1 and p.x<116.25 and not woods.jump(),"cannot walk or jump from rest through log")
  woods.dismount()
  check(not woods.riding and avatar.visible,"dismounted on current coast")
 check(g.page==f.PAGE and f.mode=="walk" and f.stage==stage,"no scene replacement")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Maple Woods: ",checks," checks, failures=",failed)
 quit(mini(1,failed))
