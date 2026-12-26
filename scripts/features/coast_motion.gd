extends RefCounted

# All rig transforms below are relative to a Y-up bind pose facing -Z.
# Each walker owns one skeleton. Mesh and surface resources stay shared.
const ACTORS = "res://assets/coast/actors/"
const SPAN = .90
const Cycle=preload("res://scripts/features/coast_cycle.gd")
const RUN_STRIDE=1.50
# Palm centres in art/people.py. Ruby's bind pose is scaled to 80%.
const LEFT_PALM = Vector3(-.268,.594,-.009)*.8
const RIGHT_PALM = Vector3(.268,.594,-.009)
const ROOT = 0
const HEAD = 1
const L_LEG = 2
const R_LEG = 5
const L_ARM = 8
const R_ARM = 10
const BONES = ["Root","Head","LLeg","LKnee","LFoot","RLeg","RKnee","RFoot","LArm","LElbow","RArm","RElbow"]

class Actor:
 var body:Node3D
 var rig:Skeleton3D
 var bone:=PackedInt32Array()
 var thigh:float
 var shin:float
 var stride:float
 var phase:=.0
 var bob:=.0
 var arm_base:=Vector2.ZERO
 var lane:=.0
 var speed:=.0
 var delay:=.0
 var ground:=.0
 var shoulder:=Vector3.ZERO
 var reach:=Vector3.ZERO

var family:Array[Actor]=[]
# The normal family list owns the protagonist and the wardrobe. During
# an outing a companion can take over the same walk and collision path.
var walk_leader:Actor
var crowd:Array[Actor]=[]
var quality:=0
var show_pair:=true
var last_point:=Vector2.INF
var last_heading:=.0
var pace:=.0
var clock:=.0
var miniature:=true
var idle:=.0
var idle_turn:=.0
var travel_style:="walk"
var cycle:Cycle

func _spawn(stage:Node3D,scene:PackedScene,key:String,material:Material)->Actor:
 var a:=Actor.new()
 a.body=scene.instantiate() as Node3D
 a.body.name=key
 stage.add_child(a.body)
 var skeletons=a.body.find_children("*","Skeleton3D",true,false)
 a.rig=a.body as Skeleton3D if a.body is Skeleton3D else skeletons[0] as Skeleton3D
 for key_name in BONES:
  var idx:=a.rig.find_bone(key_name)
  assert(idx>=0,"Coast rig needs bone "+key_name)
  a.bone.append(idx)
 for instance in a.body.find_children("*","MeshInstance3D",true,false):
  instance.material_override=material
  instance.extra_cull_margin=.55
  if key.begins_with("walker") and quality==0:
   instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 a.thigh=-a.rig.get_bone_rest(a.bone[L_LEG+1]).origin.y
 a.shin=-a.rig.get_bone_rest(a.bone[L_LEG+2]).origin.y
 a.stride=(a.thigh+a.shin)*(1.90 if miniature else 1.43)
 match key:
  "alex":
   a.shoulder=a.rig.get_bone_rest(a.bone[R_ARM]).origin
   a.reach=RIGHT_PALM-a.shoulder
   if not miniature:a.arm_base.x=.41
  "ruby":
   a.shoulder=a.rig.get_bone_rest(a.bone[L_ARM]).origin
   a.reach=LEFT_PALM-a.shoulder
   a.phase=.50
   if not miniature:
    a.arm_base.y=.35
    a.stride=.762
 return a

