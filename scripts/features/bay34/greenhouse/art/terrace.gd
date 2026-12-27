extends "botany.gd"

const SEA=preload("res://assets/coast/bay34/greenhouse/art/bay.gdshader")
const GLASS=preload("res://assets/coast/bay34/greenhouse/art/glass.gdshader")
const FRAME="286467"
const OAK="ae6038"
const GOLD="dda347"
var sea=ShaderMaterial.new()
var glass=ShaderMaterial.new()
var shutters=[]
var yacht
var drips

func build(root,mat):
 # Two rows of planked staging on cast iron trestles. Keep the passage in front open.
 for i in 2:
  var y=.79 if i==0 else 0.
  var z=-1.13 if i==0 else 1.
  for j in 5:
   box(Vector3(0,y-.069,z+.374*(j-2)),Vector3(8.41,.138,.365),["d69052","d48e54","df9857"][j%3],BENCH)
  box(Vector3(0,y-.187,z+.821),Vector3(8.22,.137,.138),OAK,WOOD)
  box(Vector3(0,y-.134,z+.902),Vector3(8.22,.039,.042),GOLD,GLAZE)
  for x in [-3.84,-1.41,1.41,3.84]:
   box(Vector3(x,y*.5-.8,z+.633),Vector3(.144,1.42+y,.148),FRAME)
   box(Vector3(x,y-.303,z+.693),Vector3(.221,.145,.248),GOLD,GLAZE)
 for j in 9:box(Vector3(0,-1.52,.68*j-1.8),Vector3(10,.1,.666),"a77258",WOOD)
 # Painted brass-capped greenhouse uprights and a raked glass roof.
 for x in [-4.26,4.26]:
  for z in [-2.27,1.94]:
   box(Vector3(x,.927,z),Vector3(.15,4.87,.15),FRAME)
   for y in [.0,1.,2.68,3.11]:
    box(Vector3(x,y,z),Vector3(.191,.077,.191),GOLD,GLAZE)
 for y in [-.05,1.13,3.09]:
  box(Vector3(0,y,-2.27),Vector3(8.54,.095,.14),FRAME)
  box(Vector3(0,y+.057,-2.24),Vector3(8.54,.036,.14),GOLD,GLAZE)
 for i in 5:
  var x=(i-2)*2.13
  rod(Vector3(x,3.09,-2.27),Vector3(x,3.88,2.03),.072,FRAME)
  if i%2:box(Vector3(x,2.14,-2.27),Vector3(.061,1.887,.105),FRAME)
 for j in 23:rod(Vector3((j-11)*.371,0,-2.27),Vector3((j-11)*.371,1.13,-2.27),.022,FRAME)
 for side in [-1.,1.]:
  var x=side*3.78
  rod(Vector3(x,3.28,-1.44),Vector3(x,2.36,-1.44),.018,FRAME)
  spin(Vector3(x,2.296,-1.44),[Vector2(.31,-.114),Vector2(.307,-.08),Vector2(.138,.067),Vector2(.058,.122)],GOLD,24,GLAZE)
  ball(Vector3(x,2.16,-1.44),Vector3(.29,.307,.284),"ffdb7a",LAMP,Basis.IDENTITY,12)
  # Trailing ivy on the sides of the frame.
  for j in 3:
   var foot=Vector3(x+.17*side,3.2,-.82+j*.39)
   for k in 8+j*2:
    var next=foot+Vector3(.051*sin(k*1.4+j),-.183,.05*cos(k))
    rod(foot,next,.019,STALK)
    leaf(foot,1.23+1.36*pow(-1.,k+j),.29,.25,-.24,MINT[(j+k)%4])
    foot=next
 add(root,mat,"Balcony")
 for side in [-1,1]:
  var window=Node3D.new()
  root.add_child(window)
  window.position=Vector3(2.13*side,3.04,-2.25)
  for y in [-.023,-1.836]:box(Vector3(side*1.041,y,0),Vector3(2.075,.061,.065),FRAME)
  for x in [.032,2.052]:box(Vector3(side*x,-.93,0),Vector3(.053,1.86,.065),FRAME)
  box(Vector3(side*1.014,-1.73,.061),Vector3(.287,.042,.046),GOLD,GLAZE)
  add(window,mat,"Frame")
  box(Vector3(side*1.04,-.931,0),Vector3(2.03,1.795,.005),CREAM)
  add(window,glass,"Glass",false)
  shutters.append(window)
 glass.shader=GLASS
 box(Vector3(0,2.13,-2.28),Vector3(4.17,1.793,.005),CREAM)
 box(Vector3(0,3.48,-.11),Vector3(8.52,.005,4.3),CREAM,MATTE,Basis(Vector3.RIGHT,-.18))
 add(root,glass,"Skylight",false)
 # All eleven louvres share a surface. Their pivots are recovered
 # in workshop.gdshader from the spacing between slats.
 for j in 11:
  box(Vector3(0,j*.062,j*.324),Vector3(8.35,.016,.284),"efc483" if j%2 else "fff3c9",VENT)
 add(root,mat,"Louvres",false).position=Vector3(0,3.012,-2.12)
 _seascape(root,mat)

