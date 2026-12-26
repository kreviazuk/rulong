extends RefCounted

# A pair of lenses shares one diorama. Only the small period-specific props
# change layers. The four sight lines always end on the shared scenery.
const Painter = preload("res://scripts/features/decor_room.gd")
const COMMON = 1
const THEN = 2
const NOW = 4
const MILK = "ffefce"
const GOLD = "ecad45"
const IRON = "26354a"
const TEAL = "176761"
const RED = "da3c30"
const WOOD = "784136"

static func _mark(title:String, pos:Vector3, radius:float) -> Dictionary:
 return {"name":title, "pos":pos, "radius":radius}

static func location(index:int) -> Dictionary:
 match index:
  0:
   return {
    "title":"Seaside Cafe", "year":"1978", "change":"A parasol took the bicycle's place.",
    "eye":Vector3(0,2.75,10.8), "target":Vector3(0,2.2,0), "fov":39.,
    "marks":[
     _mark("Cup sign", Vector3(-1.44,4.68,-1.15), .75),
     _mark("Menu", Vector3(-3.16,.74,3.35), .35),
     _mark("Postbox", Vector3(3.07,1.1,3.87), .42),
     _mark("Pier bell", Vector3(5.35,3.1,-.3), .42)],
    "occluders":[
     AABB(Vector3(-5.,0,-5.5), Vector3(5.7,4.,4.)),
     AABB(Vector3(-3.51,0,2.96), Vector3(.7,1.25,.33)),
     AABB(Vector3(2.73,0,3.1), Vector3(.68,1.63,.64)),
     AABB(Vector3(5.82,0,-.86), Vector3(.22,3.84,.21))]
   }
  1:
   return {
    "title":"Harbor Light", "year":"1963", "change":"A tugboat replaced the old sailboat.",
    "eye":Vector3(0,3.15,13), "target":Vector3(0,3.35,0), "fov":44.,
    "marks":[
     _mark("Beacon", Vector3(2.55,7.46,-2.48), .78),
     _mark("Pier lamp", Vector3(-3.5,3.18,5.2), .37),
     _mark("Life ring", Vector3(2.78,1.44,6.05), .48),
     _mark("Round window", Vector3(5.91,2.42,-1.24), .44)],
    "occluders":[
     AABB(Vector3(1.4,0,-4.6), Vector3(2.3,6.91,2.29)),
     AABB(Vector3(4.06,0,-4.14), Vector3(3.7,3.,2.72)),
     AABB(Vector3(-3.64,0,4.88), Vector3(.28,3.1,.24)),
     AABB(Vector3(2.02,0,5.58), Vector3(1.52,1.51,.21))]
   }
  _:
   return {
    "title":"Old Station", "year":"1986", "change":"The steam train went electric.",
    "eye":Vector3(0,2.45,11), "target":Vector3(0,2.5,0), "fov":37.,
    "marks":[
     _mark("Clock", Vector3(1.98,4.5,-2.27), .74),
     _mark("Signal", Vector3(-3.84,3.55,2.91), .43),
     _mark("Suitcase", Vector3(2.9,.79,3.01), .46),
     _mark("Platform sign", Vector3(5.25,2.75,.22), .53)],
    "occluders":[
     AABB(Vector3(-.39,0,-6.32), Vector3(5.76,4.31,3.86)),
     AABB(Vector3(-3.98,0,2.47), Vector3(.28,3.75,.27)),
     AABB(Vector3(2.33,0,2.43), Vector3(1.16,1.25,.47)),
     AABB(Vector3(5.12,0,-.1), Vector3(.26,3.34,.23))]
   }

var room:Node3D
var p
var paint:StandardMaterial3D

func build(parent:Node3D, index:int) -> void:
 room = parent
 p = Painter.new()
 p._primitives()
 paint = p.mat.duplicate()
 paint.cull_mode = BaseMaterial3D.CULL_DISABLED
 _light(index)
 _horizon(index)
 match index:
  0: _cafe()
  1: _harbor()
  2: _station()
 _finish()
 p.camera.free()
 p.free()
 p = null
 room = null

func _finish(layer=COMMON, unlit=false):
 if p.vertices.is_empty(): return
 var item = MeshInstance3D.new()
 item.mesh = p._mesh()
 item.layers = layer
 if unlit:
  var flat = p.mat.duplicate()
  flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  item.material_override = flat
 # Shadows from the two time periods must never cross the camera masks.
 if layer != COMMON or unlit:
  item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(item)

