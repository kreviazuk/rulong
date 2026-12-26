extends "res://scripts/features/decor_room.gd"

# All the fixed scenery shares one vertex-colour mesh. Glass and bulbs
# are self-lit. Only the two engraved sandstone slabs need to move.
const Painter=preload("res://scripts/features/decor_room.gd")
const BRASS="e7a339"
const SAND="df995f"
const DARK="372028"
const INK="153840"
const TEAL="176761"
const RUBY="cf3326"
const STONE=["c77846","e59d58","d58a56","df955e","cf814b"]
const PAPER=["fff1ca","fdddb2","a5c5ba","f2af86","e5cea3"]
var glow

func paint():
 _primitives()
 var cylinder=CylinderMesh.new()
 cylinder.radial_segments=40
 cylinder.rings=0
 cylinder.height=1.
 cylinder.bottom_radius=1.
 cylinder.top_radius=1.
 shapes[1]=cylinder.surface_get_arrays(0)
 glow=Painter.new()
 glow.camera.free()
 glow.shapes=shapes
 glow.mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.mat.vertex_color_use_as_albedo=true
 _hall()
 _window()
 _counter()
 for s in [-1,1]:
  _cabinet(s*2.18)
  _column(s*3.61,.15)
  _lamp(s*2.36)
  _plant(s*3.05,0.,1.26,.9)
 _mailbox()
 for i in 3:_package(-2.27-.11*(i%2),.16+i*.34,1.19,.84,.32,.57,i)
 _package(-1.67,1.268,.19,.56,.24,.4,1)
 _package(-1.62,1.463,.2,.44,.14,.35,2)
 _letter(.06,1.151,.61,1.25,-9.)
 for mesh in [_mesh(),glow._mesh()]:
  var node=MeshInstance3D.new()
  node.mesh=mesh
  add_child(node)
 glow.free()

func _hall():
 # Recessed joints and a terracotta runner beneath the counter.
 b(0,-.102,0,13,.1,11,"783929")
 for j in 8:
  for i in range(-6,7):
   b(i+.5*(j%2),-.043,-2.+j*.84,.991,.084,.83,STONE[posmod(3*i+4*j,5)])
 b(0,.009,2.47,3.58,.018,4.52,"8b3927")
 b(0,.022,2.47,3.43,.015,4.45,"b4482c")
 for s in [-1,1]:
  b(s*1.57,.032,2.47,.18,.013,4.44,TEAL)
  for i in 16:b(s*1.57,.041,.41+.27*i,.138,.016,.138,BRASS,0,45)
 b(0,2.29,-2.33,13,5.3,.19,"8b4836")
 for j in 9:
  for i in range(-5,6):
   b((i+.5*(j%2))*1.24,.272+j*.56,-2.18,1.227,.547,.17,STONE[posmod(5*j+i+j*j,5)])
 for y in [1.,3.85]:
  b(0,y,-2.,13,.17,.14,INK)
  for k in [-1,1]:b(0,y+.103*k,-2.,13,.038,.17,BRASS)
 for s in [-1,1]:
  _column(s*4.57,-1.69)
  _column(s*3.35,2.78)
  _plant(4.23*s,0.,-.32,1.63)

func _column(x,z):
 tube(x,1.97,z,.28,4.,SAND)
 for y in [.2,.79,2.78,3.08,3.94]:
  tube(x,y,z,.339,.18,INK if y>.5 else "b45c32")
  for j in [-1,1]:tube(x,y+j*.108,z,.352,.043,BRASS)
 for i in 10:
  var a=TAU*i/10.
  b(x+sin(a)*.28,1.79,z+cos(a)*.28,.045,1.71,.025,"b4673b",0,36*i)
 b(x,.113,z,.89,.226,.88,"9d492a")
 b(x,3.33,z,.88,.28,.93,SAND)

