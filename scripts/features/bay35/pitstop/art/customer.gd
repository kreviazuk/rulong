extends "res://scripts/features/bay35/pitstop/art/forge.gd"

# The visitor waits clear of the lift, points out the complaint, and
# reacts to the roller report. Model forward is +Z.
const FACE = "ffc18e"
const BRUSH = "5b3030"
const CURL = "753e32"
const JACKET = "e06448"
const DENIM = "34516a"
const THREAD = "ffdf9a"
const PLACE := Vector3(1.48,0,-2.02)
var actor:Node3D
var head:Node3D
var wave:Node3D
var eyes:Node3D
var smile:Node3D
var elapsed := 0.
var phase := ""

func build(parent:Node3D,mat:Material):
 actor = node(parent,"Customer",PLACE)
 actor.rotation.y = -1.547
 var ground := PlaneMesh.new()
 ground.size = Vector2(1.02,.82)
 var shade := StandardMaterial3D.new()
 shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 var gradient := GradientTexture2D.new()
 gradient.width = 32
 gradient.height = 32
 gradient.fill = GradientTexture2D.FILL_RADIAL
 gradient.fill_from = Vector2(.5,.5)
 gradient.fill_to = Vector2(1.,.5)
 gradient.gradient = Gradient.new()
 gradient.gradient.colors = PackedColorArray([Color("151c27ae"),Color("141e2800")])
 shade.albedo_texture = gradient
 ground.material = shade
 pack(actor,"Footfall",ground,Vector3(0,.012,0),false)
 _outfit()
 pack(actor,"RaglanAndJeans",finish(mat))
 _hand()
 wave = pack(actor,"Gesture",finish(mat),Vector3(-.218,.94,0))
 _portrait()
 head = pack(actor,"CapAndCurls",finish(mat),Vector3(0,1.295,.009))
 for s in BOTH:
  ball(Vector3(.126*s,0,.305),Vector3(.044,.064,.03),"362333")
  ball(Vector3(.127*s,-.024,.322),Vector3(.028,.029,.014),"96593f")
  ball(Vector3(.126*s-.009,.022,.333),Vector3.ONE*.0165,ICE,Vector3.ZERO,LAMP)
  ball(Vector3(.126*s+.012,-.027,.336),Vector3.ONE*.007,ICE)
 eyes = pack(head,"Eyes",finish(mat),Vector3(0,-.032,0))
 for s in BOTH:
  rod(Vector3(0,0,.332),Vector3(s*.043,.013,.332),.008,BRUSH)
 smile = pack(head,"Smile",finish(mat),Vector3(0,-.125,0))

func _outfit():
 for s in BOTH:
  var p := Vector3(s*.116,0,.017)
  soft(p+Vector3(0,.067,.036),Vector3(.182,.124,.266),.057,INK)
  soft(p+Vector3(0,.047,.043),Vector3(.189,.058,.261),.025,MILK)
  for j in 2:
   box(p+Vector3(0,.128,.076+j*.03),Vector3(.091,.009,.014),THREAD)
  rod(p+Vector3(0,.094,0),p+Vector3(-.023*s,.571,-.027),.092,DENIM)
  cylinder(p+Y*.171,.1,.066,"54829a")
 soft(Vector3(0,.537,0),Vector3(.403,.196,.316),.09,DENIM)
 ball(Vector3(0,.779,0),Vector3(.266,.313,.194),JACKET,Vector3.ZERO,MATTE,20)
 soft(Vector3(0,.571,0),Vector3(.437,.099,.331),.048,"ad4338")
 box(Vector3(0,.817,.187),Vector3(.026,.328,.017),THREAD)
 cylinder(Vector3(0,1.016,0),.132,.187,FACE)
 ball(Vector3(0,1.001,0),Vector3(.241,.113,.198),GOLD)
 ball(Vector3(.079,.949,.129),Vector3(.089,.139,.062),GOLD,Vector3(0,0,.36))
 rod(Vector3(.228,.928,0),Vector3(.31,.713,.068),.088,JACKET)
 ball(Vector3(.31,.713,.068),Vector3.ONE*.088,JACKET)
 rod(Vector3(.31,.713,.068),Vector3(.208,.709,.199),.079,JACKET)
 rod(Vector3(.219,.712,.193),Vector3(.174,.718,.219),.079,THREAD)
 soft(Vector3(.128,.704,.227),Vector3(.264,.354,.039),.019,WOOD,Vector3(.04,0,-.22))
 box(Vector3(.129,.727,.249),Vector3(.212,.218,.009),MILK,Vector3(.04,0,-.22))
 for j in 3:
  box(Vector3(.124+j*.009,.698+j*.039,.257),Vector3(.128,.01,.004),NAVY,Vector3(.04,0,-.22))
 ball(Vector3(.205,.683,.254),Vector3(.071,.069,.064),FACE)

