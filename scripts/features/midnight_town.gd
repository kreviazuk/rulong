extends "res://scripts/features/decor_room.gd"

# Bellwick is one lit diorama and one batch of self-lit details. No per-window
# lights. The separate moving train and actors share the pavement's y=0.
const Painter=preload("res://scripts/features/decor_room.gd")
const INK="1d2449"
const SLATE="31406b"
const BRASS="e69a4c"
const HONEY="ffcb73"
const CREAM="fff0cb"
const EMBER="ff9443"
const MINT="65d8c5"
const BERRY="dc4044"
const ROUND=4
const HIP=5
const SPIRE=6
const GABLE=7
var glow

func build(_host=null,_view_size=null,_theme=null):
 if get_child_count()>0:return
 camera.free()
 _primitives()
 glow=Painter.new()
 glow.camera.free()
 glow._primitives()
 glow.mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for spec in [[36,1.0],[4,.66],[4,.08]]:
  var shape=CylinderMesh.new()
  shape.height=1.
  shape.radial_segments=spec[0]
  shape.rings=0
  shape.top_radius=spec[1]
  shape.bottom_radius=1.
  var data=shape.surface_get_arrays(0)
  if spec[0]==4:
   # Align the four corners first, so the width and depth scale independently.
   var turn=Transform3D(Basis(Vector3.UP,PI/4),Vector3.ZERO)
   data[Mesh.ARRAY_VERTEX]=turn*data[Mesh.ARRAY_VERTEX]
   data[Mesh.ARRAY_NORMAL]=turn*data[Mesh.ARRAY_NORMAL]
  shapes.append(data)
 var gable=PrismMesh.new()
 gable.size=Vector3.ONE
 shapes.append(gable.surface_get_arrays(0))
 glow.shapes=shapes
 _harbour()
 _platform()
 _post_office(-5.)
 _belfry()
 _cafe(5.)
 _gardens()
 for painter in [self,glow]:
  var item=MeshInstance3D.new()
  item.mesh=painter._mesh()
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(item)
 glow.free()
 glow=null

func _disc(painter,x,y,z,r,d,tone):
 painter.stamp(ROUND,Vector3(x,y,z),Vector3(r,d,r),tone,Vector3(90,0,0))

func _roof(kind,x,y,z,w,h,d,tone):
 stamp(kind,Vector3(x,y,z),Vector3(w*.707107,h,d*.707107),tone,Vector3.ZERO)

# House fronts are at z=-1.15. Each layer projects towards +Z.
func _window(x,y,w,h,frame):
 b(x,y,-1.13,w+.14,h+.16,.11,frame)
 glow.b(x,y,-1.065,w,h,.05,HONEY)
 glow.b(x,y+.35*h,-1.033,w,.3*h,.014,EMBER)
 b(x,y,-1.01,.046,h,.05,frame)
 b(x,y+.19*h,-1.01,w,.05,.05,frame)
 b(x,y-h*.5-.065,-1.02,w+.23,.095,.24,CREAM)

func _door(x,tone,trim):
 b(x,.96,-1.11,1.,1.84,.15,trim)
 b(x,.96,-1.02,.8,1.68,.065,tone)
 glow.b(x,1.31,-.981,.61,.68,.025,HONEY)
 b(x,1.31,-.96,.045,.68,.05,trim)
 b(x,1.43,-.96,.61,.05,.05,trim)
 b(x,.51,-.973,.6,.48,.04,trim)
 b(x,.51,-.947,.51,.4,.04,tone)
 oval(x+.29,.83,-.91,.052,.052,.055,GOLD)
 b(x,.06,-1.,1.33,.12,.68,"bdb3ae")
 b(x,.132,-1.15,1.18,.062,.39,"ecc994")

