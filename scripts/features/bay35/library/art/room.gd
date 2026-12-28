extends RefCounted

const Hall = preload("hall.gd")
const Patrons = preload("patrons.gd")
const OFFSCREEN = Vector2(-100.,-100.)
var books := {}
var rows := {}
var camera: Camera3D
var root: Node3D
var cart: MeshInstance3D
var beam: MeshInstance3D
var view: SubViewport
var finish: ShaderMaterial
var cast
var wheels := []
var last_location := {}
var flights := {}
var slots := {}
var markers := {}
var marked_row := ""
var zoom := ""
var elapsed := 0.
var previous_cart := Vector2.INF
var roll := 0.
var generation

func _light(quality):
 var env = Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("1b2c4f")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("bdc0ee")
 env.ambient_light_energy = .301
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 camera.environment = env
 var light = DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-46,-29,0)
 light.light_color = Color("ffdba4")
 light.light_energy = .447
 light.shadow_enabled = quality > 0
 light.shadow_opacity = .53
 light.shadow_blur = 2.2
 light.shadow_bias = .044
 light.shadow_normal_bias = 1.24
 light.directional_shadow_max_distance = 18.
 light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 root.add_child(light)
 var fill = DirectionalLight3D.new()
 fill.light_color = Color("9bceff")
 fill.light_energy = .354
 fill.rotation_degrees = Vector3(-29,137,0)
 root.add_child(fill)
 if quality > 0:
  var lamp = OmniLight3D.new()
  lamp.position = Hall.DESK + Vector3(.736,1.78,-.284)
  lamp.light_color = Color("ffc681")
  lamp.omni_range = 2.44
  lamp.light_energy = .42
  root.add_child(lamp)

func mount(viewport:SubViewport,s,quality:int):
 release()
 view = viewport
 root = Node3D.new()
 root.name = "AfterHours"
 view.add_child(root)
 camera = Camera3D.new()
 root.add_child(camera)
 camera.current = true
 _light(quality)
 finish = ShaderMaterial.new()
 finish.shader = preload("res://assets/coast/bay35/library/art/night.gdshader")
 finish.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 var hall = Hall.new()
 hall.finish = finish
 hall.building(root)
 for row in Hall.ROWS:
  rows[row] = hall.stack(root,row)
  for index in 8:
   var key = row+str(index)
   slots[key] = Hall.slot(key)
   var stamp = Vector3(slots[key].x,1.29,-.172)
   markers[key] = hall.label(rows[row],str(index+1),stamp,.191,"f2bf74")
 beam = hall.counter(root)
 cart = hall.cart(root)
 for x in [-.51,.51]:
  for z in [-.196,.196]:
   var wheel = hall.caster(cart)
   wheel.position = Vector3(x,.111,z)
   wheels.append(wheel)
 for b in s.books.values(): books[b.id] = hall.book(root,b)
 cast = Patrons.new()
 cast.setup(root)
 generation = s.requests[0]

func _camera(pose):
 var aspect = float(view.size.x) / maxf(view.size.y,1.)
 var p:Vector2 = pose.point
 var focus:Vector3
 var offset:Vector3
 var width:float
 var near_distance := .075
 if zoom in rows:
  focus = Vector3(.605,1.398,Hall.ROWS[zoom]+.342)
  offset = Vector3(0,.14,4.82)
  width = maxf(5.82,aspect*2.968)
 elif zoom == "desk":
  focus = Hall.DESK + Vector3(.418,1.147,.029)
  offset = Vector3(0,.881,3.58)
  width = maxf(3.97,1.94*aspect)
 elif zoom == "cart":
  focus = cart.position+cart.basis*Vector3(.192,1.066,.089)
  offset = cart.basis*Vector3(0,.662,1.9)
  width = maxf(1.83,.96*aspect)
  near_distance = 1.45
 else:
  focus = Vector3(p.x*.72+.31,1.141,p.y-.916)
  offset = Vector3(2.34,3.56,6.06)
  width = maxf(8.6,4.96*aspect)
 camera.set_perspective(rad_to_deg(2.*atan(width/(2.*offset.length()*aspect))),near_distance,42.)
 camera.position = focus+offset
 camera.look_at(focus)
 for key in rows:
  # The camera cuts away foreground stacks as a walker enters the next
  # aisle. Selection also checks the solid back panels in world space.
  var row_z: float = Hall.ROWS[key]
  var ray_t = clampf((row_z-p.y)/(camera.position.z-p.y),0.,1.) if zoom == "" else 0.
  var across = lerpf(p.x,camera.position.x,ray_t)
  var in_front = row_z > p.y and minf(absf(p.x),absf(across))<2.66
  rows[key].visible = key==zoom if zoom in rows else not in_front
 cart.visible = zoom in ["","cart"]
 beam.get_parent().visible = zoom not in rows
 cast.guest.body.visible = zoom not in rows and cast.leaving != 0.

