extends RefCounted

# In-world scenery only. Never add these meshes to travel, camera collision
# or the district's lists of venues, lights and interactable objects.
const ROTORS=[Vector3(38,29,167.4),Vector3(57,31,176.4),Vector3(77,24,183.4)]
var materials=[]
var clock:MultiMesh
var last_minute=-1

func build(stage):
 var group=Node3D.new()
 group.name="CoastHorizon"
 stage.add_child(group)
 var coast=ShaderMaterial.new()
 coast.shader=stage.shader("vista")
 var hills=coast.duplicate()
 hills.set_shader_parameter("ridge",true)
 var rotor=coast.duplicate()
 rotor.set_shader_parameter("spin",true)
 materials=[coast,hills,rotor]
 for key in ["West","South","East","Foothills","Peaks"]:
  var mountain=key in ["Foothills","Peaks"]
  _place(group,key,stage.mesh_for("vista_"+key.to_lower()),hills if mountain else coast,4 if mountain else 1)
 for i in ROTORS.size():
  var blades=_place(group,"Rotor"+str(i),stage.mesh_for("vista_rotor"),rotor,1)
  blades.position=ROTORS[i]
  blades.extra_cull_margin=4.
 # The ferry hall has three dials. Batch all six hands in one draw.
 var hands=MultiMeshInstance3D.new()
 hands.name="FerryClock"
 clock=MultiMesh.new()
 clock.transform_format=MultiMesh.TRANSFORM_3D
 clock.use_colors=true
 clock.mesh=BoxMesh.new()
 clock.instance_count=6
 for i in 6:clock.set_instance_color(i,Color("243844").srgb_to_linear())
 hands.multimesh=clock
 hands.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hands.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 hands.material_override=coast
 group.add_child(hands)

func set_time(minutes:int):
 if last_minute==minutes:return
 last_minute=minutes
 for i in clock.instance_count:clock.set_instance_transform(i,hand_pose(i))

# Dial axes and scale match horizon_east._clock.
func hand_pose(index:int):
 var center=Vector3(221,26.55*.72,-29)
 var normal=[Vector3.LEFT,Vector3.FORWARD,Vector3.BACK][index/2]
 var face=Basis(Vector3.UP.cross(normal),Vector3.UP,normal)
 var long_hand=index%2
 var period=60. if long_hand else 720.
 var arm=face*Basis(Vector3.BACK,-TAU*last_minute/period)
 var length=1.65 if long_hand else 1.16
 var size=Vector3(.24 if long_hand else .32,length,.09)
 var pos=center+normal*(3.76+.13*long_hand)+arm.y*length*.5
 return Transform3D(arm*Basis.from_scale(size),pos)

func _place(group,key,mesh,material,layer):
 var item=MeshInstance3D.new()
 item.name=key
 item.mesh=mesh
 item.material_override=material
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 item.layers=layer
 group.add_child(item)
 return item

func daylight(stage):
 for mat in materials:
  mat.set_shader_parameter("hour",stage.hours)
  mat.set_shader_parameter("weather",stage.front)
  mat.set_shader_parameter("blackout",stage.blackout)
  mat.set_shader_parameter("sun_dir",stage.sun.basis.z)