func setup(stage:Node3D, surface:ShaderMaterial, walker_materials:Array, level:int, pedestrians=true, adult_scene="", with_ruby=true):
 if is_instance_valid(cycle):
  cycle.queue_free()
  cycle=null
 travel_style="walk"
 for group in [family,crowd]:
  for a in group:
   if is_instance_valid(a.body):
    a.body.visible=false
    a.body.queue_free()
  group.clear()
 quality=clampi(level,0,2)
 last_point=Vector2.INF
 pace=0.
 clock=0.
 idle=0.
 idle_turn=0.
 miniature=adult_scene==""
 var source=ACTORS+"mini_alex.glb" if miniature else adult_scene
 var alex:=_spawn(stage,load(source),"alex",surface)
 family.append(alex)
 alex.body.visible=show_pair
 set_companion(stage,surface,with_ruby)
 if not pedestrians:return
 var models=[load(ACTORS+"mini_walker_a.glb"),load(ACTORS+"mini_walker_b.glb")]
 # Three separate streams. Keep one lane on the narrow waterfront walk.
 var lanes:=[8.72,9.72,-8.43]
 # Leave the bicycle and the doorway clear in the first frame at every quality.
 var starts:=[-3.68,-14.4,-5.6]
 var counts:=[3+quality*2,2+quality*2,2+quality]
 for stream in 3:
  for j in counts[stream]:
   var i:=crowd.size()
   var variant:=(i+stream)%2
   var mat:Material=surface
   if not walker_materials.is_empty():mat=walker_materials[i%walker_materials.size()]
   var a:=_spawn(stage,models[variant],"walker_a" if variant==0 else "walker_b",mat)
   crowd.append(a)
   a.lane=lanes[stream]
   a.speed=[.993,-1.176,-.937][stream]
   var z:=28.-fposmod(28.-starts[stream]+133.*j/counts[stream],133.)
   a.body.position=Vector3(a.lane,.15,z)
   a.body.rotation.y=PI if a.speed>0 else 0.
   a.body.scale=Vector3.ONE*(1.+.048*sin(i*7.31+2.))
   a.phase=fposmod(.363*i,1.)
   a.body.visible=false

# Switching the start preview should not teleport people in the background.
func set_companion(stage:Node3D,surface:ShaderMaterial,with_ruby:bool):
 if with_ruby and family.size()==1:
  set_travel("walk")
  var ruby:=_spawn(stage,load(ACTORS+("mini_ruby.glb" if miniature else "ruby.glb")),"ruby",surface)
  ruby.body.visible=show_pair
  family.append(ruby)
  var alex:=family[0]
  alex.rig.set_bone_pose_rotation(alex.bone[R_ARM+1],Quaternion.IDENTITY)
 elif not with_ruby and family.size()==2:
  var ruby=family.pop_back()
  ruby.body.visible=false
  ruby.body.queue_free()

func set_visible(val:bool):
 show_pair=val
 if cycle:cycle.visible=val and travel_style=="bike"
 for a in family:
  if is_instance_valid(a.body):a.body.visible=val

# The game owns the bike and speed flags. Only change the solo outdoor pose.
func set_travel(style:String):
 if style not in ["walk","run","bike"] or not miniature or family.size()!=1:return
 if style==travel_style:return
 var a:=family[0]
 if style=="bike" and not cycle:
  cycle=Cycle.new()
  cycle.build(a.body.get_parent())
 if style=="bike" or travel_style=="bike":
  # Move the shoes outside the chain guard and restore the original stance on foot.
  for leg in [L_LEG,R_LEG]:
   var joint:=a.bone[leg]
   var rest:=a.rig.get_bone_rest(joint).origin
   if style=="bike":rest.x=signf(rest.x)*Cycle.WIDTH
   a.rig.set_bone_pose_position(joint,rest)
 travel_style=style
 if cycle:cycle.visible=show_pair and style=="bike"
 if style=="bike":_ride(a,0.)
 else:
  a.rig.set_bone_pose_rotation(a.bone[ROOT],Quaternion.IDENTITY)
  _pose(a,pace,true,true,0.,0.,style=="run")

# Share the actual footprint with the camera, traffic and nearby walkers.
func companion_offset(heading:float)->Vector2:
 return Vector2(cos(heading),-sin(heading))*SPAN if family.size()>1 else Vector2.ZERO

# Position of the ankle along the stride, lift and pitch. The planted part of
# the cycle travels exactly backwards at walking speed, including step changes.
func _foot(phase:float,stride:float,amount:float)->Vector3:
 var span:=stride*amount
 if phase<=.56:return Vector3((phase-.28)*span,0.,0.)
 var t:=(phase-.56)/.44
 var wave:=sin(PI*t)
 var z:=.28-.56*t*t*(3.-2.*t)+.44*t*(1.-t)*(1.-2.*t)
 return Vector3(z*span,.113*span*wave*wave,-.39*amount*sin(TAU*t)*wave)

func _running_foot(phase:float,amount:float)->Vector3:
 # Shorter stance leaves two airborne intervals per stride.
 if phase<=.3:return Vector3((phase-.15)*RUN_STRIDE*amount,0.,0.)
 var t:=(phase-.3)/.7
 var z:=.15-.3*t*t*(3.-2.*t)+.3*t*(1.-t)*(1.-2.*t)
 var lift:=.218*sin(PI*t)*(1.+.24*sin(TAU*t))
 return Vector3(z*RUN_STRIDE,lift,-.54*sin(TAU*t)*sin(PI*t))*amount