func _window():
 # Bronze-framed fanlight. The spokes and panes echo the door's sun.
 var y=2.58
 tube(0,y,-1.994,1.36,.19,INK,0,90)
 tube(0,y,-1.87,1.272,.107,BRASS,0,90)
 glow.tube(0,y,-1.8,1.196,.05,"ffaf46",0,90)
 glow.tube(0,y,-1.76,.76,.035,"ffdf74",0,90)
 for i in 13:
  var a=i*PI/12.
  b(cos(a)*.704,y+sin(a)*.704,-1.716,1.013,.038,.06,"783627",15*i)
 glow.tube(0,y,-1.64,.43,.062,"fff4bc",0,90)
 for s in [-1,1]:
  for i in 8:
   var a=PI*(i+.5)/16.
   b(s*cos(a)*1.502,y+sin(a)*1.502,-1.99,.345,.286,.53,STONE[i%5],s*rad_to_deg(a))
 b(0,1.35,-1.79,2.62,2.45,.47,"824122")
 for i in 12:b((i-5.5)*.211,1.35,-1.527,.198,2.39,.083,"91442a")
 b(0,2.39,-1.358,2.96,.629,.242,BRASS)
 b(0,2.39,-1.328,2.874,.541,.269,INK)
 var sign=Label3D.new()
 sign.text="P O S T   O F F I C E"
 sign.font=preload("res://assets/maple.ttf")
 sign.font_size=82
 sign.outline_size=0
 sign.modulate=Color("ffeab1")
 sign.pixel_size=.00377
 sign.position=Vector3(0,2.39,-1.181)
 add_child(sign)

func _cabinet(x):
 b(x,1.56,-1.72,1.68,3.,.72,"65321f")
 b(x,1.99,-1.333,1.58,1.97,.07,DARK)
 for j in 6:
  var y=.982+.335*j
  for i in 3:
   var a=x+(i-1)*.516
   var id=i+j*3+int(x)
   if id%4==0:
    b(a,y+.167,-1.206,.454,.286,.22,"ac542e")
    b(a,y+.173,-1.087,.215,.108,.023,BRASS)
    b(a,y+.182,-1.063,.159,.054,.022,WHITE)
    oval(a,y+.103,-1.039,.046,.033,.041,DARK)
   else:
    for k in posmod(id,5):
     b(a+.027*sin(7.*k),y+.049+k*.05,-1.225,.388,.039,.32,PAPER[posmod(id+k,5)],0,k*3-8)
 for i in 4:b(x+(i-1.5)*.516,2.,-1.168,.058,2.07,.398,WOOD)
 for j in 7:b(x,.982+.335*j,-1.17,1.697,.058,.404,"ca7138")
 b(x,3.058,-1.49,1.842,.141,1.145,"77402a")
 b(x,3.14,-1.49,1.903,.048,1.201,BRASS)

func _counter():
 b(0,.557,.25,4.11,1.081,.983,INK)
 for i in 5:
  var x=(i-2)*.791
  b(x,.57,.757,.737,.748,.055,"0e403f")
  b(x,.57,.79,.653,.655,.035,TEAL)
  b(x,.57,.82,.272,.272,.048,BRASS,45)
  b(x,.57,.85,.202,.202,.034,INK,45)
  tube(x,.57,.889,.058,.038,BUTTER,0,90)
 for y in [.097,.977]:
  b(0,y,.25,4.28,.122,1.118,"76361e")
  b(0,y+.073,.25,4.28,.032,1.118,BRASS)
 b(0,1.093,.25,4.43,.1,1.25,"b85d2b")

func _package(x,y,z,w,h,d,k):
 b(x,y,z,w,h,d,["b0663a","d28c4a","ba5330"][k])
 b(x,y,z,w+.019,h+.017,.035,BUTTER)
 b(x,y,z,.034,h+.019,d+.019,BUTTER)
 b(x-w*.25,y,z+d*.5,w*.29,h*.52,.022,WHITE,4)
 for i in 2:b(x-w*.25,y+.028*(i-.5),z+d*.5+.014,w*.18,.012,.011,BARK,4)

