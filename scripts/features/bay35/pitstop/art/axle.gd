extends "res://scripts/features/bay35/pitstop/art/forge.gd"

# Hub, disc, wheel and fasteners share an axis. Mirror a whole knuckle by
# rotating it 180 degrees, so each wheel has its outboard face at local +X.
const AXIS := Vector3(0,0,-PI*.5)
const MARKS = {"A":"ffb455","B":"6ce0dc","C":"ee7883"}
const TORQUE = [0,2,4,1,3]
const TIRE = "222937"

static func stud(i:int) -> Vector3:
 return Vector3(0,.077,0).rotated(Vector3.RIGHT, i*TAU/5.)

func suspension(front:bool,material:Material):
 rod(Vector3(-.86,-.02,0),Vector3(-.08,-.02,0),.052,INK,ALLOY)
 for j in 5:
  cylinder(Vector3(-.18-.025*j,-.02,0),.071+.004*j,.016,INK,AXIS)
 for s in BOTH:
  var start = Vector3(-.56,-.115,.25*s)
  rod(start,Vector3(-.135,-.13,0),.035,NAVY,ALLOY)
  cylinder(start,.047,.086,STEEL)
  rod(Vector3(-.46,.095,.18*s),Vector3(-.165,.11,0),.024,INK,ALLOY)
 if front:
  rod(Vector3(-.65,-.044,.226),Vector3(-.132,-.04,.146),.022,STEEL,ALLOY)
  ball(Vector3(-.132,-.04,.146),Vector3.ONE*.033,GOLD)
 cylinder(Vector3(-.214,.142,0),.038,.494,GOLD,Vector3.ZERO,ALLOY)
 cylinder(Vector3(-.214,.317,0),.022,.26,SILVER,Vector3.ZERO,ALLOY)
 for v in [.076,.395]:
  cylinder(Vector3(-.214,v,0),.095,.032,INK,Vector3.ZERO,ALLOY)
 var prev:Vector3
 var turns = 40 if compact else 60
 for j in turns+1:
  var a = j*TAU*5/turns
  var p = Vector3(-.214+.073*cos(a),.09+.294*j/turns,.073*sin(a))
  if j:rod(prev,p,.012,RED,ALLOY,6)
  prev = p
 cylinder(Vector3(-.071,0,0),.109,.149,INK,AXIS,ALLOY,32)
 # The caliper remains on the steering knuckle as the disc turns.
 soft(Vector3(.009,0,-.172),Vector3(.124,.208,.065),.026,"be3727")
 soft(Vector3(.052,0,-.17),Vector3(.058,.145,.068),.023,RED)
 for j in 3:
  box(Vector3(.08,.024*(j-1),-.17),Vector3(.006,.011,.048),MILK,Vector3(.19,0,0))
 return finish(material)

func rotor(material:Material):
 # All five wheel studs belong to the rotating hub. Disc ventilation
 # is modelled with recessed dark marks rather than transparent holes.
 cylinder(Vector3(.005,0,0),.201,.043,"374556",AXIS,ALLOY,48)
 cylinder(Vector3(.025,0,0),.197,.014,STEEL,AXIS,ALLOY,48)
 var vents = 20 if compact else 28
 for j in vents:
  var a = TAU*j/vents
  for k in (1 if compact else 2):
   var v = Vector3(.033,.161+.021*k,0).rotated(X,a+.049*k)
   cylinder(v,.006,.003,NAVY,AXIS,MATTE,6)
 for r in [.145,.19]:
  ring(.032,r,.0019,"727d8a",ALLOY)
 cylinder(Vector3(.044,0,0),.117,.056,NAVY,AXIS,ALLOY,32)
 cylinder(Vector3(.068,0,0),.107,.027,STEEL,AXIS,ALLOY,32)
 cylinder(Vector3(.092,0,0),.054,.035,"5d6a77",AXIS,ALLOY,24)
 cylinder(Vector3(.112,0,0),.035,.024,INK,AXIS,ALLOY,12)
 for j in 5:
  cylinder(stud(j)+X*.112,.011,.074,SILVER,AXIS,ALLOY,10)
  for k in (2 if compact else 4):
   cylinder(stud(j)+X*(.125+k*.006),.012,.002,NAVY,AXIS,ALLOY,10)
 return finish(material)

