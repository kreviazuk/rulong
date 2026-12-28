extends RefCounted

const Axle = preload("axle.gd")
const Car = preload("car.gd")
const Workshop = preload("workshop.gd")
const Customer = preload("customer.gd")
const Hoist = preload("hoist.gd")
const Finish = preload("finish.gdshader")
const COLORS = ["1aa694","e37043","519acb","ca5163","f7aa47","689e93","6e82be","99b956","dc786b","2198a6"]
const TRAVEL = 1.05

var _mat := ShaderMaterial.new()
var _chassis:Node3D
var _rig := Hoist.new()
var _shop := Workshop.new()
var _customer := Customer.new()
var _hubs:Array[Node3D] = []
var _wheels:Array[MeshInstance3D] = []
var _nuts := []
var _rims := {}
var _compact := false
var _gun:MeshInstance3D
var _hands:MeshInstance3D
var _spare:MeshInstance3D
var _order := -1
var _height := 0.

func build(parent:Node3D,quality:int,night:bool):
 _mat.shader = Finish
 _mat.set_shader_parameter("warmth",.79 if night else 0.)
 _compact = quality==0
 var factory := Axle.new()
 var body := Car.new()
 for forge in [factory,body,_rig,_shop,_customer]:
  forge.compact = _compact
 _lighting(parent,quality,night)
 _rig.build(parent,_mat)
 _shop.build(parent,_mat,night)
 _customer.build(parent,_mat)
 _chassis = factory.node(parent,"TrainingCar")
 factory.pack(_chassis,"EnamelAndGlass",body.shell(_mat))
 var rack := [factory.suspension(true,_mat),factory.suspension(false,_mat)]
 var rotor = factory.rotor(_mat)
 var nut = factory.lug(_mat)
 for spec in ["A","B","C"]:
  _rims[spec] = factory.tire(spec,false,_mat)
 for i in 4:
  var knuckle := factory.node(_chassis,["FrontLeft","FrontRight","RearLeft","RearRight"][i],wheel_pos(i))
  knuckle.rotation.y = PI if not i%2 else 0.
  factory.pack(knuckle,"Knuckle",rack[i/2])
  var hub := factory.node(knuckle,"Spindle")
  _hubs.append(hub)
  factory.pack(hub,"RotorAndStuds",rotor)
  _wheels.append(factory.pack(hub,"RubberAndRim",_rims.A))
  var group := []
  for j in 5:
   group.append(factory.pack(hub,"Fastener%d"%j,nut))
  _nuts.append(group)
 _gun = factory.pack(parent,"ImpactDriver",factory.driver(_mat))
 _hands = factory.pack(parent,"Cradle",factory.hands(_mat))
 _spare = factory.pack(parent,"LooseSpare",_rims.A)
 _gun.visible = false
 _hands.visible = false
 _spare.visible = false

func wheel_pos(i:int) -> Vector3:
 return Vector3(-.94 if i%2==0 else .94, .52+_height, -1.34 if i<2 else 1.34)

func update(view:Dictionary,_dt:float):
 if _order != view.order:
  _order = view.order
  _mat.set_shader_parameter("paint",Color(COLORS[_order%COLORS.size()]))
 _height = TRAVEL*view.lift
 _chassis.position.y = _height
 var spin := -TAU*4.*smoothstep(0.,1.,view.progress) if view.action=="run" else 0.
 _rig.pose(_height,spin)
 _shop.pose(_height,view.yaw)
 _customer.pose(view,_dt)
 _gun.visible = false
 _hands.visible = false
 _spare.visible = false
 for i in 4:
  var bump := .018 * absf(sin(spin)) if view.wheels[i].fault!="" else 0.
  _hubs[i].get_parent().position.y = .52 + bump
  _hubs[i].rotation.x = spin*(-1. if i%2==0 else 1.)
  _pose(i,view)
 if view.tool!="" and view.selected>=0 and view.drag.is_finite():
  _drag(view)

func _rim(w:Dictionary) -> Mesh:
 # Drag targets are prebuilt. Only a new work order can introduce an
 # unseen worn tire, so we never build one in the middle of a tool move.
 var key:String = w.spec+("w" if w.tread<4 else "")
 if not _rims.has(key):
  var factory := Axle.new()
  factory.compact = _compact
  _rims[key] = factory.tire(w.spec,true,_mat)
 return _rims[key]

