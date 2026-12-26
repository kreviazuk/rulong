extends "res://scripts/features/decor_room.gd"

# The field guide and the reef look along -Z. Only hinged parts move here.
# World position, facing and drift all belong to the caller.
const SIDES=[-1,1]
const INK="20243a"
const PEARL="fffbdf"
const ROSE="ff897f"
const ORANGE="ff711b"
const MARIGOLD="ffca19"
const TURQUOISE="40c59d"
const VIOLET="ab61ce"
const LILAC="d68ee8"
const RUBY="e73b2c"
var _model:Node3D
var _eyes:MeshInstance3D
var _bell:MeshInstance3D
var _hinges=[]
var _id=0

func _init():
 camera.free()
 _primitives()
 mat.roughness=.58
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=20
 ball.rings=11
 shapes.append(ball.surface_get_arrays(0))

func build_animal(id:int):
 if is_instance_valid(_model):_model.free()
 _id=id
 _hinges.clear()
 _eyes=null
 _bell=null
 _model=Node3D.new()
 add_child(_model)
 match id:
  0,1:_fish(id==1)
  2:_star()
  3:_turtle()
  4:_octopus()
  5:_seahorse()
  6:_ray()
  7:_jellyfish()
  8:_crab()
 animate(0.)

func _part(pivot=Vector3.ZERO):
 var part=MeshInstance3D.new()
 part.mesh=_mesh()
 part.position=pivot
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _model.add_child(part)
 return part

func _hinge(part,swing,speed,phase=0.):
 _hinges.append([part,part.rotation,swing,speed,phase])

func animate(t:float):
 for h in _hinges:
  h[0].rotation=h[1]+h[2]*sin(h[3]*t+h[4])
 if _eyes:
  var blink=absf(fposmod(t+_id*.713,3.87)-2.54)
  _eyes.scale.y=lerpf(.1,1.,smoothstep(.012,.108,blink))
 if _bell:
  var breath=sin(t*3.)
  _bell.scale=Vector3(1.-breath*.041,1.+breath*.06,1.-breath*.041)

func _round(x,y,z,w,h,d,color,tilt=0.):
 stamp(4,Vector3(x,y,z),Vector3(w,h,d),color,Vector3(0,0,tilt))

# Sweep elliptical cross sections along an XY curve. Each control point holds
# x, y and radius. Stripes share the skin's normals and need no floating decals.
func _sweep(path,tint,z=0.,depth=.82,steps=3,sides=12):
 var line=PackedVector3Array()
 for i in range(path.size()-1):
  var a=path[maxi(i-1,0)]
  var d=path[mini(i+2,path.size()-1)]
  for j in steps:
   line.append(path[i].cubic_interpolate(path[i+1],a,d,float(j)/steps))
 line.append(path.back())
 var bands=tint is Array
 for i in line.size():
  var point=line[i]
  var delta=line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
  var tangent=Vector3(delta.x,delta.y,0.)
  var slope=delta.z/maxf(.0001,tangent.length())
  tangent=tangent.normalized()
  var across=Vector3(-tangent.y,tangent.x,0.)
  var offset=vertices.size()
  var band=mini(i/steps,path.size()-2)
  var paint=Color(tint[band] if bands else tint)
  var color=paint.lerp(paint.srgb_to_linear(),.54).darkened(.055)
  for j in sides:
   var angle=j*TAU/sides
   var v=across*cos(angle)
   var w=Vector3.BACK*sin(angle)
   vertices.append(Vector3(point.x,point.y,z)+(v+w*depth)*maxf(.0002,point.z))
   normals.append((v+w/depth-tangent*slope).normalized())
   colors.append(color)
   if i:
    var p=offset+j
    var q=offset+(j+1)%sides
    indices.append_array(PackedInt32Array([p-sides,p,q-sides,q-sides,p,q]))

# A separate pair of eyes can blink together without squashing the cheeks.
func _face(x,y,z,separation,r):
 for dx in ([0] if separation==0 else SIDES):
  var u=dx*separation
  _round(u,0,0,r*1.12,r*1.24,r*.69,PEARL)
  _round(u,.01*r,r*.27,r,r*1.13,r*.73,INK)
  oval(u+.07*r,-.53*r,r*.82,.51*r,.26*r,.127*r,"5c96b4")
  oval(u-.32*r,.39*r,r*.94,.34*r,.34*r,.13*r,"ffffff")
  oval(u+.39*r,-.21*r,r*.99,.149*r,.149*r,.07*r,WHITE)
 _eyes=_part(Vector3(x,y,z))

