extends RefCounted

const Light = preload("light.gd")
const Foundry = preload("foundry.gd")
const BRANCHES = ["f15857","ffa897","ff9455","db5f9a","bba6ff"]
const ROCKS = ["426277","395d71","33647a","598184","4a7b88"]
const PALETTE = ["5acf92","36b887","86dd67","2fac9f","289c88"]
var brush
var rng := RandomNumberGenerator.new()
var shadows := []
var quality: int

func build(root: Node3D, mat: ShaderMaterial, s: Dictionary, detail: int):
 quality = detail
 brush = Foundry.new(mat,quality)
 rng.seed = 3516
 brush.block(Vector3(0,-.1,0),Vector3(84,.2,84),"cfbd8d")
 brush.block(Vector3(0,4,0),Vector3(70,12,70),"299ab5")
 brush.bake(root,"Waterline")
 for item in s.obstacles:
  var box: AABB = item.box
  var p = box.get_center()
  var size = box.size
  match item.kind:
   "hull": _hull(p,size)
   "post","beam": _timber(p,size,item.kind == "beam")
   "reef": _reef(p,size)
   "shelf": _shelf(p,size)
  if item.kind != "beam":
   _shade(p,size.x+1.24,size.z+1.24)
 # Give the movable objects a resting surface just beneath their hulls.
 for t in s.targets:
  var base = .25 if t.id == "case" else .55 if t.id == "radio" else .38 if t.id == "bottle" else 0.
  var half = {"case":.18,"camera":.15,"radio":.18,"lamp":.21,"compass":.23,"bottle":.20}[t.id]
  var h = t.pos.y - base - half
  var at = Vector3(t.pos.x,base,t.pos.z)
  brush.stamp("stone",at,Vector3(.39,h+.005,.32),"a4916a")
  _shade(at,1.09,.87)
 brush.bake(root,"Wreck")
 _banks(root)
 for x in [-8,0,8]:
  for z in [-8,0,8]:
   _garden(root,Vector3(x,0,z),s.targets)
 _contacts(root)

func _shade(at: Vector3, w: float, d: float):
 shadows.append(Transform3D(Basis.from_scale(Vector3(w,1,d)),Vector3(at.x,.005,at.z)))

func _contacts(root: Node3D):
 var plane = PlaneMesh.new()
 plane.size = Vector2.ONE
 var patch = MultiMeshInstance3D.new()
 patch.name = "Contacts"
 patch.multimesh = MultiMesh.new()
 patch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
 patch.multimesh.mesh = plane
 patch.multimesh.instance_count = shadows.size()
 for i in shadows.size():
  patch.multimesh.set_instance_transform(i,shadows[i])
 patch.material_override = Light.create(Light.SHADOW)
 patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(patch)
 shadows.clear()

func _banks(root: Node3D):
 # Broken columns beyond the pilot's fence against the blue horizon.
 for row in 2:
  for i in 58:
   var v = Vector3.FORWARD.rotated(Vector3.UP, TAU*i/58.+.07*row)
   var p = v * ((14.85 + 5.*row + rng.randf()*2.2) / maxf(absf(v.x),absf(v.z)))
   var h = rng.randf_range(1.4,4.) + row*2.4 + sin(i*1.41)
   brush.stamp("stone",p,Vector3(2.55,h,2.51),ROCKS[i%5],Basis(Vector3.RIGHT,rng.randf_range(-.21,.21)))
   if not row:
    _tuft(p+Vector3.UP*h*.84,1.1)
  brush.bake(root,"Basalt")

func _shelf(p: Vector3, size: Vector3):
 brush.block(p,size,"4d6b72")
 brush.block(p + Vector3.UP*(size.y*.5-.043),Vector3(size.x+.018,.084,size.z+.018),"9abe99")
 brush.stamp("stone",p - .08*Vector3.UP,size*Vector3(.65,.53,.66),"688581")
 for side in [-1,1]:
  _tuft(p+Vector3(side*size.x*.5,-.1,.28),.28)

