extends RefCounted

# Companions have their own rigs, outside Motion.family. This leaves the
# solo walking radius, original Ruby slot, wardrobe and guide grid intact.
const Motion=preload("res://scripts/features/coast_motion.gd")
const ADULTS=preload("res://scripts/features/first_date_book.gd").ADULTS
const FAN=[0.,.46,-.46,.88,-.88,1.23,-1.23,1.69,-1.69,2.23,-2.23,PI]
const MAX_STEP=.16
const CATCH_UP=8.5
var adult:Motion.Actor
var child:Motion.Actor
var companion=-1
var age=-1
var last=Vector2.INF
var driver:Motion
var lead=0
var bystanders:Array[Vector2]=[]

func _drop(actor):
 if actor!=null and is_instance_valid(actor.body):
  actor.body.visible=false
  actor.body.queue_free()

func clear():
 if driver!=null:
  driver.walk_leader=null
  if not driver.family.is_empty() and is_instance_valid(driver.family[0].body):
   var original=driver.family[0]
   original.body.visible=driver.show_pair
   if lead and last.is_finite():
    original.body.position=Vector3(last.x,original.ground,last.y)
 driver=null
 lead=0
 _drop(adult)
 _drop(child)
 adult=null
 child=null
 companion=-1
 age=-1
 last=Vector2.INF
 bystanders.clear()

func _spawn(stage,key,variant):
 var material=stage.mat(7,variant)
 material.set_shader_parameter("hour",stage.hours)
 var scene=load(Motion.ACTORS+"mini_"+key+".glb")
 var actor=stage.family._spawn(stage,scene,"outing_"+key,material)
 actor.body.visible=false
 actor.phase=fposmod(.27+.39*variant,1.)
 if stage.quality==0:
  for mesh in actor.body.find_children("*","MeshInstance3D",true,false):
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return actor

func _ensure(g,c,who,child_age):
 if who not in ADULTS or not g.sim.is_solo() or not is_instance_valid(c.stage):
  clear()
  return false
 var stage=c.stage
 if adult and (not is_instance_valid(adult.body) or adult.body.get_parent()!=stage):clear()
 if not stage.family.show_pair or stage.family.family.size()!=1:
  if adult:adult.body.visible=false
  if child:child.body.visible=false
  return false
 if companion!=who or not adult:
  clear()
  adult=_spawn(stage,"mia" if who==1 else "neighbor_"+str(who),.23*who)
  companion=who
 var years=clampi(child_age,3,22) if child_age>=3 else -1
 if years!=age:
  _drop(child)
  child=null
  age=years
  if age>=3:
   var junior=age<13
   child=_spawn(stage,"ruby" if junior else "walker_b",5.24)
   var size=lerpf(.75,1.035,(age-3.)/9.) if junior else lerpf(.86,.99,clampf((age-13.)/6.,0.,1.))
   child.body.scale=Vector3.ONE*size
 return true

func _remember(actor,center):
 if not actor.body.visible:return
 var p=Vector2(actor.body.position.x,actor.body.position.z)
 if p.distance_squared_to(center)<6.25:bystanders.append(p)

func _crowd(c):
 bystanders.clear()
 for actor in c.town.actors:_remember(actor,c.point)
 for actor in c.stage.family.crowd:_remember(actor,c.point)
 for actor in c.neighbors.crowd.active.values():_remember(actor,c.point)
 for id in c.neighbors.actors:
  if id!=companion:_remember(c.neighbors.actors[id],c.point)
 if companion!=1:_remember(c.stage.mia,c.point)

func _close(p):
 for other in bystanders:
  if p.distance_squared_to(other)<.45:return true
 return false

func _free(c,p,other):
 if p.distance_squared_to(c.point)<.58 or p.distance_squared_to(other)<.51:return false
 if c.mode=="wait" and absf(p.x)<7.:return false
 if c.mode=="cross" and absf(p.y-c.point.y)>1.45:return false
 return not c.stage._blocked(p) and not c.stage.traffic.blocks(p)

# Prefer a shoulder on either side of Alex, then stagger on a narrow trail.
# Use camera right rather than the player's heading so a U-turn does not
# send the walkers through each other. Keep an escape point in a crowd.
func _slot(c,side,other,posed):
 var camera=c.stage.cam
 var right=Vector2(camera.basis.x.x,camera.basis.x.z).normalized()
 var retreat=Vector2(-right.y,right.x)
 var offset=right*side*(.99 if posed else 1.01)
 if posed:offset+=retreat*(.13 if side>0 else -.08)
 else:
  # The sea wall pushes the lens close after a crossing. Ease the group
  # a little farther up the path while that camera is turning.
  var lens=Vector2(camera.position.x,camera.position.z)
  var near=1.-smoothstep(2.4,4.8,lens.distance_to(c.point))
  offset+=Vector2(sin(c.heading),cos(c.heading))*.22
  offset=offset.lerp(right*side*.81-retreat*.62,near)
 var backup=Vector2.INF
 for turn in FAN:
  var p=c.point+offset.rotated(turn*side)
  if not _free(c,p,other):continue
  if _close(p):
   if not backup.is_finite():backup=p
   continue
  return p
 return backup

