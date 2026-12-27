extends MultiMeshInstance3D

# Layer a soft pool under the belly and four denser footprints. Draw the
# whole set in one batch, also on low where light shadows are disabled.
func _init():
 var points:=PackedVector3Array()
 var colors:=PackedColorArray()
 var triangles:=PackedInt32Array()
 for j in 5:
  for i in 24:
   var a:=i*TAU/24.
   var r:=j*.25
   points.append(Vector3(r*cos(a),0,r*sin(a)))
   colors.append(Color(.26,.084,.09,.46*(1.-smoothstep(0.,1.,r))))
   if j>0:
    var n:=(j-1)*24+i
    var next:=(j-1)*24+(i+1)%24
    triangles.append_array([n,n+24,next,next,n+24,next+24])
 var data:=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=triangles
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.render_priority=-1
 mesh.surface_set_material(0,mat)
 multimesh=MultiMesh.new()
 multimesh.mesh=mesh
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.instance_count=5
 multimesh.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3(.277,1,.466)),Vector3(0,.002,-.03)))
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func follow(guest):
 for i in 4:
  var p:Vector3=guest.rig.get_bone_pose(guest.Pelt.LEGS+2+i*3).origin
  var size:=1.-smoothstep(.055,.245,p.y)*.85
  var basis:=Basis.from_scale(Vector3(.136*size,1,.167*size))
  multimesh.set_instance_transform(i+1,Transform3D(basis,Vector3(p.x,.003,p.z+.016)))
