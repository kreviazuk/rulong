extends RefCounted

const Puppet = preload("puppet.gd")
const Motion = preload("res://scripts/features/coast_motion.gd")
const LEFT = Motion.L_ARM
const RIGHT = Motion.R_ARM
const MODELS = {
 "chat":["cup"], "walk":["bag"], "rain":["umbrella"],
 "sketch":["easel","apron","palette","brush","beret"],
 "chess":["board","stool","rook_light","stool","rook_dark","spectacles"]
}

var props = []
var puppets = []
var meshes = {}
var kind = ""

func _mesh(key):
 if not meshes.has(key):
  var model = load("res://assets/coast/bay32/street/"+key+".glb").instantiate()
  var source = model if model is MeshInstance3D else model.find_children("*","MeshInstance3D",true,false)[0]
  meshes[key] = source.mesh
  model.free()
 return meshes[key]

func setup(root, f, event, actors):
 release()
 kind = event.kind
 for i in actors.size():puppets.append(Puppet.new(actors[i],i))
 for key in MODELS[kind]:
  var item = MeshInstance3D.new()
  item.name = key
  item.mesh = _mesh(key)
  item.material_override = f.stage.mat(8)
  item.layers = 4
  if f.stage.quality < 2:item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(item,true)
  props.append(item)
 update(f,event,actors,0.)

func release():
 for puppet in puppets:puppet.reset()
 puppets.clear()
 for prop in props:
  if is_instance_valid(prop):prop.free()
 props.clear()
 kind = ""

func _mount(item, body, at, rotation = Basis.IDENTITY, size = 1.):
 item.transform = Transform3D(body.basis*rotation*maxf(.001,size),at)

func _window(t,a,b,c,d):
 return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _coffee(person, event, i):
 var t = person.time
 var turn = .5+.5*sin(event.live*1.78+i*PI)
 var lift = smoothstep(.15,.95,turn)*event.blend
 var nod = .11*sin(t*5.7)*(1.-turn)
 person.glance(.08*sin(t*1.23),nod-.05,.044*cos(t*2.1),event.blend)
 # Raise the cup to the lip between sentences, then lower it to chest height.
 if i == 0:
  var sip = _window(event.live,3.6,4.5,5.1,6.1)*event.blend
  var hand = Vector3(-.262,.805+.011*cos(t*3.),-.236).lerp(Vector3(-.102,1.066,-.305),sip)
  person.reach(LEFT,hand)
  person.glance(.18,-.15,.04,sip)
  _mount(props[0],person.actor.body,person.hand(LEFT),Basis(Vector3.RIGHT,.26*sip))
 person.reach(RIGHT,Vector3(.32+.06*sin(t*3.1),.939+.092*sin(t*5.2),-.221),lift)

func _together(person, event, i):
 var tell = smoothstep(-.20,.93,sin(event.live*1.69+i*PI))
 person.glance(-person.side*(.32+.48*tell),.044*sin(person.time*4.),-.035*person.side,event.blend)
 if i == 0:
  var sway = cos(TAU*person.actor.phase)*person.travel
  person.reach(LEFT,Vector3(-.345,.633,-.103*sway))
  _mount(props[0],person.actor.body,person.hand(LEFT),Basis(Vector3.RIGHT,-.19*sway))
 else:
  person.reach(RIGHT,Vector3(.30,.911,-.27+.04*sin(person.time*4.)),tell*.9*event.blend)

func _rain(person, event):
 var t = person.time
 var look = .34*sin(t*1.45)
 person.glance(look,.086+.095*sin(t*1.88),-.067,event.blend)
 person.reach(RIGHT,Vector3(.350,.887+.021*cos(t*2.1)+person.actor.bob,-.284))
 var wind = Basis(Vector3.RIGHT,.032*sin(t*1.73))*Basis(Vector3.BACK,.027*cos(t*2.1))
 _mount(props[0],person.actor.body,person.hand(RIGHT),wind)