func _solve_leg(a:Actor,index:int,foot:Vector3,lean:float=0.):
 # Two segment sagittal IK. Rotate the knee back and cancel its angle at
 # the ankle so the sole stays flat in stance.
 var height:=a.thigh+a.shin+a.bob-foot.y
 var cosine:=(height*height+foot.x*foot.x-a.thigh*a.thigh-a.shin*a.shin)/(2.*a.thigh*a.shin)
 var bend:=acos(clampf(cosine,-1.,1.))
 var hip:=atan2(-foot.x,height)+atan2(a.shin*sin(bend),a.thigh+a.shin*cos(bend))
 a.rig.set_bone_pose_rotation(a.bone[index],Quaternion(Vector3.RIGHT,hip-lean))
 a.rig.set_bone_pose_rotation(a.bone[index+1],Quaternion(Vector3.RIGHT,-bend))
 a.rig.set_bone_pose_rotation(a.bone[index+2],Quaternion(Vector3.RIGHT,foot.z-hip+bend))

func _torso(a:Actor,lean:float):
 var pivot:=a.rig.get_bone_rest(a.bone[L_LEG]).origin.y*Vector3.UP
 var bend:=Quaternion(Vector3.RIGHT,lean)
 a.rig.set_bone_pose_rotation(a.bone[ROOT],bend)
 a.rig.set_bone_pose_position(a.bone[ROOT],pivot-bend*pivot+Vector3.UP*a.bob)

func _ride(a:Actor,travel:float):
 cycle.advance(a.body,travel)
 var lean:=-.19
 a.bob=.182
 _torso(a,lean)
 # Each ankle is above and behind the ball of the shoe on its pedal.
 for i in 2:
  var pedal:=cycle.pedals[i].position
  _solve_leg(a,L_LEG if i==0 else R_LEG,Vector3(pedal.z+.092,pedal.y+.017,0.),lean)
 # Symmetric bars let us solve both elbows in the same plane.
 var hip:=a.rig.get_bone_rest(a.bone[R_LEG]).origin
 var shoulder:=hip+(a.shoulder-hip).rotated(Vector3.RIGHT,lean)+Vector3.UP*a.bob
 var reach:=Vector2(shoulder.z-Cycle.GRIP.z,shoulder.y-Cycle.GRIP.y)
 var upper:=-a.rig.get_bone_rest(a.bone[R_ARM+1]).origin.y
 var forearm:=-a.reach.y-upper
 var lower:=Vector2(forearm,a.reach.z).length()
 var angle:=acos(clampf((reach.length_squared()-upper*upper-lower*lower)/(2.*upper*lower),-1.,1.))
 var swing:=atan2(reach.x,reach.y)-atan2(lower*sin(angle),upper+lower*cos(angle))
 for arm in [L_ARM,R_ARM]:
  a.rig.set_bone_pose_rotation(a.bone[arm],Quaternion(Vector3.RIGHT,swing-lean))
  a.rig.set_bone_pose_rotation(a.bone[arm+1],Quaternion(Vector3.RIGHT,angle+atan2(a.reach.z,forearm)))
 a.rig.set_bone_pose_rotation(a.bone[HEAD],Quaternion(Vector3.UP,.054*sin(clock))*Quaternion(Vector3.RIGHT,-lean+.012*sin(clock*2.)))