func _hull(p: Vector3, size: Vector3):
 var width = maxf(size.x,size.z)
 var deep = minf(size.x,size.z)
 var local = Basis(Vector3.UP,PI*.5 if size.z>size.x else 0.)
 var count = ceili(size.y/.26)
 var pitch = size.y/count
 var tones = ["803e35","9e5441","bd7346","985744","944934","ac5d43"]
 for i in count:
  var y = pitch*(i+.5)-size.y*.5
  var color = tones[i%6]
  if i == count-2: color = "e2cc93"
  if i == count-1: color = "315563"
  brush.block(p+Vector3.UP*y,Vector3(width-.019,pitch-.012,deep-.056),color,local)
 for x in [-1,1]:
  var rib = p + local*Vector3(x*(width*.5-.135),0,0)
  brush.block(rib,Vector3(.17,size.y+.028,deep),"4b383d",local)
  for sign_z in [-1,1]:
   for i in 4:
    brush.stamp("stone",rib + local*Vector3(0,(i-1.5)*size.y*.275,sign_z*deep*.5),Vector3.ONE*.04,"ce9662")
 var ports = maxi(1,floori(width/1.64))
 for i in ports:
  var mid = p + local*Vector3((i+.5-ports*.5)*width/ports,.02,0)
  var axis = local*Vector3.BACK
  brush.link(mid-axis*deep*.52,mid+axis*deep*.52,.345,"14394b")
  for sign_z in [-1,1]:
   var rim = mid + axis*(sign_z*deep*.53)
   brush.ring(rim,axis,.414,.082,"df9248")
   brush.ring(rim,axis,.298,.032,"728f8e")
   for bolt in 8:
    var a = TAU * bolt/8.
    brush.stamp("stone",rim + local*Vector3(cos(a)*.373,sin(a)*.373,sign_z*.037),Vector3.ONE*.024,"ffe2a7")
 _coral(p + local*Vector3(.32*width,size.y*.5-.02,0),.48)
 for i in 7:
  var base = p + local*Vector3(rng.randf_range(-.42,.42)*width,-size.y/2.,deep*.51)
  _tuft(base,rng.randf_range(.27,.8))
  if i%3 == 0: _sponge(base,rng.randf_range(.14,.37))

func _timber(p: Vector3, size: Vector3, beam: bool):
 brush.block(p,size,"844733")
 var dim = size.y if beam else size.x
 for i in 4:
  var shift = (i-1.5)*dim/4.
  var offset = Vector3(0,shift,.281) if beam else Vector3(shift,0,.281)
  var scale = Vector3(size.x,.098,.012) if beam else Vector3(.078,size.y,.012)
  brush.block(p+offset,scale,["ad6940","b7754c","915036","c07945"][i])
 for sign_x in [-1,1]:
  var offset = Vector3(1.81*sign_x,0,0) if beam else Vector3(0,sign_x*.67,0)
  var wrap = Vector3(.245,size.y+.036,size.z+.034) if beam else Vector3(size.x+.023,.16,size.z+.036)
  brush.block(p+offset,wrap,"354556")
  for side in [-1,1]:
   brush.stamp("stone",p+offset+Vector3(0,0,.298*side),Vector3.ONE*.052,"d09b68")
 if beam:
  for i in 9:
   _tuft(p + Vector3(-1.6+.41*i,.214,0),rng.randf_range(.08,.36))
  _coral(p+Vector3(-1.31,.2,-.08),.65)
 else:
  _tuft(p+Vector3(0,-.86,.37),.57)