func _model(key, at, scale_by=1., yaw=0., layer=COMMON):
 var path = "res://assets/models/" if key in ["cafe","station","bicycle","wheel","sailboat"] else "res://assets/coast/mesh/"
 var model = load(path + key + ".glb").instantiate()
 var node = model if model is MeshInstance3D else model.find_children("*","MeshInstance3D",true,false)[0]
 node.layers = layer
 node.material_override = paint
 if layer != COMMON:
  node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 model.position = at
 model.rotation.y = yaw
 model.scale = Vector3.ONE * scale_by
 room.add_child(model)
 return node

func _light(index):
 var world = WorldEnvironment.new()
 var env = Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color(["b8ebff","ef9c9f","ffd799"][index])
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color(["eff5ff","bec4ff","ffefdf"][index])
 env.ambient_light_energy = [.56,.57,.54][index]
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 world.environment = env
 room.add_child(world)
 var sun = DirectionalLight3D.new()
 sun.rotation_degrees = [Vector3(-45,51,0), Vector3(-21,-54,0), Vector3(-34,-46,0)][index]
 sun.light_color = Color(["fff2d9","ff9761","ffdcaa"][index])
 sun.light_energy = [.60,.74,.67][index]
 sun.shadow_enabled = true
 sun.shadow_opacity = .54
 sun.shadow_bias = .042
 sun.shadow_normal_bias = 1.2
 sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance = 29.
 room.add_child(sun)

# A full-width gradient behind the hills prevents the horizon from swimming
# when the player moves laterally or changes focal length.
func _horizon(index):
 var grad = Gradient.new()
 grad.offsets = PackedFloat32Array([0.,.35,.465,.54,1.])
 var shades = [
  ["3184c7","67c0e2","abe9f0","fff3d2","b0edf1"],
  ["313875","875b9a","f2939c","ffcc7c","ed9794"],
  ["729cd5","8dcae6","f5dfac","ffe4b3","ffedcf"]][index]
 var colors = PackedColorArray()
 for tint in shades: colors.append(Color(tint))
 grad.colors = colors
 var ramp = GradientTexture2D.new()
 ramp.width = 4
 ramp.height = 256
 ramp.gradient = grad
 ramp.fill_from = Vector2(0,0)
 ramp.fill_to = Vector2(0,1)
 var mat = StandardMaterial3D.new()
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_texture = ramp
 var sky = MeshInstance3D.new()
 sky.mesh = QuadMesh.new()
 # Covers the most oblique corner at maximum zoom-out, even on the end stops.
 sky.mesh.size = Vector2(320,116)
 sky.mesh.material = mat
 sky.position = Vector3(0,5,-47)
 sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(sky)
 var dusk = index == 1
 for i in range(-8,19):
  var x = (i-5)*8.4
  var y = 9.+sin(i*37.)*4.+2.8*sin(i*11.7)
  for j in 4:
   var size = 1.3+.53*sin((j+1)*1.39)+.32*cos(i*2.56)
   p.oval(x+j*1.74,y+size*.51,-37.,2.,size*.65,1.,"ffb397" if dusk else "fffaeb")
 if dusk:
  p.oval(-14.,4.15,-33.,2.39,2.39,.7,"fff7b3")
  for i in 62:
   var r = .042+.024*cos(i*7.)
   p.oval(61.*sin(i*79.),9.+(i%28)*.47,-34.,r,r,r,"fff1d3")
 for i in range(-11,26):
  var x = (i-7)*5.81
  var tint = ["76b6bd","845575","8bb5a3"][index]
  p.oval(x,-2.9,-29.,5.7,5.18+1.41*sin(i*6.98),3.1,tint)
 _finish(COMMON,true)
 if index == 2: return
 p.b(0,-.89,-15,280,.13,121,"41628a" if dusk else "29aebb")
 for i in 88:
  var x = 19.*cos(i*13.27)
  var z = -18.+14.*sin(i*43.66)
  var tint = ("f7b48e" if absf(x-(z-13.)*.3)<2. else "9c88ab") if dusk else "bceae0"
  p.oval(x,-.817,z,.71+.56*cos(i),.014,.091,tint)
 for i in 68:
  var x = (8. + fmod(7.38*i,20.)) * (-1 if i%2 else 1)
  p.oval(x,-.817,1.-fmod(i*2.19,18.),.71+.48*cos(i),.014,.077,"b6899a" if dusk else "bceae0")
 _finish(COMMON,true)

