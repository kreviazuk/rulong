extends Node3D

const Batch=preload("res://scripts/features/coast_batch.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const SILK=preload("res://assets/coast/bay34/balloon/art/silk.gdshader")
const PANELS=16
const CORD="fff1be"
const OAK="74412e"
const INK="203847"
const TEAL="127476"
const GOLD="ffb441"
const CORAL="de5235"
const SIDES=[-1.,1.]
var silk=ShaderMaterial.new()
var pilot
var flame=Node3D.new()
var pipes=Batch.new()
var beads=Batch.new()
var fixture=Node3D.new()
var firelight:OmniLight3D
var _torch=0.
var _relief=0.

func build(street,shore,level):
 name="Primrose"
 add_child(fixture)
 fixture.rotation.y=-.34
 _cage(shore.paint(street.mat(2)))
 _canopy(street.textures.grain,level)
 _burner(level)
 # Keep Alex's current coat colours without animating the street's skeleton.
 var original=street.family.family[0].body.find_children("*","MeshInstance3D",true,false)[0]
 var actor=load("res://assets/coast/actors/mini_alex.glb")
 pilot=Motion.new()._spawn(fixture,actor,"alex",shore.paint(original.material_override))
 pilot.body.position=Vector3(0,.115,-.228)
 for index in [Motion.L_ARM,Motion.R_ARM]:
  pilot.rig.set_bone_pose_rotation(pilot.bone[index],Quaternion(Vector3.RIGHT,.98))
  pilot.rig.set_bone_pose_rotation(pilot.bone[index+1],Quaternion(Vector3.RIGHT,.91))

# The meridian is fuller above the equator and draws into a short open neck.
# Sample each gore separately so the profile and stitch line coincide.
func _point(u:float,v:float):
 var angle=TAU*u/PANELS
 var lobe=1.-.046*pow(cos(u*PI),4.)
 var radius=.756*pow(1.-v,4.)+3.89*pow(maxf(0.,sin(PI*pow(v,1.31))),.585)
 return Vector3(radius*lobe*sin(angle),8.8*v,radius*lobe*cos(angle))

func _canopy(grain,level:int):
 var around=PANELS*(6 if level==0 else 10)
 var rows=34 if level==0 else 54
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in rows+1:
  var v=1.-pow(1.-float(row)/rows,1.43)
  for column in around+1:
   var u=float(column)*PANELS/around
   var point=_point(u,v)
   var across=_point(u+.01,v)-_point(u-.01,v)
   var along=_point(u,minf(1.,v+.001))-_point(u,maxf(0.,v-.001))
   var normal=Vector3.UP if row==rows else across.cross(along).normalized()
   surface.set_normal(normal)
   surface.set_uv(Vector2(u,v))
   surface.add_vertex(point)
   if row>0 and column>0:
    var k=row*(around+1)+column
    for i in [k-around-2,k-1,k,k-around-2,k,k-around-1]:surface.add_index(i)
 var hull=MeshInstance3D.new()
 hull.name="PetalSilk"
 hull.mesh=surface.commit()
 hull.position.y=3.3
 silk.shader=SILK
 silk.set_shader_parameter("grain",grain)
 hull.material_override=silk
 add_child(hull)

func _rod(a:Vector3,b:Vector3,r:float,color:String):
 var turn=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
 pipes._piece((a+b)*.5,Vector3(2*r,a.distance_to(b)+r*.25,2*r),color,turn)

func _rim(r:float,y:float,t:float,hue:String):
 var last=Vector3(r,y,0)
 for i in range(1,25):
  var next=Vector3(r*cos(i*TAU/24.),y,r*sin(i*TAU/24.))
  _rod(last,next,t,hue)
  last=next

func _cage(material):
 # Woven willow on an oval wooden base, with twine hoops and stitched belts.
 pipes._piece(Vector3.UP*.072,Vector3(1.45,.105,1.45),OAK)
 for i in 16:
  var y=.122+i*.052
  _rim(.691+.116*y,y,.03,["b46d3d","e59143","dd984c","f5b765"][i%4])
 for row in [[.72,.078,.061,OAK],[.805,.952,.074,TEAL],[.805,.89,.027,GOLD],[.805,.992,.022,CORD]]:
  _rim(row[0],row[1],row[2],row[3])
 for i in 24:
  var u=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24.)
  _rod(u*.737+Vector3.UP*.105,u*.832+Vector3.UP*.901,.021 if i%3 else .038,"e4ac66" if i%3 else OAK)
  if i%3:continue
  beads._piece(u*.862+Vector3.UP*.78,Vector3.ONE*.082,GOLD)
  if i%6:
   var ballast=u*.915+Vector3.UP*.422
   beads._piece(ballast,Vector3(.251,.463,.251),CORD)
   _rod(ballast+Vector3.UP*.162,ballast+Vector3.UP*.234,.079,CORAL)
   _rod(ballast+Vector3.UP*.234,u*.83+Vector3.UP*.944,.02,OAK)
 # The four padded uprights double as anchor points for the flying wires.
 for x in SIDES:
  for z in SIDES:
   var corner=Vector3(x,0,z)
   var low=corner*.567+Vector3.UP*.971
   var joint=corner*.468+Vector3.UP*2.48
   _rod(low,joint,.046,INK)
   _rod(low,low.lerp(joint,.74),.067,TEAL)
   for t in [.04,.62,.7,.96]:
    _rod(low.lerp(joint,t),low.lerp(joint,t+.022),.072,GOLD)
   for side in SIDES:
    var dest=corner.rotated(Vector3.UP,side*.327)*.52+Vector3.UP*3.31
    _rod(joint,dest,.018,CORD)
   if z>0.:_rod(joint,joint-Vector3.BACK*.936,.041,INK)
   if x>0.:_rod(joint,joint-Vector3.RIGHT*.936,.041,INK)
 _rim(.735,3.307,.041,INK)
 _rim(.738,3.354,.02,GOLD)
 for x in SIDES:
  var at=Vector3.RIGHT*x*.148+Vector3.UP*2.49
  _rod(at-Vector3.BACK*.473,at+Vector3.BACK*.473,.029,INK)
  pipes._piece(at,Vector3(.257,.324,.261),INK)
  for i in 4:pipes._piece(at+Vector3.UP*(.061*i-.061),Vector3(.279,.031,.279),GOLD)
 var tube=CylinderMesh.new()
 tube.height=1.
 tube.radial_segments=9
 tube.rings=0
 var globe=SphereMesh.new()
 globe.radial_segments=12
 globe.rings=6
 for pair in [[pipes,tube],[beads,globe]]:
  var node=MultiMeshInstance3D.new()
  node.multimesh=pair[0]._mesh(pair[1])
  node.material_override=material
  fixture.add_child(node)