func _smile(x,y,z,r):
 _sweep([Vector3(x-r,y,.007),Vector3(x-r*.72,y-r*.32,.016),
   Vector3(x,y-r*.52,.015),Vector3(x+r*.75,y-r*.27,.015),Vector3(x+r,y,.006)],INK,z,1.,2,8)

func _fish(butterfly):
 var body=MARIGOLD if butterfly else ORANGE
 var trim="ff9724" if butterfly else "f44c1e"
 var dark="273344"
 var height=.54 if butterfly else .422
 _model.rotation.y=-.17
 # Slender caudal stem, two lobes and fine fin rays.
 for s in SIDES:
  var tilt=-s*35.
  oval(-.216,.095*s,0,.273,.161,.061,dark,tilt)
  oval(-.211,.095*s,.013,.241,.14,.069,body,tilt)
  for i in 3:
   oval(-.226,(.039+i*.055)*s,.076,.115,.009,.008,trim,-s*(10.+i*13))
 oval(-.105,0,.017,.139,.11,.058,body)
 var tail=_part(Vector3(-.505,0,0))
 _hinge(tail,Vector3(0,.49,.092),5.4)
 for s in SIDES:
  var dy=height*s
  _round(-.09,dy*.824,-.04,.401,.18,.068,dark,12*s)
  _round(-.092,dy*.802,-.018,.395,.158,.076,trim,12*s)
  for k in 5:oval(-.338+k*.093,dy*(.88+.033*k),.054,.014,.083,.012,body,-35*s)
 if butterfly:
  _sweep([Vector3(-.65,0,.001),Vector3(-.56,0,.108),Vector3(-.45,.024,.26),
   Vector3(-.22,.043,.466),Vector3(.11,.029,.556),Vector3(.32,.014,.506),
   Vector3(.455,0,.438),Vector3(.63,-.007,.299),Vector3(.692,-.02,.195),
   Vector3(.746,-.056,.116),Vector3(.853,-.071,.082),Vector3(.891,-.079,.002)],
   [PEARL,body,body,body,"ffde2c",body,dark,body,body,trim,trim],0,.55,4,24)
  _round(-.286,.204,.218,.136,.154,.067,PEARL)
  _round(-.286,.204,.242,.099,.119,.064,dark)
  for k in 3:oval(-.093+k*.128,.16,.283-k*.002,.017,.162,.018,"f8a62c",14)
  _smile(.775,-.066,.116,.063)
 else:
  _sweep([Vector3(-.664,0,.001),Vector3(-.571,0,.127),Vector3(-.464,0,.162),
   Vector3(-.316,.012,.26),Vector3(-.124,.016,.36),Vector3(.077,.012,.435),
   Vector3(.233,.004,.456),Vector3(.354,0,.45),Vector3(.448,0,.421),
   Vector3(.629,0,.34),Vector3(.789,-.022,.204),Vector3(.844,-.025,.106),Vector3(.87,-.022,.001)],
   [dark,PEARL,ORANGE,ORANGE,PEARL,ORANGE,ORANGE,PEARL,ORANGE,ORANGE,ORANGE,ORANGE],0,.751,4,24)
  _smile(.752,-.041,.19,.065)
 oval(.524,-.085,.289,.079,.038,.028,ROSE)
 _part()
 _face(.56,.079,.267 if butterfly else .28,0,.116)
 # Pivot just behind the gill cover; the fin overlaps its hinge while beating.
 _round(-.132,-.06,0,.217,.13,.051,dark,22)
 _round(-.115,-.05,.013,.199,.114,.054,trim,22)
 for i in 3:oval(-.146,-.129+.061*i,.067,.122,.011,.009,body,38-i*20)
 _hinge(_part(Vector3(.166,-.065,.354)),Vector3(.22,.27,.215),4.2,.3)

