extends RefCounted

const Light = preload("light.gd")
const Seabed = preload("seabed.gd")
const Sub = preload("sub.gd")
const Foundry = preload("foundry.gd")
var root: Node3D
var camera: Camera3D
var paint: ShaderMaterial
var sub
var patrol: Node3D
var fry := []
var particles: MultiMesh
var wake := []
var quality: int
var ping: MeshInstance3D
var scan_center := Vector3.ZERO
var last_scan := 99.
var clock := 0.
var last_pos := Vector3.ZERO
var travel := Vector3.ZERO

func build(vp: SubViewport, s: Dictionary, detail: int):
 quality = detail
 root = Node3D.new()
 root.name = "WhiteSand"
 vp.add_child(root)
 camera = Camera3D.new()
 root.add_child(camera)
 camera.set_perspective(55.,.037,58.)
 camera.current = true
 paint = Light.create(Light.WATER)
 paint.set_shader_parameter("simple",detail == 0)
 Seabed.new().build(root,paint,s,detail)
 sub = Sub.new()
 sub.build(root,paint,detail,s.targets)
 _wildlife()
 _plumes()
 var brush = Foundry.new(paint,quality)
 brush.stamp("pulse",Vector3.ZERO,Vector3.ONE,"79ffff00")
 ping = brush.bake(root,"Sonar")
 last_pos = s.pos
 sync(s,0.)

func project(point: Vector3) -> Vector2:
 if camera.is_position_behind(point): return Vector2(-1,-1)
 return camera.unproject_position(point)/camera.get_viewport().get_visible_rect().size

func _wildlife():
 var b = Foundry.new(paint,quality)
 # A reef butterflyfish with black eye stripes, fins and a forked tail.
 b.ball(Vector3.ZERO,Vector3(.214,.138,.069),"ffb728")
 b.ball(Vector3(.112,0,0),Vector3(.068,.124,.063),"203e53")
 b.ball(Vector3(.062,0,0),Vector3(.054,.136,.075),"fff6c5")
 b.ball(Vector3(-.078,0,0),Vector3(.037,.129,.067),"355269")
 b.ball(Vector3(-.033,.104,0),Vector3(.14,.047,.024),"ff6e1c")
 for i in [-1,1]:
  b.ball(Vector3(-.228,i*.048,0),Vector3(.05,.073,.019),"ff7d34",Basis(Vector3.BACK,i*.66))
  b.ball(Vector3(.115,.03,i*.052),Vector3.ONE*.026,"111425")
  b.ball(Vector3(.125,.038,i*.071),Vector3.ONE*.01,"fffdf800")
  b.ball(Vector3(-.037,-.025,.064*i),Vector3(.066,.023,.031),"ffdf78")
 patrol = b.bake(root,"Butterflyfish")
 for i in [6,12,19][quality]:
  var item = MeshInstance3D.new()
  item.mesh = patrol.mesh
  item.material_override = paint
  item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  item.scale = Vector3.ONE*(.42+.19*sin(i*5.6))
  root.add_child(item)
  fry.append(item)

func _plumes():
 var cloud = MultiMeshInstance3D.new()
 cloud.name = "SeaSnow"
 particles = MultiMesh.new()
 particles.transform_format = MultiMesh.TRANSFORM_3D
 particles.use_colors = true
 particles.mesh = QuadMesh.new()
 particles.instance_count = [68,145,238][quality]
 cloud.multimesh = particles
 cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 cloud.material_override = Light.create(Light.DUST)
 root.add_child(cloud)
 for i in 24:
  wake.append({"p":Vector3.ZERO,"age":i/24.,"velocity":Vector3.ZERO,"alive":false})

func _dot(i: int, p: Vector3, diam: float, col: Color):
 particles.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*diam),p))
 particles.set_instance_color(i,col)

func _cloud(s: Dictionary, dt: float):
 var drive: Vector3 = travel - s.current
 var amount = minf(1.,drive.length()*.83)
 var sand = (1.-smoothstep(.67,1.38,s.pos.y))*amount
 var bubble = .17+.78*amount
 # Particles are emitted in world coordinates, so a reversing or turning
 # boat leaves its old wake behind instead of rotating the entire trail.
 for i in wake.size():
  var particle = wake[i]
  var age = particle.age + dt*(1.25 if i < 12 else .93)
  if age >= 1.:
   age -= 1.
   var side = 1 if i%2 == 0 else -1
   var nozzle = sub.root.transform*Vector3(.36*side,-.02,.49 if drive.dot(sub.root.basis.z) < 0. else -.28)
   particle.p = nozzle
   particle.velocity = -.54*drive + Vector3(.13*sin(i*31.),.39,.16*cos(i*8.))
   particle.alive = bubble if i < 12 else sand
   if i >= 12:
    particle.p.y = .07
    particle.velocity.y = .18+.18*sin(38.*i)
  particle.age = age
  particle.p += particle.velocity*dt
  var alpha = sin(age*PI)*float(particle.alive)
  if i < 12:
   _dot(i,particle.p,.039+.049*age,Color(.67,.94,1.,alpha))
  else:
   _dot(i,particle.p,.19+.61*age,Color(.91,.82,.58,.58*alpha))
 for i in range(24,particles.instance_count):
  var x = fposmod(17.56*i+clock*.133-s.pos.x+7.,14.)-7.+s.pos.x
  var z = fposmod(7.17*i-s.pos.z+7.,14.)-7.+s.pos.z
  var y = fposmod(i*39.633+clock*.082,7.)
  var fade = 1.-smoothstep(4.,7.,Vector3(x,y,z).distance_to(s.pos))
  _dot(i,Vector3(x,y,z),.017+.008*sin(i*719.),Color(.83,1.,.91,fade*(.37+.18*sin(clock*1.9+i))))

