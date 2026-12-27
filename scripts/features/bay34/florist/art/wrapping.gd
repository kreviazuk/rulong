extends RefCounted

# The two sheets curl independently. Each has a cream lining and a separate
# upper hem. Only the folding pose changes during animation.
const GOLD = "edb051"
const SILK = [["a32349","dc3359","fe7691"], ["0c514f","167e75","4db7a0"]]
const PAPER = [["f68e99","ffbfba"], ["fac57b","ffe4a5"]]
const KNOT = Vector3(0,1.158,.498)
var room
var sleeve
var sheets = []
var bow
var band
var step = 0
var style = -1
var elapsed = 0.0

func setup(workroom, stand):
 room = workroom
 sleeve = room.group(stand,"GiftWrap")
 sleeve.hide()

func sync(w, phase):
 var target = int(w.wrap)
 if target == 0:
  step = 0
  sleeve.hide()
  return
 var rebuild = style != int(w.vase)
 if rebuild:
  style = int(w.vase)
  _build()
 if step != target or rebuild:
  elapsed = 0.0 if phase == "wrap" and target == step + 1 else 1.0
  step = target
  sleeve.show()
  _pose()

func tick(dt):
 if step > 0 and elapsed < 1.0:
  elapsed = minf(1.0, elapsed + dt / (.58 if step == 3 else .46))
  _pose()

func _pose():
 for i in 2:
  sheets[i].visible = step > i
  if step > i:
   var fold = smoothstep(0.,1.,elapsed) if step == i + 1 else 1.
   sheets[i].set_blend_shape_value(0,1. - fold)
   sheets[i].position.y = -.09 * sin(fold * PI)
 bow.visible = step == 3
 band.visible = step == 3
 if step == 3:
  var tighten = smoothstep(0.,.63,elapsed)
  band.scale = Vector3(1.,.12+.88*tighten,1.)
  var pull = smoothstep(.18,.92,elapsed)
  var size = .01 + .99*pull + .12*sin(PI*smoothstep(.55,1.,elapsed))
  bow.scale = Vector3(size, size * (1. -.17*sin(PI*pull)), size)
  bow.rotation.z = -.24*(1.-pull)

func _build():
 for child in sleeve.get_children():
  child.free()
 sheets.clear()
 for side in [-1,1]:
  var closed = _sheet(side,false)
  var spread = _sheet(side,true)
  var mesh = ArrayMesh.new()
  mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
  mesh.add_blend_shape("Unroll")
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,closed,[spread])
  mesh.surface_set_material(0,room.mat)
  sheets.append(room.pack(sleeve,"LeftFold" if side<0 else "RightFold",mesh))
 var dyes = SILK[style]
 room.pottery(Vector3.ZERO,[[.451,-.067,dyes[0]],[.465,-.061],[.467,-.052,GOLD],
  [.465,-.044],[.455,-.012,dyes[2]],[.456,.041],[.462,.052,GOLD],[.46,.064],[.45,.068,dyes[0]]],dyes[1],48)
 band = room.pack(sleeve,"Sash")
 band.position.y = KNOT.y
 for sign_x in [-1,1]:
  _silk(sign_x,false)
  _silk(sign_x,true)
 room.oval(0,0,0,.108,.116,.088,dyes[0],7.)
 room.oval(.004,.003,.018,.083,.127,.09,dyes[1],7.)
 room.oval(-.018,.011,.052,.046,.101,.061,dyes[2],7.)
 room.oval(.004,.005,.105,.036,.038,.027,GOLD)
 bow = room.pack(sleeve,"SatinBow")
 bow.position = KNOT

