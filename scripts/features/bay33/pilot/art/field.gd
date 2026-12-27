extends RefCounted

# Extra airside furniture is local to the pilot's view. No street geometry
# or passenger route is moved by an occupied runway.
const Batch=preload("res://scripts/features/coast_batch.gd")
const FLARE=preload("res://assets/coast/bay32/air/feedback/flares.gdshader")
const STRIP=preload("res://scripts/features/bay32/air/rules/flight.gd")
const MAST=Vector3(-126.55,.15,-29.)
const COPPER="e64b29"
const ENAMEL="fff1ca"
const NAVY="25465a"
const QUAD=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]
var _sleeve:MultiMesh
var _lamps:ShaderMaterial
var _dusk=0.

func build(world):
 _dusk=[.25,.57,1.][world.hours]
 var material=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.roughness=.74
 var trim=Batch.new()
 var lights=SurfaceTool.new()
 lights.begin(Mesh.PRIMITIVE_TRIANGLES)
 var center=Vector3(STRIP.STRIP_X,STRIP.DECK,-34.)
 for side in [-1.,1.]:
  # Approach trestles continue the illuminated centreline over open water.
  for i in 6:
   var crossbar=Vector3(STRIP.STRIP_X,-.32,4.+i*5.)
   var post=crossbar+Vector3(side*.68,-.36,0.)
   trim._piece(post,Vector3(.129,.78,.13),COPPER)
   trim._piece(crossbar+Vector3(side*.52,0,0),Vector3(1.04,.115,.155),NAVY)
   for j in 2:
    var at=crossbar+Vector3(side*(.265+j*.53),.10,0.)
    trim._piece(at,Vector3(.21,.112,.18),ENAMEL)
    _bulb(lights,at+Vector3.UP*.076,8.,.52)
  for i in range(-9,10):
   var position=center+Vector3(side*4.18,.134,i*3.)
   _bulb(lights,position,7. if abs(i)>7 else 2.,.34)
  # High-intensity touchdown zone and distance-to-go paint.
  for j in [0.,1.]:
   for z in [-17.,-50.]:
    var p=Vector3(STRIP.STRIP_X+side*(2.36+.42*j),.188,z)
    trim._piece(p,Vector3(.265,.011,2.96),ENAMEL)
  for x in range(-1,2,2):
   var pier=Basis(Vector3.UP,deg_to_rad(-7.))*Vector3(side*36.,31.6,x*4.35)
   _bulb(lights,Vector3(-75.,0,176.)+pier,3.,1.42)
 _bulb(lights,Vector3(-55.,10.,-9.),2.,2.48)
 _bulb(lights,Vector3(-106.,9.93,-21.),3.,.86)
 _windsock(world,trim,material)
 _contacts(world)
 var decor=MultiMeshInstance3D.new()
 decor.name="LandingZone"
 decor.multimesh=trim._mesh(trim.cube)
 decor.material_override=material
 decor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.add_child(decor)
 var glow=MeshInstance3D.new()
 glow.name="ThresholdAndPylons"
 _lamps=ShaderMaterial.new()
 _lamps.shader=FLARE
 _lamps.set_shader_parameter("range_m",325.)
 _lamps.set_shader_parameter("approach",1.)
 glow.mesh=lights.commit()
 glow.material_override=_lamps
 glow.extra_cull_margin=3.
 glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.add_child(glow)

func _bulb(surface,at,kind,size):
 for corner in QUAD:
  surface.set_uv(corner)
  surface.set_uv2(Vector2(kind,size))
  surface.add_vertex(at)

func _windsock(world,trim,material):
 trim._piece(MAST+Vector3.UP*.1,Vector3(.48,.2,.48),NAVY)
 for i in 8:
  trim._piece(MAST+Vector3.UP*(.425+i*.45),Vector3(.073,.45,.073),COPPER if i%2 else ENAMEL)
 trim._piece(MAST+Vector3.UP*3.89,Vector3(.13,.24,.13),NAVY)
 var funnel=CylinderMesh.new()
 funnel.height=1.
 funnel.bottom_radius=.5
 funnel.top_radius=.44
 funnel.rings=0
 funnel.radial_segments=12
 var batch=Batch.new()
 for i in 7:batch._piece(Vector3.ZERO,Vector3.ONE,COPPER if i%2==0 else ENAMEL)
 _sleeve=batch._mesh(funnel)
 var sock=MultiMeshInstance3D.new()
 sock.name="Windsock"
 sock.multimesh=_sleeve
 sock.material_override=material
 sock.visibility_range_end=142.
 world.add_child(sock)

func update(s:Dictionary,t:float):
 _lamps.set_shader_parameter("conditions",Vector4(t,_dusk,0.,1. if s.blocked else 0.))
 # A slack windsock hangs below the collar. Stronger crosswinds lift its
 # mouth and send a travelling ripple down the tapered fabric.
 var tip=MAST+Vector3.UP*4.
 var lift=smoothstep(.0,.81,absf(s.wind))
 for i in 7:
  var ripple=sin(t*5.9-.63*i)
  var delta=Vector3(signf(s.wind)*lift,-1.+lift*(.95-.048*i),.016*i*ripple).normalized()
  var diameter=.563*pow(.88,i)
  var frame=Basis(Quaternion(Vector3.UP,delta))*Basis.from_scale(Vector3(diameter,.33,diameter))
  _sleeve.set_instance_transform(i,Transform3D(frame,tip+delta*.15))
  tip+=delta*.30


# A single soft mesh anchors distant geometry beyond the shadow cascade;
# the low preset keeps these shadows without rendering a second view.
func _contacts(world):
 var ground=SurfaceTool.new()
 ground.begin(Mesh.PRIMITIVE_TRIANGLES)
 for spot in [
  [-55.,-9.,3.22,2.81],[-54.,49.5,8.15,2.68],
  [-106.,-21.,2.35,2.12],[-112.,-47.8,3.6,5.15],
  [-61.,-7.3,1.02,.63],[-58.,-11.1,1.12,.74],
  [-52.7,-18.5,1.17,.72],[-45.1,-6.78,1.04,.61]]:
  _shadow(ground,Vector3(spot[0],.175,spot[1]),Vector3(spot[2],0.,spot[3]))
 for i in 6:_shadow(ground,Vector3(-120.,-.805,4.+i*5.),Vector3(1.35,0.,.55))
 var shade=MeshInstance3D.new()
 shade.name="ShoreContact"
 shade.mesh=ground.commit()
 var ink=StandardMaterial3D.new()
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ink.vertex_color_use_as_albedo=true
 ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 shade.material_override=ink
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.add_child(shade)

func _shadow(surface,origin,extent):
 for i in 18:
  surface.set_color(Color(.018,.025,.042,.55))
  surface.add_vertex(origin)
  surface.set_color(Color(.018,.025,.042,0.))
  for j in [i,i+1]:
   var angle=TAU*j/18.
   surface.add_vertex(origin+extent*Vector3(cos(angle),0.,sin(angle)))
