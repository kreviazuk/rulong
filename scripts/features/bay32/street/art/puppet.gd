extends RefCounted

# These are local bind-space landmarks from make_mini_actors.py. Keep the
# same bones, skin, blinking eyes and travel gait as CoastCrowd.
const Motion = preload("res://scripts/features/coast_motion.gd")
const SEAT = .224
const HIP = .507
const HEM = .422

var actor
var travel = 0.
var time = 0.
var wave = 0.
var side = 1.
var last = Vector2.INF

func _init(a, index):
 actor = a
 side = 1. if index == 0 else -1.

func _origin(index):
 return actor.rig.get_bone_rest(actor.bone[index]).origin

func bone_pose(index):
 return actor.rig.get_bone_global_pose(actor.bone[index])

func _pose(index, rotation, weight = 1.):
 var rig = actor.rig
 var bone = actor.bone[index]
 rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(rotation,weight))

func _palm_offset(arm):
 var palm = Motion.RIGHT_PALM
 if arm == Motion.L_ARM:palm.x = -palm.x
 return palm - _origin(arm) - _origin(arm+1)

func hand(arm):
 return actor.body.transform * (bone_pose(arm+1) * _palm_offset(arm))

# Solve the elbow in the actor's local space. The outside/down pole keeps
# it clear of the coat even when lifting a cup or reaching across the board.
func reach(arm, target:Vector3, weight = 1.):
 var root = bone_pose(Motion.ROOT)
 var upper = _origin(arm+1)
 var lower = _palm_offset(arm)
 var shoulder = root * _origin(arm)
 var axis = (target-shoulder).normalized()
 var length = clampf(shoulder.distance_to(target),absf(upper.length()-lower.length())+.001,
  upper.length()+lower.length()-.0001)
 var offset = (upper.length_squared()-lower.length_squared()+length*length)/(2.*length)
 var pole = Vector3(.52 if arm==Motion.R_ARM else -.52,-1.,.32)
 var elbow = axis*offset + pole.slide(axis).normalized()*sqrt(maxf(0.,upper.length_squared()-offset*offset))
 var lift = Quaternion(upper.normalized(),root.basis.inverse()*elbow.normalized())
 var bend = Quaternion(lower.normalized(),lift.inverse() * (root.basis.inverse() * (axis*length-elbow).normalized()))
 _pose(arm,lift,weight)
 _pose(arm+1,bend,weight)

func step(f, event, i, dt):
 var p = event.actors[i]
 var at = p.pos
 time = event.age + i*1.97
 wave = clampf(p.get("wave",0.),0.,1.)
 actor.body.position = Vector3(at.x,f.stage.ground_height(at),at.y)
 actor.body.rotation = Vector3(0.,p.yaw,0.)
 var dist = at.distance_to(last) if last.is_finite() else 0.
 last = at
 actor.phase = fposmod(actor.phase + dist/(actor.stride*actor.body.scale.y),1.)
 travel = move_toward(travel,clampf(p.speed/.78,0.,1.) if p.walking else 0.,dt*7.)
 actor.rig.set_bone_pose_rotation(actor.bone[Motion.ROOT],Quaternion.IDENTITY)
 f.stage.family._pose(actor,travel,true,true,.078*sin(time*1.35))

func glance(yaw, pitch, roll, weight):
 var turn = Quaternion(Vector3.UP,yaw) * Quaternion(Vector3.RIGHT,pitch) * Quaternion(Vector3.BACK,roll)
 _pose(Motion.HEAD,turn,weight)

func greet(f, arm):
 if wave <= 0.:return
 var delta = f.point - last
 var yaw = clampf(angle_difference(actor.body.rotation.y,atan2(-delta.x,-delta.y)),-.78,.78)
 glance(yaw,-.16+.11*cos(time*8.),.06*side,wave)
 if arm < 0:return
 var out = -1. if arm == Motion.L_ARM else 1.
 _pose(arm,Quaternion(Vector3.BACK,1.44*out)*Quaternion(Vector3.RIGHT,.46),wave)
 _pose(arm+1,Quaternion(Vector3.BACK,(1.01+.36*sin(time*9.2))*out),wave)

func sit(f, blend, lean):
 # The hem rests on the cushion. Lean only above the hip pivot. As the
 # hips lower, the feet slide forward until both soles lie flat below knees.
 actor.bob = (SEAT-HIP+(HIP-HEM)*cos(lean))*blend
 var motion = f.stage.family
 motion._torso(actor,lean)
 for leg in [Motion.L_LEG,Motion.R_LEG]:
  motion._solve_leg(actor,leg,Vector3(-.232*blend,0.,0.),lean)

func reset():
 if is_instance_valid(actor.rig):
  actor.rig.reset_bone_poses()
  actor.bob = 0.
