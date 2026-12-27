extends Node3D

const Shore=preload("res://scripts/features/bay34/balloon/art/shore.gd")
const Balloon=preload("res://scripts/features/bay34/balloon/art/aerostat.gd")
const Batch=preload("res://scripts/features/coast_batch.gd")
const PEG=Vector3(-61.21,.41,-60.72)
var rig=Balloon.new()
var shore=Shore.new()
var _line=MultiMeshInstance3D.new()
var _shade=MeshInstance3D.new()

func build(street,quality:int,cam:Camera3D,dusk:bool):
 add_child(shore)
 shore.build(street,quality,cam)
 add_child(rig)
 rig.build(street,shore,quality)
 _mooring(shore.paint(street.mat(2)))
 _contact()
 set_dusk(dusk)

func set_dusk(dusk:bool):
 shore.set_dusk(dusk)
 rig.silk.set_shader_parameter("dusk",float(dusk))

func _mooring(mat):
 var tube=CylinderMesh.new()
 tube.height=1.
 tube.rings=0
 tube.radial_segments=8
 var peg=Batch.new()
 for item in [[-.066,.195,.374,"23555e"],[.063,.251,.05,"ffd066"],[.114,.201,.078,"e8503a"]]:
  peg._piece(PEG+Vector3.UP*item[0],Vector3(item[1],item[2],item[1]),item[3])
 var post=MultiMeshInstance3D.new()
 post.multimesh=peg._mesh(tube)
 post.material_override=mat
 add_child(post)
 var line=Batch.new()
 for i in 12:line._piece(Vector3.ZERO,Vector3.ONE,"ffe9a2" if i%4 else "b94a2f")
 _line.multimesh=line._mesh(tube)
 _line.material_override=mat
 add_child(_line)

func _tether(height:float):
 var anchor=rig.transform*Vector3(.76,.319,-.26)
 var bend=minf(.07+height*.059,.31)
 var a=PEG
 var n=_line.multimesh.instance_count
 for i in n:
  var t=(i+1.)/n
  var b=PEG.lerp(anchor,t)-Vector3.UP*bend*sin(t*PI)
  var turn=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
  var scale_by=Vector3(.041,a.distance_to(b)+.006,.041)
  _line.multimesh.set_instance_transform(i,Transform3D(turn*Basis.from_scale(scale_by),(a+b)*.5))
  a=b

func _contact():
 var soft=GradientTexture2D.new()
 soft.gradient=Gradient.new()
 soft.gradient.colors=PackedColorArray([Color("2b16219a"),Color("2b162100")])
 soft.fill=GradientTexture2D.FILL_RADIAL
 soft.fill_from=Vector2(.5,.5)
 soft.fill_to=Vector2(.99,.5)
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_texture=soft
 _shade.mesh=PlaneMesh.new()
 _shade.material_override=mat
 _shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(_shade)

func sync(pos:Vector2,altitude:float,inflation:float,burn:bool,vent:bool,pad:Vector2,radius:float,time:float,reduced:bool,tethered:bool):
 shore.sync(pad,radius,0. if reduced else time)
 rig.position=Vector3(pos.x,.15+altitude,pos.y)
 var bank=0. if reduced else .027*smoothstep(0.,2.,altitude)
 rig.rotation=Vector3(bank*sin(time*.93),0,bank*cos(time*.72))
 rig.sync(inflation,burn,vent,time,reduced)
 _line.visible=tethered and rig.visible
 if _line.visible:_tether(altitude)
 _shade.visible=altitude<4. and rig.visible
 if _shade.visible:
  _shade.position=Vector3(pos.x,.17,pos.y)
  _shade.scale=Vector3.ONE*(1.41+.31*altitude)
  _shade.material_override.albedo_color.a=1.-smoothstep(0.,4.,altitude)