func _sheet(side,unrolled):
 var n = 32 if room.detail else 22
 var paper = PAPER[style]
 for lining in [true,false]:
  var start = room.vertices.size()
  # Rise from the cut bottom through the pinched waist to the two
  # pointed corners. Color the very last rows for a printed foil edge.
  var levels = [0.,.025,.18,.29,.36,.42,.50,.62,.80,.928,.945,.971,1.]
  for v in levels:
   for j in 2*(n+1):
    var outer = j<=n
    var u = float(j if outer else 2*n+1-j)/n
    if side>0:u=1.-u
    var crest = absf(2.*fposmod(2.*u+(.19 if lining else 0.),1.)-1.)
    var top = 1.43 + .29*(1.-crest) + .185*sin(PI*u) + (.115 if lining else 0.)
    var bottom = .955 - .073*sin(PI*u) + (.035 if lining else 0.)
    var y = lerpf(bottom,1.16,v/.36) if v<=.36 else lerpf(1.16,top,(v-.36)/.64)
    var flare = maxf(y-1.22,0.)
    var pleat = sin(u*PI*10.+side*.81)
    var radius = .422 + maxf(1.105-y,0.)*.66 + flare*(.93+.081*pleat)
    radius += (.014 if side>0 else 0.) - (.023 if lining else 0.) - (.009 if not outer else 0.)
    var theta = side * lerpf(-.24+.31*(y-1.14),PI+.13,u)
    var at = Vector3(sin(theta)*radius,y,cos(theta)*radius)
    if unrolled:
     # Keep the back corner close to the neck, rolling the free edge
     # out over the counter in the direction opposite to the swipe.
     at.x = side*radius*(1.37+.13*sin(PI*u))
     at.z = radius*(.52-u)*3.1
     at.y += .11*(1.-u)
    var tone = room.paint("fff5dc" if lining else paper[1 if outer else 0])
    if not lining:
     tone = tone.lerp(room.paint(paper[0]),clampf(.5-.46*v+.16*pleat,0.,1.))
    if (v==.945 or v==.971) and not lining:
     tone = room.paint(GOLD)
    room.vertices.append(at)
    room.colors.append(tone)
  room.loft(start,2*(n+1),levels.size())
 # Submit both poses in one upload. The unrolled target reuses the
 # topology and palette of the closed pose.
 var arrays = []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = room.vertices
 arrays[Mesh.ARRAY_NORMAL] = room.normals
 if not unrolled:
  arrays[Mesh.ARRAY_INDEX] = room.indices
  arrays[Mesh.ARRAY_COLOR] = room.colors
 room.vertices = PackedVector3Array()
 room.normals = PackedVector3Array()
 room.indices = PackedInt32Array()
 room.colors = PackedColorArray()
 return arrays

# Sweep an arched silk cross section around a pair of open loops, then
# twist each tail outwards over the shoulder of the vase. The V cut is
# part of the mesh so the tails also read correctly from behind.
func _silk(side,tail):
 var steps = 22 if room.detail else 14
 var start = room.vertices.size()
 var section = [-1.,-.93,-.86,-.56,.0,.56,.86,.93,1.]
 var dyes = SILK[style]
 for i in steps+1:
  var t = float(i)/steps
  var path = _path(side,tail,t)
  var tangent = (_path(side,tail,t+.001)-_path(side,tail,t-.001)).normalized()
  var axis = Vector3.BACK.cross(tangent).normalized()
  axis = axis.rotated(tangent, .48*sin(t*TAU) if tail else side*(.32+sin(t*PI)*.87))
  var normal = tangent.cross(axis)
  var width = .048+.034*(t if tail else sin(t*PI))
  var count = section.size()
  for j in count*2:
   var front = j<count
   var u = section[j if front else 2*count-1-j]
   var at = path + axis*(u*width)
   at += normal*((.009 if front else -.009)+.012*(1.-u*u))
   if tail and i==steps: at -= tangent*(.064*(1.-absf(u)))
   var dye = dyes[1 if front else 0]
   if absf(u)==.93:dye=GOLD
   elif absf(u)==.56 and front:dye=dyes[2]
   room.vertices.append(at)
   room.colors.append(room.paint(dye))
 room.loft(start,section.size()*2,steps+1)

func _path(side,tail,t):
 if tail:
  var d = .59 if side>0 else .49
  return Vector3(side*(.12*sin(PI*t)+.32*t),-t*d,.02+.19*sin(t*2.1)+.033*sin(t*8.))
 var q = 1. if side>0 else .93
 var p = Vector3(0,.015,0).bezier_interpolate(Vector3(.61,.53,.07),Vector3(.62,-.145,.28),Vector3.ZERO,t)
 return Vector3(side*p.x,p.y*q,p.z)
