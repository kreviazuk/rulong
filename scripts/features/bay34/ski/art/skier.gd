extends RefCounted

const P = preload("enamel.gd")
const BOOT = "204458"
const GOLD = "ffb422"
const COAT = "ef5534"
const HAIR = "35283b"
const TURQ = "0da09a"
var body := Node3D.new()
var top:MeshInstance3D
var head:MeshInstance3D
var scarf:MeshInstance3D
var shadow:MeshInstance3D
var limbs := []
var roll := 0.
var sit := 0.

func build(root:Node3D,p:P):
 root.add_child(body)
 body.name = "FrostpineRider"
 shadow = p.shadow(body,Vector2(1.8,2.6),Vector3(0,.014,0))
 _jacket(p)
 top = p.put(body)
 _cap(p)
 head = p.put(top,Vector3(0,.886,-.028))
 # The scarf pivots just under the helmet.
 p.box(Vector3(.098,0,.195),Vector3(.138,.054,.43),COAT)
 for i in 2:
  p.box(Vector3(.098,0,.32+i*.055),Vector3(.14,.055,.027),P.CREAM)
 for i in 5:
  p.pin(Vector3(.04+i*.028,0,.4),Vector3(.04+i*.028,0,.46),.009,"ed6c2d")
 scarf = p.put(top,Vector3(0,.494,.179))
 for side in [-1.,1.]:
  _ski(p,side)
  var board := p.put(body)
  var thigh = _sleeve(p,body,.114,"254e69",BOOT)
  var shin = _sleeve(p,body,.101,BOOT,"315770")
  var arm = _sleeve(p,top,.106,GOLD,COAT)
  var cuff = _sleeve(p,top,.087,COAT,P.CREAM)
  var pole = _pole(p,side)
  limbs.append([board,thigh,shin,arm,cuff,pole])

func _jacket(p):
 p.oval(Vector3(0,.047,0),Vector3(.244,.151,.19),BOOT)
 p.oval(Vector3(0,.242,0),Vector3(.267,.293,.211),GOLD,0,true)
 for i in 3:
  p.oval(Vector3(0,.08+.103*i,0),Vector3(.263,.116,.219),"dd452a" if i==0 else COAT)
 p.oval(Vector3(0,.387,0),Vector3(.272,.139,.225),GOLD)
 p.box(Vector3(0,.28,-.223),Vector3(.02,.447,.02),P.CREAM)
 p.oval(Vector3(0,.485,0),Vector3(.273,.105,.26),"c42d26")
 p.oval(Vector3(0,.521,0),Vector3(.286,.11,.277),COAT)
 for side in [-1.,1.]:
  p.oval(Vector3(.167*side,.318,-.003),Vector3(.05,.206,.231),P.PINE,-side*.11)
  p.box(Vector3(.171*side,.355,-.226),Vector3(.077,.057,.021),BOOT)
  p.box(Vector3(.171*side,.35,-.241),Vector3(.048,.019,.01),GOLD)
  p.slat(Vector3(.066*side,.085,-.237),Vector3(.139*side,.206,-.202),.021,.026,"ae2d22")
 # Rucksack, roll top, straps, patch and brass studs.
 p.box(Vector3(0,.233,.229),Vector3(.334,.323,.12),P.PINE)
 p.oval(Vector3(0,.228,.263),Vector3(.2,.206,.104),TURQ,0,true)
 p.pin(Vector3(-.17,.374,.255),Vector3(.17,.374,.255),.068,"57cfb6")
 p.box(Vector3(0,.181,.35),Vector3(.258,.127,.05),P.PINE)
 p.box(Vector3(0,.24,.384),Vector3(.224,.022,.019),GOLD)
 for side in [-1.,1.]:
  p.box(Vector3(side*.137,.312,.317),Vector3(.031,.209,.026),P.PINE)
  p.box(Vector3(side*.137,.285,.334),Vector3(.045,.032,.013),P.SUN)
 p.box(Vector3(0,.149,.38),Vector3(.064,.064,.019),P.CREAM,.785)