func _star():
 for i in 5:
  var ink="ff729a"
  _sweep([Vector3(0,0,.236),Vector3(0,.19,.216),Vector3(.01,.399,.132),
   Vector3(.031,.574,.073),Vector3(.039,.609,.04),Vector3(.04,.625,.001)],ink,0,.83,4,16)
  for j in 4:
   var r=.047-j*.007
   var h=.18+j*.104
   oval(.01,h,.182-j*.038,r,r,.024,PEARL if j%2 else "ffb18f")
   for s in SIDES:oval(s*(.112-j*.018),h-.04,.174-j*.034,r*.46,r*.46,.02,"cf356e")
  var theta=TAU*i/5.
  var arm=_part(Vector3(-.193*sin(theta),.193*cos(theta),0))
  arm.rotation.z=theta
  _hinge(arm,Vector3(.134,0,.033),1.97,i*2.)
 _round(0,0,0,.41,.406,.261,"ff729a")
 for s in SIDES:oval(.236*s,-.057,.213,.079,.05,.026,"ec3661")
 _smile(0,-.034,.262,.081)
 _part()
 _face(0,.075,.238,.151,.082)

func _turtle():
 _model.rotation.y=-.133
 for s in SIDES:
  # Long front flippers and smaller back paddles on opposite strokes.
  _round(-.156,-.203,0,.144,.327,.079,"31b89c",-43)
  for i in 3:oval(-.123-i*.064,-.158-i*.069,.073,.049,.032,.011,"98e4a5",37)
  var flipper=_part(Vector3(.223,-.117 if s>0 else .16,s*.188))
  if s<0:flipper.rotation.z=-2.06
  _hinge(flipper,Vector3(.27,0,.285),2.96,s*PI*.5)
  _round(-.119,-.105,0,.216,.099,.066,"49bb88",35)
  _hinge(_part(Vector3(-.534,-.033,s*.112)),Vector3(0,0,.175),3.15,s*PI*.5)
 # Shell inlay. Each raised scute follows the tilt of the dome below it.
 _round(-.148,.021,-.025,.624,.448,.365,"fff2a3")
 _round(-.148,.056,-.01,.604,.439,.385,"19785f")
 for k in 8:
  var a=k*TAU/8.
  var u=cos(a)
  var v=sin(a)
  var at=Vector3(-.148+.389*u,.056+.281*v,.262)
  var rot=Vector3(-31*v,26*u,rad_to_deg(a))
  var dims=Vector3(.181,.108+.031*absf(v),.053)
  stamp(4,at,dims,"a6da57" if k%2==0 else "70c958",rot)
  oval(at.x,at.y,.312,.033,.028,.013,"f6e872")
 _round(-.148,.053,.349,.234,.158,.055,"99d452")
 _round(-.148,.063,.376,.177,.113,.043,"5eba63")
 _round(.562,.062,.077,.341,.301,.3,TURQUOISE)
 _round(.622,-.062,.267,.192,.098,.121,"cfed9c")
 for s in SIDES:oval(.632+s*.163,.001,.349,.055,.031,.018,ROSE)
 _smile(.623,-.021,.385,.073)
 _part()
 _face(.63,.093,.345,.115,.071)

func _octopus():
 # Four pairs curling in progressively closer planes. The inner pair hangs
 # down, the outer pair waves up and out, leaving all eight tips visible.
 for s in SIDES:
  for j in 4:
   var reach=[.15,.285,.46,.607][j]
   var rise=[-.517,-.382,-.174,.094][j]
   var root_x=(.055+j*.082)*s
   var path=[Vector3(0,0,.122),Vector3((.03+.05*j)*s,-.209+j*.037,.114),
    Vector3((reach-.079)*s,rise+.073-j*.05,.092),Vector3(reach*s,rise,.067),
    Vector3((reach+.064)*s,rise+.021,.04),Vector3((reach+.077)*s,rise+.089,.001)]
   _sweep(path,["844cb9",VIOLET,VIOLET,VIOLET,LILAC],0,.93,4)
   for k in [1,2,3,4]:
    var p=path[k]
    oval(p.x,p.y,p.z*.92,p.z*.54,p.z*.43,.014,"ffd9be")
   var limb=_part(Vector3(root_x,-.112+j*.041,.226-j*.119))
   _hinge(limb,Vector3(.15,0,.154),2.74+j*.11,j*1.04+s*1.25)
 _round(0,.278,0,.507,.499,.455,VIOLET)
 _round(0,.017,.017,.427,.286,.398,VIOLET)
 for s in SIDES:
  for i in 3:
   oval((.343-i*.092)*s,.486+.069*i,.285,.051-i*.007,.036,.032,LILAC,s*-31)
  oval(.289*s,.088,.339,.084,.037,.041,"fa81aa")
 _round(0,.045,.424,.101,.095,.078,"ed98c1")
 _round(0,.044,.48,.052,.05,.034,"552255")
 _part()
 _face(0,.218,.417,.187,.106)