func _view(s: Dictionary):
 var pose = sub.root.transform
 var eye = Vector3(0,1.45,2.75)
 var target = Vector3(0,-.15,-2.08)
 camera.fov = 52.
 if s.phase in ["check","report"]:
  var angle = .67+.12*sin(.28*clock)
  eye = Vector3(-sin(angle)*2.32,.56,-cos(angle)*2.32)
  var right = (Vector3.ZERO-eye).cross(Vector3.UP).normalized()
  var size = camera.get_viewport().get_visible_rect().size
  camera.fov = 41.
  target = right*(.31*size.x/size.y if s.phase=="check" else 0.)
 elif s.view == "cockpit":
  eye = Vector3(0,.081,-.601)
  target = Vector3(0,-.496,-2.55)
  camera.fov = 74.
 elif s.view == "arm":
  # The port bow mount clears both the starboard boom and the skids.
  eye = Vector3(-.48,-.01,-.60)
  target = Vector3(0,-.55,-1.45)
  camera.fov = 69.
 else:
  # Keep the vehicle in view while manoeuvring beside the broken wall.
  # Lift the boom when a wall would hide the submarine. When directly
  # beneath the lintel use the compact bow camera until the path clears.
  # Orbit a little to starboard at short range so the grab is visible
  # over the pressure shell. Keep this shot during the rack transfer.
  var nearest = 8.
  for t in s.targets:
   if t.id == s.focus and t.id in s.echoes:
    nearest = s.pos.distance_to(t.pos)
  var approach = 1.-smoothstep(2.28,4.06,nearest)
  if s.arm > 0.: approach = 1.
  eye = eye.lerp(Vector3(1.12,1.86,1.48),approach)
  target = target.lerp(Vector3(-.26,-.4,-1.07),approach)
  var collision = false
  for item in s.obstacles:
   var box: AABB = item.box.grow(.118)
   if box.intersects_segment(s.pos,pose*eye) == null: continue
   if item.kind == "beam" and s.pos.y < box.position.y:
    collision = true
    break
   var dist = maxf(.01,Vector2(box.get_center().x-s.pos.x,box.get_center().z-s.pos.z).length())
   eye.y = maxf(eye.y,(box.end.y+.25-s.pos.y)*Vector2(eye.x,eye.z).length()/dist)
  eye.y = minf(eye.y,3.12)
  for item in s.obstacles:
   if item.box.grow(.075).intersects_segment(s.pos,pose*eye) != null: collision = true
  if collision:
   eye = Vector3(0,.081,-.601)
   target = Vector3(0,-.496,-2.55)
   camera.fov = 74.
 camera.position = pose*eye
 camera.look_at(pose*target,Vector3.UP)

func sync(s: Dictionary, dt: float):
 var reduced = s.get("reduced",false)
 clock = 0. if reduced else s.time
 if dt > .00001:
  travel = ((s.pos-last_pos)/dt).limit_length(3.)
 last_pos = s.pos
 sub.sync(s,dt)
 _view(s)
 paint.set_shader_parameter("clock",clock)
 paint.set_shader_parameter("vehicle",s.pos)
 paint.set_shader_parameter("forward",-sub.root.basis.z)
 patrol.position = s.fish
 var angle = s.elapsed*.83
 patrol.rotation.y = atan2(-.56*cos(angle),1.65*sin(angle)) + .15*sin(13.*clock)
 for i in fry.size():
  var t = clock*.18 + i*.047
  var f = fry[i]
  f.position = Vector3(-4.8+4.3*sin(t)+cos(8.*i),2.81+.43*sin(i*3.43+t)+.06*sin(4.*clock+i),-5.8+3.8*cos(t)+sin(38.*i))
  f.rotation.y = t + .13*sin(9.*clock+i)
 if s.ping < last_scan: scan_center = s.pos
 last_scan = s.ping
 ping.visible = s.ping < 1.18 and not reduced
 if ping.visible:
  ping.position = scan_center
  var r = .62+s.ping*7.2
  ping.scale = Vector3(r,1.38,r)
 _cloud(s,dt)