func _burner(level):
 fixture.add_child(flame)
 flame.position.y=2.64
 var fan=Batch.new()
 for side in SIDES:
  var base=Vector3.RIGHT*side*.144
  fan._piece(base+Vector3.UP*.107,Vector3(.186,.253,.186),"45d4ff")
  fan._piece(base+Vector3.UP*.361,Vector3(.236,.615,.236),"fff4af")
  fan._piece(base+Vector3.UP*.632,Vector3(.18,.645,.18),"ffbb63")
  for i in 4:
   var tip=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*.115
   fan._piece(base+tip+Vector3.UP*.405,Vector3(.078,.337+.051*i,.078),"ff9d46")
 var jet=MultiMeshInstance3D.new()
 var tip_mesh=SphereMesh.new()
 tip_mesh.radial_segments=9
 tip_mesh.rings=4
 jet.multimesh=fan._mesh(tip_mesh)
 jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 jet.material_override=StandardMaterial3D.new()
 jet.material_override.vertex_color_use_as_albedo=true
 jet.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 flame.add_child(jet)
 if level>0:
  firelight=OmniLight3D.new()
  firelight.light_color=Color("ff9940")
  firelight.omni_range=3.25
  firelight.position.y=.362
  flame.add_child(firelight)

func sync(inflation:float,burn:bool,vent:bool,t:float,reduced:bool):
 var flicker=1. if reduced else .92+.073*sin(t*27.)+.046*sin(t*49.)
 _torch=flicker if burn else 0.
 _relief=1. if vent else 0.
 silk.set_shader_parameter("lift",clampf(inflation,0.,1.))
 silk.set_shader_parameter("flame",_torch)
 silk.set_shader_parameter("valve",_relief)
 flame.visible=burn
 flame.scale.y=flicker
 if firelight:firelight.light_energy=_torch*1.62
 var lean=0. if reduced else .031*sin(t*1.53+.4)
 pilot.body.rotation.z=lean
 var pitch=.14 if burn else -.13
 var look=0. if reduced else .43*sin(t*.736)
 var head=Quaternion(Vector3.UP,look)*Quaternion(Vector3.RIGHT,pitch+lean)
 pilot.rig.set_bone_pose_rotation(pilot.bone[Motion.HEAD],head)