func _seahorse():
 _model.rotation.y=-.164
 _sweep([Vector3(0,0,.123),Vector3(-.105,-.123,.098),Vector3(-.113,-.29,.087),
   Vector3(.028,-.435,.077),Vector3(.265,-.449,.063),Vector3(.389,-.304,.059),
   Vector3(.331,-.171,.047),Vector3(.228,-.167,.037),Vector3(.192,-.238,.026),
   Vector3(.235,-.274,.018),Vector3(.269,-.256,.001)],"ffae16",0,.95,4)
 _hinge(_part(Vector3(-.197,-.237,0.)),Vector3(0,.138,.146),3.35)
 for i in 3:oval(-.163,-.051+i*.087,0,.182,.072,.041,"ffa02d",42-i*38)
 _hinge(_part(Vector3(-.313,-.097,0)),Vector3(.17,.285,.19),5.2)
 for i in 4:
  oval(-.343+i*.071,.543+i*.046,-.018,.087,.146,.053,"ff8e2a",51-i*13)
 _sweep([Vector3(-.194,-.339,.001),Vector3(-.173,-.252,.153),Vector3(-.079,-.107,.238),
   Vector3(-.103,.08,.217),Vector3(-.224,.27,.173),Vector3(-.157,.45,.144),
   Vector3(-.066,.48,.024)],MARIGOLD,0,.91,4,20)
 _round(.021,-.077,.117,.178,.224,.141,"ffe378",18.)
 for i in 3:oval(.039-i*.019,-.185+i*.091,.25,.1,.014,.012,"fbae27",9.)
 _round(-.034,.418,.01,.346,.287,.276,MARIGOLD)
 _round(.305,.339,.012,.24,.097,.119,"ffc124",-13)
 _round(.511,.291,.027,.06,.117,.139,"ff8c28",-13)
 oval(.548,.28,.13,.029,.068,.029,"b65625",-13)
 oval(-.116,.308,.258,.069,.038,.029,ROSE)
 for i in 4:oval(-.274+i*.017,.073-i*.092,.152,.032,.032,.023,PEARL)
 _part()
 _face(.063,.455,.271,0,.109)

func _ray():
 _sweep([Vector3(0,.145,.117),Vector3(.003,-.029,.084),Vector3(.106,-.243,.046),
  Vector3(.303,-.398,.029),Vector3(.353,-.579,.014),Vector3(.255,-.687,.002)],"5c83ac",-.08,1.,4)
 _hinge(_part(Vector3(0,-.045,0)),Vector3(0,.18,.165),2.92)
 for s in SIDES:
  # Swept-back wings have rounded shoulders and lifted tips.
  _sweep([Vector3(-.131*s,.023,.191),Vector3(.089*s,0,.282),
   Vector3(.343*s,.049,.193),Vector3(.572*s,.11,.093),Vector3(.725*s,.211,.048),
   Vector3(.793*s,.289,.004)],"83b0d0",0,.45,5,18)
  for k in 5:
   var x=.124+k*.107
   var y=.032+k*.018
   var r=.039-k*.003
   oval(s*x,y+.084,.116-k*.02,r,r*.88,.013,"bdecef")
   oval(s*(x+.039),y-.056,.117-k*.021,r*.6,r*.56,.012,"37538b")
  _hinge(_part(Vector3(.164*s,.105,0)),Vector3(.21,0,s*.343),2.67,s*.21)
 _round(0,.163,0,.373,.352,.184,"77a3c9")
 _round(0,.093,.057,.302,.238,.155,"b3eff2")
 for s in SIDES:
  _round(.185*s,.394,.037,.066,.165,.084,"72a5cb",-25*s)
  oval(.24*s,.094,.175,.052,.027,.023,"ed9eb3")
 _smile(0,.079,.214,.106)
 _part()
 _face(0,.216,.188,.149,.079)