func _pole(x,z):
 p.tube(x,1.92,z,.1,3.84,WOOD)
 p.tube(x,.38,z,.15,.76,IRON)
 p.oval(x,3.85,z,.15,.15,.15,GOLD)
 for y in [.77,2.9,3.48]: p.tube(x,y,z,.116,.072,GOLD)

func _flowers(x,z,scale_by=1.):
 _model("far_coastal_bush",Vector3(x,0,z),scale_by,x)
 for j in 6:
  var a = j*1.93
  p.oval(x+.49*cos(a)*scale_by, (.67+.27*cos(j*2.6))*scale_by,z+.48*scale_by,
   .116*scale_by,.121*scale_by,.11*scale_by, [MILK,"fda25a","f57368"][j%3])

func _paving(tints):
 p.b(0,-.15,6.,84,.22,22,"a08672")
 for row in 11:
  for col in range(-10,23):
   var x = (col-6)*1.63+.815*(row%2)
   p.b(x,-.039,row*.91-1.91,1.618,.078,.897,tints[(row*5+col*3+row*col)%tints.size()])

# A soft footprint is especially important for props unique to one lens.
func _contact(x,z,width,depth,layer=COMMON):
 var gradient = Gradient.new()
 gradient.colors = PackedColorArray([Color(.14,.06,.04,.52), Color(.22,.11,.05,.28), Color(.25,.1,.05,0.)])
 gradient.offsets = PackedFloat32Array([0.,.52,1.])
 var patch = GradientTexture2D.new()
 patch.gradient = gradient
 patch.fill = GradientTexture2D.FILL_RADIAL
 patch.fill_from = Vector2(.5,.5)
 patch.fill_to = Vector2(1.,.5)
 patch.width = 48
 patch.height = 48
 var mat = StandardMaterial3D.new()
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_texture = patch
 var node = MeshInstance3D.new()
 node.mesh = PlaneMesh.new()
 node.mesh.material = mat
 node.mesh.size = Vector2(width,depth)
 node.position = Vector3(x,.006,z)
 node.layers = layer
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(node)