func _cap(p):
 var skin := "ffc08c"
 p.oval(Vector3.ZERO,Vector3(.366,.341,.319),skin,0,true)
 p.oval(Vector3(0,.079,.059),Vector3(.398,.345,.347),HAIR,0,true)
 for j in 7:
  var a:float = j*.44-1.32
  p.oval(Vector3(.323*sin(a),-.059,.306*cos(a)),Vector3(.113,.175,.086),HAIR,.1,false,a)
 for side in [-1.,1.]:
  # Fringes and round ear guards.
  p.oval(Vector3(.13*side,.197,-.27),Vector3(.19,.093,.079),HAIR,-.5*side,true)
  p.oval(Vector3(.32*side,.048,-.142),Vector3(.062,.177,.117),HAIR,-.25*side,true)
  p.oval(Vector3(.374*side,.017,.009),Vector3(.05,.142,.134),P.INK)
  p.oval(Vector3(.397*side,.021,.003),Vector3(.048,.103,.096),TURQ)
  p.oval(Vector3(.428*side,.021,.001),Vector3(.022,.076,.069),P.INK)
  var eye := Vector3(.141*side,-.033,-.29)
  p.oval(eye,Vector3(.063,.082,.026),"fff9ed",0,true)
  p.oval(eye+Vector3(0,.002,-.016),Vector3(.049,.069,.023),"1b1628",0,true)
  p.oval(eye+Vector3(0,-.028,-.031),Vector3(.036,.033,.009),"18808b")
  p.oval(eye+Vector3(0,.003,-.035),Vector3(.034,.049,.008),"20162d")
  p.oval(eye+Vector3(.016,.033,-.043),Vector3(.015,.019,.005),"ffffff")
  p.oval(eye+Vector3(-.013,-.025,-.045),Vector3.ONE*.007,P.CREAM)
  p.oval(eye+Vector3(.006*side,.103,.002),Vector3(.055,.014,.014),HAIR,-side*.19)
  p.oval(Vector3(.2*side,-.118,-.24),Vector3(.054,.024,.011),"f58966",0,true,-side*.51)
  p.oval(Vector3(.185*side,-.115,-.261),Vector3.ONE*.008,P.CREAM)
 p.oval(Vector3(0,-.081,-.312),Vector3(.024,.022,.018),"f6a874")
 for i in 4:
  p.pin(_smile(i),_smile(i+1),.006,"882939")
 # Knitted hat with a folded rib, raised goggles and a snow pom.
 p.oval(Vector3(0,.237,.022),Vector3(.413,.309,.396),COAT,0,true)
 p.oval(Vector3(0,.184,.019),Vector3(.434,.143,.41),P.INK,0,true)
 p.oval(Vector3(0,.247,.02),Vector3(.431,.106,.414),GOLD,0,true)
 for j in 24:
  var a := j*TAU/24.
  p.box(Vector3(.421*sin(a),.217,.021+.402*cos(a)),Vector3(.029,.056,.017),P.CREAM,.46,a)
 p.oval(Vector3(0,.382,.021),Vector3(.363,.067,.351),P.CREAM,0,true)
 p.oval(Vector3(0,.584,.047),Vector3(.117,.108,.109),P.CREAM,0,true)
 for j in 12:
  var a := j*TAU/12.
  p.oval(Vector3(.09*cos(a),.598+.043*sin(3*a),.053+.083*sin(a)),Vector3.ONE*.044,"ffeab3")
 for side in [-1.,1.]:
  var center := Vector3(.152*side,.228,-.346)
  var angle:float = -side*.39
  p.oval(center,Vector3(.192,.126,.079),P.INK,0,true,angle)
  p.oval(center+Vector3(0,0,-.024),Vector3(.176,.103,.078),"169aa9",0,true,angle)
  p.oval(center+Vector3(0,-.012,-.051),Vector3(.155,.067,.06),"194875",0,true,angle)
  p.oval(center+Vector3(0,.034,-.09),Vector3(.099,.014,.008),P.ICE,.21,false,angle)

func _smile(i:int) -> Vector3:
 return Vector3((i-2.)*.025,-.171+.0045*(i-2.)*(i-2.),-.281)

func _ski(p,side):
 p.box(Vector3(0,.03,-.071),Vector3(.139,.04,1.58),P.INK)
 p.box(Vector3(0,.052,-.071),Vector3(.136,.016,1.58),P.RED)
 for dir in [-1.,1.]:
  var start := Vector3(0,.035,dir*.77-.071)
  var end := start+Vector3(0,.103,dir*.186)
  p.slat(start,end,.137,.045,COAT)
  p.oval(end,Vector3(.069,.026,.074),GOLD,0,false,0,-dir*.53)
  p.box(Vector3(0,.061,-.071+dir*.597),Vector3(.137,.009,.072),P.CREAM,.0,.16*side)
 p.box(Vector3(0,.086,-.043),Vector3(.148,.073,.438),BOOT)
 p.oval(Vector3(0,.146,-.062),Vector3(.095,.093,.199),P.CREAM)
 p.pin(Vector3(0,.105,0),Vector3(0,.284,0),.107,TURQ)
 for y in [.155,.242]:
  p.pin(Vector3(0,y,0),Vector3(0,y+.027,0),.109,BOOT)
  p.box(Vector3(.085*side,y,-.055),Vector3(.051,.045,.046),P.SUN)