const WOOD = "83523c"
func _hand():
 ball(Vector3.ZERO,Vector3.ONE*.096,JACKET)
 rod(Vector3.ZERO,Vector3(-.185,-.082,.065),.083,JACKET)
 ball(Vector3(-.185,-.082,.065),Vector3.ONE*.083,JACKET)
 rod(Vector3(-.185,-.082,.065),Vector3(-.324,-.004,.168),.076,JACKET)
 rod(Vector3(-.281,-.028,.131),Vector3(-.324,-.004,.168),.078,THREAD)
 ball(Vector3(-.362,.024,.199),Vector3(.084,.075,.073),FACE)
 ball(Vector3(-.329,.078,.221),Vector3(.038,.062,.031),FACE,Vector3(0,0,.25))

func _portrait():
 ball(Vector3(0,.016,-.046),Vector3(.382,.389,.371),BRUSH,Vector3.ZERO,MATTE,22)
 ball(Vector3(0,-.038,.025),Vector3(.344,.315,.316),FACE,Vector3.ZERO,MATTE,24)
 for s in BOTH:
  ball(Vector3(.329*s,-.058,.04),Vector3(.064,.084,.062),FACE)
  ball(Vector3(.199*s,-.107,.272),Vector3(.057,.026,.012),"f39578",Vector3(0,.55*s,0))
  ball(Vector3(.128*s,.055,.3),Vector3(.059,.015,.012),BRUSH,Vector3(0,.39*s,.091*s))
  for j in 4:
   var b = Basis(Y,s*(1.06+j*.47))
   ball(b*Vector3(0,.02+.012*j,.331),Vector3(.091,.156,.079),CURL if j%2 else BRUSH,b)
 ball(Vector3(0,-.079,.339),Vector3(.024,.019,.019),"ef9972")
 for j in 7:
  var b := Basis(Y,-.922+j*.289)
  ball(b*Vector3(0,.162+.013*sin(j),.292),Vector3(.097,.135,.091),CURL if j%2==0 else BRUSH,b*Basis(Z,-.51))
  ball(b*Vector3(0,.195,.384),Vector3(.017,.041,.009),"aa6443",b*Basis(Z,-.42))
 # A canvas cap with seams and an enamel pin on its crown.
 ball(Vector3(0,.262,-.057),Vector3(.412,.203,.389),DENIM,Vector3.ZERO,MATTE,24)
 ball(Vector3(0,.205,.221),Vector3(.398,.041,.257),GOLD,Vector3(.069,0,0),MATTE,20)
 ball(Vector3(0,.466,-.056),Vector3(.051,.024,.046),GOLD)
 ball(Vector3(0,.327,.313),Vector3(.073,.061,.022),MILK,Vector3(-.32,0,0))
 for s in BOTH:
  box(Vector3(.015*s,.326,.336),Vector3(.016,.062,.011),TEAL,Vector3(-.32,0,-.41*s))

func pose(v:Dictionary,dt:float):
 if phase!=v.phase:
  phase = v.phase
  elapsed = 0.
 elapsed += dt
 # This bay is outside the working area. Cut it away only if the
 # camera orbits behind it, keeping every front wheel accessible.
 actor.visible = sin(v.yaw)*PLACE.x+cos(v.yaw)*PLACE.z<.57
 var report := phase=="result"
 var pleased:bool = report and v.get("passed",false)
 var talking := phase=="intake" or (phase=="inspect" and elapsed<2.6)
 var nod := sin(elapsed*9.)*exp(-elapsed*1.61) if report else 0.
 var breathe := sin(elapsed*2.43)
 head.rotation.x = .071+.037*breathe+(.31*nod if pleased else 0.)
 head.rotation.y = -.33+(.32*nod if report and not pleased else .051*breathe)
 head.position.y = 1.304+.009*breathe
 eyes.scale.y = .11 if fmod(elapsed,3.4)>3.274 else 1.
 smile.rotation.z = PI if report and not pleased else 0.
 smile.scale.y = 1.23+.61*sin(elapsed*13.) if talking else 1.
 wave.rotation.z = (-1.096+.23*sin(elapsed*7.) if pleased else
  -.48+.19*sin(elapsed*4.) if talking else .68+.029*breathe)
