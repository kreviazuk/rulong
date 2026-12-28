extends "res://scripts/features/decor_room.gd"

# Static parts share one vertex-painted mesh per pivot. Only the text and
# contact shadows use textures. All dimensions in the hall are in metres.
const FONT = preload("res://assets/maple.ttf")
const INK = "1a3444"
const CREAM = "fff2d6"
const AQUA = "009b98"
const SUN = "ffb431"
const RUBBER = "182b3d"
const TRIM = "89a7ae"
const METAL = "d2e2e0"

var rounded
var glow := StandardMaterial3D.new()
var shade := StandardMaterial3D.new()

func prepare():
 _primitives()
 mat.metallic_specular = .27
 mat.roughness = .57
 glow.vertex_color_use_as_albedo = true
 glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 var bevel = BoxMesh.new()
 bevel.size = Vector3.ONE
 bevel.subdivide_depth = 2
 bevel.subdivide_height = 2
 bevel.subdivide_width = 2
 rounded = bevel.surface_get_arrays(0)
 var ramp = Gradient.new()
 ramp.offsets = PackedFloat32Array([0., .36, .68, 1.])
 ramp.colors = PackedColorArray([Color(.04,.08,.14,.5),Color(.04,.08,.14,.36),Color(.04,.08,.14,.15),Color(.04,.08,.14,0.)])
 var mask = GradientTexture2D.new()
 mask.width = 96
 mask.height = 96
 mask.gradient = ramp
 mask.fill = GradientTexture2D.FILL_RADIAL
 mask.fill_from = Vector2(.5,.5)
 mask.fill_to = Vector2(1.,.5)
 shade.albedo_texture = mask
 shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 add_child(camera)
 camera.current = true

func pad(x,y,z,w,h,d,r,col,rotation_rad=Vector3.ZERO):
 var half_size = Vector3(w,h,d)*.5
 r = minf(r, minf(half_size.x,minf(half_size.y,half_size.z))*.996)
 var turn = Basis.from_euler(rotation_rad)
 var offset = vertices.size()
 var paint = Color(col)
 paint = paint.lerp(paint.srgb_to_linear(),.54).darkened(.055)
 for v in rounded[Mesh.ARRAY_VERTEX]:
  var n = (v.sign()*(v.abs()-Vector3.ONE*.25).max(Vector3.ZERO)).normalized()
  vertices.append(Vector3(x,y,z)+turn*((half_size-Vector3.ONE*r)*v.sign()+n*r))
  normals.append(turn*n)
  colors.append(paint)
 for index in rounded[Mesh.ARRAY_INDEX]:
  indices.append(index+offset)

func rod(a,end,r,col):
 var span = end-a
 stamp(1,(end+a)*.5,Vector3(r,span.length(),r),col,Basis(Quaternion(Vector3.UP,span.normalized())).get_euler()*180./PI)

func bake(parent,title,lit=false):
 var instance = MeshInstance3D.new()
 instance.name = title
 instance.mesh = _mesh()
 parent.add_child(instance)
 if lit:
  instance.material_override = glow
  instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return instance

func caption(parent,at,words,w,col=CREAM):
 var label = Label3D.new()
 label.font = FONT
 label.text = words
 label.font_size = 76
 label.pixel_size = w / FONT.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,76).x
 label.position = at
 label.outline_size = 0
 label.modulate = Color(col)
 label.double_sided = false
 label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(label)
 return label

func contact(parent,x,y,z,w,d):
 var patch = MeshInstance3D.new()
 var plane = PlaneMesh.new()
 plane.size = Vector2(w,d)
 plane.material = shade
 patch.mesh = plane
 patch.position = Vector3(x,y,z)
 patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(patch)
 return patch
