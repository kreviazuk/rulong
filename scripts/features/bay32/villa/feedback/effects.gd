extends Node3D

# All effects are scrubbed by the host's normalized action clock. No emitter
# timers survive a cancelled gesture, suspension or a change of household.
const Motion=preload("res://scripts/features/coast_motion.gd")
const BLUE="69d9ed"
const FOAM="dfffff"
const BRASS="f5bb56"
const JADE="3da99e"
const INK="285361"
const COUNT=16
const ACTION_TO_TOOL={"18":"water","sell":"pick"}
var meshes={}
var tools={}
var drops:MultiMesh
var rings=[]
var current=""

func _mesh(kind,tint):
 var key=kind+tint
 if meshes.has(key):return meshes[key]
 var shape
 match kind:
  "round":
   shape=SphereMesh.new()
   shape.radial_segments=9
   shape.rings=5
  "tube":
   shape=CylinderMesh.new()
   shape.height=1.
   shape.radial_segments=12
   shape.rings=1
  "ring":
   shape=TorusMesh.new()
   shape.inner_radius=.46
   shape.outer_radius=.5
   shape.rings=24
   shape.ring_segments=5
  _:shape=BoxMesh.new()
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tint)
 mat.roughness=.52
 if tint in [FOAM,BLUE,BRASS]:
  mat.emission_enabled=true
  mat.emission=Color(tint)
  mat.emission_energy_multiplier=.36
 shape.material=mat
 meshes[key]=shape
 return shape

func _part(parent,kind,color,p,size,x=0.,z=0.):
 var node=MeshInstance3D.new()
 node.mesh=_mesh(kind,color)
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.position=p
 node.rotation=Vector3(x,0,z)
 node.scale=size
 parent.add_child(node)
 return node

func _tool(op):
 var tool=Node3D.new()
 add_child(tool)
 tools[op]=tool
 tool.visible=false
 match op:
  "water":
   _part(tool,"tube",JADE,Vector3.ZERO,Vector3(.34,.28,.34))
   for y in [-.13,.13]:
    _part(tool,"tube",BRASS,Vector3(0,y,0),Vector3(.35,.03,.35))
   _part(tool,"tube",INK,Vector3(0,.15,0),Vector3(.24,.01,.24))
   _part(tool,"ring",JADE,Vector3(0,.04,.18),Vector3(.25,.72,.31),0.,PI*.5)
   _part(tool,"tube",BRASS,Vector3(0,.059,-.257),Vector3(.067,.37,.067),-1.03)
   _part(tool,"tube",INK,Vector3(0,.16,-.421),Vector3(.149,.06,.149),-1.03)
  "sow":
   _part(tool,"box",BRASS,Vector3.ZERO,Vector3(.24,.26,.097))
   _part(tool,"box",INK,Vector3(0,.11,0),Vector3(.25,.03,.11))
   _part(tool,"round","f77a49",Vector3(0,0,-.055),Vector3(.123,.138,.032))
   _part(tool,"round",JADE,Vector3(.018,.069,-.055),Vector3(.089,.038,.03),0.,.39)
  "pick":
   _part(tool,"tube","c47e42",Vector3.ZERO,Vector3(.43,.19,.43))
   for y in [-.08,.075]:
    _part(tool,"tube",BRASS,Vector3(0,y,0),Vector3(.454,.037,.454))
   _part(tool,"ring","e3a74e",Vector3(0,.068,0),Vector3(.441,.98,.422),PI*.5)
   for i in 4:
    var p=Vector3(.107,.116,0).rotated(Vector3.UP,i*PI*.5)
    _part(tool,"round",["f47746","ffbb38","d3462a","ff7c46"][i],p,Vector3(.185,.207,.185))
    _part(tool,"round","6bad52",p+Vector3(.026,.104,0),Vector3(.084,.036,.071),0.,.51)
  "23":
   _part(tool,"box","bcd2d7",Vector3(0,.112,0),Vector3(.066,.47,.043))
   _part(tool,"tube",INK,Vector3(0,-.015,0),Vector3(.081,.224,.081))
   _part(tool,"round",INK,Vector3(0,-.126,0),Vector3(.084,.079,.087))
   _part(tool,"box","d7e1e0",Vector3(0,.33,0),Vector3(.154,.074,.072))
   for side in [-1,1]:
    _part(tool,"box","d7e1e0",Vector3(.073*side,.38,0),Vector3(.042,.11,.063),0.,-.24*side)
 return tool

