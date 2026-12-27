extends RefCounted

# Apply a small, reversible layer over CoastMotion after the street has posed
# Alex. A palm point in elbow space follows the actual stride and the wardrobe.
const Motion=preload("res://scripts/features/coast_motion.gd")
var side:=-1.
var other_hand:=Vector3.ZERO
var turn:=0.
var bend:=0.
var last_rig:Skeleton3D
var bent:=Quaternion.IDENTITY
var root_index:=-1

func _palm()->Vector3:
 return Vector3(.016*side,-.179,-.009)

func _straighten():
 # The regular walking pose animates root height but leaves rotation alone.
 # Never clear the cyclist's lean or a different actor's animation.
 if is_instance_valid(last_rig) and last_rig.get_bone_pose_rotation(root_index).is_equal_approx(bent):
  last_rig.set_bone_pose_rotation(root_index,Quaternion.IDENTITY)
 last_rig=null

func clear():
 _straighten()
 turn=0.
 bend=0.

func _aim_arm(a,arm:int,point:Vector3,weight:float):
 var rig:Skeleton3D=a.rig
 var i:int=a.bone[arm]
 var j:int=a.bone[arm+1]
 var frame=rig.global_transform*rig.get_bone_global_pose(a.bone[Motion.ROOT])
 var shoulder=rig.get_bone_rest(i).origin
 var ray=(frame.affine_inverse()*point)-shoulder
 var upper=rig.get_bone_rest(j).origin
 var lower=_palm()
 var axis=ray.normalized()
 if axis.length_squared()<.9:return
 var d=clampf(ray.length(),.063,upper.length()+lower.length()-.0001)
 var along=(d*d+upper.length_squared()-lower.length_squared())/(2.*d)
 var outside=Vector3(side*.78,-.4,.63).slide(axis).normalized()
 var elbow=along*axis+outside*sqrt(maxf(0.,upper.length_squared()-along*along))
 var q=Quaternion(upper.normalized(),elbow.normalized())
 var r=Quaternion(lower.normalized(),q.inverse()*(axis*d-elbow).normalized())
 rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(q,weight))
 rig.set_bone_pose_rotation(j,rig.get_bone_pose_rotation(j).slerp(r,weight))

func _reach(f,a,at:Vector3,weight:float,young:bool):
 var motion=f.stage.family
 var lean=-(.59 if young else .49)*weight
 var bob=a.bob
 a.bob-=(.15 if young else .045)*weight
 motion._torso(a,lean)
 # Bend at both hips and knees, keeping the soles on the pavement.
 for leg in [Motion.L_LEG,Motion.R_LEG]:
  motion._solve_leg(a,leg,Vector3.ZERO,lean)
 a.bob=bob
 last_rig=a.rig
 root_index=a.bone[Motion.ROOT]
 bent=a.rig.get_bone_pose_rotation(root_index)
 _aim_arm(a,Motion.R_ARM if side>0 else Motion.L_ARM,at,weight)

func pose(f,dt:float,play,pet:Vector3,crown:Vector3,young:bool)->Vector3:
 var family=f.stage.family
 var a=family.family[0]
 var action:String=play.action
 var t:float=play.age
 var rig:Skeleton3D=a.rig
 if family.walk_leader or family.family.size()!=1 or not a.body.visible:
  clear()
  other_hand=Vector3(f.point.x,f.stage.ground_height(f.point)+.62,f.point.y)
  return other_hand
 var dir=pet-a.body.position
 var local=dir.rotated(Vector3.UP,-f.heading)
 if absf(local.x)>.18 and bend<.01 and action not in ["fetch","wand","pounce"]:side=signf(local.x)
 var arm=Motion.R_ARM if side>0. else Motion.L_ARM
 var i:int=a.bone[arm]
 var j:int=a.bone[arm+1]
 var reach=0.
 var focus=dir
 if action=="pet":reach=smoothstep(0.,.32,t)*(1.-smoothstep(1.60,1.95,t))
 if action=="deliver":reach=smoothstep(0.,.27,t)*(1.-smoothstep(.60,.78,t))
 if action in ["fetch","wand","pounce"]:
  focus=Vector3(play.target.x-f.point.x,0.,play.target.y-f.point.y)
 var intent=action in ["pet","come","deliver","fetch","wand","pounce","pickup","return"]
 var angle=atan2(-focus.x,-focus.z)+side*.37*reach
 var desired=angle_difference(a.body.rotation.y,angle) if intent else 0.
 turn=lerp_angle(turn,desired,1.-exp(-dt*12.))
 if not intent and absf(turn)>PI:turn=wrapf(turn,-PI,PI)
 a.body.rotation.y+=turn
 if intent:
  var head=a.bone[Motion.HEAD]
  var tilt=-.19 if action in ["pet","come","deliver"] else -.115
  rig.set_bone_pose_rotation(head,Quaternion(Vector3.RIGHT,tilt))
 if reach>0.:
  var stroke=Vector3(.025*sin(8.5*t),.035+.009*sin(12.*t),.052*cos(7.*t)).rotated(Vector3.UP,a.body.rotation.y)
  var touch=crown+stroke if action=="pet" else crown+Vector3.DOWN*(.14 if young else .22)
  _reach(f,a,touch,reach,young)
 elif bend>0.:
  _straighten()
 bend=reach
 if action=="fetch" and t<.78:
  var wind=smoothstep(0.,.20,t)
  var swing=smoothstep(.16,.42,t)
  var blend=1.-smoothstep(.42,.78,t)
  var upper=Quaternion(Vector3.RIGHT,-.83*wind+2.18*swing)*Quaternion(Vector3.BACK,.26*side)
  var lower=Quaternion(Vector3.RIGHT,.57-.44*swing)
  rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(upper,blend))
  rig.set_bone_pose_rotation(j,rig.get_bone_pose_rotation(j).slerp(lower,blend))
 elif action in ["wand","pounce","come","stay"]:
  var wave=sin(t*7.)
  var lift=.9+.17*wave if action in ["wand","pounce"] else .34
  var weight=smoothstep(0.,.25,t)
  if action in ["come","stay"]:weight*=1.-smoothstep(.48,.89,t)
  var q=Quaternion(Vector3.RIGHT,lift)*Quaternion(Vector3.BACK,(.20+.12*wave)*side)
  rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(q,weight))
  rig.set_bone_pose_rotation(j,rig.get_bone_pose_rotation(j).slerp(Quaternion(Vector3.RIGHT,.48+.27*wave),weight))
 # Keep the leash in the free hand during a head scratch.
 var opposite=a.bone[(Motion.L_ARM if side>0. else Motion.R_ARM)+1]
 other_hand=rig.global_transform*rig.get_bone_global_pose(opposite)*Vector3(-.016*side,-.179,-.009)
 return rig.global_transform*rig.get_bone_global_pose(j)*_palm()