func _pose(i:int,v:Dictionary):
 var w:Dictionary = v.wheels[i]
 var last:Dictionary = v.before.wheels[i] if v.selected==i and v.before.has("wheels") else w
 var rim := _wheels[i]
 var origin:Vector3 = v.get("from_hand",Vector3.INF) if i==v.selected else Vector3.INF
 var align := smoothstep(0.,1.,float(v.get("align",1.)))
 var on:bool = w.state!="off"
 var changed:bool = (last.state!="off")!=on
 var mesh = _rim(w if on else last)
 if rim.mesh != mesh: rim.mesh = mesh
 rim.visible = on or changed
 rim.transform = Transform3D.IDENTITY
 if changed:
  # The first part of travel is straight along the studs. Only clear
  # of the disc can the gloved hands tilt and carry the wheel away.
  var t:float = v.progress if not on else 1.-v.progress
  var reach := smoothstep(.08,.59,t)
  var carry := smoothstep(.43,1.,t)
  if on and origin.is_finite():
   # A dragged spare starts in the player's hands, not on the floor.
   reach = smoothstep(.08,1.,t)
   carry = 0.
  rim.position = Vector3(.48*reach+.16*carry,-.031*reach-1.23*carry,.43*carry)
  rim.rotation = Vector3(0.,.39*carry,-.28*carry)
  if on and origin.is_finite():
   rim.global_position = origin.lerp(rim.global_position,align)
  _hands.visible = true
  _hands.global_transform = rim.global_transform
  if not on and origin.is_finite():
   _hands.global_position = origin.lerp(_hands.global_position,align)
  else:
   _hands.translate(Vector3(.31,-.75,0)*(1.-smoothstep(0.,.135,t)))
 var secure:bool = w.state in ["on","tight"]
 var work:bool = secure!=(last.state in ["on","tight"])
 var time:float = v.progress if not secure else 1.-v.progress
 if work:
  _drive(i,time,origin.is_finite() and v.progress<.5)
  if origin.is_finite():
   _gun.global_position = origin.lerp(_gun.global_position,align)
 for j in 5:
  var lug:Node3D = _nuts[i][j]
  var stage := time*5.-Axle.TORQUE.find(j)
  var travel := smoothstep(.19,.71,stage) if work else 0.
  lug.visible = (secure if not work else stage<.75)
  lug.position = Axle.stud(j)+Vector3.RIGHT*(.139+.059*travel)
  lug.rotation.x = travel*TAU*1.25

func _drive(i:int,t:float,held:bool):
 var step := t*5.
 var j := mini(4,floori(step))
 var phase := step-j
 var pos := Axle.stud(Axle.TORQUE[j])
 var slide := smoothstep(.74,1.,phase)
 if j<4:
  pos = pos.lerp(Axle.stud(Axle.TORQUE[j+1]),slide)
 var approach := 1.-smoothstep(0.,.19,phase)
 var pull := smoothstep(.49,.83,phase)
 var away := 0. if held else 1.-smoothstep(0.,.045,minf(1.-t,t))
 pos.x += .159+.114*(approach+pull)+.19*away
 pos.y -= .59*away
 pos.z += .32*away
 _gun.visible = true
 _gun.global_transform = _hubs[i].global_transform * Transform3D(
  Basis(Vector3.RIGHT,.24+.046*sin(t*TAU*22.)+.11*slide),pos)

func _drag(v:Dictionary):
 var basis := _hubs[v.selected].global_basis
 if v.tool in ["loosen","tighten"]:
  _gun.visible = true
  _gun.global_transform = Transform3D(basis,v.drag)
 else:
  _hands.visible = true
  _hands.global_transform = Transform3D(basis,v.drag)
  if v.tool.begins_with("fit:"):
   _spare.visible = true
   _spare.mesh = _rims[v.tool.right(1)]
   _spare.global_transform = _hands.global_transform

func _lighting(parent:Node3D,quality:int,night:bool):
 var world := WorldEnvironment.new()
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("203446" if night else "b9e2e9")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("ffdaca" if night else "dae8ff")
 env.ambient_light_energy = .43 if night else .54
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 world.environment = env
 parent.add_child(world)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48.,-47.,0.)
 sun.light_energy = .77 if night else .82
 sun.light_color = Color("ffca91" if night else "fff0d6")
 sun.shadow_enabled = quality>0
 sun.shadow_bias = .038
 sun.shadow_normal_bias = .78
 sun.shadow_opacity = .61
 sun.directional_shadow_max_distance = 14.
 sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 parent.add_child(sun)
 var rim := DirectionalLight3D.new()
 rim.rotation_degrees = Vector3(-19.,139.,0.)
 rim.light_color = Color("a8ccff" if night else "f9e3cd")
 rim.light_energy = .42
 rim.light_specular = .28
 parent.add_child(rim)