func _pose(a:Actor,amount:float,free_left:bool,free_right:bool,look:float,tilt:float=0.,running:bool=false):
 var opposite:=fposmod(a.phase+.5,1.)
 var left:=_running_foot(a.phase,amount) if running else _foot(a.phase,a.stride,amount)
 var right:=_running_foot(opposite,amount) if running else _foot(opposite,a.stride,amount)
 var h:=a.thigh+a.shin
 # Lower hips only as much as the more extended leg requires.
 a.bob=minf(left.y+sqrt(h*h-left.x*left.x),right.y+sqrt(h*h-right.x*right.x))-h-.006*amount
 var lean:=-.107*amount if running else 0.
 if running:
  var height:=.036-.122*smoothstep(.0,.186,absf(fposmod(a.phase+.35,.5)-.25))
  a.bob=minf(a.bob,height*amount)
  _torso(a,lean)
 else:a.rig.set_bone_pose_position(a.bone[ROOT],Vector3.UP*a.bob)
 _solve_leg(a,L_LEG,left,lean)
 _solve_leg(a,R_LEG,right,lean)
 var pitch:=tilt+.033*cos(TAU*a.phase*2.)*amount+.018*sin(clock*1.82)
 a.rig.set_bone_pose_rotation(a.bone[HEAD],Quaternion(Vector3.UP,look)*Quaternion(Vector3.RIGHT,pitch-lean))
 if running:
  var swing:=cos(TAU*(a.phase+.10))*amount
  for arm in [L_ARM,R_ARM]:
   var side:=-1. if arm==L_ARM else 1.
   var angle:=.70*swing*side-.33*amount
   a.rig.set_bone_pose_rotation(a.bone[arm],Quaternion(Vector3.RIGHT,angle)*Quaternion(Vector3.BACK,.105*side))
   a.rig.set_bone_pose_rotation(a.bone[arm+1],Quaternion(Vector3.RIGHT,.114+1.1*amount))
  return
 if miniature:
  # At phase zero the left foot lands and the right hand leads. Splay the
  # sleeves clear of the backpack, and keep palms outside the pocket seams.
  var lead:=cos(TAU*(a.phase-.03))*amount
  if free_left:_swing_arm(a,L_ARM,-lead,-1.)
  if free_right:_swing_arm(a,R_ARM,lead,1.)
  return
 var swing:=sin(TAU*(a.phase-.03))*amount
 if free_left:
  a.rig.set_bone_pose_rotation(a.bone[L_ARM],Quaternion(Vector3.RIGHT,a.arm_base.x-.397*swing))
  a.rig.set_bone_pose_rotation(a.bone[L_ARM+1],Quaternion(Vector3.RIGHT,-.154-.083*swing))
 if free_right:
  a.rig.set_bone_pose_rotation(a.bone[R_ARM],Quaternion(Vector3.RIGHT,a.arm_base.y+.397*swing))
  a.rig.set_bone_pose_rotation(a.bone[R_ARM+1],Quaternion(Vector3.RIGHT,.122*(1.+swing)))

func _swing_arm(a:Actor,index:int,lead:float,side:float):
 var pose:=Quaternion(Vector3.RIGHT,.58*lead)*Quaternion(Vector3.BACK,.081*side)
 a.rig.set_bone_pose_rotation(a.bone[index],pose)
 a.rig.set_bone_pose_rotation(a.bone[index+1],Quaternion(Vector3.RIGHT,.114+.105*lead))

func _join_hands():
 # Intersect the two shoulder reach circles. Solving in the pair's local
 # plane keeps both palms together even when one walker steps off a curb.
 var dad:=family[0]
 var kid:=family[1]
 var a:=dad.shoulder+Vector3.UP*(dad.bob+dad.ground)
 var b:=kid.shoulder+Vector3(SPAN,kid.bob+kid.ground,0.)
 var d:=a.distance_to(b)
 var axis:=(b-a)/d
 var t:=(dad.reach.length_squared()-kid.reach.length_squared()+d*d)/(2.*d)
 var radial:=Vector3(axis.y,-axis.x,0.).normalized()
 radial=radial.rotated(axis,-.056+.112*sin(TAU*dad.phase)*pace)
 var grip:=a+axis*t+radial*sqrt(maxf(0.,dad.reach.length_squared()-t*t))
 dad.rig.set_bone_pose_rotation(dad.bone[R_ARM],Quaternion(dad.reach.normalized(),(grip-a).normalized()))
 kid.rig.set_bone_pose_rotation(kid.bone[L_ARM],Quaternion(kid.reach.normalized(),(grip-b).normalized()))