func _cafe():
 _paving(["edceaa","f2d8be","e5be96","f6debd","f1cdad"])
 _model("cafe",Vector3(-1.98,0,-3.55),1.,.22)
 _model("cottage1",Vector3(-8.24,0,-4.04),.92,.31)
 _model("cottage3",Vector3(-14.47,0,-3.42),.94,.22)
 _model("far_tree_a",Vector3(-11.18,0,-.53),1.21)
 _model("far_palm_b",Vector3(13.42,0,-3.19),1.01)
 _model("bench",Vector3(9.22,0,-1.32),1.14,-.14)
 for x in [-13.7,12.4]:
  _model("lamp",Vector3(x,0,.6),1.1)
  _flowers(x-.8,.45)
  _flowers(x+.8,.45)
 _model("bistro",Vector3(-9.35,0,1.28),1.12,-.17)
 _model("sailboat",Vector3(21.14,-.63,-13.21),1.16,.51)
 _model("palm_b",Vector3(5.86,0,-3.42),1.16,-.12)
 _model("palm_a",Vector3(-5.68,0,-.37),.75,.18)
 _model("tree_a",Vector3(-5.31,0,-1.39),1.21)
 _model("sailboat",Vector3(5.93,-.63,-10.05),1.52,-.35)
 _model("bistro",Vector3(-3.29,0,1.23),1.,.3)
 _model("menu",Vector3(-3.16,0,3.17),1.24,.22)
 for x in [-5.32,-4.51,-.35,.41]:
  _model("planter",Vector3(x,.24,.98 if x< -1 else -.69),.66)
 for x in [-5.3,-4.75,4.95,5.63,6.4]: _flowers(x,2.59,.95)
 # A brass bell hangs from the end of the pier.
 _pole(5.93,-.75)
 p.b(5.51,3.6,-.75,1.27,.15,.16,WOOD)
 p.tube(5.35,3.46,-.75,.052,.33,IRON)
 p.tapered(5.35,3.13,-.75,.33,.5,GOLD)
 p.tube(5.35,2.89,-.75,.405,.11,"bd7329")
 p.oval(5.35,2.8,-.75,.09,.12,.09,IRON)
 # Fluted pillar box with an inset letter slot and a tiny enamel plaque.
 p.tube(3.07,.8,3.44,.335,1.52,RED)
 p.oval(3.07,1.55,3.44,.436,.202,.436,"e74a36")
 for y in [.11,.27,1.47]: p.tube(3.07,y,3.44,.407,.128,"962f2a")
 p.b(3.07,1.22,3.78,.46,.173,.09,IRON)
 p.b(3.07,1.34,3.81,.55,.055,.18,GOLD)
 p.b(3.07,.77,3.78,.33,.33,.044,MILK)
 for i in 3: p.b(3.07,.83-.069*i,3.812,.21,.025,.015,WOOD)
 # Small bulbs on a drooping cord, above the water.
 for i in 17:
  var t = i/16.
  var x = 1.24+4.69*t
  var y = 3.6-2.62*t*(1.-t)
  p.b(x,y,-.75,.31,.025,.025,IRON,rad_to_deg(atan((2.*t-1.)*.56)))
  if i%2: p.oval(x,y-.091,-.75,.069,.096,.069,MILK)
 _finish()
 var bike = Vector3(1.51,0,1.57)
 _model("bicycle",bike,1.37,1.29,THEN)
 for z in [-.46,.55]:
  var axle = bike + Vector3(0,.266,z).rotated(Vector3.UP,1.29)*1.37
  _model("wheel",axle,1.37,1.29,THEN)
  _contact(axle.x,axle.z,.72,.49,THEN)
 _contact(1.51,1.57,2.92,.94,THEN)
 _contact(1.45,1.37,3.95,2.36,NOW)
 _contact(-3.29,1.23,2.66,1.26)
 _contact(-3.16,3.17,1.5,1.14)
 _contact(3.07,3.44,1.45,1.37)
 _model("bistro",Vector3(1.48,0,1.48),1.16,-.3,NOW)
 p.tube(1.48,1.32,1.28,.046,2.64,WOOD)
 for i in 12:
  var a = TAU*i/12.
  var tint = RED if i%2 else MILK
  p.oval(1.48+.72*sin(a),2.515,1.28+.72*cos(a),.364,.111,.762,tint,0,rad_to_deg(a),22.)
  p.oval(1.48+1.27*sin(a),2.23,1.28+1.27*cos(a),.353,.169,.139,tint,0,rad_to_deg(a))
 p.oval(1.48,2.36,1.28,1.245,.261,1.245,"b83025")
 p.oval(1.48,2.68,1.28,.49,.16,.49,RED)
 p.oval(1.48,2.88,1.28,.106,.118,.106,GOLD)
 _finish(NOW)

func _glow(at,size,tint):
 var grad = Gradient.new()
 grad.colors = PackedColorArray([Color(tint, .62),Color(tint,.19),Color(tint,0.)])
 grad.offsets = PackedFloat32Array([0.,.31,1.])
 var halo = GradientTexture2D.new()
 halo.fill = GradientTexture2D.FILL_RADIAL
 halo.fill_from = Vector2(.5,.5)
 halo.fill_to = Vector2(1.,.5)
 halo.width = 96
 halo.height = 96
 halo.gradient = grad
 var mat = StandardMaterial3D.new()
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
 mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 mat.albedo_texture = halo
 var bulb = MeshInstance3D.new()
 bulb.mesh = QuadMesh.new()
 bulb.mesh.size = Vector2.ONE * size
 bulb.mesh.material = mat
 bulb.position = at
 bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(bulb)