func tire(spec:String,worn:bool,material:Material):
 var tint = MARKS.get(spec,GOLD)
 var rim = {"A":.257,"B":.275,"C":.242}.get(spec,.257)
 var crown = .416 if worn else .410
 lathe([
  [-.139,rim,.65],[-.151,.312,.8],[-.146,.37],[-.127,crown-.014],[-.099,crown],
  [.099,crown],[.127,crown-.014],[.146,.37],[.153,.335],[.147,rim+.016],[.138,rim,.7]
 ],"413f44" if worn else TIRE,MATTE,64)
 for r in [rim+.011,.351,.363]:
  ring(.15 if r<.35 else .147,r,.003,"404754",MATTE,56)
 # Segmented shoulder and centre blocks. Worn tires lose the deep
 # chevrons, leaving just a shallow pair of channels and polished rubber.
 var blocks := 30 if compact else 40
 if worn:
  for dx in BOTH:
   ring(dx*.052,.415,.0035,INK)
   for k in 3:
    lathe([[dx*.067-.009,.417],[dx*.067+.009,.417]],"ad9579",MATTE,6,k*TAU/3.,.19)
 else:
  for j in blocks:
   for side in BOTH:
    var a = j*TAU/blocks+.019*side
    var orientation := Basis(X,a)
    box(orientation*Vector3(side*.036,.416,0),Vector3(.064,.018,.059 if compact else .044),"303745",
     orientation*Basis(Y,.38*side))
    box(orientation*Vector3(side*.101,.406,.009),Vector3(.065,.02,.065 if compact else .049),"333a46",
     orientation*Basis(Z,-side*.28)*Basis(Y,-.26*side))
 var ridges = 24 if compact else 32
 for j in ridges:
  var a = TAU*j/ridges
  var b := Basis(X,a)
  box(b*Vector3(.142,.376,0),Vector3(.006,.034,.014),"414958",b*Basis(Z,.27))
 # A single, double or triple index on each wheel face identifies stock
 # even without colour. The inspection HUD also names it explicitly.
 var count = {"A":1,"B":2,"C":3}.get(spec,1)
 for a in [.14,PI+.14]:
  for j in count:
   lathe([[.155,.331],[.154,.306]],tint,MATTE,5,a+j*.14,.081)
 lathe([[-.127,rim-.013],[-.124,rim],[.137,rim],[.147,rim-.013],[.13,rim-.022],[-.124,rim-.022]],"707e90",ALLOY,56)
 ring(.14,rim,.009,SILVER,ALLOY,56)
 ring(.14,rim-.019,.007,tint,ALLOY,56)
 cylinder(X*.108,.113,.049,NAVY,AXIS,ALLOY,40)
 cylinder(X*.131,.105,.011,STEEL,AXIS,ALLOY,40)
 for j in 5:
  frame.basis = Basis(X,TAU*j/5+PI/5.)
  for s in BOTH:
   soft(Vector3(.106,(rim+.072)*.5,s*.032),Vector3(.051,rim-.074,.038),.008,
    "798898",Basis(X,s*.27)*Basis(Z,.062),ALLOY,1)
   box(Vector3(.132,(rim+.074)*.5,s*.032),Vector3(.009,rim-.077,.022),SILVER,
    Basis(X,s*.27)*Basis(Z,.062),ALLOY)
  frame.basis = Basis.IDENTITY
  cylinder(stud(j)+X*.136,.024,.004,INK,AXIS,MATTE,14)
 cylinder(X*.14,.052,.02,INK,AXIS,ALLOY,28)
 cylinder(X*.151,.044,.01,tint,AXIS,ALLOY,28)
 for s in BOTH:
  box(Vector3(.157,.003,.011*s),Vector3(.004,.051,.011),INK,Vector3(.37*s,0,0))
 cylinder(Vector3(.146,-rim+.017,.013),.008,.044,INK,AXIS,MATTE,8)
 return finish(material)

