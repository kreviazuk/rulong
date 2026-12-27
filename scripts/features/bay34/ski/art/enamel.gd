extends RefCounted

# One surface per hinge or stationary group. Shared meshes and vertex
# colours keep the draw count independent of the number of little details.
const FONT = preload("res://assets/maple.ttf")
const INK = "223451"
const CREAM = "fff5ce"
const SUN = "ffbd38"
const PINE = "18665e"
const RED = "ee4537"
const ICE = "dff5ff"
var material := StandardMaterial3D.new()
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var primitives := []
var palette := {}

func _init():
 material.vertex_color_use_as_albedo = true
 material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
 var block := BoxMesh.new()
 block.size = Vector3.ONE
 primitives.append(block.surface_get_arrays(0))
 var rod := CylinderMesh.new()
 rod.radial_segments = 10
 rod.rings = 0
 rod.top_radius = 1.
 rod.bottom_radius = 1.
 rod.height = 1.
 primitives.append(rod.surface_get_arrays(0))
 for resolution in [10,22]:
  var sphere := SphereMesh.new()
  sphere.radial_segments = resolution
  sphere.rings = resolution / 2
  sphere.radius = 1.
  sphere.height = 2.
  primitives.append(sphere.surface_get_arrays(0))

func tone(hex:String) -> Color:
 if not palette.has(hex):
  var c := Color(hex)
  palette[hex] = c.lerp(c.srgb_to_linear(),.49)
 return palette[hex]

func _stamp(id:int,pos:Vector3,size:Vector3,hex:String,b:Basis):
 var source = primitives[id]
 var base := points.size()
 var shade := tone(hex)
 points.append_array(Transform3D(b.scaled_local(size),pos) * source[Mesh.ARRAY_VERTEX])
 var perpendicular := b.scaled_local(Vector3.ONE / size)
 for n in source[Mesh.ARRAY_NORMAL]:
  normals.append((perpendicular*n).normalized())
  colors.append(shade)
 for i in source[Mesh.ARRAY_INDEX]:
  indices.append(base+i)

func box(at:Vector3,size:Vector3,hex:String,tilt:=0.,yaw:=0.,pitch:=0.):
 _stamp(0,at,size,hex,Basis.from_euler(Vector3(pitch,yaw,tilt)))

func oval(at:Vector3,radii:Vector3,hex:String,tilt:=0.,fine:=false,yaw:=0.,pitch:=0.):
 _stamp(3 if fine else 2,at,radii,hex,Basis.from_euler(Vector3(pitch,yaw,tilt)))

func pin(a:Vector3,b:Vector3,r:float,hex:String):
 var axis := b-a
 _stamp(1,a.lerp(b,.5),Vector3(r,axis.length(),r),hex,Basis(Quaternion(Vector3.UP,axis.normalized())))

func slat(a:Vector3,b:Vector3,width:float,height:float,hex:String):
 var axis := b-a
 _stamp(0,a.lerp(b,.5),Vector3(width,height,axis.length()),hex,Basis.looking_at(axis.normalized()))

func tri(a:Vector3,b:Vector3,c:Vector3,hex:String,up:=Vector3.UP):
 var base := points.size()
 var face := (b-a).cross(c-a).normalized()
 if face.dot(up)>0.:
  indices.append_array([base,base+2,base+1])
 else:
  indices.append_array([base,base+1,base+2])
  face = -face
 points.append_array([a,b,c])
 var shade := tone(hex)
 for i in 3:
  normals.append(face)
  colors.append(shade)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,hex:String,up:=Vector3.UP):
 tri(a,b,d,hex,up)
 tri(b,c,d,hex,up)

func mesh() -> ArrayMesh:
 var data := []
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX] = points
 data[Mesh.ARRAY_NORMAL] = normals
 data[Mesh.ARRAY_COLOR] = colors
 data[Mesh.ARRAY_INDEX] = indices
 var shape := ArrayMesh.new()
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 shape.surface_set_material(0,material)
 points.clear()
 normals.clear()
 colors.clear()
 indices.clear()
 return shape

func put(root:Node3D,at:=Vector3.ZERO,shape:Mesh=null,shadows:=true) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.mesh = mesh() if shape==null else shape
 node.position = at
 if not shadows:
  node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(node)
 return node

func copies(root:Node3D,shape:Mesh,transforms:Array,shadows:=false) -> MultiMeshInstance3D:
 var node := MultiMeshInstance3D.new()
 var mm := MultiMesh.new()
 mm.mesh = shape
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.instance_count = transforms.size()
 for i in transforms.size():
  mm.set_instance_transform(i,transforms[i])
 node.multimesh = mm
 if not shadows:
  node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(node)
 return node

func lettering(root:Node3D,at:Vector3,words:String,height:float,yaw:=0.,ink:=CREAM):
 var letters := Label3D.new()
 letters.font = FONT
 letters.text = words
 letters.font_size = 80
 letters.pixel_size = height/80.
 letters.modulate = Color(ink)
 letters.outline_size = 0
 letters.position = at
 letters.rotation.y = yaw
 letters.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
 letters.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 root.add_child(letters)

func shadow(root:Node3D,size:Vector2,at:=Vector3.ZERO) -> MeshInstance3D:
 var ramp := Gradient.new()
 ramp.offsets = PackedFloat32Array([0.,.41,1.])
 ramp.colors = PackedColorArray([Color(.11,.2,.39,.57),Color(.2,.29,.54,.34),Color(.27,.43,.63,0.)])
 var radial := GradientTexture2D.new()
 radial.gradient = ramp
 radial.fill = GradientTexture2D.FILL_RADIAL
 radial.fill_from = Vector2.ONE*.5
 radial.fill_to = Vector2(1.,.5)
 var mat := StandardMaterial3D.new()
 mat.albedo_texture = radial
 mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 var sheet := PlaneMesh.new()
 sheet.size = size
 sheet.material = mat
 return put(root,at,sheet,false)