func _harbor():
 # The deck runs out to a rocky spur. The boat sits on the sea to its left.
 p.b(0,-.67,8.,58,.87,6.,"583f48")
 p.b(5.14,-.69,-.56,10.4,1.22,11.78,"51546a")
 for i in 17:
  p.b(0,-.113,4.38+i*.38,58,.201,.368,["a56a56","b17859","9c6153"][i%3])
 for i in 15:
  p.oval(.04+.21*cos(i),-.47,-7.+i*.78,.77+.19*sin(i*3.),.91+.36*cos(i*7.),1.05,"635b72" if i%2 else "58506a")
  p.oval(-.59+.13*cos(i*3.),-.594,-7.+i*.78,.433,.465+.181*sin(i*5.),.675,"7d6b81" if i%2 else "5c5068")
 for i in 11:
  p.b(2.56,-.032,-1.27+.51*i,2.86,.11,.488,"ac8581")
 for x in [1.3,4.23,6.85,7.66,8.41]: _flowers(x,1.68,.75)
 _model("bench",Vector3(5.42,0,2.44),1.16,-.36)
 _model("palm_b",Vector3(8.35,0,-4.91),1.34,.68)
 # Tapered stucco shaft, painted bands, wraparound iron gallery and Fresnel lens.
 var x = 2.55
 var z = -3.48
 p.tube(x,.46,z,1.59,.92,IRON)
 for i in 4:
  var radius = 1.47-.14*i
  p.tapered(x,1.34+1.39*i,z,radius,1.88,[MILK,RED,MILK,RED][i])
  p.tube(x,2.01+1.39*i,z,radius-.16,.08,"e29170")
 for y in [2.7,4.14,5.55]:
  var front = z+1.52-y*.105
  p.tube(x,y,front,.257,.147,IRON,0,90)
  p.tube(x,y,front+.092,.175,.085,GOLD,0,90)
 p.b(x,.86,z+1.56,.91,1.72,.12,TEAL)
 p.oval(x,1.66,z+1.56,.46,.49,.072,TEAL)
 p.oval(x+.27,.93,z+1.65,.071,.071,.071,GOLD)
 for y in [6.36,6.53,7.28]:
  p.tube(x,y,z,1.57,.15 if y<7 else .076,IRON)
 p.tube(x,7.3,z,1.45,.144,"d87946")
 for i in 16:
  var a = i*TAU/16.
  p.tube(x+1.49*sin(a),6.89,z+1.49*cos(a),.029,.73,IRON)
  if i%2: p.tube(x+.83*sin(a),7.76,z+.83*cos(a),.056,1.28,IRON)
 p.tube(x,8.35,z,1.26,.16,IRON)
 p.oval(x,8.4,z,1.17,.6,1.17,RED)
 p.tube(x,9.16,z,.052,.63,GOLD)
 p.oval(x,9.45,z,.115,.115,.115,GOLD)
 # The keeper's cottage with its round window.
 p.b(5.91,1.53,-2.8,3.71,3.1,2.72,"e7a175")
 for s in [-1,1]:
  p.b(5.91+s*1.04,3.17,-2.8,2.49,.21,3.37,"813a4d",-s*18)
  p.b(5.91+s*1.63,1.44,-1.39,.14,2.88,.15,WOOD)
 p.b(7.04,3.58,-2.84,.49,1.23,.49,WOOD)
 p.tube(5.91,2.42,-1.38,.544,.23,IRON,0,90)
 p.b(5.91,1.,-1.39,1.05,2.,.15,TEAL)
 p.b(5.91,1.,-1.29,.84,1.77,.076,"214f59")
 for i in 5: p.b(5.55+i*.18,.97,-1.245,.145,1.68,.041,TEAL)
 p.oval(6.2,1.,-1.18,.067,.067,.067,GOLD)
 p.b(5.91,2.42,-1.18,.05,.93,.055,WOOD)
 p.b(5.91,2.42,-1.18,.93,.05,.055,WOOD)
 # Mooring posts, rope and the life ring, very close to the viewer.
 for side in [-1,1]:
  var depth = 5.71 if side>0 else 5.
  var step = 1.94 if side>0 else 2.26
  var start = 1.81 if side>0 else 1.24
  for i in 11:
   var end = side*(start+i*step)
   p.tube(end,.71,depth,.143,1.42,WOOD)
   for y in [1.04,1.31]: p.tube(end,y,depth,.165,.115,"dfaa6c")
   if i>0:
    for y in [.91,1.18]:
     p.b(end-side*step*.5,y,depth,step,.069,.07,"eaa875")
   if i%3==0 and i>0:
    p.tube(end,1.61,depth,.117,.38,"ffda86")
    p.tube(end,1.81,depth,.179,.064,IRON)
    _glow(Vector3(end,1.64,depth+.17),1.49,Color("ffa74c"))
 for i in 24:
  var a = i*TAU/24.
  p.tube(2.78+.52*cos(a),1.44+.52*sin(a),5.96,.129,.174,MILK if i%6<2 else RED,rad_to_deg(a))
 p.tube(-3.5,2.,5.,.096,2.08,IRON)
 p.tube(-3.5,2.85,5.,.425,.16,IRON)
 p.tapered(-3.5,3.56,5.,.484,.25,IRON)
 p.oval(-3.5,3.77,5.,.12,.197,.12,GOLD)
 for side in [-1,1]:
  p.tube(-3.5+.241*side,3.13,5.18,.041,.62,IRON)
 _finish()
 p.tube(-3.5,3.14,5.,.284,.598,"fff09c")
 p.tube(5.91,2.42,-1.23,.43,.048,"ffbc59",0,90)
 p.tube(x,7.79,z,.761,1.05,"ffcf68")
 for y in [7.58,7.82,8.06]: p.tube(x,y,z,.804,.14,"fffcaa")
 _finish(COMMON,true)
 _glow(Vector3(x,7.76,-2.5),5.6,Color("ffb452"))
 _glow(Vector3(-3.5,3.15,5.4),2.57,Color("ffab43"))
 _glow(Vector3(5.91,2.42,-1.1),2.53,Color("ffa143"))
 _model("sailboat",Vector3(-4.48,-.52,-2.54),1.65,.07,THEN)
 # Short, round-bowed harbor tug, with a striped stack and tire fenders.
 p.oval(-4.48,-.75,-2.48,3.44,1.19,1.11,RED)
 p.oval(-4.48,.14,-2.48,3.17,.34,1.03,IRON)
 p.b(-4.1,.8,-2.48,3.21,1.12,1.58,MILK)
 p.b(-4.1,1.41,-2.48,3.65,.19,1.88,TEAL)
 p.b(-4.51,1.83,-2.48,1.93,.73,1.24,MILK)
 p.b(-4.51,2.25,-2.48,2.18,.16,1.51,TEAL)
 for i in 4:
  p.b(-5.24+i*.49,1.83,-1.81,.362,.443,.12,"573659")
  p.tube(-5.31+i*.84,.92,-1.65,.213,.16,IRON,0,90)
  p.tube(-5.31+i*.84,.92,-1.56,.152,.061,GOLD,0,90)
  p.tube(-5.65+i*.82,.12,-1.44,.31,.179,IRON,0,90)
  p.tube(-5.65+i*.82,.12,-1.338,.16,.066,"59314a",0,90)
 p.tube(-2.97,1.98,-2.48,.334,1.16,RED)
 p.tube(-2.97,2.28,-2.48,.35,.17,MILK)
 p.tube(-2.97,2.59,-2.48,.41,.19,IRON)
 p.tube(-4.51,2.87,-2.48,.045,1.34,WOOD)
 p.b(-4.18,3.31,-2.48,.66,.39,.057,RED)
 _finish(NOW)