func _seascape(root,mat):
 sea.shader=SEA
 var water=MeshInstance3D.new()
 water.mesh=PlaneMesh.new()
 water.mesh.size=Vector2(230,120)
 water.material_override=sea
 water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 water.position=Vector3(0,-3.61,-57.)
 root.add_child(water)
 for j in 15:
  var x=(j-7)*7.
  var h=5.+3.4*sin(j*1.17)+1.5*cos(j*2.41)
  ball(Vector3(x,-4,-71),Vector3(23,h*2.,16),"76a9b6",DISTANT,Basis.IDENTITY,12)
 for j in 7:
  ball(Vector3(12.+j*2.1,-3.86,-39),Vector3(13,5.+sin(j)*2.,8),"598e88",DISTANT,Basis.IDENTITY,12)
 for j in 6:
  ball(Vector3(-9.-j*1.61,-4.11,-25),Vector3(6.,3.92+sin(j),6.),"509384",DISTANT,Basis.IDENTITY,12)
 for j in 4:
  var p=Vector3(-10.,-2.26+.846*j,-25.)
  rod(p,p+Vector3.UP*.846,.69-j*.058,CREAM if j%2==0 else "e75d38",DISTANT,14,.632-j*.058)
 disk(Vector3(-10.,1.11,-25.),.831,.191,FRAME,DISTANT)
 disk(Vector3(-10.,1.302,-25.),.448,.674,"ffdf6b",LAMP)
 rod(Vector3(-10.,1.966,-25.),Vector3(-10.,2.58,-25.),.752,"dd5838",DISTANT,14,.075)
 add(root,mat,"Headland",false)
 ball(Vector3.ZERO,Vector3(2.35,.51,.742),"fff4cc",DISTANT,Basis.IDENTITY,12)
 rod(Vector3.ZERO,Vector3.UP*2.93,.038,FRAME)
 for s in [-1.,1.]:
  var h=2.67 if s<0 else 2.17
  var color=tint(CREAM if s<0 else "f4a458",DISTANT)
  var i=positions.size()
  for p in [Vector3(s*.058,.38,0),Vector3(s*.062,h,0),Vector3(s*1.07,.38,.23),Vector3(s*.058,.38,0)]:
   point(p,Vector3.BACK,color)
  face(i,i+1,i+2,i+3)
 yacht=add(root,mat,"Sunfish",false)
 yacht.position=Vector3(6.,-3.48,-29.)
 for j in (48 if detail==0 else 119):
  var p=Vector3(-6.+fmod(7.693*j,12.),fmod(j*2.891,7.),-3.-fmod(j*1.97,3.))
  rod(p,p+Vector3(.043,.221,0),.008,"b4edfa",DISTANT,3)
 drips=add(root,mat,"Shower",false)

# The can is modelled about its grip, not the pot origin. Water starts at
# the transformed rose, so short tilts and full pours share a trajectory.
const ROSE=Vector3(-.836,.185,0)
var can
var stream
func tools(root,mat):
 var enamel="2fa798"
 spin(Vector3.ZERO,[Vector2(0,-.246),Vector2(.306,-.246),Vector2(.331,-.204),
  Vector2(.317,.172),Vector2(.28,.217),Vector2(.208,.21),Vector2(.193,.164),
  Vector2(.168,.085),Vector2(0,.078)],enamel,24,GLAZE)
 for y in [-.21,.112]:
  rod(Vector3.UP*y,Vector3.UP*(y+.031),.334,GOLD,GLAZE,24)
 rod(Vector3(-.252,-.133,0),ROSE,.114,enamel,GLAZE,14,.043)
 var tip=Vector3(-.748,.153,0)
 rod(tip,ROSE,.057,GOLD,GLAZE,16,.136)
 var last=Vector3(.29,-.173,0)
 for j in range(1,13):
  var p=Vector3(.29+.261*sin(PI*j/12),-.173+.369*j/12.,0)
  rod(last,p,.041,enamel,GLAZE,9)
  last=p
 for j in 6:
  var a=TAU*j/6.
  ball(Vector3(.079*cos(a),.078*sin(a)-.031,.323),Vector3(.095,.097,.044),CREAM)
 ball(Vector3(0,-.032,.344),Vector3(.082,.081,.032),GOLD)
 # A rounded garden glove. The ribbed cuff closes with a turned
 # hem, so the silhouette stays self-contained from either side.
 var glove="ffac39"
 var leather="ffca65"
 ball(Vector3(.59,.012,-.022),Vector3(.505,.415,.329),glove,MATTE,Basis.IDENTITY,14)
 ball(Vector3(.622,.035,.056),Vector3(.328,.322,.187),leather,MATTE,Basis.IDENTITY,12)
 for j in 4:
  ball(Vector3(.453,.119-j*.079,.084),Vector3(.236,.112,.157),leather,MATTE,Basis.IDENTITY,10)
 ball(Vector3(.544,.102,.153),Vector3(.284,.151,.147),glove,MATTE,Basis(Vector3.BACK,-.51),10)
 var axis=Basis(Vector3.BACK,-PI*.5)
 spin(Vector3(.715,0.,0.),[Vector2(.162,-.036),Vector2(.213,0),Vector2(.212,.084),
  Vector2(.188,.132),Vector2(.11,.143),Vector2(0,.145)],"358389",16,MATTE,axis)
 for j in 16:
  var a=TAU*j/16.
  ball(Vector3(.759,.206*cos(a),.206*sin(a)),Vector3(.123,.029,.029),"83c2af",MATTE,Basis.IDENTITY,6)
 spin(Vector3(.715,0.,0.),[Vector2(.182,-.052),Vector2(.218,-.035),Vector2(.217,-.015),Vector2(.186,.0)],CREAM,16,MATTE,axis)
 can=add(root,mat,"CopperRose",false)
 # Keep the drop paths in one mesh. The shader advances each bead
 # independently along a short parabola and kicks up the last few.
 for j in 31:
  var a=j*2.4
  var r=.034+.034*(j%3)
  ball(Vector3(cos(a)*r,float(j)*.125,sin(a)*r),Vector3(.037,.067,.036),"73d9ff" if j%3 else "efffff",DROP,Basis.IDENTITY,6)
 stream=add(root,mat,"Spray",false)
 stream.custom_aabb=AABB(Vector3(-.82,-1.5,-.44),Vector3(1.64,1.6,.88))
