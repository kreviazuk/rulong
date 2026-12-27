extends Node3D

const Model=preload("res://scripts/features/bay32/ocean/feedback/cetaceans.gd")
const SkinShader=preload("res://assets/coast/bay32/ocean/feedback/skin.gdshader")
const Surf=preload("res://scripts/features/bay32/ocean/feedback/surf.gd")
# Apex time, lead, lane, scale, jump height, speed.
const POD=[
 [1.34,3.,-.92,1.,1.42,5.22],
 [1.65,-.15,1.02,.91,1.76,4.93],
 [2.02,-2.91,-.35,.76,1.21,4.72]
]
var kind=""
var surfaced=0
var splashes=0
var blowing=false
var pod=[]
var whale:MeshInstance3D
var surf=Surf.new()

func setup():
 var shared=Model.new().build(false)
 for i in POD.size():pod.append(_spawn(shared,"Dolphin"+str(i),1.))
 whale=_spawn(Model.new().build(true),"Humpback",4.)
 surf.setup(self)
 dive()

func _spawn(mesh,label_text,size_m):
 var animal=MeshInstance3D.new()
 var mat=ShaderMaterial.new()
 mat.shader=SkinShader
 mat.set_shader_parameter("size_m",size_m)
 animal.mesh=mesh
 animal.material_override=mat
 animal.name=label_text
 animal.extra_cull_margin=size_m
 animal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 animal.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 add_child(animal)
 return animal

func dive():
 visible=false
 kind=""
 surfaced=0
 splashes=0
 blowing=false
 whale.visible=false
 for animal in pod:animal.visible=false
 surf.clear()
 surf.publish()

func pose(species:String,center:Vector2,dir:Vector2,age:float,quality:int):
 if age<0. or age>=(8. if species=="whale" else 4.8):
  dive()
  return
 if kind!=species:
  for animal in pod:animal.visible=false
  whale.visible=false
 kind=species
 surfaced=0
 blowing=false
 surf.clear()
 var z=Vector3(dir.x,0.,dir.y).normalized()
 transform=Transform3D(Basis(Vector3.UP.cross(z),Vector3.UP,z),Vector3(center.x,-.84,center.y))
 if species=="whale":_sound(age,quality)
 else:
  for i in POD.size():_jump(i,age,quality)
 surf.publish()
 splashes=surf.rings+surf.count
 visible=surfaced>0 or splashes>0

func _spine(animal,curve:float,wave:float,phase:float):
 var skin=animal.material_override
 skin.set_shader_parameter("bend",curve)
 skin.set_shader_parameter("kick",wave)
 skin.set_shader_parameter("phase",phase)

func _jump(i:int,t:float,q:int):
 var profile=POD[i]
 var age=t-profile[0]
 var x=profile[2]
 var size_m=profile[3]
 var peak=profile[4]
 var speed=profile[5]
 var z=profile[1]+speed*age
 # Ballistic center of mass; the beak leads and the tail follows its arc.
 var y=peak-4.54*age*age
 var pitch=atan2(-9.08*age,speed)
 var bank=.21*sin(i*2.2+age*3.5)
 var half_time=sqrt(peak/4.54)
 for side in [-1.,1.]:
  var pass_time=side*half_time
  var at=Vector3(x,0.,profile[1]+pass_time*speed)
  surf.splash(at,age-pass_time+.10,size_m*(1. if side>0. else .78),q)
 var dolphin=pod[i]
 dolphin.visible=y>=-1.72*size_m
 if not dolphin.visible:return
 var basis_at=Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,bank)
 dolphin.transform=Transform3D(basis_at.scaled(Vector3.ONE*size_m),Vector3(x,y,z))
 _spine(dolphin,.26-.15*smoothstep(.1,.6,absf(age)),.095+.086*absf(age),age*10.+i)
 surfaced+=1

func _sound(t:float,q:int):
 # The head rises first. The high point then rolls down the back. Release
 # the arch as the peduncle turns nearly vertical for the final fluke lift.
 var rise=smoothstep(.0,1.98,t)
 var roll=smoothstep(2.58,5.77,t)
 var lift=smoothstep(3.84,6.15,t)
 var plunge=smoothstep(6.05,7.68,t)
 var y=-3.13+2.81*rise-.32*roll+.25*sin(roll*PI)-1.94*lift-3.67*plunge
 var pitch=.126-.47*smoothstep(1.92,4.27,t)-.79*lift
 var curve=.041+.079*sin(roll*PI)-.066*lift
 var at=Vector3(0.,y,(t-2.6)*1.38)
 # Roll into the dive so both flukes clear the water and open to shore.
 var turn=smoothstep(4.45,6.14,t)
 var bank=.092*sin(t*1.29)-1.12*turn
 var rot=Basis(Vector3.UP,.16*roll+.12*turn)*Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,bank)
 whale.transform=Transform3D(rot,at)
 _spine(whale,curve,.118,t*3.21)
 whale.visible=t>.48 and t<7.59
 surfaced=int(whale.visible)
 var foam_center=Vector3(.0,0.,at.z-2.18*roll)
 surf.contact(foam_center,t)
 surf.runoff(whale.transform,t,q)
 blowing=t>1.89 and t<4.40
 if blowing:
  # Keep the plume near the twin blowholes, then leave it in the air.
  var source=whale.transform*Vector3(0.,1.13,1.72)
  source.y=maxf(.08,source.y)
  source.z=minf(2.55,source.z)
  surf.exhale(source,t-1.89,q)
 for side in [-1.,1.]:
  surf.splash(Vector3(side*.92,0.,.22),t-1.31,1.04,q)
  surf.splash(Vector3(side*.97,0.,1.36),t-4.5,1.24,q)
  surf.splash(Vector3(side*.94,0.,4.34),(t-6.93)*1.41,1.37,q)