func _letter(x,y,z,r,a):
 b(x,y,z,.731*r,.021,.37*r,WHITE,0,a)
 for s in [-1,1]:
  b(x+.176*r*s,y+.012,z,.397*r,.01,.009*r,"c07f52",0,s*29+a)
 tube(x,y+.022,z+.087*r,.053*r,.023,RUBY)

func _mailbox():
 var x=2.37
 var z=.82
 tube(x,.798,z,.397,1.57,RUBY)
 for y in [.124,1.51]:
  tube(x,y,z,.447,.193,INK)
  tube(x,y+.129,z,.456,.056,BRASS)
 oval(x,1.674,z,.468,.235,.468,RUBY)
 tube(x,1.927,z,.084,.076,BRASS)
 b(x,1.23,z+.393,.582,.239,.103,BRASS)
 b(x,1.23,z+.453,.51,.105,.033,DARK)
 b(x,.791,z+.384,.354,.287,.106,WHITE)
 for s in [-1,1]:b(x+.083*s,.836,z+.448,.204,.021,.018,RUBY,29*s)

func _lamp(x):
 tube(x,3.926,.14,.023,2.64,INK)
 tube(x,2.949,.14,.118,.242,BRASS)
 tapered(x,2.82,.14,.284,.149,INK)
 glow.oval(x,2.551,.14,.222,.31,.222,"fff1b4")
 for s in [-1,1]:
  tube(x,2.554+s*.207,.14,.203,.048,BRASS)
  tube(x+s*.223,2.56,.14,.017,.45,INK)
 oval(x,2.265,.14,.098,.069,.098,BRASS)

func _plant(x,y,z,s):
 tapered(x,y+.237*s,z,.327*s,.475*s,"993c22")
 tube(x,y+.45*s,z,.33*s,.089*s,"d4713d")
 tube(x,y+.493*s,z,.313*s,.029*s,DARK)
 for i in 12:
  var a=i*137.51
  var tilt=26.+i*4.
  var size=(.24+.14*sin(i*.68))*s
  oval(x+sin(deg_to_rad(a))*.31*s,y+.564*s+size,z+cos(deg_to_rad(a))*.31*s,.114*s,size+.124*s,.069*s,["43844c","1e6651","77aa47","95bb52"][i%4],-tilt,a-90.)

func door(s):
 # Relief in two halves with every piece kept on one sliding slab.
 b(1.28*s,0,0,2.56,2.96,.15,"6c3326")
 for i in 6:
  var y=(i-2.5)*.462
  b(1.25*s,y,.081,2.44,.448,.09,STONE[i%5])
  b(1.18*s,y,.132,.193,.437,.025,"834130")
  b(1.18*s,y,.156,.138,.138,.027,BRASS,45)
  b(1.91*s,y,.15,.29,.29,.034,"995032",45)
  b(1.91*s,y,.176,.217,.217,.037,"cc7935",45)
 for x in [.065,1.035,1.325]:
  b(x*s,0,.157,.048,2.89,.061,INK)
  b((x+.034)*s,0,.196,.019,2.89,.021,BRASS)
 for i in 20:
  var a=(i-9.5)*PI/20.
  var t=s*rad_to_deg(a)
  var dx=s*cos(a)
  var dy=sin(a)
  for band in [[.943,.157,.069,"88402c"],[.887,.145,.049,BRASS],[.816,.137,.096,INK],[.49,.079,.049,BRASS]]:
   b(dx*band[0],dy*band[0],.169,band[2],band[1],.086,band[3],t)
  b(dx*.645,dy*.645,.153,.39,.076,.038,INK,t)
  if i%2==0:
   b(dx*.618,dy*.618,.201,.168,.125,.082,BRASS,t+45)
   b(dx*.751,dy*.751,.205,.04,.04,.082,BUTTER,t+45)
  b(dx*.238,dy*.238,.183,.471,.075,.136,"fdc054",t)
 return _mesh()