func _station():
 _paving(["bf9977","d2a980","dcb697","dbb795","e7c9a7"])
 _model("station",Vector3(2.4,0,-4.5),1.,-.19)
 _model("cottage2",Vector3(10.3,0,-7.39),1.15,-.24)
 _model("bench",Vector3(3.48,0,1.45),1.1,-.25)
 _model("lamp",Vector3(-1.18,0,-.51),1.15)
 # Warm the foliage on the local street trees for a late autumn platform.
 var autumn = paint.duplicate()
 autumn.albedo_color = Color("ffb061")
 for tree in [[-12.8,-4.7,1.67],[-17.,-9.2,1.92],[-19.6,-15.9,1.88],[-3.1,-7.3,1.46],[.19,-8.5,1.77],[7.44,-2.19,1.58],[10.2,.08,1.24]]:
  var crown = _model("tree_a", Vector3(tree[0],0,tree[1]),tree[2],tree[0])
  crown.material_override = autumn
 # Beyond the platform, an embankment carries the rails into the hills.
 p.b(0,-.49,-22.,280,.83,47.,"87945f")
 for i in 8:
  p.oval(-20.+i*1.28,.19,-17.+sin(i*2.),2.57,2.34+.84*cos(i),2.09,"687447" if i%2 else "7d8e48")
 for i in 5:
  _model("far_coastal_bush",Vector3(-11.-i*2.4,0,-4.91-.71*i),1.42+i*.13)
 _model("cottage1",Vector3(-2.05,0,-13.8),1.1,.12)
 _model("cottage5",Vector3(-18.91,0,-8.1),1.19,.27)
 _model("cottage0",Vector3(17.02,0,-6.69),1.05,-.14)
 for side in [-1,1]:
  for i in 5:
   _model("far_tree_a",Vector3(side*(14.5+i*3.81),0,-3.+sin(i*8.)),1.51+.32*sin(i),i*1.2)
 _model("far_coastal_bush",Vector3(-1.51,0,-6.28),1.42)
 _model("far_coastal_bush",Vector3(-1.84,0,-3.92),1.15)
 for x in [.31,6.21,7.28]: _flowers(x,.47,.81)
 # Track, sleepers and two rails recede diagonally into the distance.
 var line = .61
 var basis = Basis(Vector3.UP,line)
 var track = Vector3(-3.31,0,.41)
 p.b(track.x,.016,track.z,2.88,.067,37.2,"75685a",0,rad_to_deg(line))
 for j in 54:
  var at = track+basis*Vector3(0,0,15.-j*.68)
  p.b(at.x,.095,at.z,2.75,.143,.326,WOOD,0,rad_to_deg(line))
  for side in [-1,1]:
   var bolt = at+basis*Vector3(1.12*side,0,0)
   p.tube(bolt.x,.181,bolt.z,.054,.056,"5a564c")
 for side in [-1,1]:
  var at = track+basis*Vector3(side*.94,0,0.)
  p.b(at.x,.177,at.z,.15,.208,37.2,IRON,0,rad_to_deg(line))
  p.b(at.x,.288,at.z,.195,.041,37.2,"b8aaa4",0,rad_to_deg(line))
 # The semaphore and platform number are part of the station in both eras.
 p.tube(-3.84,1.97,2.58,.12,3.94,IRON)
 for j in 5: p.tube(-3.84,.27+j*.48,2.58,.13,.26,GOLD)
 p.b(-3.84,2.78,2.73,1.62,.21,.1,MILK,28)
 p.b(-3.84,2.78,2.75,1.62,.21,.1,MILK,-28)
 p.tube(-3.84,3.55,2.69,.428,.27,IRON,0,90)
 p.tube(-3.84,3.55,2.86,.312,.112,RED,0,90)
 p.tube(-3.84,3.55,2.94,.224,.06,"ff704a",0,90)
 p.oval(-3.91,3.632,2.98,.066,.063,.027,MILK)
 p.tube(5.25,1.74,0,.116,3.48,IRON)
 p.oval(5.25,3.48,0,.17,.17,.17,GOLD)
 p.b(5.25,2.75,0,1.31,1.09,.21,MILK)
 p.b(5.25,2.75,.11,1.19,.972,.091,TEAL)
 p.b(5.25,2.76,.17,.136,.674,.052,MILK)
 p.b(5.19,3.01,.17,.211,.114,.052,MILK,33)
 p.b(5.25,2.43,.17,.411,.104,.052,MILK)
 _contact(2.9,2.67,2.42,1.36)
 _contact(3.48,1.45,3.07,1.23)
 # Stacked luggage and stamped leather corners.
 for i in 2:
  var y = .34+i*.61
  var tint = "994635" if i else "376f6c"
  p.b(2.9,y,2.67,1.25-.21*i,.61,.62,tint)
  p.b(2.9,y,2.67,1.29-.21*i,.052,.65,WOOD)
  for s in [-1,1]:
   p.b(2.9+s*.34,y,2.67,.095,.64,.66,"cf8250")
   p.b(2.9+s*.34,y,3.015,.129,.124,.047,GOLD)
   p.b(2.9+s*.16,y+.349,2.67,.066,.16,.08,WOOD)
  p.b(2.9,y+.425,2.67,.36,.069,.08,WOOD)
  p.b(2.9,y+.12,3.01,.21,.136,.032,MILK,-17)
 for j in 37:
  p.oval(6.88*sin(j*23.),.014,.73+j*.126,.108,.012,.068,["ea643e","ffbc32","bd7841"][j%3],0,j*73.)
 _finish()
 _train(THEN)
 _train(NOW)

