extends RefCounted

const Batch=preload("res://scripts/features/coast_batch.gd")
const Wake=preload("res://scripts/features/wilds/swim_wake.gdshader")
var _rim:MultiMeshInstance3D
var _target:Node3D
var _wake:MeshInstance3D
var _drops:MultiMeshInstance3D
var _sea:float

func _geometry(s,parent,batch,mesh,label):
 var part=MultiMeshInstance3D.new()
 part.name=label
 part.multimesh=batch._mesh(mesh)
 part.material_override=s.mat(2)
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.layers=4
 part.visibility_range_end=[51.,71.,104.][s.quality]
 parent.add_child(part)
 return part

func _marker(batch,at:Vector3,d:float,tint:String):
 batch._piece(at,Vector3(d,d*.83,d),tint)
 batch._piece(at+Vector3.UP*d*.095,Vector3(d*1.01,d*.35,d*1.01),"fff7d5")

func _pennant(batch,at:Vector3,side:float):
 batch._piece(at+Vector3.UP*.99,Vector3(.055,2.,.055),"ffdfa3")
 batch._piece(at+Vector3.UP*1.98,Vector3(.085,.073,.085),"ff8426")
 for i in 5:
  var offset=Vector3(side*(.09+i*.125),1.78+.025*sin(i*1.05),.065*sin(i*1.38))
  var angle=Basis(Vector3.UP,side*(-.64+.28*i))
  for j in 2:
   var center=at+offset+Vector3.UP*(j-.5)*.186
   batch._piece(center,Vector3(.154,.19,.032),"ff553e" if j else "ffd147",angle)

func build(stage,perimeter:Array,goal:Vector2,sea:float):
 _sea=sea
 var batch=Batch.new()
 var bead=SphereMesh.new()
 bead.rings=4
 bead.radial_segments=10
 # Keep the two shore openings clear. A necklace of striped floats
 # marks the rest of the boundary before the player reaches it.
 for i in range(1,perimeter.size()-1):
  if i in [13,14,15,19]:continue
  var a=perimeter[i]
  var b=perimeter[i+1]
  var slices=maxi(1,roundi(a.distance_to(b)/1.38))
  for j in slices:
   var p=a.lerp(b,float(j)/slices)
   _marker(batch,Vector3(p.x,.025,p.y),.37 if j==0 else .23,"ff6238" if j==0 else "ffbf31")
 _rim=_geometry(stage,stage,batch,bead,"SwimBoundary")
 _rim.position.y=sea
 for pair in [[-30.62,-62.27,-1.],[-26.26,-62.65,1.],[-22.95,-61.78,-1.],[-19.93,-61.42,1.]]:
  _pennant(batch,Vector3(pair[0],.15,pair[1]),pair[2])
 _geometry(stage,stage,batch,BoxMesh.new(),"SwimFlags")
 # A navigation spar to one side leaves the goal itself open for rescue.
 _target=Node3D.new()
 _target.name="RescueBuoy"
 _target.position=Vector3(goal.x-1.06,sea,goal.y)
 stage.add_child(_target)
 var barrel=CylinderMesh.new()
 barrel.height=1.
 barrel.radial_segments=14
 barrel.rings=1
 for bands in [[.024,.65,.295,"df432f"],[.188,.615,.055,"fff7d5"],[.247,.42,.11,"fa5d32"],
               [.48,.172,.43,"f4eed4"],[.48,.177,.152,"ec4e32"],[.72,.27,.065,"1d5b60"],
               [.84,.133,.18,"ffe2a0"],[.94,.196,.049,"28505b"]]:
  batch._piece(Vector3.UP*bands[0],Vector3(bands[1],bands[2],bands[1]),bands[3])
 _geometry(stage,_target,batch,barrel,"ReflectiveBands")
 _wake=MeshInstance3D.new()
 _wake.name="SwimmingRipples"
 var plane=PlaneMesh.new()
 plane.size=Vector2(4.,6.)
 _wake.mesh=plane
 var mat=ShaderMaterial.new()
 mat.shader=Wake
 _wake.material_override=mat
 _wake.layers=4
 _wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _wake.visible=false
 stage.add_child(_wake)
 for i in [6,12,16][stage.quality]:
  batch._piece(Vector3.ZERO,Vector3.ONE,"c1fcfa" if i%3 else "f7ffff")
 _drops=_geometry(stage,stage,batch,bead,"StrokeSpray")
 _drops.visible=false

func update(time:float,p:Vector2,yaw:float,depth:float,phase:float,effort:float):
 if not is_instance_valid(_target):return
 _rim.position.y=_sea+sin(time*2.34)*.027
 _target.position.y=_sea+sin(time*1.94)*.055
 _target.rotation.z=sin(time*1.64)*.089
 _target.rotation.x=cos(time*1.27)*.051
 _wake.visible=depth>.005
 _drops.visible=depth>.04 and effort>.05
 if not _wake.visible:return
 var basis=Basis(Vector3.UP,yaw)
 var at=Vector3(p.x,_sea+.023,p.y)
 _wake.transform=Transform3D(basis,at+basis.z)
 var mat=_wake.material_override
 mat.set_shader_parameter("flow",Vector3(phase,effort,smoothstep(.01,.44,depth)))
 if not _drops.visible:return
 _drops.transform=Transform3D(basis,at)
 # Tiny ballistic splashes at the arm sweep and kick, synchronized to
 # the rig. The batch is reused for the whole visit, including wading.
 var batch=_drops.multimesh
 for i in batch.instance_count:
  var side=-1. if i%2==0 else 1.
  var arm=i%4<2
  var part=fposmod(phase-(.29 if arm else .76)+.043*(i/4),1.)*2.52
  var energy=effort*(.82+.18*cos(i*1.84))
  var age=minf(part,1.)
  var size=.041*(1.-age*.6)*energy if part<1. else .001
  var point=Vector3(side*((.48 if arm else .15)+age*(.17+.14*sin(i*3.34))),
    1.1*age*(1.-age)*energy-.018,(-.22 if arm else .64)+.83*age+.081*sin(i*1.167))
  batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(size,size*1.23,size)),point))