func _post_office(x):
 # Cranberry post office with a folded envelope on the gable.
 b(x,1.2,-2.56,3.52,2.4,2.82,BERRY)
 b(x,.21,-2.56,3.63,.42,2.91,"963446")
 b(x,.44,-2.56,3.69,.09,2.94,CREAM)
 for s in [-1,1]:
  for i in range(6):
   b(x+1.65*s,.62+i*.30,-1.15,.26 if i%2==0 else .18,.27,.19,"ffd393")
  _window(x+1.06*s,1.28,.68,1.05,"6f2e3c")
 _door(x,"227276",CREAM)
 b(x,2.32,-2.56,3.72,.2,3.05,"ffce8c")
 stamp(GABLE,Vector3(x,3.02,-2.55),Vector3(3.65,1.28,2.84),"b12e41",Vector3.ZERO)
 for s in [-1,1]:
  b(x+s,3.03,-2.49,2.52,.25,3.42,"127181",-35*s)
  b(x+s,3.02,-.755,2.54,.16,.12,MINT,-35*s)
  for j in 8:
   b(x+s*1.064,3.137,-.89-j*.449,2.51,.065,.059,"21969e",-35*s)
  b(x+1.98*s,2.34,-2.49,.16,.16,3.5,"16536b")
 tube(x,3.76,-2.49,.105,3.57,"45b7b3",0,90)
 b(x-1.16,3.41,-3.17,.42,1.12,.48,"953747")
 b(x-1.16,3.98,-3.17,.57,.18,.63,"efd29d")
 b(x,2.835,-1.175,1.44,.84,.18,"82283c")
 glow.b(x,2.835,-1.07,1.27,.68,.064,CREAM)
 for s in [-1,1]:
  b(x+s*.3,2.955,-1.02,.76,.063,.046,BERRY,34*s)
  b(x+s*.435,2.65,-1.02,.48,.059,.046,BERRY,-36*s)
 # Standalone pillar box with cap, brass mail slot and pickup notice.
 var p=x-1.27
 tube(p,.083,-.865,.30,.166,INK)
 tube(p,.599,-.865,.242,.91,"ff3439")
 tube(p,1.055,-.865,.304,.095,"a52538")
 oval(p,1.11,-.865,.292,.147,.292,"ff4940")
 b(p,.855,-.619,.342,.133,.068,GOLD)
 b(p,.85,-.581,.29,.079,.03,INK)
 b(p,.531,-.617,.23,.23,.053,CREAM)
 for j in 3:b(p,.594-j*.052,-.583,.164,.022,.02,BERRY)

func _belfry():
 # Brass-trimmed clock case with a flared stone foot and an open bell arch.
 b(0,1.175,-2.385,2.47,2.35,2.47,"374c81")
 b(0,3.21,-2.385,2.13,1.93,2.47,SLATE)
 for s in [-1,1]:
  b(1.1*s,1.19,-1.16,.25,2.38,.28,"6983a4")
  b(.953*s,3.21,-1.16,.162,1.88,.15,"6a83a5")
  for y in [.184,.422,2.113]:
   b(1.1*s,y,-1.16,.36,.175,.36,BRASS if y>.3 else INK)
 for y in [2.28,4.136]:
  b(0,y,-2.385,2.76,.215,2.87,INK)
  b(0,y+.09,-2.385,2.7,.082,2.83,HONEY)
 b(0,.061,-1.02,1.99,.122,.75,"8595b0")
 b(0,.152,-1.14,1.79,.084,.51,"bdbfcb")
 _disc(self,0,1.236,-1.095,.839,.185,BRASS)
 b(0,.707,-1.108,1.678,1.055,.185,BRASS)
 _disc(self,0,1.236,-.99,.72,.115,INK)
 b(0,.707,-1.003,1.44,1.055,.115,INK)
 tube(0,1.749,-.88,.055,.332,BRASS)
 glow.oval(0,1.27,-.88,.318,.382,.172,HONEY)
 glow.stamp(3,Vector3(0,1.155,-.88),Vector3(.393,.41,.188),HONEY,Vector3.ZERO)
 stamp(1,Vector3(0,.93,-.88),Vector3(.446,.105,.209),GOLD,Vector3.ZERO)
 glow.oval(0,.821,-.893,.126,.126,.126,EMBER)
 for s in [-1,1]:
  b(.52*s,1.41,-.889,.05,.213,.067,GOLD,-41*s)
  b(.538*s,1.167,-.889,.052,.146,.067,GOLD,-70*s)
 _disc(self,0,3.217,-1.093,.952,.245,INK)
 _disc(self,0,3.217,-.946,.889,.105,BRASS)
 _disc(glow,0,3.217,-.875,.78,.057,HONEY)
 _disc(glow,0,3.217,-.841,.608,.022,"ffe4a1")
 for i in 12:
  var a=i*TAU/12
  b(.674*sin(a),3.217+.674*cos(a),-.814,.061,.16 if i%3==0 else .102,.06,INK,-30*i)
 # Both hands point exactly to XII.
 b(0,3.414,-.766,.118,.399,.049,INK)
 b(0,3.507,-.76,.06,.568,.05,INK)
 b(0,3.77,-.759,.104,.104,.047,INK,45)
 tube(0,3.217,-.725,.11,.07,INK,0,90)
 tube(0,3.217,-.682,.054,.034,GOLD,0,90)
 _roof(HIP,0,4.423,-2.385,2.91,.42,3.02,"236184")
 _roof(SPIRE,0,4.929,-2.385,2.02,.764,2.12,"213762")
 tube(0,5.276,-2.385,.057,.35,BRASS)
 _disc(glow,0,5.475,-2.385,.243,.097,"ffe098")
 _disc(self,.091,5.551,-2.323,.201,.062,INK)