func _jellyfish():
 for j in range(-3,4):
  var w=.071 if j%2==0 else .035
  var length=.776-.092*absf(j)+.064*sin(j*4.)
  var path=[]
  for k in 9:
   var u=float(k)/8.
   path.append(Vector3(.056*sin(9.*u+j*1.8),-length*u,w*(.84+.16*cos(k*3.))*(1.-u*u)))
  _sweep(path,"ff89be" if j%2==0 else "9decf6",0,.44,3,10)
  _hinge(_part(Vector3(j*.153,.024,.1 if j%2==0 else -.093)),Vector3(.144,.265,.135),3.+.051*j,j*.92)
 # A pearly bell with a scalloped lower rim and curved highlight.
 _sweep([Vector3(0,-.041,.001),Vector3(0,-.003,.502),Vector3(0,.078,.679),
  Vector3(0,.268,.658),Vector3(0,.487,.564),Vector3(0,.63,.398),
  Vector3(0,.705,.21),Vector3(0,.732,.002)],"cdbbff",0,.683,4,32)
 for i in vertices.size():
  var y=vertices[i].y
  var blue=Color("72dce9").lerp(Color("6376d0"),smoothstep(.118,-.01,y))
  colors[i]=colors[i].lerp(blue,1.-smoothstep(.116,.478,y))
 for j in range(-4,5):
  var x=j*.14
  _round(x,.036+.003*j*j,.403-.0138*j*j,.123,.098,.097,"85e9e7" if j%2 else "bca2ff")
 for i in 5:
  oval(-.415+i*.057,.412+i*.042,.292-i*.009,.044-i*.005,.029,.028,PEARL,34)
 for s in SIDES:oval(.332*s,.23,.408,.083,.037,.022,"ff8db5")
 _smile(0,.216,.479,.078)
 _bell=_part()
 _face(0,.322,.435,.178,.104)
 _eyes.reparent(_bell,false)

func _crab():
 for s in SIDES:
  for i in 4:
   var leg=.171+i*.036
   _sweep([Vector3(0,0,.066),Vector3(leg*s,-.047+i*.027,.072),
     Vector3((leg+.11)*s,-.165+i*.043,.046),Vector3((leg+.149)*s,-.272+i*.065,.003)],"ff6030",0,.96,4)
   _hinge(_part(Vector3((.172+i*.065)*s,-.293+i*.075,.105-i*.066)),Vector3(.185,0,.147),4.6,i*2.36+s*.49)
  # Jointed claws leave a V-shaped opening between the two tips.
  _round(.164*s,.09,0,.219,.097,.078,"bc2e29",28*s)
  _round(.32*s,.226,.029,.205,.191,.158,RUBY,15*s)
  _sweep([Vector3(.367*s,.201,.125),Vector3(.393*s,.363,.116),
    Vector3(.337*s,.478,.07),Vector3(.226*s,.548,.003)],"ff5031",.028,.96,4)
  _sweep([Vector3(.246*s,.198,.118),Vector3(.166*s,.321,.079),
    Vector3(.116*s,.436,.005)],"ff6030",.03,.94,4)
  oval(.413*s,.32,.148,.036,.066,.015,"ffb46b",s*12)
  _hinge(_part(Vector3(.375*s,.041,.027)),Vector3(.136,0,.161),3.58,s*1.79)
 _round(0,-.049,0,.556,.352,.296,RUBY)
 _round(0,-.166,.041,.473,.256,.265,"ff6841")
 for s in SIDES:
  _round(.201*s,.261,0,.083,.156,.078,"dc4129",-16*s)
  _round(.22*s,.357,.019,.171,.174,.148,"ff6237")
  oval(.273*s,-.037,.252,.095,.043,.025,"ffadb0")
  for j in 3:oval((.32+j*.047)*s,.093-j*.043,.2,.023,.021,.02,"ffc977")
 _smile(0,-.051,.301,.109)
 _part()
 _face(0,.372,.143,.219,.12)
