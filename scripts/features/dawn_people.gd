extends RefCounted

# The witnesses and the birdwatcher share the shop workers' portrait lighting,
# eye rig and proportions. All the things they carry are part of the body mesh.
const Painter=preload("res://scripts/features/decor_room.gd")
const Rig=preload("res://scripts/features/handover_staff.gd")
const NAMES=["Nell","Gus","Rowan"]
const FACE=[1,2,0]
const COATS=["ec645a","fffae3","ffb72f"]
const HEMS=["b53845","1187a6","cd6429"]
const INK="1c253b"
const CREAM="fff2d2"
const GOLD="ffbe38"
const MOSS="135449"
const TEAL="1c8177"
static var meshes={}

static func _parts(id:int,returned:bool)->Array:
 var key=3 if id==2 and returned else id
 if not meshes.has(key):
  var p=Painter.new()
  p._primitives()
  _outfit(p,id)
  match id:
   0:_badge(p)
   1:
    _binoculars(p,-.126,.832)
    _sketch(p)
   2:
    _satchel(p)
    if returned:_badge(p,true)
    _binoculars(p,-.067,.888)
  var uniform=p._mesh()
  Rig._face(p,FACE[id])
  Rig._roundness(p,16)
  match id:
   0:_curls(p)
   1:_sunhat(p)
   2:_fringe(p)
  meshes[key]=[uniform,p._mesh()]
  p.camera.free()
  p.free()
 return meshes[key]

static func return_pin(actor):
 actor.mesh=_parts(2,true)[0]

static func build(id:int,returned=false)->Node3D:
 if id not in range(NAMES.size()):return null
 var parts=_parts(id,returned)
 var actor=MeshInstance3D.new()
 actor.name=NAMES[id]
 actor.mesh=parts[0]
 var hinge=Node3D.new()
 hinge.name="Head"
 hinge.position.y=Rig.NECK
 actor.add_child(hinge)
 var head=MeshInstance3D.new()
 head.mesh=parts[1]
 head.position.y=-Rig.NECK
 hinge.add_child(head)
 return actor

static func close_up(actor,on):
 Rig.close_up(actor,on)

static func _outfit(p,id):
 Rig._roundness(p,12)
 var skin=Rig.SKIN[FACE[id]]
 var jacket=COATS[id]
 var hem=HEMS[id]
 var pants=["51374f","196888","29445a"][id]
 var shoe=["76333c","113750","623033"][id]
 p.tube(0,1.085,0,.107,.159,skin)
 p.oval(0,.54,0,.218,.123,.171,pants)
 p.oval(0,.812,0,.249,.289,.186,jacket)
 var shirt=jacket if id!=1 else HEMS[1]
 p.stamp(3,Vector3(0,.702,0),Vector3(.275,.429,.209),shirt,Vector3.ZERO)
 p.stamp(1,Vector3(0,.516,0),Vector3(.274,.051,.208),hem,Vector3.ZERO)
 for side in [-1.,1.]:
  var x=side*.122
  p.tube(x,.328,0,.095,.433,pants,side*3.)
  p.tube(x*1.07,.185,0,.101,.064,shoe if id==2 else INK)
  p.oval(x*1.12,.048,.038,.111,.048,.178,INK,0,side*10)
  p.oval(x*1.12,.093,.042,.112,.074,.173,shoe,0,side*10)
  for j in 2:p.oval(x*1.12,.147+j*.008,.118-j*.034,.05,.008,.011,CREAM)
  var shoulder=Vector3(.216*side,.95,0)
  var elbow=Vector3(.334*side,.728,.039)
  var palm=Vector3(.128*side,.727,.332)
  if id==1:palm=Vector3(-.26,.745,.273) if side<0 else Vector3(.352,.659,.337)
  if id==2:palm=Vector3(-.16,.971,.198) if side<0 else Vector3(.384,.625,.305)
  p.oval(shoulder.x,shoulder.y,0,.108,.101,.111,jacket)
  Rig._join(p,shoulder,elbow,.097,jacket)
  p.oval(elbow.x,elbow.y,elbow.z,.097,.095,.094,jacket)
  Rig._join(p,elbow,palm,.078,skin if id==1 else jacket)
  Rig._join(p,elbow.lerp(palm,.54),elbow.lerp(palm,.73),.086,hem)
  Rig._join(p,elbow.lerp(palm,.63),elbow.lerp(palm,.67),.087,CREAM)
  p.oval(palm.x,palm.y,palm.z,.084,.08,.077,skin)
  p.oval(palm.x-.047*side,palm.y+.039,palm.z+.039,.045,.044,.039,skin)
  match id:
   0:
    p.oval(.082*side,1.007,.126,.091,.055,.045,CREAM,side*23,side*19)
    for j in 5:
     p.oval(.167*side,.596+j*.062,.154-j*.009,.015,.04,.018,"ff9180",side*(19 if j%2 else -19),side*15)
   1:
    p.oval(.168*side,.984,.109,.045,.109,.04,hem,-side*21,side*20)
    p.oval(.128*side,.919,.142,.019,.019,.013,GOLD)
    Rig._join(p,shoulder.lerp(elbow,.47),shoulder.lerp(elbow,.63),.099,hem)
   2:
    p.oval(.161*side,1.015,-.018,.133,.081,.195,"e07b29",side*18)
    p.oval(.107*side,.982,.135,.068,.147,.039,"ffdf68",side*28,side*20)
    p.oval(.161*side,.641,.143,.076,.116,.042,"e98c26",side*14,side*25)
 if id==2:p.oval(0,.939,-.141,.285,.189,.142,jacket)
 for j in 4:p.oval(0,.596+j*.108,.204-j*.01,.018,.018,.013,GOLD if id==0 else INK)

