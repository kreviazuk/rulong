extends RefCounted

# The outdoor rig is shared with walking, cycling and wardrobe previews.
# Rotate about the shoulders, then solve the two arm segments in swimmer
# space. The head counter-rotates to keep the airway clear during recovery.
const Motion=preload("res://scripts/features/coast_motion.gd")
var phase=0.
var effort=0.
var _last

func restore():
 if _last!=null:
  if is_instance_valid(_last.rig):
   _last.rig.set_bone_pose_rotation(_last.bone[Motion.ROOT],Quaternion.IDENTITY)
  _last=null

func _bend(a,link:int,rotation:Quaternion,weight:float):
 var idx=a.bone[link]
 var previous=a.rig.get_bone_pose_rotation(idx)
 a.rig.set_bone_pose_rotation(idx,previous.slerp(rotation,weight).normalized())

func pose(a,dt:float,heading:float,moving:bool,weight:float):
 effort=move_toward(effort,1. if moving else 0.,minf(dt,.1)*3.65)
 phase=fposmod(phase+dt*lerpf(.63,.96,effort),1.)
 if weight<=0.:return
 _last=a
 var wave=TAU*phase
 var sweep=sin(PI*smoothstep(.06,.66,phase))
 var pull=sin(PI*smoothstep(.31,.87,phase))
 var gather=sin(PI*smoothstep(.47,.95,phase))
 var tilt=lerpf(-.21,-1.27+.27*pull,effort)
 var roll=.044*sin(wave)*effort
 var body=Quaternion(Vector3.RIGHT,tilt)*Quaternion(Vector3.UP,roll)
 var pivot=Vector3.UP*a.shoulder.y
 var lift=.028*sin(wave-.5)+.058*pull*effort
 var root=a.bone[Motion.ROOT]
 var previous=a.rig.get_bone_pose_position(root)
 a.rig.set_bone_pose_position(root,previous.lerp(pivot-body*pivot+Vector3.UP*lift,weight))
 _bend(a,Motion.ROOT,body,weight)
 _bend(a,Motion.HEAD,Quaternion(Vector3.RIGHT,-tilt-.08-.07*effort)*Quaternion(Vector3.UP,-roll),weight)
 a.body.rotation.y=lerp_angle(a.body.rotation.y,heading,weight)
 for side in [-1.,1.]:
  var arm=Motion.L_ARM if side<0. else Motion.R_ARM
  var scull=side*sin(wave)
  var upper=Vector3(side*(.85+.09*scull),-.37,-.26-.26*scull)
  var fore=Vector3(side*(.71-.1*scull),-.09,-.5+.41*scull)
  # Extend, press out, pull toward the chest, then tuck the elbows
  # and glide. The legs draw up a little later than the palms.
  upper=upper.lerp(Vector3(side*(.28+.76*sweep+.28*pull),-.23-.35*pull,-1.+.76*sweep+1.05*pull),effort)
  fore=fore.lerp(Vector3(side*(.06+.91*sweep-.91*pull),-.12-.28*sweep+.21*gather,-.97+.56*sweep),effort)
  var rest=a.rig.get_bone_rest(a.bone[arm+1]).origin.normalized()
  var shoulder=Quaternion(rest,body.inverse()*upper.normalized())
  var elbow=Quaternion(Vector3.DOWN,(body*shoulder).inverse()*fore.normalized())
  _bend(a,arm,shoulder,weight)
  _bend(a,arm+1,elbow,weight)
  var leg=Motion.L_LEG if side<0. else Motion.R_LEG
  var kick=lerpf(.43+.27*scull,gather,effort)
  var hip=Quaternion(Vector3.RIGHT,.08+.61*kick)*Quaternion(Vector3.BACK,side*(.12+.55*kick))
  _bend(a,leg,hip,weight)
  _bend(a,leg+1,Quaternion(Vector3.RIGHT,-.15-1.31*kick),weight)
  _bend(a,leg+2,Quaternion(Vector3.RIGHT,-.38+.64*kick),weight)
