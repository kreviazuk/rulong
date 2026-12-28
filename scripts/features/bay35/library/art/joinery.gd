extends RefCounted

# One surface per rigid assembly. Dimensions use metres. The material kind
# travels with the vertex so the brass fittings and wood share a draw call.
enum { CLOTH, OAK, BRASS, BULB, GLASS, FLOOR, SPINE, PAPER, RUG }
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
var triangles := PackedInt32Array()
var finish: ShaderMaterial

func _vertex(p, n, col):
 points.append(p)
 normals.append(n)
 colours.append(col)

func _quad(a, b, c, d):
 triangles.append(a)
 triangles.append(b)
 triangles.append(c)
 triangles.append(a)
 triangles.append(c)
 triangles.append(d)

func flush(parent, title, shadows = true) -> MeshInstance3D:
 var arrays = []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = points
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_COLOR] = colours
 arrays[Mesh.ARRAY_INDEX] = triangles
 var piece = MeshInstance3D.new()
 piece.mesh = ArrayMesh.new()
 piece.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 piece.material_override = finish
 piece.name = title
 if not shadows: piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(piece)
 points.clear()
 normals.clear()
 colours.clear()
 triangles.clear()
 return piece

func box(p:Vector3, size:Vector3, colour, kind = CLOTH, bevel = 0., b = Basis.IDENTITY):
 var col = Color(Color(colour), kind * .1)
 var half = size * .5
 var radius = minf(bevel, half[half.min_axis_index()] * .95)
 for axis in 3:
  var u = (axis + 1) % 3
  var v = (axis + 2) % 3
  var bevel_u = b[u] * (half[u] - radius)
  var bevel_v = b[v] * (half[v] - radius)
  for sign_axis in [-1.,1.]:
   var normal = b[axis] * sign_axis
   var centre = p + normal * half[axis]
   var i = points.size()
   var dx = bevel_u * sign_axis
   _vertex(centre - dx - bevel_v, normal, col)
   _vertex(centre - dx + bevel_v, normal, col)
   _vertex(centre + dx + bevel_v, normal, col)
   _vertex(centre + dx - bevel_v, normal, col)
   _quad(i,i+1,i+2,i+3)
   if radius <= 0.: continue
   for su in [-1.,1.]:
    var out = b[u] * su
    var edge = centre + bevel_u * su
    var tip = edge + (out - normal) * radius
    var end = bevel_v * su * sign_axis
    var k = points.size()
    _vertex(edge - end, normal, col)
    _vertex(edge + end, normal, col)
    _vertex(tip + end, out, col)
    _vertex(tip - end, out, col)
    _quad(k,k+1,k+2,k+3)
    if axis != 0: continue
    for sv in [-1.,1.]:
     var corner = edge + bevel_v * sv
     var side = b[v] * sv
     var m = points.size()
     _vertex(corner, normal, col)
     _vertex(tip + bevel_v * sv, out, col)
     _vertex(corner + (side - normal) * radius, side, col)
     triangles.append(m)
     var flip = int(sv * su * sign_axis > 0.)
     triangles.append(m + 1 + flip)
     triangles.append(m + 2 - flip)

# A profile in (radius, height) traced up a turned piece.
func turn(p, path, colour, kind, sides = 14, b = Basis.IDENTITY, scale = Vector3.ONE):
 var col = Color(Color(colour), kind * .1)
 for j in path.size():
  var tangent = path[mini(path.size()-1,j+1)] - path[maxi(j-1,0)]
  var first = points.size()
  for i in sides:
   var angle = TAU * i / sides
   var dir = Vector3(cos(angle),0.,sin(angle))
   var n = b * ((dir*tangent.y - Vector3.UP*tangent.x)/scale).normalized()
   _vertex(p + b * ((Vector3.UP*path[j].y+dir*path[j].x)*scale), n, col)
   if j > 0:
    var next = first+(i+1)%sides
    _quad(first+i-sides,next-sides,next,first+i)

func rod(a:Vector3, b:Vector3, radius:float, colour, kind = BRASS, sides = 10):
 var frame = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 var h = a.distance_to(b)
 turn(a, [Vector2.ZERO,Vector2(radius,0),Vector2(radius,h),Vector2(0,h)], colour, kind, sides, frame)

func oval(p, size, colour, kind = CLOTH, b = Basis.IDENTITY, sides = 10):
 var path = []
 for j in 7:
  var t = PI * (j/6. - .5)
  path.append(Vector2(cos(t),sin(t))*.5)
 turn(p, path, colour, kind, sides, b, size)

func label(parent, text, p, height, colour, border = 0) -> Label3D:
 var tag = Label3D.new()
 tag.text = text
 tag.modulate = Color(colour)
 tag.outline_modulate = Color("151929")
 tag.outline_size = border
 tag.font_size = 52
 tag.pixel_size = height/52.
 tag.line_spacing = -6
 tag.position = p
 tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 tag.alpha_cut = Label3D.ALPHA_CUT_DISABLED
 parent.add_child(tag)
 return tag