func _pedestrian(a:Actor,dt:float,p:Vector2,q:Vector2,camera_position:Vector3):
 var z:=a.body.position.z+dt*a.speed
 if z>28.:z-=133.
 if z< -105.:z+=133.
 var east:=a.lane>0.
 var lo:=8.27 if east else -8.93
 var hi:=10.35 if east else -7.74
 var aim:=a.lane+.118*sin(z*.452+a.lane)
 # Stay on the inside of the café-side trees and pass in front of benches.
 if east:
  for tree_z in [-28.,-50.,-54.]:
   aim-=.37*(1.-smoothstep(.57,2.4,absf(z-tree_z)))
 else:
  for seat_z in [2.,-15.8,-32.16,-54.4]:
   aim=lerpf(aim,-7.95,1.-smoothstep(.93,2.17,absf(z-seat_z)))
 if show_pair and absf(z-p.y)<3.1:
  var west_edge:=minf(p.x,q.x)-.74
  var east_edge:=maxf(p.x,q.x)+.74
  var target:=west_edge if aim<(p.x+q.x)*.5 else east_edge
  if target<lo:target=east_edge
  if target>hi:target=west_edge
  if aim>west_edge and aim<east_edge:
   aim=lerpf(aim,clampf(target,lo,hi),1.-smoothstep(.60,2.49,absf(z-(p.y+q.y)*.5)))
 var old:=a.body.position.x
 var x:=move_toward(old,aim,dt*1.42)
 if show_pair and absf(z-p.y)<1.68:
  var delta:=Vector2(x,z)-(p if p==q else Geometry2D.get_closest_point_to_segment(Vector2(x,z),p,q))
  if delta.length_squared()<.3721:
   var diff:=delta.normalized()*(.61-delta.length()) if delta.length_squared()>.0001 else Vector2(0.,-.61*signf(a.speed))
   x=clampf(x+diff.x,lo,hi)
   z+=diff.y
 var walked:=Vector2(x-old,wrapf(z-a.body.position.z,-66.5,66.5)).length()
 a.body.position=Vector3(x,.15,z)
 var dist:=camera_position.distance_squared_to(a.body.position)
 var limit:=33.+quality*15.
 a.phase=fposmod(a.phase+walked/(a.stride*a.body.scale.y),1.)
 if dist>limit*limit:
  a.body.visible=false
  return
 var target_yaw:=(PI if a.speed>0 else 0.)+atan2(clampf((x-old)/maxf(dt,.001),-.93,.93)*signf(a.speed),absf(a.speed))
 a.body.rotation.y=lerp_angle(a.body.rotation.y,target_yaw,1.-exp(-dt*7.))
 a.delay-=dt
 if a.body.visible and a.delay>0.:return
 a.body.visible=true
 a.delay=.119 if dist>729. else (.058 if dist>169. else 0.)
 _pose(a,clampf(walked/maxf(dt*.62,.001),0.,1.),true,true,.118*sin(.55*clock+a.lane))

func tick(dt:float,point:Vector2,heading:float,moving:bool,camera_position:Vector3):
 if family.is_empty():return
 var stage=family[0].body.get_parent()
 dt=clampf(dt,0.,.14)
 clock+=dt
 var child:=point+companion_offset(heading)
 var travel:=0.
 var turn:=0.
 if last_point.is_finite():
  travel=point.distance_to(last_point)
  turn=absf(angle_difference(last_heading,heading))
  if travel>1.2:travel=0.
 last_point=point
 last_heading=heading
 pace=move_toward(pace,1. if moving or turn>.007 else .0,dt*7.)
 idle=idle+dt if pace==0. and family.size()==1 else 0.
 var target:=smoothstep(.28,.94,cos((idle-4.6)*.78))
 idle_turn=lerpf(idle_turn,target,1.-exp(-dt*9.))
 for i in family.size():
  var a:=family[i]
  if i==0 and family.size()==1 and walk_leader!=null and is_instance_valid(walk_leader.body):
   a=walk_leader
   a.body.visible=show_pair
  var at:=point if i==0 else child
  a.ground=stage.ground_height(at)
  a.body.position=Vector3(at.x,a.ground,at.y)
  a.body.rotation=Vector3(0.,heading,0.)
  if travel_style=="bike":
   # The front and rear wheel centres sit at local z = -.55 and +.46.
   if at.y< -106.:
    var axis:=Vector2(sin(heading),cos(heading))
    var front:float=stage.ground_height(at-axis*.55)
    var rear:float=stage.ground_height(at+axis*.46)
    a.body.rotation.x=atan2(front-rear,1.01)
    a.body.position.y=lerpf(rear,front,.46/1.01)
   _ride(a,travel)
   continue
  var run:=travel_style=="run"
  var stride:=(RUN_STRIDE if run else a.stride)*a.body.scale.y
  var advance:=minf(travel+turn*(.11 if i==0 else .65),dt*stride*(2.9 if run else 2.18))
  a.phase=fposmod(a.phase+advance/stride,1.)
  if show_pair:
   if family.size()==1:
    # Look down the street now and then. The feet turn less than the head.
    # Keep the player's actual walking direction and the camera independent.
    var toward:=angle_difference(heading,signf(at.x)*PI*.5)
    a.body.rotation.y+=clampf(toward,-.72,.72)*idle_turn
    var look:=.10*sin(clock*1.17)+clampf(toward*.43,-.53,.53)*idle_turn
    _pose(a,pace,true,true,look,.046*idle_turn,run)
    continue
   # Ruby looks up first. Alex answers a moment later, dipping his chin.
   var glance:=smoothstep(.64,.98,sin((clock-(.27 if i==0 else 0.))*.817))
   var yaw:=.046*sin(clock*1.47+i)+(.50 if i==1 else -.42)*glance
   _pose(a,pace,i==0,i==1,yaw,(.245 if i==1 else -.178)*glance)
 if show_pair and family.size()==2:_join_hands()
 for a in crowd:_pedestrian(a,dt,point,child,camera_position)

