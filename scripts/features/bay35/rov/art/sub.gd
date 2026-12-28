extends RefCounted

const Foundry = preload("foundry.gd")
const Light = preload("light.gd")
const AMBER = "ffb31d"
const ORANGE = "ff6918"
const IVORY = "fff6ce"
const STEEL = "8cafbd"
const BLACK = "132b41"
const NAVY = "234358"
const LED = "8ffffa00"
const GLASS = "176e88"
const AXLE = Vector3(.353,-.15,-.274)
const REST = Vector3(0,-.205,-.664)
# Height and half-aperture measured on the *mesh* in sample-local metres.
# Each jaw has a rubber pad 18 mm thick either side of its centre line.
const GRIPS = {
 "case":Vector2(.23,.09), "camera":Vector2(.197,.105),
 "radio":Vector2(.23,.087), "lamp":Vector2(.28,.103),
 "compass":Vector2(.29,.048), "bottle":Vector2(.203,.057)
}
const FINGER = .215
const PAD = .018
var root: Node3D
var brush
var wheels := []
var shoulder: MeshInstance3D
var joints := []
var fingers := []
var wrist: Node3D
var samples := {}
var frame: Node3D
var spin := Vector2.ZERO
var effect: ShaderMaterial

func build(scene: Node3D, material: ShaderMaterial, quality: int, targets: Array):
 brush = Foundry.new(material,quality)
 root = Node3D.new()
 root.name = "Skipper"
 scene.add_child(root)
 effect = Light.create(Light.GLOW)
 for side in [-1,1]: _rotor(side)
 _hull()
 _arm()
 for t in targets:
  _sample(t.id)
  var item = brush.bake(scene,t.id)
  item.position = t.pos
  samples[t.id] = item

func _rotor(side: int):
 var center = Vector3(side*.366,-.012,.35)
 brush.link(center-Vector3.BACK*.137,center+Vector3.BACK*.114,.181,NAVY)
 brush.link(center-Vector3.BACK*.112,center+Vector3.BACK*.056,.185,AMBER)
 brush.link(center+Vector3.BACK*.106,center+Vector3.BACK*.126,.155,BLACK)
 brush.ring(center+Vector3.BACK*.16,Vector3.BACK,.193,.079,IVORY)
 brush.ring(center+Vector3.BACK*.194,Vector3.BACK,.177,.031,AMBER)
 for i in 6:
  var arm = Vector3.UP.rotated(Vector3.BACK,i*TAU/6.)
  brush.link(center+arm*.15+Vector3.BACK*.196,center+arm*.037+Vector3.BACK*.214,.007,NAVY)
 brush.link(center+Vector3.BACK*.185,center+Vector3.BACK*.227,.045,STEEL)
 brush.ball(center+Vector3.BACK*.229,Vector3.ONE*.023,LED)
 brush.bake(root,"Shroud")
 for i in 4:
  var a = i*TAU/4.
  brush.ball(Vector3.UP.rotated(Vector3.BACK,a)*.082,Vector3(.032,.074,.014),STEEL,Basis(Vector3.BACK,a-.32))
 var rotor = brush.bake(root,"Screw")
 rotor.position = center+Vector3.BACK*.159
 wheels.append(rotor)