func _train(layer):
 var old = layer == THEN
 var body = "37534c" if old else "3d8ccd"
 var trim = GOLD if old else MILK
 for i in 2:
  var z = -3.41-i*4.41
  p.b(0,1.94,z,2.51,2.23,4.35,body)
  p.b(0,3.11,z,2.71,.29,4.39,IRON)
  p.b(0,1.31,z,2.56,.19,4.35,trim)
  for j in 4:
   var window_z = z-1.61+j*1.05
   p.b(-1.261,2.24,window_z,.093,1.12,.79,trim)
   p.b(-1.311,2.24,window_z,.059,.92,.65,"603d42" if old else "23415e")
   p.b(-1.345,2.49,window_z,.022,.084,.67,trim)
   p.b(-1.272,.96,window_z,.065,.11,.86,IRON)
 p.b(0,.76,-4.73,2.12,.62,9.64,IRON)
 for j in 8:
  for side in [-1,1]:
   p.tube(side*.99,.748,-.41-j*1.16,.44,.29,"20212a",90)
   p.tube(side*1.14,.748,-.41-j*1.16,.312,.073,RED if old else "677080",90)
   p.tube(side*1.19,.748,-.41-j*1.16,.143,.138,trim,90)
 p.b(0,.862,-.46,2.67,.358,1.98,RED if old else "274861")
 for side in [-1,1]:
  p.tube(side*.94,.86,.56,.186,.21,IRON,0,90)
  p.tube(side*.94,.86,.689,.152,.051,"83949b",0,90)
 p.b(0,.68,.56,.41,.183,.35,IRON)
 if old:
  p.tube(0,1.79,-1.21,1.11,2.59,IRON,0,90)
  p.tube(0,1.79,.11,.96,.124,GOLD,0,90)
  p.tube(0,1.79,.19,.815,.127,"323b48",0,90)
  for i in 12:
   var a = TAU*i/12.
   p.oval(.72*cos(a),1.79+.72*sin(a),.263,.039,.039,.031,GOLD)
  for j in 3: p.tube(0,1.79,-.24-.38*j,1.127,.056,"c18740",0,90)
  p.tube(0,3.17,-.44,.34,.86,IRON)
  p.tube(0,3.66,-.44,.49,.17,IRON)
  p.tube(0,3.49,-.44,.37,.16,GOLD)
  p.oval(0,3.01,-1.54,.325,.436,.325,GOLD)
  for j in 5:
   p.oval(0,4.16+j*.36,-.48-j*.47,.34+j*.16,.31+j*.13,.39+j*.17,"f2e4cd")
 else:
  p.b(0,1.99,-.55,2.51,2.23,1.46,MILK)
  p.b(0,2.32,.176,2.29,1.08,.16,IRON)
  for s in [-1,1]:
   p.b(s*.555,2.32,.268,1.02,.87,.043,"3a6374")
   p.b(s*.555-.198,2.33,.299,.093,.82,.022,"668e98",-24)
   p.b(s*.555-.042,2.29,.299,.036,.72,.022,"668e98",-24)
   p.b(s*.555,2.02,.323,.052,.51,.027,IRON,-51)
  p.b(-1.262,2.25,-.55,.13,1.05,1.11,IRON)
  p.b(-1.329,2.25,-.55,.026,.94,.976,"456e78")
  p.b(-1.352,2.25,-.55,.036,.95,.065,MILK)
  p.b(-1.264,1.526,-.53,.079,.43,1.44,body)
  p.b(0,2.98,.198,.996,.23,.131,IRON)
  for j in 5: p.b(-.32+.16*j,2.98,.274,.099,.083,.035,GOLD)
  p.b(0,1.53,.18,2.55,.43,.17,body)
  p.b(0,3.13,-.54,2.59,.19,1.53,body)
  for s in [-1,1]:
   p.b(.85*s,1.53,.29,.53,.272,.16,IRON)
   p.b(.85*s,1.53,.378,.41,.159,.046,"fce397")
   p.b(.88*s,1.09,.204,.421,.071,.071,"d2944f")
   p.b(s*.33,3.57,-1.77,.93,.08,.14,IRON,s*38)
   p.b(s*.33,3.84,-1.77,.93,.08,.14,IRON,-s*38)
  p.b(0,4.08,-1.77,1.33,.073,.11,IRON)
 var headlamp = 1.78 if old else 1.53
 p.tube(0,headlamp,.29,.243,.15,GOLD,0,90)
 p.tube(0,headlamp,.392,.176,.14,"fff4b8",0,90)
 _finish(layer)
 var train = room.get_child(-1)
 train.position = Vector3(-3.31,0,.41)
 train.rotation.y = .61
