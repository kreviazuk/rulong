extends RefCounted

# An orthographic toy theatre. Model units are logical pixels, with world Y up.
# Depth is free for the scenery, the rounded faces and the lip of the basket.
const Stage = preload("res://scripts/features/lights/live_stage.gd")
const Rules = preload("res://scripts/features/quay/stars_rules.gd")
const KINDS = ["star", "gold", "moon"]
const FIELD = Rect2(0, 0, 1000, 450)
const INK = "342038"
const CREAM = "fff5cb"
var stage = Stage.new()
var view
var camera
var basket
var active = {}
var _pool = []
var _show = []
var _halos = []
var _clouds = []
var _night = false
var _last_score = 0
var _bounce = -1.0

func mount(h, g):
 var minute = h.s.get("time", 720) if h.s is Dictionary else 720
 _night = minute >= 1080 or minute < 360
 stage.mount(g)
 stage.begin("stars", FIELD, "24194a")
 view = stage.view
 # Keep the exact playfield aspect, even before the host fits it to the screen.
 view.size = Vector2i(1300, 585)
 stage.ortho(450, Vector3(500,-225,800), Vector3(500,-225,0))
 camera = stage.camera
 camera.far = 1800
 camera.current = true
 var p = stage.painter()
 var glow = stage.painter()
 glow.mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 glow.mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 _sky(p, glow)
 _theatre(p, glow)
 stage.put("lights", glow)
 _basket(p, glow)
 for i in KINDS.size():
  var kind = KINDS[i]
  if kind == "moon":
   _moon(p)
  else:
   _star(p, kind == "gold")
  var toy = stage.put(kind, p)
  _show.append(toy)
  _glow(glow, 0, 0, -26, 50, 50, ["9fefffab", "ffbc3999", "f99ae070"][i])
  _halos.append(stage.put(kind + "_halo", glow))
 stage.finish(glow)
 stage.finish(p)
 # Share three toy meshes across the whole round, even with misses below the rim.
 for i in 10:
  var toy = stage.copy(i, "star")
  var halo = stage.copy("shine%d" % i, "star_halo", Vector3.ZERO, toy)
  toy.visible = false
  _pool.append([toy, halo])

func release():
 active.clear()
 _pool.clear()
 _show.clear()
 _halos.clear()
 _clouds.clear()
 stage.release()
 view = null
 camera = null
 basket = null

func draw(h):
 stage.paint(h)

func project(node):
 return camera.unproject_position(node.global_position) * FIELD.size / Vector2(view.size)

func sync(game):
 var t = game.clock
 if game.phase == "ready":
  _bounce = -1.0
 elif game.score != _last_score:
  _bounce = t
 _last_score = game.score
 var age = t - _bounce
 var spring = sin(age * 16) * exp(-age * 8) if age < 0.7 else 0.0
 basket.position = Vector3(game.basket_x, -Rules.RIM_Y, 95)
 # The reedwork compresses after a catch but never displaces the rim centre.
 basket.scale.y = 1.0 - spring * 0.18
 stage.nodes.shadow.position.x = game.basket_x
 for i in _clouds.size():
  _clouds[i].position.x = sin(t * (0.14 + i * 0.035) + i * 2.0) * (11 + 4 * i)
 for i in _show.size():
  var toy = _show[i]
  toy.visible = game.phase == "ready"
  _halos[i].visible = toy.visible
  if not toy.visible:
   continue
  var a = t * 1.85 + i * 2.1
  toy.position = Vector3(340 + 160 * i, -156 + sin(a) * 3, 0)
  toy.rotation = Vector3(0.07 * cos(a), 0.23 * sin(a), 0.10 * sin(a * 0.8))
  toy.scale = Vector3.ONE * [1.95, 1.73, 1.64][i]
  _halos[i].position = toy.position
  _halos[i].scale = Vector3.ONE * (2.1 + 0.16 * sin(a))
 active.clear()
 for i in _pool.size():
  var toy = _pool[i][0]
  toy.visible = i < game.drops.size()
  if not toy.visible:
   continue
  var item = game.drops[i]
  active[item.id] = toy
  toy.mesh = stage.meshes[item.kind]
  _pool[i][1].mesh = stage.meshes[item.kind + "_halo"]
  var a = item.id * 3.87 + t * 3.8
  # Emerge below the HUD, cross between the front and back wicker hoops,
  # then drop behind the wooden stage on a miss. Never offset a lane in XY.
  var depth = lerpf(16 * sin(a), basket.position.z, smoothstep(230, 340, item.y))
  var miss = smoothstep(Rules.RIM_Y, 396, item.y)
  toy.position = Vector3(item.x, -item.y, lerpf(depth, -120, miss))
  toy.rotation = Vector3(cos(a) * 0.13, sin(a) * 0.34, sin(a * 0.75) * 0.30)
  toy.scale = Vector3.ONE * maxf(0.002, smoothstep(50, 89, item.y) * (1.0 - miss))
  _pool[i][1].scale = Vector3.ONE * (1 + 0.12 * cos(a * 1.4))