func _hull():
 # Egg-shaped ceramic pressure shell, forward lens and chrome cable rails.
 # Keep the pressure vessel under the cargo tray (floor y=.2265).
 brush.ball(Vector3(0,.021,-.07),Vector3(.348,.206,.46),AMBER)
 brush.ball(Vector3(0,-.06,-.04),Vector3(.35,.194,.44),NAVY)
 brush.link(Vector3(0,.052,-.394),Vector3(0,.052,-.503),.196,BLACK)
 var lens = Vector3(0,.052,-.506)
 brush.ring(lens,Vector3.FORWARD,.186,.048,IVORY)
 brush.ball(lens,Vector3(.147,.147,.072),GLASS)
 brush.ball(lens+Vector3.FORWARD*.03,Vector3(.123,.123,.052),BLACK)
 brush.ball(lens+Vector3(-.04,.05,-.079),Vector3(.035,.024,.009),"c1efff00")
 brush.ball(lens+Vector3(.035,-.04,-.078),Vector3.ONE*.013,LED)
 brush.block(Vector3(0,.035,.35),Vector3(.45,.265,.188),NAVY)
 for j in 5:
  brush.block(Vector3(0,-.058+.036*j,.45),Vector3(.242,.015,.017),BLACK)
 for side in [-1,1]:
  var x = side*.36
  brush.link(Vector3(x,.237,-.34),Vector3(x,.237,.296),.083,IVORY)
  brush.link(Vector3(x,.237,-.18),Vector3(x,.237,.184),.089,ORANGE)
  brush.link(Vector3(x,.237,-.145),Vector3(x,.237,-.116),.09,IVORY)
  brush.ball(Vector3(x,.237,.296),Vector3.ONE*.082,IVORY)
  brush.link(Vector3(x,.237,-.365),Vector3(x,.237,-.285),.09,BLACK)
  brush.ball(Vector3(x,.237,-.365),Vector3(.072,.072,.036),"fffddb00")
  brush.link(Vector3(x,.24,-.232),Vector3(x,-.293,-.214),.022,STEEL)
  brush.link(Vector3(x,.24,.218),Vector3(x,-.292,.218),.022,STEEL)
  brush.link(Vector3(x,-.294,-.355),Vector3(x,-.294,.394),.029,AMBER)
  brush.link(Vector3(x,-.29,-.341),Vector3(x,-.222,-.41),.03,AMBER)
  brush.link(Vector3(x,-.21,-.286),Vector3(0,-.128,-.286),.023,NAVY)
  brush.link(Vector3(x,-.21,.276),Vector3(0,-.128,.276),.023,NAVY)
  brush.link(Vector3(x,.118,-.04),Vector3(x,-.074,-.04),.104,BLACK)
  brush.ring(Vector3(x,.129,-.04),Vector3.UP,.111,.028,STEEL)
  brush.ball(Vector3(x,.228,.366),Vector3(.044,.035,.022),"ff654000" if side < 0 else "3dffad00")
  var cone = CylinderMesh.new()
  cone.top_radius = .67
  cone.bottom_radius = .04
  cone.height = 1.
  cone.radial_segments = 12
  cone.rings = 0
  var beam = MeshInstance3D.new()
  beam.mesh = cone
  beam.material_override = effect
  beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var aim = Vector3(-side*.025,-.29,-1.).normalized()
  beam.transform = Transform3D(Basis(Quaternion(Vector3.UP,aim)).scaled_local(Vector3(1,2.86,1)),Vector3(x,.237,-.384)+aim*1.43)
  root.add_child(beam)
 # Sample rack with perforated sides, illuminated studs and a handle.
 brush.block(Vector3(0,.202,.254),Vector3(.556,.049,.391),BLACK)
 for y in [.237,.293,.349]:
  for side in [-1,1]:
   brush.block(Vector3(0,y,.254+side*.19),Vector3(.555,.017,.023),AMBER)
   brush.block(Vector3(side*.268,y,.254),Vector3(.022,.02,.38),AMBER)
 for x in [-.27,-.18,-.09,0.,.09,.18,.27]:
  brush.block(Vector3(x,.289,.446),Vector3(.014,.135,.017),STEEL)
 for x in [-.27,.27]:
  brush.link(Vector3(x,.192,.066),Vector3(x,.351,.066),.018,NAVY)
  brush.ball(Vector3(x,.351,.066),Vector3.ONE*.024,LED)
 brush.link(Vector3(-.15,.166,-.12),Vector3(-.15,.374,-.12),.02,NAVY)
 brush.ball(Vector3(-.15,.376,-.12),Vector3(.044,.03,.044),"ff542b00")
 brush.bake(root,"PressureHull")

func _arm():
 brush.link(Vector3.ZERO,Vector3.UP,.053,NAVY)
 brush.link(Vector3.UP*.14,Vector3.UP*.82,.056,STEEL)
 shoulder = brush.bake(root,"Boom")
 brush.ball(AXLE,Vector3.ONE*.076,AMBER)
 brush.bake(root,"Bearing")
 for k in 3:
  var radius = .067-.014*k
  brush.link(Vector3.ZERO,Vector3.UP,radius,[BLACK,AMBER,STEEL][k])
  brush.link(Vector3.UP*.82,Vector3.UP,radius+.009,[STEEL,BLACK,ORANGE][k])
  joints.append(brush.bake(root,"Piston"))
 wrist = Node3D.new()
 root.add_child(wrist)
 brush.ball(Vector3.ZERO,Vector3.ONE*.078,NAVY)
 brush.link(Vector3.LEFT*.13,Vector3.RIGHT*.13,.039,AMBER)
 brush.bake(wrist,"Wrist")
 for side in [-1,1]:
  brush.link(Vector3.ZERO,Vector3(side*.038,0,-.137),.034,AMBER)
  brush.link(Vector3(side*.038,0,-.137),Vector3(0,0,-.204),.029,ORANGE)
  brush.ball(Vector3.ZERO,Vector3.ONE*.046,STEEL)
  brush.block(Vector3(0,0,-FINGER),Vector3(PAD*2.,.052,.066),BLACK)
  brush.block(Vector3(side*PAD,0,-FINGER),Vector3(.007,.031,.051),LED)
  var jaw = brush.bake(wrist,"Jaw")
  jaw.position.x = .109*side
  fingers.append(jaw)