# A raised gilt gull on a round enamel badge, cradled between both hands.
static func _badge(p,on_bag=false):
 var start=p.vertices.size()
 var coin=CylinderMesh.new()
 coin.radial_segments=36
 coin.rings=0
 coin.top_radius=1.
 coin.bottom_radius=1.
 coin.height=1.
 p.shapes.append(coin.surface_get_arrays(0))
 for layer in [[.155,.036,0., "ad551f"],[.151,.018,.019,GOLD],[.128,.01,.032,"143e55"]]:
  p.stamp(4,Vector3(0,0,layer[2]),Vector3(layer[0],layer[1],layer[0]),layer[3],Vector3(90,0,0))
 for side in [-1.,1.]:
  p.oval(.041*side,.026,.043,.05,.018,.009,"ffe173",39*side)
  p.oval(.091*side,.047,.043,.03,.009,.008,GOLD,-14*side)
  p.oval(.049*side,-.054,.042,.04,.006,.007,TEAL,8*side)
  p.oval(.092*side,-.086,.038,.008,.009,.006,CREAM)
 p.oval(0,-.011,.048,.024,.045,.013,GOLD,-19)
 p.oval(-.018,.016,.054,.018,.017,.009,"ffef92")
 p.oval(-.037,.014,.056,.015,.005,.006,"ff9525")
 p.oval(0,-.078,.042,.04,.006,.007,"68bab1")
 if on_bag:
  var angles=Vector3(-.093,.24,-.073)
  var place=Vector3(.149,.586,.247)+Basis.from_euler(angles)*Vector3(-.108,.056,.126)
  for i in range(start,p.vertices.size()):p.vertices[i]*=.48
  Rig._pose(p,start,place,angles)
 else:Rig._pose(p,start,Vector3(0,.86,.349),Vector3(-.16,0,0))

# The sketch and the on-site beacon use the same contrasting orange stripes.
static func _sketch(p):
 var start=p.vertices.size()
 p.b(0,0,0,.41,.345,.012,"e1c58b")
 p.b(0,0,.008,.397,.332,.006,"fffae7")
 p.b(0,.012,.013,.339,.249,.003,"aedff0")
 p.tube(.101,.072,.017,.044,.004,GOLD,0,90)
 p.b(0,-.086,.017,.34,.055,.005,"317ea6")
 for i in 4:p.b(-.038,-.047+i*.039,.022,.107-i*.012,.04,.007,"ff7024" if i%2 else CREAM)
 p.b(-.038,.092,.026,.106,.016,.007,INK)
 p.b(-.038,.116,.026,.07,.039,.007,"ffec73")
 p.b(-.038,.137,.03,.095,.012,.007,"cb442d")
 p.b(-.038,-.045,.029,.022,.039,.006,INK)
 for j in 3:p.b(-.114+.11*j,-.089+.009*(j%2),.023,.061,.009,.005,CREAM)
 for side in [-1.,1.]:p.b(.068+.016*side,.004,.022,.037,.009,.004,INK,23*side)
 p.oval(.186,-.047,.034,.033,.051,.022,Rig.SKIN[2],-19)
 Rig._pose(p,start,Vector3(.147,.716,.381),Vector3(-.22,-.12,-.091))

static func _binoculars(p,x,y):
 for side in [-1.,1.]:
  var rim=Vector3(x+.055*side,y+.092,.253)
  Rig._join(p,Vector3(side*.117,1.041,.119),rim,.009,INK)
  var barrel=rim+Vector3(0,-.094,.041)
  var end=barrel+Vector3(0,-.03,.018)
  Rig._join(p,rim,barrel,.043,INK)
  Rig._join(p,rim.lerp(barrel,.38),barrel,.047,"34445a")
  Rig._join(p,rim.lerp(barrel,.88),barrel,.05,GOLD)
  Rig._join(p,barrel,end,.05,INK)
  p.oval(end.x,end.y-.003,end.z+.006,.036,.013,.036,"4ab6bf",0,0,-29)
 p.b(x,y+.061,.263,.114,.027,.038,"2b3649")

