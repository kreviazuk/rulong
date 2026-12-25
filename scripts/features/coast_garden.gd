extends RefCounted

# The café trellises, flower pots, cables and 46 bulbs share one opaque mesh.
# Only the two lanterns nearest the tables cast light onto the pavement.
const SURFACE=preload("res://assets/coast/garden.gdshader")
const GLOW=preload("res://assets/coast/garden_glow.gdshader")
const POST_X=7.06
const INNER=5.2
const OUTER=12.5
const FINIAL=3.184

var garden:ShaderMaterial
var lantern:ShaderMaterial
var glow:ShaderMaterial
var halos:MultiMeshInstance3D

func setup(stage):
 garden=ShaderMaterial.new()
 garden.shader=SURFACE
 lantern=garden.duplicate()
 lantern.set_shader_parameter("lantern",true)
 glow=ShaderMaterial.new()
 glow.shader=GLOW
 # The transparent lens pass at priority 126 reads the opaque scene first.
 glow.render_priority=127
 var decor=stage.model("garden",Vector3.ZERO)
 var limit=[25.,39.,56.][stage.quality]
 decor.material_override=garden
 decor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 decor.visibility_range_end=limit
 decor.layers=1
 # Centre, halo radius, offset towards the camera, strength.
 # Flat patches use two radii and a fifth field of 0. They share the glow pass.
 var centres=[[Vector3(11.29,.161,0.),1.89,1.35,.089,0.]]
 for side in [-1.,1.]:
  var near_post=Vector3(POST_X,FINIAL,side*INNER)
  _string(centres,Vector3(12.58,4.51,side*3.65),near_post,11,.51)
  _string(centres,near_post,Vector3(POST_X,FINIAL,side*OUTER),14,.62)
  # Wall sconces and the pair of copper pendants above each pastry counter.
  centres.append([Vector3(12.44,2.337,side*3.434),1.12,.145,.86])
  for j in [-1.,1.]:
   centres.append([Vector3(13.47,2.277+j*.074,side*2.11+j*.574),.91,.15,.44])
  centres.append([Vector3(10.71,.161,side*1.98),2.85,1.91,.173,0.])
  centres.append([Vector3(7.38,.161,side*INNER),1.84,1.57,.192,0.])
  stage.obstacles.append([Vector2(11.68,side*3.8),.47*.47])
  for offset in [INNER,OUTER]:
   var z=side*offset
   var pole=stage.model("lamp",Vector3(POST_X,.15,z),side*.27)
   pole.material_override=lantern
   pole.visibility_range_end=limit
   pole.layers=1
   if stage.quality<2:pole.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var base=Vector2(POST_X,z)
   stage.trees.append([pole,base])
   stage.obstacles.append([base,.41*.41])
   stage.obstacles.append([base+Vector2(.07,.54*side),.38*.38])
   centres.append([Vector3(POST_X,2.654,z),1.22,.23,.68])
  var light=stage.bulb(Vector3(POST_X,2.52,side*INNER),"ffb365",4.65,6.)
  light.visible=false
  if stage.hours>=0:
   light.light_energy=6.*([.028,.012,.244] if stage.advanced else [.035,.079,.48])[stage.hours]
 _halos(stage,centres,limit)
 if stage.hours>=0:daylight(stage.hours,stage.rain)

# Socket positions on the two parabolic cable spans in garden.glb.
func _string(centres:Array,a:Vector3,b:Vector3,count:int,sag:float):
 for i in range(1,count):
  var u=float(i)/count
  var centre=a.lerp(b,u)-Vector3.UP*(4.*u*(1.-u)*sag+.117)
  centres.append([centre,.369,.064,.78])

func _halos(stage,centres:Array,limit:float):
 var quad=QuadMesh.new()
 quad.size=Vector2(2.,2.)
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=quad
 batch.instance_count=centres.size()
 for i in centres.size():
  var h=centres[i]
  batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,h[0]))
  batch.set_instance_custom_data(i,Color(h[1],h[2],h[3],h[4] if h.size()>4 else 1.))
 halos=MultiMeshInstance3D.new()
 halos.name="GardenGlow"
 halos.multimesh=batch
 halos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 halos.material_override=glow
 halos.visibility_range_end=limit
 stage.add_child(halos)

func daylight(t,wet):
 if garden==null:return
 var strength=[.0,.62,1.][t]
 garden.set_shader_parameter("warmth",strength)
 lantern.set_shader_parameter("warmth",strength)
 if halos:halos.visible=t>0
 if glow:glow.set_shader_parameter("warmth",strength*(1.12 if wet else .82))