func _sample(id: String):
 match id:
  "case":
   brush.block(Vector3.ZERO,Vector3(.53,.364,.364),ORANGE)
   brush.block(Vector3(0,.085,0),Vector3(.54,.019,.374),BLACK)
   for x in [-.182,.182]:
    brush.block(Vector3(x,0,0),Vector3(.044,.37,.375),AMBER)
    brush.block(Vector3(x,.074,.193),Vector3(.054,.08,.026),BLACK)
   brush.block(Vector3(0,-.018,.192),Vector3(.074,.18,.019),IVORY)
   brush.block(Vector3(0,-.018,.192),Vector3(.18,.074,.019),IVORY)
   brush.ring(Vector3(0,.174,0),Vector3.BACK,.106,.052,BLACK)
  "camera":
   brush.block(Vector3.ZERO,Vector3(.48,.295,.237),BLACK)
   brush.block(Vector3(0,.132,0),Vector3(.49,.077,.25),IVORY)
   brush.block(Vector3(0,.194,0),Vector3(.21,.073,.172),STEEL)
   brush.link(Vector3.ZERO,Vector3.BACK*.218,.135,NAVY)
   brush.ring(Vector3.BACK*.218,Vector3.BACK,.149,.036,IVORY)
   brush.ball(Vector3.BACK*.221,Vector3(.109,.109,.035),GLASS)
   brush.ball(Vector3(-.174,.18,0),Vector3(.036,.022,.036),ORANGE)
  "radio":
   brush.block(Vector3.ZERO,Vector3(.41,.358,.216),AMBER)
   brush.block(Vector3(0,.093,.115),Vector3(.305,.082,.018),BLACK)
   brush.block(Vector3(0,.093,.129),Vector3(.27,.034,.013),LED)
   for i in 4:
    brush.block(Vector3(-.05,-.118+.037*i,.117),Vector3(.184,.018,.021),NAVY)
   brush.link(Vector3(.132,0,.09),Vector3(.132,0,.138),.048,BLACK)
   for side in [-1,1]:
    brush.link(Vector3(.071*side,.168,0),Vector3(.071*side,.247,0),.016,NAVY)
   brush.link(Vector3(-.071,.247,0),Vector3(.071,.247,0),.016,NAVY)
   brush.link(Vector3(-.138,.149,0),Vector3(-.21,.403,0),.016,STEEL)
  "lamp":
   brush.link(Vector3.DOWN*.18,Vector3.UP*.159,.138,"fff2a600")
   for sign_y in [-1,1]:
    brush.link(Vector3.UP*.132*sign_y,Vector3.UP*.211*sign_y,.185,"ed4032")
    brush.link(Vector3(.141*sign_y,-.172,0),Vector3(.141*sign_y,.172,0),.022,NAVY)
   brush.ring(Vector3(0,.22,0),Vector3.BACK,.119,.032,BLACK)
  "compass":
   brush.link(Vector3.FORWARD*.063,Vector3.BACK*.042,.227,AMBER)
   brush.link(Vector3.BACK*.042,Vector3.BACK*.051,.191,IVORY)
   brush.ring(Vector3.BACK*.058,Vector3.BACK,.238,.071,AMBER)
   brush.ring(Vector3.UP*.256,Vector3.BACK,.059,.021,AMBER)
   for side in [-1,1]:
    brush.link(Vector3.BACK*.071,Vector3(.06*side,.126*side,.071),.039,ORANGE if side==1 else BLACK,"twig")
  "bottle":
   brush.link(Vector3.DOWN*.201,Vector3.UP*.076,.123,"1eb574")
   brush.ball(Vector3.UP*.076,Vector3(.123,.096,.123),"28cc86")
   brush.link(Vector3.UP*.09,Vector3.UP*.23,.057,"1b9b68")
   brush.link(Vector3.UP*.23,Vector3.UP*.29,.055,"d29c62")
   brush.link(Vector3.DOWN*.109,Vector3.UP*.029,.126,IVORY)