# Append custom surfaces to the same vertex-colour batches as the room painter.
func _vertex(p, at, normal, color):
 p.vertices.append(at)
 p.normals.append(normal)
 var c = Color(color)
 p.colors.append(c.lerp(c.srgb_to_linear(), 0.54))

# Join the last two rings, using the surface normals to choose triangle winding.
func _join(p, count, wrap = true):
 var base = p.vertices.size() - count * 2
 var across = p.vertices[base+1] - p.vertices[base]
 var along = p.vertices[base+count] - p.vertices[base]
 var reverse = across.cross(along).dot(p.normals[base]) > 0
 for i in (count if wrap else count-1):
  var a = base + i
  var b = base + (i+1) % count
  var c = a + count
  var d = b + count
  p.indices.append_array([a,c,b, b,c,d] if reverse else [a,b,c, b,d,c])

func _glow(p, x, y, z, rx, ry, color):
 var c = Color(color)
 for k in 4:
  var r = [0.001,0.23,0.55,1.0][k]
  var tone = Color(c, c.a * [1.0,0.65,0.20,0.0][k])
  for j in 16:
   var v = Vector2.from_angle(j * TAU / 16)
   _vertex(p, Vector3(x + v.x * rx * r, y + v.y * ry * r, z), Vector3.BACK, tone)
  if k > 0:
   _join(p, 16)

# Cushion the five points with a quadratic fillet, then turn the outline through
# a round cross-section. The flattened centre keeps both eyes on the surface.
func _star(p, gold):
 var corners = []
 var shape = []
 for i in 10:
  corners.append(Vector2.UP.rotated(TAU * i / 10) * (-27 if i % 2 == 0 else -13))
 for i in 10:
  var pt = corners[i]
  var a = pt.lerp(corners[i-1], 0.3)
  var b = pt.lerp(corners[(i+1)%10], 0.3)
  for j in 6:
   var u = j / 6.0
   shape.append(a.lerp(pt,u).lerp(pt.lerp(b,u),u))
 var rim = "ec7921" if gold else "5dbde5"
 var middle = "ffdb30" if gold else "d7fff9"
 for k in 13:
  var angle = (k / 12.0 - 0.5) * PI
  var r = 0.001 + cos(angle)
  var z = sin(angle) * 11
  var color = Color(rim).lerp(Color(middle), smoothstep(-0.05, 0.84, sin(angle)))
  for j in shape.size():
   var v = shape[j]
   var side = (shape[(j+1)%shape.size()] - shape[j-1]).normalized()
   var n = Vector3(side.y * r, -side.x * r, z / 6.0).normalized()
   _vertex(p, Vector3(v.x*r,v.y*r,z), n, color)
  if k > 0:
   _join(p, shape.size())
 for sign_x in [-1,1]:
  var x = sign_x * 5.8
  p.oval(x,1,10.55,1.74,2.74,1.43,INK)
  p.oval(x-0.42,2,11.88,0.66,0.82,0.34,"ffffff")
  p.oval(x+0.57,0,11.85,0.37,0.38,0.28,"ffa992")
  p.oval(sign_x*9,-2.3,9.32,2.4,1.40,0.95,"ff8470" if gold else "ff9ab0")
 p.oval(0,-2.92,10.75,2.10,2.0,0.95,INK)
 p.oval(0,-3.87,11.54,1.25,0.77,0.40,"ff737d")
 p.oval(-3.1,12.5,8.3,1.47,3.5,0.71,"fffdf2",-24)
 if gold:
  # An enamel crown with three pearl tips, visible without colour clues.
  for i in [-1,0,1]:
   p.oval(6*i,20.7,7.4,2.35,5.2,1.92,"df4144",-i*25)
   p.oval(7.8*i,24 if i else 26,7.6,1.72,1.72,1.72,CREAM)
  p.oval(0,17,8.2,8.3,2.32,2.8,"ff674b")
  p.oval(0,17,10.5,1.72,1.66,1.32,"61efe7")
  for i in [-1,1]:
   p.oval(19*i,15,1,1,4.6,0.92,CREAM)
   p.oval(19*i,15,1,3.4,0.91,0.92,CREAM)

