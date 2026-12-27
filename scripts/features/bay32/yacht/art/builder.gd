extends "res://scripts/features/decor_room.gd"

# All stationary pieces of a model share a single vertex-colour draw.
# Alpha carries the contribution of the daylight pass, 0 for lamps.
func panel(a, b1, b2, d, tone, flip = 1.):
 var offset = vertices.size()
 var tint = Color(tone)
 tint = tint.lerp(tint.srgb_to_linear(), .54).darkened(.055)
 var n = (b1 - a).cross(d - a).normalized() * flip
 for v in [a, b1, b2, d]:
  vertices.append(v)
  normals.append(n)
  colors.append(tint)
 for idx in [0,1,2,2,3,0]:
  indices.append(offset + idx)

func rod(a:Vector3, end:Vector3, r, tone):
 var axis = end - a
 stamp(1, (a + end) * .5, Vector3(r,axis.length(),r), tone,
  Quaternion(Vector3.UP,axis.normalized()).get_euler() * (180./PI))

func hoop(at:Vector3, r, thick, tone, upright = true, stripes = "", segments = 24):
 var x = Vector3.RIGHT
 var y = Vector3.UP if upright else Vector3.BACK
 for i in segments:
  var a = i * TAU / segments
  var b1 = a + TAU / segments
  var start = at + (cos(a)*x + sin(a)*y)*r
  var end = at + (cos(b1)*x + sin(b1)*y)*r
  var edge = (end - start).normalized() * thick * .17
  var band = stripes != "" and absf(sin(a*2.)) < .49
  rod(start - edge, end + edge, thick, stripes if band else tone)