# The player can accelerate, cross a kerb or reverse in a single frame.
# Advance in shoe-length increments and turn around solid edges. Re-form
# when the game transfers the group to another doorway or rebuilds the bay.
func _approach(c,p,goal,other,step):
 var remaining=minf(step,p.distance_to(goal))
 if remaining<=MAX_STEP and p.distance_squared_to(goal)<=step*step:return goal
 while remaining>.001:
  var delta=(goal-p).limit_length(minf(MAX_STEP,remaining))
  if delta.length_squared()<.000001:break
  var moved=false
  for turn in [0.,.72,-.72,1.43,-1.43]:
   var next=p+delta.rotated(turn)
   if next.is_equal_approx(goal):return goal
   if not _free(c,next,other):continue
   p=next
   moved=true
   break
  if not moved:
   if _free(c,p,other):return p
   # The leader may have turned into a companion during this frame. Carry
   # forward the previous spacing before trying the opposite shoulder.
   var carried=p+(c.point-last)
   return carried if _free(c,carried,other) else goal
  remaining-=delta.length()
 return p

func _place(c,actor,side,other,dt,reset,posed):
 var stage=c.stage
 var goal=_slot(c,side,other,posed)
 if not goal.is_finite():
  actor.body.visible=false
  return Vector2.INF
 var old=Vector2(actor.body.position.x,actor.body.position.z)
 var p=goal
 var distance=0.
 if not posed and not reset and actor.body.visible and old.distance_squared_to(c.point)<6.25:
  var chase=clampf(last.distance_to(c.point)/maxf(.001,dt)+old.distance_to(goal)*3.4,1.75,CATCH_UP)
  p=_approach(c,old,goal,other,chase*dt)
  if p!=goal or p.distance_to(old)<chase*dt+.001:distance=p.distance_to(old)
 var yaw=c.heading
 var look=0.
 var tilt=0.
 var speed=distance/maxf(.001,dt)
 var running=speed>3.44
 var stride=(Motion.RUN_STRIDE if running else actor.stride)*actor.body.scale.y
 actor.phase=fposmod(actor.phase+minf(distance/stride,dt*3.25),1.)
 actor.speed=0. if posed or reset else move_toward(actor.speed,clampf(speed/.83,0.,1.),dt*9.)
 actor.ground=stage.ground_height(p)
 actor.body.position=Vector3(p.x,actor.ground,p.y)
 if posed:
  yaw=atan2(p.x-stage.cam.position.x,p.y-stage.cam.position.z)
  tilt=.12 if side>0 else .055
 elif not reset and actor.body.visible:
  var target=atan2(old.x-p.x,old.y-p.y) if distance>.002 else c.heading
  if distance<=.002 and stage.family.pace<.1:
   target=atan2(p.x-c.point.x,p.y-c.point.y)
   tilt=.15 if side>0 else -.075
  yaw=lerp_angle(actor.body.rotation.y,target,1.-exp(-dt*10.))
  var glance=smoothstep(.47,1.,sin(stage.family.clock*1.5+side))
  look=glance*clampf(angle_difference(yaw,atan2(p.x-c.point.x,p.y-c.point.y)),-.45,.45)
 actor.body.visible=true
 actor.body.rotation.y=yaw
 if not running:actor.rig.set_bone_pose_rotation(actor.bone[Motion.ROOT],Quaternion.IDENTITY)
 stage.family._pose(actor,actor.speed,true,true,look,tilt,running)
 if posed:
  # Left of frame raises their right hand, keeping the faces clear.
  var arm=Motion.R_ARM if side<0 else Motion.L_ARM
  actor.rig.set_bone_pose_rotation(actor.bone[arm],Quaternion(Vector3.BACK,-side*1.32)*Quaternion(Vector3.RIGHT,.38))
  actor.rig.set_bone_pose_rotation(actor.bone[arm+1],Quaternion(Vector3.BACK,-side*(1.02+.17*sin(stage.family.clock*5.+side))))
 return p

func take_turn(c,index):
 if not adult or (index==2 and not child):return
 driver=c.stage.family
 if index==lead:return
 lead=index
 driver.walk_leader=[null,adult,child][index]
 var actor=[driver.family[0],adult,child][index]
 actor.body.visible=true
 actor.body.position=Vector3(c.point.x,c.stage.ground_height(c.point),c.point.y)
 actor.body.rotation.y=c.heading
 last=Vector2.INF

func update(g,c,dt,who:int,child_age:int,index=0):
 if not _ensure(g,c,who,child_age):return
 if c.mode in ["detail","meet","heard"]:
  adult.body.visible=false
  if child:child.body.visible=false
  return
 take_turn(c,index)
 var reset=not last.is_finite() or last.distance_squared_to(c.point)>2.25 or not adult.body.visible
 if (dt<=0. or c.mode not in ["walk","wait","cross"]) and not reset:return
 _crowd(c)
 dt=clampf(dt,0.,.14)
 var hero=c.stage.family.family[0]
 var p=_place(c,hero if lead==1 else adult,-1.,Vector2.INF,dt,reset,false)
 if child:_place(c,hero if lead==2 else child,1.,p,dt,reset,false)
 last=c.point

func pose(g,c,who:int,child_age:int,index=0):
 if not _ensure(g,c,who,child_age):return
 _crowd(c)
 take_turn(c,index)
 var stage=c.stage
 var hero=stage.family.family[0]
 var p=_place(c,hero if lead==1 else adult,-1.,Vector2.INF,0.,true,true)
 if child:_place(c,hero if lead==2 else child,1.,p,0.,true,true)
 var alex=[hero,adult,child][lead]
 alex.body.rotation.y=atan2(c.point.x-stage.cam.position.x,c.point.y-stage.cam.position.z)
 if stage.family.travel_style!="bike":
  alex.rig.set_bone_pose_rotation(alex.bone[Motion.ROOT],Quaternion.IDENTITY)
  stage.family._pose(alex,0.,true,true,0.,.075)
 last=c.point
