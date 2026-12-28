extends Node3D

const Model = preload("model.gd")
const Belt = preload("carousel.gd")
const Hall = preload("hall.gd")
const Case = preload("suitcase.gd")
const Travellers = preload("travellers.gd")
# Reserve each slot for a whole shift, including while it is being examined.
# At the tightest bend even two large cases leave >0.5 m of free space.
const SLOTS = ["bafegh","ilcmn"]
var model = Model.new()
var belt = Belt.new()
var hall = Hall.new()
var people = Travellers.new()
var camera:Camera3D
var _bags := {}
var _active := []
var _clock := 0.
var _offset := .549
var _night := false
var _reduced := false
var _serial := -1
var _age := 0.
var _zoom := 0.
var _pair := 0.
var _field := Vector2.ONE

func build(quality:int,night:bool,reduced:bool):
 _night = night
 _reduced = reduced
 add_child(model)
 model.prepare()
 camera = model.camera
 _lights(quality)
 hall.build(model,night,quality)
 belt.build(model)
 people.build(model,quality,night)

func _lights(quality):
 var env = Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("1b3454" if _night else "c3edfa")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("c3deff" if _night else "eef8ff")
 env.ambient_light_energy = .398 if _night else .492
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 camera.environment = env
 var key = DirectionalLight3D.new()
 key.rotation_degrees = Vector3(-51.,-46.,0.)
 key.light_color = Color("ffc680" if _night else "ffebcc")
 key.light_energy = .648 if _night else .555
 key.shadow_enabled = quality>0
 key.shadow_opacity = .53
 key.shadow_bias = .042
 key.shadow_normal_bias = .86
 key.shadow_blur = 1.52
 key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 key.directional_shadow_max_distance = 24.
 add_child(key)
 var rim = DirectionalLight3D.new()
 rim.rotation_degrees = Vector3(-25.,134.,0.)
 rim.light_color = Color("7ca4ff" if _night else "fff8dc")
 rim.light_energy = .238
 add_child(rim)

func _lens(v,dt):
 _field = Vector2(get_viewport().size).maxf(1.)
 var close = v.held!="" or v.done
 _zoom = move_toward(_zoom,float(close),dt*2.64) if not _reduced else float(close)
 var z = smoothstep(0.,1.,_zoom)
 # Keep the second claimant and the reader inside the close shot, even
 # on tablets. Ease back to one person as the other claimant leaves.
 var pair = float(v.waiting!="")
 _pair = pair if _reduced or z==0. else move_toward(_pair,pair,dt*2.62)
 var focus = Vector3(lerpf(.145,-.161,_pair),1.235,3.476)
 # Adjust the establishing shot only. The horizontal HUD occupies the
 # top and bottom strips on a wide display.
 var wide = smoothstep(1.05,1.49,_field.x/_field.y)
 var center = Vector3(.0,.91,.944).lerp(Vector3(.0,.674,.915),wide)
 var target = center.lerp(focus,z)
 var pitch = lerpf(lerpf(.606,.572,wide),.625,z)
 var distance = lerpf(12.55,6.0,z)
 var span = lerpf(4.805,5.652,_pair)
 var height = maxf(lerpf(6.67,3.05,z),lerpf(8.15,span,z)*_field.y/_field.x)
 camera.position = target+Vector3(0.,sin(pitch),cos(pitch))*distance
 camera.rotation = Vector3(-pitch,0.,0.)
 camera.set_perspective(rad_to_deg(2.*atan(height*.5/distance)),.11,61.)

func lap_seconds() -> float:
 return 38. if _reduced else 23.