func _cafe(x):
 # Honey-brick café, dark tiled mansard and striped scalloped awning.
 b(x,1.276,-2.56,3.69,2.552,2.82,"f59539")
 b(x,.26,-2.56,3.77,.52,2.9,"9a4434")
 for s in [-1,1]:
  b(x+1.73*s,1.302,-1.161,.214,2.471,.211,"ffc576")
  _window(x+1.065*s,1.259,.881,1.244,"6f3832")
 _door(x,"9d4030","ffc76b")
 b(x,2.5,-2.56,4.03,.219,3.27,"863848")
 _roof(HIP,x,2.988,-2.56,4.11,.838,3.33,"b95146")
 b(x,3.436,-2.56,2.855,.125,2.332,"e97747")
 b(x+1.,3.604,-2.961,.44,.669,.506,"a64d39")
 b(x+1.,3.97,-2.961,.577,.157,.649,"ffd080")
 for i in 13:
  var px=x+(i-6)*.293
  var color="e44039" if i%2==0 else CREAM
  b(px,2.198,-.981,.295,.107,.82,color,0,0,32)
  b(px,1.932,-.64,.294,.18,.087,color)
  oval(px,1.846,-.64,.148,.114,.046,color)
 _disc(self,x,2.94,-.951,.742,.392,BRASS)
 _disc(self,x,2.94,-.731,.66,.103,"55293a")
 _disc(glow,x+.282,2.84,-.666,.16,.067,CREAM)
 _disc(self,x+.282,2.84,-.627,.077,.039,"55293a")
 glow.b(x,2.851,-.648,.573,.315,.08,CREAM)
 glow.oval(x,2.7,-.648,.29,.141,.057,CREAM)
 glow.b(x,2.53,-.648,.745,.051,.066,HONEY)
 for i in 3:
  var px=x-.17+i*.17
  glow.b(px,3.133,-.648,.045,.159,.047,CREAM,17)
  glow.b(px,3.272,-.648,.045,.155,.047,CREAM,-17)

func _platform():
 b(0,-.465,-1.161,36.,.818,7.882,"343960")
 # Warm patches on the flagstones beneath doors and lamp posts.
 for row in 8:
  var z=-.929+row*.445
  for col in 40:
   var x=(col-19.5)*.9+(.45 if row%2 else 0.)
   var tone=Color("667198").lerp(Color("99a3bd"),.5+.49*sin(76*col+23*row))
   var distance=Vector2(fposmod(x+1.25,2.5)-1.25,z+.78).length()
   if abs(x)<8.:tone=tone.lerp(Color("ffb162"),.68*maxf(0.,1.-distance*.55))
   b(x,-.043,z,.884,.086,.43,tone)
 b(0,-.028,2.39,36.,.05,.08,"ffcc77")
 b(0,-.135,2.61,36.,.27,.34,"515675")
 for i in range(-18,18):
  b(i+.5,-.035,2.613,.985,.07,.321,"f1bf76")
  for j in 3:
   b(i+.17+.33*j,-.01,2.642,.172,.018,.06,"fff1af")
 # Platform ends at z=2.78. The train wheels ride on the two railheads.
 b(0,-.522,3.84,36.,.418,2.122,"252945")
 for i in range(-33,34):
  b(i*.53,-.265,3.8,.263,.156,1.75,"674550")
 for z in [3.32,4.28]:
  b(0,-.14,z,36.,.136,.076,"484566")
  b(0,-.041,z,36.,.082,.136,"9caac4")
 b(0,-.435,4.915,36.,.46,.183,SLATE)
 b(0,-.217,4.915,36.,.059,.244,"8b83a1")