func _moon(p):
 # A tapered curved tube rather than a disc with a painted cutout.
 for i in 33:
  var u = i / 32.0
  var a = lerpf(0.32, TAU-0.32, u)
  var curve = Vector3(cos(a), sin(a), 0)
  var r = 0.35 + 10.2 * pow(sin(PI*u), 0.81)
  var centre = Vector3(3 + 16.8*curve.x,17*curve.y,0)
  for j in 16:
   var v = j * TAU / 16
   var n = curve * cos(v) + Vector3.BACK * sin(v)
   var color = Color("ab6ddc").lerp(Color("ffd7fb"),smoothstep(-0.19,1.0,n.z))
   _vertex(p, centre + n*r, n, color)
  if i > 0:
   _join(p,16)
 for side in [-1,1]:
  var x = -13 + side*4.5
  p.oval(x,0,9.8,2.3,1.04,1,INK)
  p.oval(x+side*1.87,0.6,9.5,0.68,1.18,0.81,INK,-side*26)
  p.oval(x,-2.8,9.38,2.29,1.24,0.79,"f689ab")
 p.oval(-13,-3.5,10.51,1.18,1.26,0.54,INK)
 p.oval(-6,14,7.8,1.35,3.1,1.1,"fff2fb",-43)

# Tapered willow hoops pass alternately in front of and behind the uprights.
func _hoop(p, r, y, width, tone, weave = 0.0, phase = 0.0):
 for k in 8:
  var v = k * TAU / 8
  for j in 96:
   var a = TAU*j / 96
   var out = Vector3(sin(a), 0, cos(a))
   var n = out * cos(v) + Vector3.UP * sin(v)
   var edge = r + weave * cos(12*a + phase)
   var at = Vector3(edge * out.x, y, edge * 0.63 * out.z)
   _vertex(p, at + n*width, n, tone)
  if k > 0:
   _join(p, 96)
 # Repeat the first profile for a watertight seam.
 for j in 96:
  var idx = p.vertices.size() - 768
  p.vertices.append(p.vertices[idx])
  p.normals.append(p.normals[idx])
  p.colors.append(p.colors[idx])
 _join(p, 96)

func _basket(p, glow):
 _glow(glow,0,-421,48,77,12,"2b122dcc")
 stage.put("shadow",glow)
 p.oval(0,-8,0,51,4.4,32,"6b302b")
 for i in 24:
  var a = TAU*i/24
  p.oval(45*sin(a),-25,28*cos(a),2.9,26,2.9,"ac592e",-14*sin(a),0,9*cos(a))
 for j in 9:
  _hoop(p, 49-j*1.34,-9-j*4.8,2.79,"ef9c4e" if j%2 else "ffba65",1.8,j*PI)
 _hoop(p,38,-50,3.7,"be612f")
 _hoop(p,51,-5,3.7,"148c91")
 _hoop(p,Rules.HALF_WIDTH-4,0,4,"ffcc65")
 for i in 48:
  var a = TAU*i/48
  p.oval(51*sin(a),0,32*cos(a),2.2,4.52,4.52,"ffefa0" if i%3==0 else "d88233",20,rad_to_deg(a))
 # Teal sash, gathered bow and a polished brass button.
 _hoop(p,48,-14,4.25,"008e97")
 for s in [-1,1]:
  p.oval(9*s,-26,32,4.5,11,2.9,"00818d",26*s)
  p.oval(11*s,-14,33,11,7,3.7,"27cfbd",14*s)
  p.oval(11*s,-15,36,5.4,2.9,1.2,"008895",14*s)
 p.oval(0,-15,37,7,7,5,"ffaf29")
 p.oval(-1,-13,41,3.1,2.6,1.5,CREAM)
 basket = stage.put("basket",p)
 basket.rotation_degrees.x = 17

