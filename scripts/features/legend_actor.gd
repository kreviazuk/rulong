extends RefCounted

# Off the central garden path, on the approach to the fountain.
const POINT=Vector2(87.18,-27.60)
const Painter=preload("res://scripts/features/decor_room.gd")
const SKIN="eba578"
const INK="25223b"
const SEA="14595c"
const MILK="fff5db"
const SILVER="eef0e7"
const PEWTER="adb6bc"
const BRASS="ffc76c"
const LEATHER="733d37"
const NECK=1.09
static var meshes=[]

# The head can turn towards the visitor independently. Both locations reuse
# the same two vertex-colour surfaces and keep their own pose transforms.
static func build():
 if meshes.is_empty():
  var p=Painter.new()
  p._primitives()
  _sphere(p,15,7)
  _coat(p)
  _cue(p)
  _tablet(p)
  meshes.append(p._mesh())
  _face(p)
  meshes.append(p._mesh())
  p.camera.free()
  p.free()
 var body=MeshInstance3D.new()
 body.name="Walter"
 body.mesh=meshes[0]
 var neck=Node3D.new()
 neck.name="Head"
 neck.position.y=NECK
 body.add_child(neck)
 var face=MeshInstance3D.new()
 face.mesh=meshes[1]
 face.position.y=-NECK
 neck.add_child(face)
 return body

static func _sphere(p,sides,rings):
 var shape=SphereMesh.new()
 shape.radial_segments=sides
 shape.rings=rings
 shape.radius=1.
 shape.height=2.
 p.shapes[2]=shape.surface_get_arrays(0)

static func _sleeve(p,a,b,r,tone):
 var center=(a+b)*.5
 var rotation=Quaternion(Vector3.UP,a.direction_to(b)).get_euler()*180./PI
 p.stamp(1,center,Vector3(r,a.distance_to(b),r),tone,rotation)

static func _coat(p):
 p.oval(0,.523,0,.212,.101,.15,INK)
 for k in [-1.,1.]:
  var leg=k*.119
  p.tube(leg,.333,0,.098,.437,"34314a",-4*k)
  p.tube(leg*1.08,.167,0,.103,.061,INK)
  p.oval(leg*1.12,.051,.041,.117,.05,.179,INK,0,k*9)
  p.oval(leg*1.12,.094,.043,.112,.074,.172,LEATHER,0,k*9)
  p.oval(leg*1.12,.145,.082,.059,.014,.015,"c47b50")
  var shoulder=Vector3(.215*k,.966,0)
  var elbow=Vector3(.323*k,.742,.04)
  var palm=Vector3(-.433,.808,.235) if k<0 else Vector3(.374,.68,.308)
  p.oval(shoulder.x,shoulder.y,0,.098,.092,.102,MILK)
  _sleeve(p,shoulder,elbow,.089,MILK)
  p.oval(elbow.x,elbow.y,elbow.z,.09,.091,.091,"efdfc6")
  _sleeve(p,elbow,palm,.072,MILK)
  _sleeve(p,elbow.lerp(palm,.48),elbow.lerp(palm,.69),.083,"e5caaa")
  p.oval(palm.x,palm.y,palm.z,.084,.086,.079,SKIN)
 # A bottle-green waistcoat, silk bow and brass buttons.
 p.oval(0,.796,0,.254,.332,.201,SEA)
 p.stamp(1,Vector3(0,.61,0),Vector3(.231,.085,.168),"123f4c",Vector3.ZERO)
 p.oval(0,.993,.105,.105,.141,.075,MILK)
 for k in [-1.,1.]:
  p.oval(k*.106,.941,.149,.052,.159,.038,"227577",-27*k,12*k)
  p.oval(k*.058,1.022,.192,.063,.042,.03,"b32c3c",k*10)
  p.oval(k*.061,1.034,.211,.047,.016,.012,"ed6145",k*10)
 p.oval(0,1.024,.213,.037,.033,.025,"971e35")
 for pair in [[.817,.201],[.739,.197],[.663,.183]]:
  p.oval(0,pair[0],pair[1],.016,.016,.009,BRASS)
 # Champion's lapel pin, a tiny black ball on a gold setting.
 p.oval(-.144,.922,.181,.044,.044,.011,BRASS,0,-23)
 p.oval(-.149,.922,.19,.032,.032,.012,INK,0,-23)
 p.oval(-.157,.936,.20,.008,.008,.005,MILK)

static func _cue(p):
 var x=-.433
 var z=.259
 p.tube(x,.414,z,.034,.824,LEATHER)
 p.tube(x,.236,z,.035,.32,INK)
 p.tube(x,.026,z,.038,.048,"241929")
 for y in [.061,.094,.377,.413,.627,.679]:
  p.tube(x,y,z,.037,.017,BRASS)
 p.oval(x,.804,z+.035,.064,.076,.038,SKIN)
 p.oval(x+.042,.849,z+.015,.042,.036,.045,"f3b486",-30)
 p.tapered(x,1.277,z,.026,.902,"efb771")
 p.tube(x,1.746,z,.019,.042,MILK)
 p.tube(x,1.775,z,.019,.016,"25bccc")