static func _satchel(p):
 # Thick padded strap follows the shoulder and the curve of the jacket.
 var points=[Vector3(-.226,.99,-.086),Vector3(-.19,1.014,.119),Vector3(-.016,.836,.224),Vector3(.195,.693,.268)]
 for i in 3:Rig._join(p,points[i],points[i+1],.039,MOSS)
 var start=p.vertices.size()
 p.b(0,0,0,.363,.245,.165,MOSS)
 for side in [-1.,1.]:
  p.tube(.178*side,0,0,.082,.243,MOSS)
  p.b(.15*side,-.049,.086,.02,.121,.014,"123e3b")
 p.b(0,.055,.095,.391,.149,.043,TEAL)
 p.tube(0,.124,.046,.072,.386,TEAL,90)
 p.b(0,-.016,.118,.381,.014,.019,"79c0a1")
 p.b(0,.004,.129,.065,.169,.018,"8e4b2b")
 p.b(0,-.014,.141,.086,.063,.018,GOLD)
 p.b(0,-.014,.153,.049,.031,.008,"84421f")
 p.oval(0,-.014,.158,.011,.012,.006,GOLD)
 Rig._pose(p,start,Vector3(.149,.586,.247),Vector3(-.093,.24,-.073))

static func _curls(p):
 var tones=["684040","955249","b96d54","814542"]
 p.oval(0,1.467,-.088,.372,.353,.312,tones[0])
 for side in [-1.,1.]:
  for j in 4:
   p.oval(side*(.351-.041*(j%2)),1.221+.125*j,-.066,.106,.124,.179,tones[j],side*14)
   p.oval(side*.335,1.506-j*.067,.106,.077,.092,.095,tones[3-j],side*9)
  p.oval(side*.36,1.27,.094,.043,.044,.04,CREAM)
 for j in 7:
  var x=(j-3)*.086
  p.oval(x,1.716-.95*x*x,.096,.124,.125,.195,tones[(j+1)%4],x*61,x*80,-16)
  p.oval(x,1.667-.89*x*x,.227-.61*x*x,.078,.083,.079,tones[(j+2)%4],-14,x*67)
 # A tortoiseshell hair slide with brass teeth.
 for j in 5:
  p.oval(-.308+j*.019,1.55+.016*j,.237+j*.014,.012,.045,.019,GOLD,34,-20)
 p.oval(-.268,1.594,.279,.089,.022,.014,TEAL,39,-24)

static func _sunhat(p):
 p.oval(0,1.455,-.079,.362,.314,.303,"2e2136")
 for side in [-1.,1.]:
  for j in 3:p.oval(side*(.293+.023*j),1.523-j*.041,.123-j*.053,.059,.11,.074,["392c3c","483446","2d263d"][j],-side*19)
 for j in 5:p.oval((j-2)*.1,1.632-.009*abs(j-2),.196-.013*abs(j-2),.094,.058,.09,"42303b",-22)
 var start=p.vertices.size()
 p.oval(0,0,0,.47,.038,.434,"cc8d43")
 p.oval(0,.016,0,.464,.044,.431,"ffda7d")
 p.tapered(0,.101,0,.355,.185,"ffc75f")
 p.oval(0,.188,0,.253,.031,.251,"ffde86")
 p.tube(0,.068,0,.35,.048,TEAL)
 p.oval(.176,.082,.301,.039,.043,.023,"f45d34",0,30)
 Rig._pose(p,start,Vector3(0,1.639,-.036),Vector3(-.045,0,.048))

static func _fringe(p):
 var tones=["262038","423652","524357","302538"]
 p.oval(0,1.48,-.079,.37,.334,.313,tones[0])
 for side in [-1.,1.]:
  for j in 4:
   p.oval(side*(.32+.018*sin(j)),1.517-.028*j,.105-.081*j,.061,.141,.106,tones[j],-23*side,side*15)
 for j in 6:
  var x=(j-2.5)*.087
  p.oval(x,1.732-.88*x*x,.082,.124,.107,.221,tones[j%4],-13+x*70,x*85,-13)
 # Swept asymmetric locks over the left brow, with a tiny cowlick.
 p.oval(-.076,1.703,.228,.23,.083,.096,tones[1],19,-13)
 p.oval(-.124,1.65,.231,.174,.051,.088,tones[2],28,-21)
 p.oval(.173,1.703,.183,.159,.066,.115,tones[3],-39,24)
 p.oval(.08,1.801,.051,.112,.038,.066,tones[1],36)