# The holding arms are sculpted extended. Lower them before swinging freely.
func _free_arm(a:Actor,i:int,amount:float,gesture:float):
 var arm=R_ARM if i==0 else L_ARM
 var swing=sin(TAU*a.phase)*amount*(.38 if i==0 else -.34)
 var outward=-.255 if i==0 else 1.12
 var speak=gesture*(.57+.16*sin(clock*4.)) if i==1 else gesture*(.48+.18*sin(clock*3.4))
 a.rig.set_bone_pose_rotation(a.bone[arm],Quaternion(Vector3.RIGHT,swing+speak)*Quaternion(Vector3.BACK,outward))
 a.rig.set_bone_pose_rotation(a.bone[arm+1],Quaternion(Vector3.RIGHT,.092+speak*.64))

# Indoors each walker has a navigable foot position and both arms are free.
func indoors(dt:float,spots:Array,yaws:Array,motion:Array,gesture:float):
 clock+=dt
 for i in family.size():
  var a=family[i]
  var p=spots[i]
  a.body.position=Vector3(p.x,.018,p.y)
  a.body.rotation.y=yaws[i]
  a.phase=fposmod(a.phase+motion[i]/a.stride,1.)
  a.bob=0.
  var amount=clampf(motion[i]/maxf(dt*1.25,.001),.0,1.)
  _pose(a,amount,true,true,.078*sin(clock*1.47+i),(.18 if i else -.18)*gesture)
  _free_arm(a,i,amount,gesture)

# Residents carry their work in their right hand. Only the free arm swings.
func resident(a:Actor,route,dt:float,portrait:bool,face:float):
 var at=Vector3(route.pos.x,.15,route.pos.y)
 var dist=at.distance_to(a.body.position)
 a.body.position=at
 a.body.rotation.y=face if portrait else route.yaw
 if not a.body.visible:return
 if dist<.65:a.phase=fposmod(a.phase+dist/a.stride,1.)
 var gait=clampf(dist/maxf(dt*.8,.001),0.,1.) if route.walking else 0.
 var glance=.30 if route.gesture=="look" else .075
 var nod=-.18 if route.gesture=="work" else 0.
 if portrait:
  glance=.039
  nod=-.085+.041*sin(clock*3.1)
 _pose(a,gait,true,false,glance*sin(clock*1.11+a.lane),nod)
 if a.body.name=="mia":
  a.rig.set_bone_pose_rotation(a.bone[R_ARM],Quaternion(Vector3.RIGHT,.12))
 else:
  # The flower cone, parcel and sketchbook sit on the crook of the arm.
  a.rig.set_bone_pose_rotation(a.bone[R_ARM],Quaternion(Vector3.RIGHT,.55))
  a.rig.set_bone_pose_rotation(a.bone[R_ARM+1],Quaternion(Vector3.RIGHT,1.10))
 var wave=route.gesture=="wave" and not portrait
 a.delay=move_toward(a.delay,1. if wave else 0.,dt*3.8)
 if a.delay>0.:
  var q=Quaternion(Vector3.FORWARD,1.36)*Quaternion(Vector3.RIGHT,.45)
  var fore=Quaternion(Vector3.FORWARD,1.02+.31*sin(clock*9.))
  a.rig.set_bone_pose_rotation(a.bone[L_ARM],a.rig.get_bone_pose_rotation(a.bone[L_ARM]).slerp(q,a.delay))
  a.rig.set_bone_pose_rotation(a.bone[L_ARM+1],Quaternion.IDENTITY.slerp(fore,a.delay))