func _reef(p: Vector3, size: Vector3):
 brush.block(p,size*Vector3(.93,.96,.94),"3b697b")
 for i in 6:
  var pt = p + size*Vector3((i%2-.5)*.48,((i/2)-1)*.285,0)
  var rot = Basis(Vector3.UP,rng.randf_range(-.13,.13))
  brush.stamp("stone",pt,size*Vector3(.32,.25,.57),ROCKS[i%5],rot)
 for i in 4:
  var h = p + size*Vector3(rng.randf_range(-.4,.4),.5,rng.randf_range(-.41,.41))
  if i%2 == 0: _coral(h,rng.randf_range(.47,1.15))
  else: _tuft(h,.62)
 for i in 6:
  var a = TAU*i/6.
  var pt = p + Vector3(cos(a)*size.x*.48,rng.randf_range(-.32,.32)*size.y,sin(a)*size.z*.48)
  brush.stamp("stone",pt,Vector3(.36,.054,.37),"f8b04c")
  brush.stamp("stone",pt+Vector3.UP*.028,Vector3(.32,.045,.33),"eb6849")

func _garden(root: Node3D, center: Vector3, targets: Array):
 for i in [26,46,63][quality]:
  var p = center + Vector3(rng.randf_range(-4.,4.),0,rng.randf_range(-4.,4.))
  var clear = true
  for t in targets:
   if t.pos.distance_squared_to(p) < 1.46: clear = false
  var meadow = p.x > 4.
  var reef = p.x < -4.
  var length = rng.randf_range(.065,.24)
  if not clear: length *= .48
  if clear and (meadow or (reef and i%2 == 0) or i%5 == 0):
   _tuft(p,length*(6.3 if meadow else 3.4))
   _shade(p,.61,.6)
  if clear and i%3 == 0:
   brush.stamp("stone",p,Vector3(1.6,.68,1.25)*length,ROCKS[i%5])
   _shade(p,4.3*length,4.*length)
   if reef and i%2 == 0:
    _coral(p,length*4.6)
   elif i%9 == 0:
    _sponge(p,length*2.)
   continue
  brush.stamp("stone",p,Vector3(length,length*.34,length*.69),["d9cb9a","fce5c2","93a69b"][i%3])
  _shade(p,2.88*length,2.1*length)
  if i%8 == 0:
   var star = p + Vector3(.24,.02,.15)
   for j in 5:
    var tip = star + Vector3.FORWARD.rotated(Vector3.UP,j * TAU/5.)*.16
    brush.link(star,tip,.036,"ff6d43","twig")
   brush.stamp("stone",star,Vector3(.076,.036,.076),"ff9a3e")
 brush.bake(root,"Oasis")

func _coral(p: Vector3, height: float):
 var col = Color(BRANCHES[rng.randi_range(0,4)])
 var axis = Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(-.81,.81))
 for i in [-1,0,1]:
  var elbow = p + (Vector3.UP*.21+axis*.29*i)*height
  var stem = elbow + (Vector3.UP*(.7-.33*absf(i))+axis*.06*i)*height
  brush.link(p,elbow,.067*height,col,"twig")
  brush.link(elbow,stem,.059*height,col,"twig")
  for side in [-1,1]:
   var knot = elbow.lerp(stem,.65) + axis*.124*side*height
   var tip = knot + Vector3.UP*rng.randf_range(.15,.32)*height
   brush.link(elbow.lerp(stem,.42),knot,.044*height,col,"twig")
   brush.link(knot,tip,.037*height,col.lightened(.11),"twig")
   brush.stamp("stone",tip,Vector3.ONE*.029*height,col.lightened(.45))

func _sponge(p: Vector3, height: float):
 for i in 4:
  var a = p + Vector3.RIGHT.rotated(Vector3.UP,i*1.7)*.34*height
  var b = a + Vector3.UP*(height*rng.randf_range(.41,1.))
  brush.link(a,b,.158*height,"e78031")
  brush.ring(b,Vector3.UP,.18*height,.052*height,"ffd376")
  brush.link(b,b+Vector3.UP*.008,.117*height,"933b32")

func _tuft(p: Vector3, height: float):
 for k in [7,11,15][quality]:
  var dir = Vector3.RIGHT.rotated(Vector3.UP,2.4*k)
  var d = dir*rng.randf_range(.18,.51) + Vector3.UP*rng.randf_range(.46,1.12)
  var width = clampf(height*.069,.016,.069)
  brush.leaf(p+dir*.045,d*height,dir.cross(Vector3.UP)*width,Color(PALETTE[k%5]))