func _harbour():
 b(0,-1.13,-.8,76.,.354,52.,"164175")
 for i in 126:
  var x=sin(i*87.)*18.
  var z=(-5.3 if i%2 else 5.1)+sin(i*46.)*2.7+(-2.8 if i%2 else 2.8)
  b(x,-.934,z,.16+.69*absf(sin(i*45.)),.023,.089,["2d6691","4589ad","1c5582"][i%3])
 # The lamps across the bay cast broken, foreshortened reflections.
 for i in 11:
  var x=(i-5)*2.53
  for j in 6:
   glow.b(x+.19*sin(i*73.+j*17.),-.909,-9.78+.64*j,.16+.34*absf(sin(j*52.+i)),.023,.077,["cc7853","5799c1","eeb758"][i%3])
 for i in range(-7,8):
  oval(i*4.21,-1.56,-19.15,4.28,3.77+1.48*sin(i*71.),4.65,"23305b")
  oval(i*3.82+1.68,-1.55,-14.763,3.69,2.55+.63*cos(i*19.),3.387,"1a3256")
 for i in range(-14,15):
  var x=i*1.51
  var y=.34+.43*sin(7.*i)
  var z=-11.87-.57*cos(51.*i)
  b(x,y-.59,z,1.24,1.74,1.4,["414678","374067","3f5584"][posmod(i,3)])
  _roof(SPIRE,x,y+.685,z,1.516,.78,1.68,"1a254c")
  for s in [-1,1]:
   glow.b(x+.277*s,y-.27,z+.726,.19,.326,.076,["ffb567","81bbc8","af7e65"][posmod(i+s,3)])

func _gardens():
 for s in [-1,1]:
  var x=2.542*s
  _lantern(x,-1.232)
  _lantern(7.803*s,-.413)
  for i in 7:
   var px=x+(i-3)*.228
   oval(px,.158,-1.328,.226,.21+.065*sin(i*62.),.312,["17686a","388671"][i%2])
   for k in 2:
    oval(px+.067*k,.277+.092*sin(i*42.+k),-1.099+.096*k,.083,.075,.086,["ff8c78","ffe3a8","efa749"][posmod(i+k,3)])
  for i in 8:
   var px=(7.88+i*1.289)*s
   _pine(px,-2.95+sin(i*71.),2.428+1.525*absf(sin(i*74.51)))
   oval(px,.198,-1.54,1.083,.624,.932,["23516a","205969"][i%2])
  # A drooping festoon between the neighbouring eaves.
  for offset in [1.209,3.694]:
   tube(offset*s,2.932,-2.006,.043,1.294,BRASS)
   oval(offset*s,3.605,-2.006,.087,.11,.087,HONEY)
  for i in 9:
   var px=(1.246+.306*i)*s
   var y=2.834+.041*(i-4)*(i-4)
   b(px,y,-2.006,.343,.038,.058,INK,(i-4)*3.89*s)
   b(px,y-.082,-2.006,.047,.16,.05,BRASS)
   glow.oval(px,y-.194,-2.,.073,.094,.076,[HONEY,MINT,"ff9265"][i%3])

func _lantern(x,z):
 tube(x,.128,z,.206,.256,INK)
 tapered(x,.355,z,.164,.246,SLATE)
 tube(x,1.031,z,.082,1.418,INK)
 for y in [.469,1.588,1.705]:tube(x,y,z,.119,.079,BRASS)
 b(x,1.796,z,.442,.095,.442,INK)
 glow.b(x,2.04,z,.336,.418,.336,HONEY)
 glow.b(x,1.901,z,.35,.113,.35,EMBER)
 for s in [-1,1]:b(x+s*.17,2.04,z+.17,.036,.446,.036,INK)
 _roof(SPIRE,x,2.363,z,.624,.241,.624,INK)
 oval(x,2.511,z,.068,.087,.068,GOLD)

func _pine(x,z,h):
 tapered(x,.724,z,.209,1.448,"604259")
 for i in 3:
  var r=h*(.259-.041*i)
  oval(x,h*(.355+.202*i),z,r,h*.279,r,["163f54","146363","29817a"][i])
 for i in 8:
  var dx=.165*h*sin(63.*i)
  glow.oval(x+dx,h*(.38+.048*i),z+.194*h,.041,.043,.04,[HONEY,MINT][i%2])