static func _tablet(p):
 # Bake the pockets, shot line and balls into the tilted replay screen.
 var start=p.vertices.size()
 p.b(0,0,0,.428,.26,.04,INK)
 p.b(0,0,0,.47,.218,.04,INK)
 for k in [-1.,1.]:
  for side in [-1.,1.]:p.tube(side*.214,k*.109,0,.021,.04,INK,0,90)
 p.b(0,0,.021,.417,.215,.006,"c6834a")
 p.b(0,0,.025,.398,.196,.006,"14966d")
 for k in [-1.,1.]:
  for side in [-1.,0.,1.]:p.tube(side*.195,k*.094,.031,.014,.006,INK,0,90)
 for i in range(-3,4):p.oval(.019*i,-.009*i,.03,.004,.004,.003,MILK)
 for ball in [[-.091,.043,MILK],[.091,-.043,INK],[.049,.053,"ffb532"]]:
  p.oval(ball[0],ball[1],.032,.019,.019,.009,ball[2])
  p.oval(ball[0]-.004,ball[1]+.006,.041,.004,.004,.003,"ffffff")
 p.oval(.163,-.115,.019,.056,.023,.027,SKIN)
 p.oval(.214,-.074,.028,.035,.05,.03,SKIN,-24)
 var tilt=Basis.from_euler(Vector3(-.27,-.12,.09))
 for i in range(start,p.vertices.size()):
  p.vertices[i]=tilt*p.vertices[i]+Vector3(.236,.76,.343)
  p.normals[i]=tilt*p.normals[i]

static func _face(p):
 _sphere(p,32,16)
 p.oval(0,1.426,.023,.346,.335,.302,SKIN)
 _sphere(p,18,9)
 p.oval(0,1.477,-.066,.368,.338,.317,PEWTER)
 for k in [-1.,1.]:
  p.oval(k*.338,1.362,.014,.063,.086,.064,SKIN)
  p.oval(k*.362,1.361,.057,.029,.047,.023,"d57959")
  for j in 3:
   p.oval(k*(.287+.018*j),1.576-.073*j,.104-.092*j,.072,.139,.108,
    [SILVER,"c8cfd1",PEWTER][j],-k*22,k*12,12)
 # Combed silver locks, with the parting above his left eyebrow.
 for j in 6:
  var a=(j-2.5)*.085
  var drop=absf(a)*.32
  p.oval(a,1.754-drop,.063,.139,.116,.211,
   ["cdd5dc",SILVER,"f8f6ef","d3dbe0",SILVER,"c6cfd6"][j],-18+a*62.,a*90.,-19.)
 p.oval(-.104,1.689,.201,.187,.075,.094,SILVER,22,-16)
 p.oval(-.155,1.659,.198,.134,.044,.076,"cbd4db",26,-20)
 p.oval(.208,1.656,.184,.112,.057,.084,"dae2e3",-33,26)
 _sphere(p,12,6)
 for k in [-1.,1.]:
  # Eyes follow the tangent plane of the face, including both catchlights.
  var x=.132*k
  p.oval(x,1.399,.299,.051,.063,.018,MILK,0,k*20)
  p.oval(x,1.402,.308,.043,.058,.018,INK,0,k*20)
  p.oval(x,1.385,.318,.035,.033,.011,"32677b",0,k*20)
  p.oval(x,1.411,.321,.032,.04,.012,"20192a",0,k*20)
  p.oval(x-.011,1.427,.333+.004*k,.014,.015,.006,"ffffff")
  p.oval(x+.012,1.383,.329-.004*k,.006,.006,.004,"fff6cd")
  p.oval(k*.213,1.329,.249,.052,.026,.012,"ee866e",0,k*34)
  p.oval(k*.141,1.495,.286,.075,.028,.023,"9e979c",-k*10,k*21)
  p.oval(k*.132,1.509,.291,.069,.027,.025,SILVER,-k*10,k*21)
  p.oval(k*.063,1.279,.293,.078,.034,.036,PEWTER,-k*12,k*11)
  p.oval(k*.068,1.291,.304,.082,.032,.036,SILVER,-k*14,k*12)
  p.oval(k*.031,1.224,.265,.031,.007,.009,"7e3636",k*17,k*6)
  p.oval(k*.025,1.134,.178,.056,.043,.057,SILVER,k*18)
 p.oval(0,1.216,.26,.026,.007,.008,"7e3636")
 p.oval(0,1.336,.318,.044,.035,.039,"ea906a")