func _sleeve(p,root,r,hex,band):
 p.pin(Vector3.ZERO,Vector3.DOWN,r,hex)
 for y in [0.,-1.]:
  p.oval(Vector3(0,y,0),Vector3(r,.263,r),hex)
 p.pin(Vector3.DOWN*.73,Vector3.DOWN*.91,r+.002,band)
 return p.put(root)

func _pole(p,side):
 p.oval(Vector3.ZERO,Vector3(.088,.109,.092),P.INK)
 p.oval(Vector3(-side*.072,.029,-.043),Vector3(.038,.052,.036),BOOT)
 p.pin(Vector3.UP*.121,Vector3.DOWN*.151,.029,P.INK)
 p.pin(Vector3.UP*.131,Vector3.UP*.093,.039,GOLD)
 p.pin(Vector3.DOWN*.131,Vector3.DOWN*1.07,.014,"b0c2d5")
 p.pin(Vector3.DOWN*.167,Vector3.DOWN*.61,.015,COAT)
 p.pin(Vector3.DOWN*.974,Vector3.DOWN*.995,.067,BOOT)
 return p.put(top)

func _span(node:Node3D,a:Vector3,b:Vector3):
 var axis := b-a
 node.position = a
 node.basis = Basis(Quaternion(Vector3.DOWN,axis.normalized())).scaled_local(Vector3(1,axis.length(),1))

func pose(t:float,lean:float,skid:float,speed:float,grade:float,fallen:bool,on_chair:bool,dt:float):
 shadow.visible = not on_chair
 var glide := clampf(speed*.18,0.,1.)
 var swing := sin(t*2.8)
 roll = lerpf(roll,lean,1.-exp(-dt*12.))
 sit = 0. if on_chair else move_toward(sit,1. if fallen else 0.,dt*4.)
 var bend := .07*absf(roll)+.085*skid+.11*grade+.022*sin(t*8.)*glide
 var hip := Vector3(.126*roll,.758-bend+.009*swing,.061+.58*bend)
 hip = hip.lerp(Vector3(.23,.153,.5),sit)
 if on_chair:
  hip = Vector3(0,.61,0)
 top.position = hip
 top.rotation = Vector3(-.086-.37*glide+.4*sit,-.19*roll,-.33*roll-.54*sit)
 head.rotation = Vector3(-top.rotation.x*.81+.033*swing,.16*sin(t*1.1)-.206*roll,-top.rotation.z*.64)
 scarf.rotation = Vector3(1.14-.98*glide+.098*sin(t*12.),.74*roll+.111*swing,0)
 for i in 2:
  var side := 2.*i-1.
  var nodes = limbs[i]
  var board:Node3D = nodes[0]
  board.position = Vector3(side*(.183+.096*skid),.0,side*(.087*roll+.128*sit))
  board.rotation = Vector3(.0,-roll*.12-side*.19*skid,-roll*.11)
  if on_chair:
   board.position = Vector3(side*.172,-.103+.044*sin(t+i),-.379+.09*cos(t*2.+i))
   board.rotation = Vector3(.23+.11*sin(t*2.+i),.02*side,0)
  var ankle := board.transform*Vector3(0,.22,0)
  var socket := hip+Vector3(.131*side,0,0)
  # Solve shin and thigh length in the local slope plane, knees forward.
  var span := ankle-socket
  var flex := sqrt(maxf(.002,.295*.295-.25*span.length_squared()))
  var knee := ankle.lerp(socket,.5)+Vector3.RIGHT.cross(span).normalized()*flex
  _span(nodes[1],socket,knee)
  _span(nodes[2],knee,ankle)
  var shoulder := Vector3(side*.241,.395,0)
  var elbow := Vector3(side*(.326+.081*glide),.151,-.037)
  var glove := Vector3(side*(.365+.135*glide),.053-.064*side*roll,-.238)
  if on_chair:
   glove = Vector3(side*.273,.127,-.335)
  _span(nodes[3],shoulder,elbow)
  _span(nodes[4],elbow,glove)
  nodes[5].position = glove
  nodes[5].rotation = Vector3(-.47-.43*glide-.19*side*roll,0,side*.22)
  if on_chair:
   nodes[5].rotation = Vector3(.249+.063*swing,0,side*.36)