func _cart(pose):
 cart.position = Vector3(pose.cart.x,0,pose.cart.y)
 cart.rotation.y = -pose.cart_heading
 if previous_cart != Vector2.INF:
  roll -= previous_cart.distance_to(pose.cart)/.109
 previous_cart = pose.cart
 for wheel in wheels: wheel.rotation.x = roll

func _grip(pose) -> Transform3D:
 if zoom == "": return cast.grip
 var depth = 1.64 if zoom=="cart" else 2.36
 var location = camera.project_position(Vector2(view.size)*Vector2(.061,.651),depth)
 var scale_factor = depth*tan(deg_to_rad(camera.fov)*.5)*clampf(float(view.size.x)/view.size.y*.355,.42,.725)
 var basis = camera.basis*Basis(Vector3.UP,-.32)*Basis(Vector3.BACK,-.122)
 if pose.scan > 0.: location += camera.basis.y*.047*sin(pose.scan*9.)
 return Transform3D(basis.scaled(Vector3.ONE*scale_factor),location)

func _target(b, index, total,pose) -> Transform3D:
 match b.loc:
  "desk":
   var x = .15+(index-(total-1)*.5)*.194
   return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.489),
    Hall.DESK+Vector3(x,.957+Hall.BOOK.y*.489*.5,.191))
  "cart":
   var x = (index-(total-1)*.5)*.191
   return cart.transform*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.48),
    Vector3(x,Hall.TRAY+Hall.BOOK.y*.24,.014))
  "hand": return _grip(pose)
  "out": return cast.receiving
 return Transform3D(Basis.IDENTITY,slots[b.loc])

func _volumes(s,pose,dt):
 var counts = s.counts()
 var indexes = {"cart":0,"desk":0}
 # Refresh the engraved slot numbers only on entering a different aisle
 # or when this stack gains or loses an accession.
 var update_slots := marked_row != zoom or last_location.is_empty()
 if not update_slots and zoom in rows:
  for id in last_location:
   if last_location[id] != s.books[id].loc:
    update_slots = true
    break
 if update_slots:
  marked_row = zoom
  for slot in markers: markers[slot].visible = zoom == slot[0]
 for b in s.books.values():
  var node = books[b.id]
  var target = _target(b,indexes.get(b.loc,0),counts.get(b.loc,0),pose)
  if b.loc in indexes: indexes[b.loc] += 1
  if last_location.get(b.id,b.loc) != b.loc:
   flights[b.id] = {"from":node.transform,"t":0.,"old":last_location[b.id]}
  last_location[b.id] = b.loc
  var show_book = b.loc != "out"
  if b.loc in slots:
   if update_slots: markers[b.loc].visible = false
   show_book = rows[b.loc[0]].visible
  if b.loc == "cart": show_book = cart.visible
  if b.loc == "desk": show_book = beam.get_parent().visible
  if flights.has(b.id):
   var flight = flights[b.id]
   var duration = .579 if b.loc=="out" else .344
   flight.t = minf(1.,flight.t+dt/duration)
   var f = smoothstep(0.,1.,flight.t)
   var arc = sin(f*PI)
   node.transform = flight.from.interpolate_with(target,f)
   # Lift over the lip of the tray, draw a spine forward before rotating,
   # or raise a checked-out volume above the scanner to the reader.
   node.position.y += arc*(.34 if b.loc=="out" else .153)
   if b.loc in slots or flight.old in slots: node.position.z += arc*.285
   if flight.t >= 1.: flights.erase(b.id)
   else: show_book = true
  else: node.transform = target
  node.visible = show_book

func sync(s,pose:Dictionary,dt:float):
 if not is_instance_valid(root): return
 if not is_same(generation,s.requests[0]):
  generation = s.requests[0]
  flights.clear()
  last_location.clear()
  cast.reader = -1
  cast.leaving = -1.
 elapsed += dt
 zoom = pose.zoom
 finish.set_shader_parameter("clock",elapsed)
 finish.set_shader_parameter("walker",pose.point if zoom=="" else Vector2(500,500))
 finish.set_shader_parameter("trolley",pose.cart if zoom in ["","cart"] else Vector2(500,500))
 finish.set_shader_parameter("high_contrast",pose.contrast)
 beam.visible = pose.scan>0.
 beam.position.z = .025+.127*sin(pose.scan*14.)
 _cart(pose)
 cast.sync(root,s,pose,dt)
 _camera(pose)
 _volumes(s,pose,dt)