func _ready():
 var pool=MultiMeshInstance3D.new()
 drops=MultiMesh.new()
 drops.transform_format=MultiMesh.TRANSFORM_3D
 drops.mesh=_mesh("round",BLUE)
 drops.instance_count=COUNT
 drops.visible_instance_count=0
 pool.multimesh=drops
 pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(pool)
 for i in 3:
  rings.append(_part(self,"ring",FOAM,Vector3.ZERO,Vector3.ONE))
 visible=false

func _select(op):
 current=op
 for held in tools.values():held.visible=false
 for ring in rings:ring.visible=op=="20"
 visible=op!=""
 if not visible:return
 if op!="20":
  if not tools.has(op):_tool(op)
  tools[op].visible=true
 var shade={"sow":BRASS,"water":BLUE,"pick":"f6da65"}.get(op,FOAM)
 drops.mesh=_mesh("round",shade)
 drops.visible_instance_count=COUNT if op=="20" or op=="water" else 8

func _drop(i,p,size,aspect=1.):
 var s=maxf(.001,size)
 drops.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(s,s*aspect,s)),p))

func _wake(t):
 var amount=smoothstep(.10,.21,minf(t,1.-t))
 visible=amount>.01
 if not visible:return
 for i in COUNT:
  var u=fposmod(t*6.+i*.3819,1.)
  var side=1. if i%2==0 else -1.
  var p=Vector3(side*(.31+.51*u),.05+1.32*u*(1.-u),-.68+.97*u)
  _drop(i,p,amount*(.072-.048*u),1.37)
 for i in rings.size():
  var u=fposmod(t*2.65+i/3.,1.)
  var diameter=amount*(.37+1.43*u)
  rings[i].position=Vector3(0,.066+.009*i,-.48+.51*u)
  rings[i].scale=Vector3(diameter,.21*(1.-u)+.028,diameter*.72)

func _garden(op,t,actor):
 var held=tools[op]
 var wave=sin(TAU*t*3.)
 var weight=smoothstep(.0,.12,minf(t,1.-t))
 var palm=Vector3(.38,.87+.086*wave,-.459-.08*cos(TAU*t*3.))
 var size=1.
 if actor:
  # Follow the animated wrist in world space, including forward lean and
  # the actor's own scale. The grip uses the palm from the cooking rig.
  var rig=actor.rig
  var elbow=rig.get_bone_global_pose(actor.bone[Motion.R_ARM+1])
  var child=rig.get_bone_rest(actor.bone[Motion.HEAD]).origin.y<1.
  var tip=Vector3(.016,-.178,-.009)*(.8 if child else 1.)
  palm=to_local(rig.to_global(elbow*tip))
  size=actor.body.scale.y*(.8 if child else 1.)
 held.scale=Vector3.ONE*maxf(.001,weight*size)
 held.position=palm
 held.rotation=Vector3.ZERO
 if op=="water" or op=="sow":
  held.rotation.x=(-.44+.24*wave) if op=="water" else -2.21+.42*wave
  if op=="water":held.position-=held.basis*Vector3(0,.04,.303)
  var lip=held.transform*(Vector3(0,.17,-.47) if op=="water" else Vector3(0,.13,0))
  for i in drops.visible_instance_count:
   var u=fposmod(t*5.+i*.3819,1.)
   var p=lip+Vector3(.13*sin(i*4.73)*u,-.88*u*u,-u*(.27+.15*cos(i*2.)))
   _drop(i,p,weight*(.048 if op=="water" else .061),1.74 if op=="water" else .73)
 else:
  if op=="23":held.rotation.x=-1.04+.61*wave
  else:held.position-=held.basis*Vector3(0,.27,0)
  for i in drops.visible_instance_count:
   var u=fposmod(t*3.+i*.375,1.)
   var p=held.position+Vector3(.29*cos(i*4.4),.27+.51*u,.22*sin(i*4.4)-.19)
   _drop(i,p,weight*.07*sin(PI*u),1.5)

func show_action(op:String,progress:float,feet:Vector3,heading:float,actor=null):
 var kind=ACTION_TO_TOOL.get(op,op)
 if current!=kind:_select(kind)
 if kind=="":return
 position=feet
 rotation.y=heading
 if kind=="20":
  position.y=0.
  _wake(progress)
 else:_garden(kind,progress,actor)
