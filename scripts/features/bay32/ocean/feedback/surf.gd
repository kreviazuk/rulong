extends RefCounted

# Two instanced draws for the whole pod. Nothing here runs on an engine
# clock: resampling a moment also reproduces every droplet and ripple.
const Mist=preload("res://assets/coast/bay32/ocean/feedback/spray.gdshader")
const Ring=preload("res://assets/coast/bay32/ocean/feedback/ripple.gdshader")
var drops:MultiMesh
var ripples:MultiMesh
var count=0
var rings=0

func setup(parent):
 var drop=SphereMesh.new()
 drop.radial_segments=6
 drop.rings=3
 drop.radius=1.
 drop.height=2.
 drops=_batch(parent,drop,Mist,144,"Spindrift")
 var foam=SurfaceTool.new()
 foam.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 48:
  for p in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
   var t=(i+p[0])/48.
   var a=t*TAU
   var radius=(.61+.39*p[1])*(1.+.047*sin(6.*a)+.023*sin(13.*a))
   foam.set_normal(Vector3.UP)
   foam.set_uv(Vector2(t,p[1]))
   foam.add_vertex(Vector3(cos(a)*radius,.03,sin(a)*radius))
 ripples=_batch(parent,foam.commit(),Ring,12,"SurfaceFoam")

func _batch(parent,mesh,shader,limit,label_text):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=mesh
 mm.instance_count=limit
 mm.visible_instance_count=0
 mm.custom_aabb=AABB(Vector3(-3,-1,-11),Vector3(6,9,22))
 var node=MultiMeshInstance3D.new()
 node.name=label_text
 node.multimesh=mm
 var mat=ShaderMaterial.new()
 mat.shader=shader
 # Draw after the street lens (126), just like CoastStage.drizzle.
 mat.render_priority=127
 node.material_override=mat
 node.layers=4
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 parent.add_child(node)
 return mm

func clear():
 count=0
 rings=0

func publish():
 drops.visible_instance_count=count
 ripples.visible_instance_count=rings

func _ring(center:Vector3,extent:Vector2,fade:float):
 if fade<=.001 or rings>=ripples.instance_count:return
 var scale_by=Vector3(extent.x,1.,extent.y)
 center.y=.004*rings
 ripples.set_instance_transform(rings,Transform3D(Basis.from_scale(scale_by),center))
 ripples.set_instance_color(rings,Color(fposmod(rings*.33,1.),1,1,fade))
 rings+=1

func _drop(at:Vector3,r:float,stretch:float,fade:float,mist=false):
 if fade<=.001 or at.y<0. or count>=drops.instance_count:return
 drops.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3(r,r*stretch,r)),at))
 drops.set_instance_color(count,Color(0. if mist else 1.,1,1,fade))
 count+=1

func splash(at:Vector3,t:float,size_m:float,quality:int):
 if t<0. or t>=1.45:return
 _ring(at,Vector2(1.,1.26)*(.28+1.2*t)*size_m,.87*(1.-smoothstep(.16,1.45,t)))
 if quality>0 and t>.18:
  _ring(at,Vector2(1.,1.5)*(.12+.87*t)*size_m,.5*(1.-smoothstep(.31,1.16,t)))
 for i in [8,19,28][quality]:
  var a=i*2.39996
  var age=t-fposmod(a,.19)
  if age<=0.:continue
  var vy=2.2+2.05*fposmod(i*.723,1.)
  var y=age*(vy-4.91*age)
  if y<=0.:continue
  var xz=Vector3(cos(a),0.,sin(a)*1.33)*(.14+age*(.61+.41*sin(a*3.)))
  var r=(.058+.026*sin(a*5.))*size_m
  _drop(at+(xz+Vector3.UP*y)*size_m,r,1.33+absf(vy-9.82*age)*.54,.81)

# Two nostrils emit diverging fans. A dense core breaks into larger
# translucent eddies at altitude, then blows downwind as the whale sinks.
func exhale(origin:Vector3,t:float,quality:int):
 var n:int=[42,88,112][quality]
 for i in n:
  var flight=t-fposmod(i*.61803,.98)
  if flight<=0. or flight>=1.52:continue
  var side=1. if i%2==0 else -1.
  var a=i*2.39996
  var h=flight*(8.36+1.28*sin(a*3.)-5.43*flight)
  var spread=flight*(.77+.16*h)
  var at=origin+Vector3((side*.64+cos(a)*.67)*spread,h,sin(a)*spread*.61+flight*flight*.43)
  var mist=i%3!=0
  var r=.089+.54*flight if mist else .039+.009*cos(a)
  var opacity=.38+.12*cos(a) if mist else .78
  _drop(at,r,1.12+3.7*exp(-5.*flight),opacity*(1.-smoothstep(.56,1.52,flight)),mist)

func contact(at:Vector3,t:float):
 var strength=smoothstep(.75,1.71,t)*(1.-smoothstep(6.,7.27,t))
 _ring(at,Vector2(1.5,4.15)*(.85+.08*sin(t*4.)),strength*.86)
 _ring(at,Vector2(1.91,4.84)*(.9+.08*cos(t*4.)),strength*.48)

# As the flukes rise the last sheets of water separate into falling beads.
func runoff(body:Transform3D,t:float,q:int):
 if t<4.7 or t>=7.:return
 var strength=smoothstep(4.7,5.27,t)*(1.-smoothstep(6.03,7.,t))
 for i in [8,18,26][q]:
  var x=(.34+fposmod(i*.61803,1.)*1.48)*(1. if i%2 else -1.)
  var flight=fposmod(t-4.7+i*.394,.81)
  var at=body*Vector3(x,0.,-4.54-absf(x)*.58)
  at.y-=4.91*flight*flight
  at.z-=flight*.38
  _drop(at,.019+.007*sin(i*3.71),2.+flight*3.,strength*.77)