func screen(key:String) -> Vector2:
 var p:Vector3
 var id = key.get_slice(":",1)
 match key.get_slice(":",0):
  "row":
   if id not in rows: return OFFSCREEN
   p = rows[id].position+Vector3(0,2.062,.352)
  "book":
   if id not in books: return OFFSCREEN
   p = books[id].transform*Vector3(0,0,.246)
  "slot":
   if id not in slots: return OFFSCREEN
   p = slots[id]+Vector3.BACK*.223
  "reader": p = cast.guest.body.position+Vector3.UP*1.31
  "cart": p = cart.transform*Vector3(0,.554,.261)
  "desk": p = Hall.DESK+Vector3(0,.498,.464)
  _: return OFFSCREEN
 if camera.is_position_behind(p): return OFFSCREEN
 return camera.unproject_position(p)

# Transform the ray (including scale) into the moving book's space. A ray
# parameter remains comparable across cart, rack and full-size stack books.
func _hit(eye,dir,t:Transform3D,extent:Vector3):
 var inv = t.affine_inverse()
 var hit = AABB(-extent*.5,extent).intersects_ray(inv*eye,inv.basis*dir)
 if hit == null: return INF
 var dist = (t*hit-eye).dot(dir)
 return dist if dist >= camera.near-.002 else INF

func pick(pixel:Vector2) -> String:
 if not is_instance_valid(camera) or not Rect2(Vector2.ZERO,Vector2(view.size)).has_point(pixel): return ""
 var origin = camera.project_ray_origin(pixel)
 var ray = camera.project_ray_normal(pixel)
 var best = INF
 var key = ""
 for row in rows:
  if not rows[row].visible or zoom in ["cart","desk"]: continue
  var t = Transform3D(Basis.IDENTITY,rows[row].position+Vector3(0,1.14,-.269))
  var d = _hit(origin,ray,t,Vector3(4.16,2.28,.13))
  if d < best:
   best = d
   key = "row:"+row
  for j in 8:
   var id = row+str(j)
   t.origin = slots[id]-Vector3.BACK*.035
   d = _hit(origin,ray,t,Vector3(.464,.929,.448))
   if d < best:
    best = d
    key = "slot:"+id
 if cart.visible:
  var d = _hit(origin,ray,cart.transform.translated(Vector3.UP*.546),Vector3(1.24,.64,.576))
  if d < best:
   best = d
   key = "cart"
 if beam.get_parent().visible and zoom != "cart":
  var d = _hit(origin,ray,Transform3D(Basis.IDENTITY,Hall.DESK+Vector3.UP*.454),Vector3(2.7,.905,1.))
  if d < best:
   best = d
   key = "desk"
  if cast.guest.body.visible:
   d = _hit(origin,ray,Transform3D(Basis.IDENTITY,cast.guest.body.position+Vector3.UP*1.275),Vector3(.91,.842,.88))
   if d < best:
    best = d
    key = "reader:"+str(cast.reader)
 for id in books:
  var node = books[id]
  if not node.visible or last_location[id] in ["out","hand"]: continue
  if zoom == "cart" and last_location[id] != "cart": continue
  if zoom == "desk" and last_location[id] != "desk": continue
  var d = _hit(origin,ray,node.transform,Hall.BOOK)
  if d < best:
   best = d
   key = "book:"+id
 if zoom == "" and key.begins_with("book:"):
  # An aisle seen beyond Alex's head is not a pickup through the avatar.
  var body = Transform3D(Basis.IDENTITY,cast.alex.body.position+Vector3.UP*1.295)
  if _hit(origin,ray,body,Vector3(.742,.724,.706)) < best: return ""
 return key

func release():
 if is_instance_valid(root): root.queue_free()
 cast = null
 camera = null
 root = null
 view = null
 finish = null
 generation = null
 cart = null
 beam = null
 books.clear()
 rows.clear()
 wheels.clear()
 slots.clear()
 markers.clear()
 flights.clear()
 last_location.clear()
 previous_cart = Vector2.INF
 roll = 0.
 elapsed = 0.
