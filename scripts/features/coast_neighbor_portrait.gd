extends "res://scripts/features/story_stage.gd"

# Retain the usual conversation stage and effects. Its guests wear the same
# outfits, curved eyes and sculpted locks they wore a moment ago on the street.
const Motion=preload("res://scripts/features/coast_motion.gd")
var motion=Motion.new()

func _person(_g,id):
 var key="alex" if id==0 else ("mia" if id==1 else "neighbor_"+str(id))
 var resource=load(Motion.ACTORS+"mini_"+key+".glb")
 var skin=ShaderMaterial.new()
 skin.shader=load("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("grain",load("res://assets/coast/grain.res"))
 skin.set_shader_parameter("role",7)
 skin.set_shader_parameter("variant",id*.23)
 var actor=motion._spawn(scene,resource,key,skin)
 return {"node":actor.body,"actor":actor}

func _actor(person,side,speaking):
 var actor=person.actor
 var t=moment
 motion.clock=t
 var turn=sin(t*1.95+.84*side)
 var nod=speaking*(.046+.043*sin(t*7.))
 var wave=1.-smoothstep(.34,1.22,t) if side>0 else smoothstep(1.94,2.31,t)*(1.-smoothstep(2.84,3.4,t))
 var rise=0.
 if happy:
  rise=.138*pow(maxf(0.,sin(t*5.52+side*.54)),1.35)*exp(-t*.52)
  wave=.81+.15*sin(t*7.+side)
 actor.body.position=Vector3(.55*side,.009+rise+.007*turn,0)
 actor.body.rotation=Vector3(0,PI-side*(.38+.038*turn),side*.012*turn)
 motion._pose(actor,0.,true,true,-side*.107+.044*turn,-nod)
 var outer=Motion.R_ARM if side<0 else Motion.L_ARM
 var inner=Motion.L_ARM if side<0 else Motion.R_ARM
 var outward=Quaternion(Vector3.FORWARD,side*(.12+1.36*wave))
 actor.rig.set_bone_pose_rotation(actor.bone[outer],outward*Quaternion(Vector3.RIGHT,.48*wave))
 actor.rig.set_bone_pose_rotation(actor.bone[outer+1],Quaternion(Vector3.FORWARD,side*wave*(1.+.29*sin(t*9.))))
 var gesture=speaking*(.45+.15*sin(t*5.))
 actor.rig.set_bone_pose_rotation(actor.bone[inner],Quaternion(Vector3.RIGHT,.13+gesture))
 actor.rig.set_bone_pose_rotation(actor.bone[inner+1],Quaternion(Vector3.RIGHT,.122+gesture*.83))