func lug(material):
 cylinder(X*.001,.019,.007,"767e88",AXIS,ALLOY,12)
 cylinder(X*.013,.0165,.024,ICE,AXIS,ALLOY,6)
 cylinder(X*.026,.01,.002,NAVY,AXIS,ALLOY,6)
 return finish(material)

func driver(material):
 # X=0 is the business end of the socket.
 cylinder(X*.029,.028,.058,"64788a",AXIS,ALLOY,18)
 cylinder(X*.012,.029,.005,SILVER,AXIS,ALLOY,20)
 cylinder(X*.072,.018,.054,STEEL,AXIS,ALLOY)
 cylinder(X*.118,.048,.051,INK,AXIS,ALLOY,20)
 cylinder(X*.148,.062,.043,STEEL,AXIS,ALLOY,20)
 soft(X*.242,Vector3(.186,.156,.154),.045,GOLD)
 cylinder(X*.319,.077,.063,"374150",AXIS,MATTE,24)
 cylinder(X*.351,.065,.01,INK,AXIS,MATTE,24)
 for j in 5:
  box(Vector3(.36,(j-2)*.016,0),Vector3(.009,.007,.078),NAVY)
 for s in BOTH:
  soft(Vector3(.232,.012,s*.076),Vector3(.109,.058,.014),.007,INK,Vector3.ZERO,MATTE,1)
  for j in 3:
   box(Vector3(.211+j*.02,.012,s*.084),Vector3(.012,.04,.003),GOLD,Vector3(0,0,-.21))
 var tilt = Vector3(0,0,.16)
 soft(Vector3(.241,-.138,0),Vector3(.078,.189,.083),.021,INK,tilt)
 soft(Vector3(.258,-.249,0),Vector3(.153,.065,.122),.016,NAVY)
 box(Vector3(.258,-.258,0),Vector3(.154,.014,.123),GOLD)
 ball(Vector3(.144,-.038,0),Vector3(.014,.025,.018),ICE,Vector3.ZERO,LAMP)
 # Gloved fingers curl around the grip, with the index on the trigger.
 ball(Vector3(.288,-.153,.028),Vector3(.063,.075,.059),TEAL)
 for j in 4:
  ball(Vector3(.202+j*.004,-.097-j*.031,.018),Vector3(.026,.019,.06),MILK,tilt)
 ball(Vector3(.268,-.128,-.041),Vector3(.064,.025,.023),MILK,Vector3(0,0,-.35))
 rod(Vector3(.32,-.172,.049),Vector3(.397,-.22,.063),.068,TEAL)
 rod(Vector3(.361,-.197,.056),Vector3(.385,-.214,.062),.075,GOLD)
 rod(Vector3(.395,-.217,.062),Vector3(.63,-.49,.19),.077,NAVY)
 return finish(material)

func hands(material):
 for s in BOTH:
  # Thumbs sit on the outer sidewall; palms catch the shoulder.
  ball(Vector3(.032,-.165,s*.413),Vector3(.121,.109,.072),TEAL,Vector3(-s*.34,0,0))
  for j in 4:
   ball(Vector3(-.032-j*.025,-.121-.018*j,s*(.391-j*.009)),Vector3(.027,.091,.034),
    MILK,Vector3(-s*.33,0,0))
  ball(Vector3(.132,-.112,.373*s),Vector3(.044,.085,.041),MILK,Vector3(-s*.25,0,.23))
  rod(Vector3(.086,-.211,.43*s),Vector3(.141,-.268,s*.446),.079,GOLD)
  rod(Vector3(.141,-.269,s*.446),Vector3(.437,-.79,s*.553),.085,NAVY)
 return finish(material)