func _paint(person, event):
 var t = event.live
 var weight = event.blend
 var body = person.actor.body
 var peek = smoothstep(.68,.96,sin(t*1.87))
 person.glance(.28*peek-.15,-.42+.48*peek+.06*sin(4.7*t),-.044*cos(2.51*t),weight)
 _mount(props[0],body,body.position,Basis.IDENTITY,smoothstep(0.,.42,weight))
 props[1].transform = body.transform * person.bone_pose(Motion.ROOT)
 person.reach(LEFT,Vector3(-.266,.801+.028*sin(t*2.17),-.208),weight)
 _mount(props[2],body,person.hand(LEFT),Basis(Vector3.RIGHT,.08))
 # Sweep the brush over the sail, then pause and look at the sea beyond it.
 var tip = Vector3(.157+.062*sin(t*4.19),.957+.066*sin(t*3.12),-.520)
 var aim = Vector3(-.234+.096*cos(t*2.8),.224,-1.).normalized()
 person.reach(RIGHT,tip-.2315*aim,weight)
 _mount(props[3],body,person.hand(RIGHT),Basis(Quaternion(Vector3.FORWARD,aim)))

func _chess(f, person, event, i):
 var body = person.actor.body
 var sign_side = person.side
 var table = props[0]
 var stool = props[1+i*2]
 var rook = props[2+i*2]
 var weight = event.blend
 var unfold = smoothstep(0.,.42,weight)
 table.position = Vector3(event.center.x,f.stage.ground_height(event.center),event.center.y)
 table.scale = Vector3.ONE*maxf(.001,unfold)
 _mount(stool,body,body.position,Basis.IDENTITY,unfold)
 # Use opposite home ranks. Each hand grasps a rook's crown, carries it
 # one file and lets go before the partner begins thinking.
 var turn = event.live - 1.2 - i*3.42
 var t = fposmod(turn,6.84)
 var pick = _window(t,.05,1.03,2.03,2.95)*weight
 var progress = smoothstep(1.18,1.86,t)
 if posmod(floori(turn/6.84),2):progress = 1.-progress
 var lift = .047*_window(t,1.03,1.27,1.75,2.03)
 rook.position = table.transform * Vector3(-.343*sign_side,.56+lift,lerpf(.245,.147,progress)*sign_side)
 rook.scale = table.scale
 var lean = (-.099-.438*pick+.018*cos(person.time*2.21)*(1.-pick))*weight
 if weight <= .0:return
 person.sit(f,weight,lean)
 person.glance(.101*sin(person.time*2.64),-.29*weight-.18*pick-lean,-.03*sign_side,weight)
 person.reach(LEFT,Vector3(-.247,.543,-.222),weight)
 var target = body.transform.affine_inverse() * (rook.position + Vector3.UP*.134)
 person.reach(RIGHT,Vector3(.243,.549,-.21).lerp(target,pick),weight)

func update(f,event,_actors,dt):
 for prop in props:prop.visible = puppets[0].actor.body.visible
 for i in puppets.size():
  var person = puppets[i]
  person.step(f,event,i,dt)
  var arm = LEFT
  match kind:
   "chat":
    _coffee(person,event,i)
    arm = RIGHT if i == 0 else LEFT
   "walk":
    _together(person,event,i)
    arm = RIGHT if i == 0 else LEFT
   "rain":_rain(person,event)
   "sketch":
    _paint(person,event)
    arm = -1 # Both hands are occupied. Answer with a nod.
   "chess":_chess(f,person,event,i)
  person.greet(f,arm)
  if i == 0 and kind in ["sketch","chess"]:
   props[-1].transform = person.actor.body.transform * person.bone_pose(Motion.HEAD)

# Read back actual posed bones and mesh contact points for the trial.
func contacts():
 var result = {}
 for i in puppets.size():
  var p = puppets[i]
  var body = p.actor.body
  if p.travel <= .001:
   for foot in [Motion.L_LEG+2,Motion.R_LEG+2]:
    var sole = p.bone_pose(foot)*Vector3(0.,-.119,0.)
    result.foot = maxf(result.get("foot",0.),absf(sole.y*body.scale.y))
  if kind == "chess":
   var seat = props[1+i*2].transform*(Vector3.UP*Puppet.SEAT)
   var hem = body.transform * (p.bone_pose(Motion.ROOT)*(Vector3.UP*Puppet.HEM))
   result.seat = maxf(result.get("seat",0.),absf(hem.y-seat.y))
  elif i == 0:
   var hand = RIGHT if kind in ["rain","sketch"] else LEFT
   result.grip = p.hand(hand).distance_to(props[3 if kind == "sketch" else 0].position)
   if kind == "sketch":
    var tip = props[3].transform * (Vector3.FORWARD*.2315)
    result.tip = absf((props[0].transform.affine_inverse()*tip).z+.520)*body.scale.y
 return result