func _sky(p, glow):
 var colors = ["201547","343578","8066a7","fe987d"] if _night else ["263768","3f79ad","8baad7","ffb796"]
 for i in 4:
  for x in [0,1000]:
   _vertex(p, Vector3(x,-[0,140,280,410][i],-490), Vector3.BACK, colors[i])
  if i:
   _join(p,2,false)
 var rng = RandomNumberGenerator.new()
 rng.seed = 771
 for i in 155:
  var x = rng.randf_range(5,995)
  var y = -rng.randf_range(12,346)
  var r = rng.randf_range(0.4,1.63)
  if absf(x - 500) < 182 and y > -106: continue
  p.oval(x,y,-460,r,r,0.9,"b6bdfb" if i%3 else "ffdbac")
  if i%11==0:
   p.oval(x,y,-459,0.94,r+3,0.86,CREAM)
   p.oval(x,y,-459,r+2,0.92,0.86,CREAM)
   _glow(glow,x,y,-454,13,13,"ffe68b69")
 stage.put("horizon",p)
 # Smooth the long silhouettes, keeping the small details on the cheaper mesh.
 var cloud = SphereMesh.new()
 cloud.radius = 1
 cloud.height = 2
 cloud.radial_segments = 24
 cloud.rings = 14
 var small = p.shapes[2]
 p.shapes[2] = cloud.surface_get_arrays(0)
 for bank in 3:
  var tone = ["b69fd9","8079b8","585594"][bank] if _night else ["f3d4e8","b49ad4","797dc2"][bank]
  for j in 23:
   var x = j*47.0
   var y = -364 - bank*24 + 63*pow((x-500)/500.0,2)
   var r = rng.randf_range(32,61)
   p.oval(x,y,bank*90-375,r*1.10,r*0.91,r,tone)
  _clouds.append(stage.put("cloud%d" % bank, p))
 p.shapes[2] = small

func _theatre(p, glow):
 # Suspended fairy lights, with two scallops over the playable lanes.
 for side in [-1,1]:
  for i in 22:
   var u = i/21.0
   var x = 500 + side*(165 + 335*u)
   var y = -6 - sin(PI*u)*54
   p.oval(x,y,-214,10,1.48,1.6,"8b533d",-side*28*cos(PI*u))
   if i%2:
    p.tube(x,y-3,-214,2.2,6,"b57749")
    p.oval(x,y-8,-214,4.7,5.6,4.7,"ffed98")
    _glow(glow,x,y-8,-206,21,20,"ffaf368f" if _night else "ffd46d78")
  # Pinched folds of velvet, with a gold tieback and tassel.
  for j in 4:
   var x = 500 + side*(486+j*16)
   p.oval(x,-66,-132,21,190,28,["a43a6a","812457","ae355d","7d2550"][j],side*11)
   p.oval(x,-353,-129,18,158,26,"8b2556" if j%2 else "b7355c",-side*6)
  var edge = 500 + side*482
  p.oval(edge,-228,-95,27,8,8,"f4a531",side*8)
  p.tube(edge-side*17,-246,-94,2.3,36,"ffbf53")
  p.oval(edge-side*17,-262,-93,6,10,6,"ffaf49")
  p.oval(edge-side*17,-251,-92,5.5,5.5,5.5,CREAM)
 for j in 13:
  p.oval(j*84,-6,-109,55,24,27,"e39a46")
  p.oval(j*84,-4,-104,54,24,28,"8e305a" if j%2 else "71255b")
  p.oval(j*84+42,-17,-88,3,3.5,3,"ffc874")
 _boards(p, glow)

func _boards(p, glow):
 # Taper the plank ends towards the back of the theatre without putting
 # perspective on the playfield. The gaps expose a continuous dark backing.
 p.b(500,-405,-78,1000,50,54,"623345")
 for i in 22:
  var x = (i - 10.5) * 50
  var base = Color(["b16a46","cb7951","bc6d47","b66646","c8794e"][i%5])
  for j in 3:
   var width = [0.94, 0.99, 1.05][j]
   var tint = base * [0.78, 1.12, 0.97][j]
   tint.a = 1.0
   for side in [-1,1]:
    var corner = Vector3(500 + (x + side*24.45)*width, -384 - 22*j, -38 + 24*j)
    _vertex(p, corner, Vector3(0,0.38,0.925), tint)
   if j: _join(p,2,false)
  for side in [-1,1]:
   var pin = 500 + (x + 17 * side) * 1.03
   p.oval(pin,-421,13,1.6,1.05,0.8,"914832")
   p.oval(pin,-421.6,14,1.3,0.56,0.6,"ffb974")
 p.b(500,-383,-28,1000,7,12,"80445c")
 p.b(500,-386,-20,1000,3,14,"f0ac70")
 p.b(500,-439,140,1000,23,8,"69344b")
 p.b(500,-429,145,1000,5,8,"f1a154")
 for i in 29:
  var x = 10+i*35
  p.oval(x,-441,150,5.1,5.1,4.5,"bc682e")
  p.oval(x,-441,153,3.8,3.8,3.7,"fff297")
  _glow(glow,x,-441,161,12,12,"ff993966")
  _glow(glow,x,-425,18,19,13,"ffb75d42")
 stage.put("theatre",p)