func sync(v:Dictionary,dt:float):
 if _serial != v.serial:
  _serial = v.serial
  _age = 0.
 _age += dt
 _clock += dt
 _offset = fposmod(_offset+dt*Belt.LENGTH/lap_seconds(),Belt.LENGTH)
 belt.scroll(_offset)
 _lens(v,dt)
 hall.update(v,_clock,_reduced,_age)
 people.pose(model,v,_clock,_night,_age,_reduced)
 _active.clear()
 for bag in v.bags:
  if bag.belt!=v.belt: continue
  if not _bags.has(bag.id):
   var order = SLOTS[bag.belt-1]
   var item = Case.new()
   item.build(model,self,bag,order.find(bag.id.right(1))*Belt.LENGTH/order.length())
   _bags[bag.id] = item
  _active.append(bag.id)
 for id in _bags:
  var item = _bags[id]
  var active = id in _active or id==v.delivered
  item.body.visible = active
  item.shadow.visible = false
  if not active:
   item.state = ""
   continue
  _place(item,v,dt)

func _place(item,v,dt):
 var id = item.bag.id
 var state = "belt"
 if id==v.delivered: state = "given"
 elif id==v.held: state = "desk"
 elif id==v.drag_id: state = "drag"
 if state != item.state:
  item.from_pose = item.body.transform
  item.age = 1. if item.state=="" or _reduced or state=="drag" else 0.
  item.state = state
 item.age += dt
 var flip = PI+.467 if state=="desk" and v.flipped else 0.
 item.roll = move_toward(item.roll,flip,dt*10.9) if not _reduced else flip
 var t = Belt.track(_offset+item.slot)
 var scale_factor = item.size
 var shade_at = t.origin
 var shade_yaw = t.basis.get_euler().y
 var duration = .41
 match state:
  "desk":
   var high = .291+.307*absf(sin(item.roll))
   t.origin = Hall.DESK+Vector3.UP*(.041+high*scale_factor)
   t.basis = Basis(Vector3.UP,v.yaw)*Basis(Vector3.RIGHT,item.roll)
   shade_at = Hall.DESK+Vector3.UP*.043
   shade_yaw = v.yaw
  "given":
   duration = .77
   scale_factor *= .727
   t.basis = Basis(Vector3.UP,-1.244)*Basis(Vector3.BACK,1.396)
   t.origin = people.grip-t.basis*Case.HANDLE*scale_factor
   shade_at = Vector3(t.origin.x,.014,t.origin.z)
   shade_yaw = 0.
  "drag":
   var p = v.drag_uv*_field
   t.basis = Basis(Vector3.RIGHT,.262)
   t.origin = camera.project_position(p,8.5)
  _:
   t.origin.y += .286*scale_factor
 t.basis = t.basis.scaled(Vector3.ONE*scale_factor)
 var blend = smoothstep(0.,duration,item.age)
 if blend<1.:
  t = item.from_pose.interpolate_with(t,blend)
  t.origin.y += sin(blend*PI)*(.579 if state=="given" else .93)
 item.body.transform = t
 item.tag.visible = state=="desk" and item.roll>PI*.58
 item.shadow.visible = state!="drag" and blend>.72
 item.shadow.position = shade_at+Vector3.UP*.012
 item.shadow.rotation.y = shade_yaw

func desk_uv() -> Vector2:
 return camera.unproject_position(Hall.DESK)/_field

func slot_uv(id:String) -> Vector2:
 if not _bags.has(id): return Vector2.INF
 return camera.unproject_position(Belt.track(_offset+_bags[id].slot).origin)/_field

func points() -> Dictionary:
 var out = {}
 for id in _active:
  var item = _bags[id]
  out[id] = camera.unproject_position(item.body.position)/_field
 return out

func pick(uv:Vector2) -> String:
 var best = INF
 var hit = ""
 for id in _active:
  var item = _bags[id]
  var pos = item.body.position
  var center = camera.unproject_position(pos)
  var radius = center.distance_to(camera.unproject_position(pos+Vector3.RIGHT*item.size))
  var delta = (uv*_field-center)/maxf(radius,_field.y*.082)
  var a = item.body.rotation.y
  var normal = Vector2(cos(a),sin(a)*.6).normalized()
  var score = Vector2(delta.dot(normal)/.726,delta.dot(normal.orthogonal())/.542).length()
  if score<1. and score<best:
   best = score
   hit = id
 return hit