func _pose_arm(tip: Vector3, grip: Vector2, face: Basis, size: float, a: float):
 var swing = smoothstep(.545,.68,a)*(1.-smoothstep(.89,.965,a))
 var pivot = Vector3(.178,-.18,-.397).lerp(Vector3(.612,.48,-.23),swing)
 var boom = Basis(Quaternion(Vector3.UP,AXLE.direction_to(pivot)))
 shoulder.transform = Transform3D(boom.scaled_local(Vector3(1,AXLE.distance_to(pivot),1)),AXLE)
 # The wrist pitches independently of the piston. Keep the jaws
 # parallel to the handle while the arm swings over the sample rack.
 var deployed = smoothstep(.02,.32,a) * (1.-smoothstep(.89,.99,a))
 var close = smoothstep(.34,.45,a)*(1.-smoothstep(.86,.89,a))
 var home = Basis(Quaternion(Vector3.FORWARD,pivot.direction_to(tip)))
 var orientation = home.slerp(face*Basis(Vector3.RIGHT,-.315),deployed)
 var mount = tip + orientation.z*lerpf(.152,FINGER*size,deployed)
 var axis = pivot.direction_to(mount)
 var turn = Basis(Quaternion(Vector3.UP,axis))
 for i in 3:
  var p = pivot.lerp(mount,i/3.)
  joints[i].transform = Transform3D(turn.scaled_local(Vector3(1,pivot.distance_to(mount)*.365,1)),p)
 wrist.transform = Transform3D(orientation.scaled_local(Vector3.ONE*size),mount)
 var half_gap = lerpf(.109,grip.y+PAD,deployed)
 fingers[0].position.x = -half_gap
 fingers[1].position.x = half_gap
 fingers[0].rotation.y = lerpf(.46,0.,close)
 fingers[1].rotation.y = -fingers[0].rotation.y

func _transfer(grip: Vector3, rack: Vector3, phase: float) -> Vector3:
 # Swing around the right sponson, then down into the basket.
 var elbow = Vector3(.79,.06,-.62)
 var top = Vector3(.54,.56,.181)
 if phase < .62: return grip.lerp(elbow,smoothstep(.45,.62,phase))
 if phase < .753: return elbow.lerp(top,smoothstep(.62,.753,phase))
 return top.lerp(rack,smoothstep(.753,.86,phase))

func sync(s: Dictionary, dt: float):
 root.position = s.pos
 root.rotation.y = -s.yaw
 var drive: Vector3 = root.basis.inverse()*(s.vel-s.current)
 for i in 2:
  var side = -1. if i == 0 else 1.
  spin[i] += dt*side*(-drive.z-side*s.spin*.56-drive.x*.18)*28.
  wheels[i].rotation.z = spin[i]
 var a: float = s.arm
 var id: String = s.caught if not s.caught.is_empty() else s.get("focus","")
 var grip: Vector2 = GRIPS.get(id,GRIPS.case)
 var tip = REST
 var size = 1.
 var face = root.basis.inverse()
 for t in s.targets:
  var obj = samples[t.id]
  var index = s.cargo.find(t.id)
  obj.position = t.pos
  obj.basis = Basis.IDENTITY
  if index < 0:
   if t.id == id and a > 0.:
    var contact = root.to_local(obj.to_global(Vector3.UP*grip.x))
    tip = REST.lerp(contact,smoothstep(.02,.35,a))
    tip = tip.lerp(REST,smoothstep(.54,.94,a))
   continue
  var local = Vector3((index-1)*.171,.313,.258)
  var rack_scale = .302
  var rotation = Basis.IDENTITY
  if s.caught == t.id and a >= .45 and a <= .99:
   local = _transfer(root.to_local(t.pos),local,a)
   var transfer = smoothstep(.465,.75,a)
   rack_scale = lerpf(1.,rack_scale,transfer)
   rotation = face.slerp(Basis.IDENTITY,transfer)
   face = rotation
   size = lerpf(rack_scale,1.,smoothstep(.89,.99,a))
   tip = local + Vector3.UP*(grip.x*rack_scale)
   tip = tip.lerp(Vector3(.67,.03,-.54),smoothstep(.89,.946,a))
   tip = tip.lerp(REST,smoothstep(.946,.99,a))
  obj.transform = root.transform*Transform3D(rotation.scaled_local(Vector3.ONE*rack_scale),local)
 _pose_arm(tip,grip,face,size,a)
