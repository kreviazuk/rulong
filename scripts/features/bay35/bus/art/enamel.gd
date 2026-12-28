extends "res://scripts/features/decor_room.gd"

# Build one indexed, painted surface for each independently moving part.
const FACE = preload("res://assets/maple.ttf")
const TEAL = "127877"
const DARK = "164756"
const IVORY = "fff1cb"
const INK = "1d2432"
const CHROME = "c0d3ce"
const ORANGE = "ec6340"
const AMBER = "ffb333"
const RUBBER = "29232b"
var bevel
var lit := StandardMaterial3D.new()
var glass := StandardMaterial3D.new()

func _init():
 _primitives()
 # We share the single activity camera. Dispose of the unused room camera.
 camera.free()
 camera = null
 var base := BoxMesh.new()
 base.subdivide_depth = 2
 base.subdivide_width = 2
 base.subdivide_height = 2
 bevel = base.surface_get_arrays(0)
 var cyl := CylinderMesh.new()
 cyl.radial_segments = 32
 cyl.rings = 0
 cyl.height = 1
 cyl.top_radius = 1
 cyl.bottom_radius = 1
 shapes.append(cyl.surface_get_arrays(0))
 mat.roughness = .49
 mat.metallic_specular = .29
 lit.vertex_color_use_as_albedo = true
 lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.albedo_color = Color(.53,.82,.94,.16)
 glass.cull_mode = BaseMaterial3D.CULL_BACK
 glass.roughness = .16

func pivot(parent,title,at=Vector3.ZERO):
 var node := Node3D.new()
 node.name = title
 node.position = at
 parent.add_child(node)
 return node

func pack(parent,title,finish=null):
 var node := MeshInstance3D.new()
 node.mesh = _mesh()
 node.name = title
 if finish:
  node.material_override = finish
  node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

# Duplicate the corner of the unit box along each face. The normal of the
# nearest inner box then gives independent radii for long, shallow panels.
func pad(x,y,z,w,h,d,r,key,rotation=Vector3.ZERO):
 var size := Vector3(w,h,d)*.5
 r = minf(r,minf(size.x,minf(size.y,size.z))*.99)
 var origin := Vector3(x,y,z)
 var turn := Basis.from_euler(rotation)
 var col := Color(key)
 col = col.lerp(col.srgb_to_linear(),.54).darkened(.055)
 var start := vertices.size()
 for v in bevel[Mesh.ARRAY_VERTEX]:
  var n = (v.sign()*(v.abs()-Vector3.ONE*.25).max(Vector3.ZERO)).normalized()
  vertices.append(origin + turn*((size-Vector3.ONE*r)*v.sign()+n*r))
  normals.append(turn*n)
  colors.append(col)
 for idx in bevel[Mesh.ARRAY_INDEX]:
  indices.append(start+idx)

func disc(x,y,z,r,h,key,roll=0,pitch=0):
 stamp(4,Vector3(x,y,z),Vector3(r,h,r),key,Vector3(pitch,0,roll))

func rod(a,b_end,r,key):
 var v = b_end-a
 stamp(1,(a+b_end)*.5, Vector3(r,v.length(),r),key,
  Basis(Quaternion(Vector3.UP,v.normalized())).get_euler()*180./PI)

func label(parent,at,words,width,key=IVORY,yaw=0.):
 var node := Label3D.new()
 node.font = FACE
 node.font_size = 72
 node.text = words
 node.pixel_size = width/FACE.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x
 node.position = at
 node.rotation.y = yaw
 node.outline_size = 0
 node.modulate = Color(key)
 node.double_sided = false
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end = 34.
 parent.add_child(node)
 return node
