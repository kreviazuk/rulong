extends RefCounted

# Bake each rigid group into one vertex-painted surface. A colour's alpha
# doubles as its lighting weight, so window and lantern glass can glow.
var frame := Transform3D.IDENTITY
var paint := ShaderMaterial.new()
var _source := []
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()

func _init():
 paint.shader = preload("res://assets/coast/bay34/rescue/art/enamel.gdshader")
 var block := BoxMesh.new()
 block.size = Vector3.ONE
 var bar := CylinderMesh.new()
 bar.radial_segments = 8
 bar.rings = 0
 bar.height = 1.
 bar.top_radius = 1.
 bar.bottom_radius = 1.
 var ball := SphereMesh.new()
 ball.radius = 1.
 ball.height = 2.
 ball.radial_segments = 12
 ball.rings = 7
 var post = bar.duplicate()
 post.radial_segments = 16
 var cone = bar.duplicate()
 cone.top_radius = .01
 var pine = ball.duplicate()
 pine.radial_segments = 7
 pine.rings = 3
 for form in [block,bar,ball,post,cone,pine]:
  _source.append(form.surface_get_arrays(0))

func _put(id, at, size, tone, basis):
 var src = _source[id]
 var transform = frame * Transform3D(basis.scaled_local(size),at)
 var nrm = transform.basis.inverse().transposed()
 var tint = Color(tone)
 var offset := _points.size()
 _points.append_array(transform * src[Mesh.ARRAY_VERTEX])
 for v in src[Mesh.ARRAY_NORMAL]:
  _colors.append(tint)
  _normals.append((nrm * v).normalized())
 for j in src[Mesh.ARRAY_INDEX]:
  _indices.append(offset + j)

func box(x,y,z,w,h,d,tone,rot=Vector3.ZERO):
 _put(0,Vector3(x,y,z),Vector3(w,h,d),tone,Basis.from_euler(rot))

func oval(x,y,z,w,h,d,tone,rot=Vector3.ZERO):
 _put(2,Vector3(x,y,z),Vector3(w,h,d),tone,Basis.from_euler(rot))

func bush(x,y,z,w,h,d,tone):
 _put(5,Vector3(x,y,z),Vector3(w,h,d),tone,Basis.IDENTITY)

func post(x,y,z,r,h,tone,cone=false):
 _put(4 if cone else 3,Vector3(x,y,z),Vector3(r,h,r),tone,Basis.IDENTITY)

func rod(a:Vector3,b:Vector3,r,tone):
 var delta := b-a
 if delta.length_squared() > .0000001:
  _put(1,(a+b)*.5,Vector3(r,delta.length(),r),tone,Basis(Quaternion(Vector3.UP,delta.normalized())))

func ring(center:Vector3,axis:Vector3,r:float,tube:float,tone,stripe="",count:int=32):
 var u := axis.normalized()
 var v := u.cross(Vector3.RIGHT if absf(u.x)<.9 else Vector3.UP).normalized()
 var w := u.cross(v)
 var p := center + v * r
 for i in count:
  var a := TAU*(i+1)/count
  var q := center + (cos(a)*v+sin(a)*w)*r
  var rim := (q-p).normalized()*tube*.16
  rod(p-rim,q+rim,tube,stripe if stripe!="" and i%(count/4)<count/8 else tone)
  p=q

func panel(a,b,c,d,tone):
 var n = (frame.basis * (b-a).cross(d-a)).normalized()
 var offset := _points.size()
 for p in [a,b,c,d]:
  _points.append(frame * p)
  _colors.append(Color(tone))
  _normals.append(n)
 for j in [0,2,1,0,3,2]:
  _indices.append(offset+j)

func finish(parent,label,shadow=true) -> MeshInstance3D:
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = _points
 arrays[Mesh.ARRAY_NORMAL] = _normals
 arrays[Mesh.ARRAY_COLOR] = _colors
 arrays[Mesh.ARRAY_INDEX] = _indices
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,paint)
 var node := MeshInstance3D.new()
 node.name = label
 node.mesh = mesh
 if not shadow:
  node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 _points.clear()
 _normals.clear()
 _colors.clear()
 _indices.clear()
 frame = Transform3D.IDENTITY
 return node
