extends "res://scripts/features/decor_room.gd"

# Local metres. The front of the sill is at Z = 0, with the landing at +Z.
# Each moving part gets a single vertex-colour surface, including its fittings.
const Layout=preload("res://scripts/features/coast_home_layout.gd")
const Build=preload("res://scripts/features/lights/build_plan.gd")
const SEA="175956"
const INK="283545"
const BRASS="dd9b48"
const IVORY="fff0d2"
const ROSE="e94757"
const BLUSH="ffb785"
const LEAVES=["28584a","4b833a","6aae53","bdd456"]
const BOARDS=["b77b55","cf9164","c3845a","cd8856"]
const DOORS=["a8472b","346555","185a74","3b515b","933737","215072","41826f","167278"]
var paint=SEA
var villa=false
var plaster="ffe1bb"
var lumber="cb9063"
var night=false
var detail=1

func configure_home(s,q,hour):
 _primitives()
 # Smaller spheres on flower clusters. Keep a smooth outline on the turned pieces.
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=7
 ball.rings=3
 shapes[2]=ball.surface_get_arrays(0)
 var cyl=CylinderMesh.new()
 cyl.radial_segments=22
 cyl.rings=0
 cyl.top_radius=1.
 cyl.bottom_radius=1.
 cyl.height=1.
 shapes[1]=cyl.surface_get_arrays(0)
 detail=q
 night=hour==2
 var data=s.extensions.get("lights",{}).get("build",{})
 villa=data.get("owned",false)
 if villa:
  var type=int(data.style)
  paint=DOORS[type]
  plaster=Build.SITES[type][3]
  lumber=BOARDS[type%4]
 else:
  var upgrade=Layout.upgrades(s)
  var pattern=int(upgrade.get("wall",0))
  paint=[SEA,"357370","a3404b"][pattern]
  plaster=["ffe1bb","def2de","f4c3ba"][pattern]
  lumber=["c78a58","875038","8eaba0"][int(upgrade.get("floor",0))]

func finish(parent,title,x=0.,y=0.,z=0.):
 var part=MeshInstance3D.new()
 part.mesh=_mesh()
 part.name=title
 parent.add_child(part)
 part.position=Vector3(x,y,z)
 return part

func _metal(x,y,z,size,tint=BRASS):
 tube(x,y,z,size,.02,tint,0,90)
 tube(x,y,z+.014,size*.78,.014,"ffd36c",0,90)
 tube(x,y,z+.023,size*.55,.01,tint,0,90)

func _lantern(x):
 b(x,1.72,.12,.116,.339,.12,INK)
 b(x,1.92,.21,.05,.034,.28,INK)
 tube(x,1.858,.32,.022,.145,BRASS)
 tube(x,1.67,.32,.119,.32,"fff3ae")
 for j in [-1,1]:
  for k in [-1,1]:
   tube(x+.081*j,1.675,.32+.081*k,.012,.32,INK)
  tube(x,1.67+j*.151,.32,.154,.044,INK)
  tube(x,1.67+j*.124,.32,.135,.012,BRASS)
 tapered(x,1.865,.32,.162,.089,INK)
 oval(x,1.47,.32,.043,.057,.043,BRASS)

func _bloom(x,y,z,r,tint):
 for j in 5:
  var a=j*TAU/5.
  oval(x+sin(a)*r*.59,y+cos(a)*r*.59,z,r*.41,r*.57,r*.34,tint,-72*j,0,-12)
 oval(x,y,z+.018,r*.43,r*.4,r*.28,"ffbf27")

func _boxflowers(x,z):
 # Stone planters, ceramic glaze, little sprays of ivy and geraniums.
 var w=.78
 b(x,.196,z,w,.36,.58,"bd5a39")
 b(x,.04,z,w+.01,.072,.59,"883128")
 b(x,.346,z,w+.036,.081,.615,"e88651")
 b(x,.298,z,w,.019,.6,"ffbc69")
 b(x,.393,z,w-.07,.027,.51,"542f30")
 for j in 6:
  var a=x+(j-2.5)*.121
  var h=.428+.096*sin(float(j)*3.8+x)
  oval(a,h,z,.14,.18,.186,LEAVES[j%3],j*42)
  oval(a,h+.01,z+.185,.062,.168,.082,LEAVES[j%3+1],j*66)
  if j%2 or detail>0:_bloom(a,h+.099,z+.24,.079,[IVORY,ROSE,BLUSH][j%3])
  if detail>0:
   oval(a,h+.154,z-.019,.151,.061,.097,LEAVES[(j+2)%4],j*48)
   _bloom(a,h+.186,z+.035,.07,[BLUSH,IVORY,ROSE][j%3])

func _vine(x,side):
 for j in (12 if detail>0 else 7):
  var px=x+side*.071*sin(j*1.1)
  var y=2.72-j*.139
  oval(px,y,.165,.097,.17,.046,LEAVES[j%3],27+side*41*sin(j))
  oval(px+side*.11,y+.058,.181,.092,.132,.032,LEAVES[1+j%3],-31+side*j*4)
  if detail>0 and j in [3,6,7]:_bloom(px+.039*side,y,.228,.061,IVORY)

func _inside():
 b(0,1.6,-2.55,10,3.22,.13,plaster)
 for j in 28:
  b(-4.+j*.29,1.75,-2.472,.042,2.7,.014,Color(plaster).darkened(.10))
 b(0,.42,-2.456,10,.84,.106,"9a5940")
 b(0,.85,-2.394,10,.055,.112,lumber)
 # Window on the far wall with a view of the bay.
 b(.05,1.62,-2.42,1.74,1.39,.147,BARK)
 b(.05,1.62,-2.327,1.62,1.271,.058,"6a97af" if night else "ffcea4")
 b(.05,1.347,-2.288,1.62,.695,.041,"425372" if night else "7cc2c9")
 tube(.43,1.854,-2.249,.155,.028,IVORY if night else "fff396",0,90)
 for i in 7:
  b(.308*sin(i*3.43),1.10+i*.068,-2.253,.21,.013,.024,"afc8da" if night else IVORY)
 for j in [-1,1]:
  b(.05+.277*j,1.62,-2.234,.054,1.288,.062,IVORY)
 b(.05,1.85,-2.21,1.663,.055,.07,IVORY)
 b(.05,.95,-2.24,1.873,.094,.283,lumber)
 b(-.02,.323,-1.972,1.85,.588,.411,paint)
 b(-.02,.631,-1.973,1.955,.079,.551,lumber)
 for x in [-.42,.38]:
  b(x,.346,-1.75,.76,.427,.055,INK)
  b(x,.346,-1.71,.725,.397,.046,paint)
  _metal(x,.382,-1.68,.039)
 tube(-.492,.774,-1.96,.107,.21,IVORY)
 for j in 6:
  oval(-.492+.074*sin(j),.944+.027*j,-1.96,.051,.149,.07,LEAVES[j%4],27*cos(j))
 b(.46,.022,-.948,1.943,.018,1.37,"9b4942")

func porch(parent):
 b(0.,-.086,1.,13.,.129,10.,"8e6045")
 for row in range(-8,13):
  for j in range(-3,4):
   var x=j*1.55+(row%2)*.76
   var color=Color(lumber).lightened(posmod(row*2+j,5)*.024)
   b(x,-.018,row*.39,1.543,.039,.383,color)
   if detail>0 and absf(x)<2.2:
    for k in 3:
     b(x-.52*sin(j+k+row),.0018,row*.39-.118+k*.107,.27+.1*k,.001,.006,color.darkened(.1))
 for j in [-1,1]:
  var side=float(j)
  b(2.97*side,1.72,-.15,4.442,3.56,.26,plaster)
  b(2.97*side,.412,.013,4.4,.824,.095,lumber)
  b(2.97*side,.843,.043,4.4,.062,.13,BARK)
  if villa:
   for k in 10:b(2.97*side,.953+k*.234,-.013,4.4,.018,.04,Color(plaster).darkened(.21))
  else:
   for k in 6:b((1.013+k*.238)*side,.44,.07,.199,.695,.037,Color(lumber).lightened(.09))
  b(1.937*side,1.588,.018,.985,1.24,.15,paint)
  for k in 4:
   b(1.937*side,1.185+k*.271,.114,.87,.249,.042,["91c9ba","75b1ad","5691a4","427891"][k])
  b(1.937*side,1.588,.154,.038,1.164,.067,IVORY)
  b(1.937*side,.949,.146,1.072,.084,.36,IVORY)
  b(.861*side,1.162,.003,.198,2.36,.274,BARK)
  b(.865*side,1.162,.13,.198,2.36,.067,IVORY)
  b(.775*side,1.162,.146,.031,2.36,.066,BRASS)
  b(.95*side,1.162,.138,.032,2.36,.075,lumber)
  b(.86*side,.168,.14,.238,.331,.108,IVORY)
  _lantern(1.133*side)
  _boxflowers(1.47*side,.536)
  _vine(1.394*side,side)
 b(0,2.769,-.105,1.651,.989,.355,plaster)
 b(0,2.338,.12,2.113,.208,.211,IVORY)
 b(0,2.416,.195,2.178,.065,.214,paint)
 b(0,2.278,.221,1.831,.045,.044,BRASS)
 for j in range(-6,7):
  var shade=IVORY if j%2 else paint
  b(j*.326,2.728,.324,.327,.12,.996,shade,0,0,23)
  b(j*.326,2.483,.767,.325,.135,.096,shade)
  oval(j*.326,2.444,.767,.164,.118,.051,shade)
 # Woven landing mat and a small sunburst in the corner.
 b(0.,.008,.81,1.593,.018,1.432,paint)
 b(0.,.018,.81,1.568,.004,1.404,"df9554")
 b(0.,.022,.81,1.493,.003,1.333,paint)
 for j in [-1,1]:
  for k in range(-9,10):
   b(.08*k,.009,.81+j*.745,.029,.011,.068,"e8c18b")
  for k in 4:
   b(.616*j,.024,1.305-k*.052,.12,.003,.019,"f3c778",0,-39*j)
   b(.503*j,.024,1.305-k*.052,.12,.003,.019,"f3c778",0,39*j)
 _inside()
 finish(parent,"Landing")
 _leaf()
 return finish(parent,"Leaf",.735,.024,0.)

func _leaf():
 var x=-.735
 b(x,1.125,0.,1.47,2.25,.128,paint)
 b(x,1.577,.073,1.257,1.018,.046,INK)
 b(x,1.577,.097,1.19,.942,.02,BRASS)
 for j in 5:
  b(x,1.211+j*.183,.111,1.156,.178,.013,["9ac5ac","73b2a1","528d8f","385e6b","304963"][j])
 for side in [-1,1]:
  for j in [-1,1]:b(x+j*.281,1.578,.125,.024,.745,.016,IVORY,side*47)
  b(x+side*.299,.419,.068,.553,.515,.028,INK)
  b(x+side*.299,.419,.081,.502,.484,.034,Color(paint).lightened(.12))
  b(x+side*.299,.419,.107,.437,.414,.034,paint)
  b(x+side*.647,1.137,.084,.024,2.004,.029,Color(paint).lightened(.21))
 _metal(x,1.578,.14,.093)
 b(x,.899,.081,.512,.149,.054,BRASS)
 b(x,.908,.111,.434,.056,.023,INK)
 b(x,.856,.128,.512,.051,.023,"ffce71")
 b(-1.29,.91,.082,.103,.287,.072,BARK)
 tube(-1.29,.986,.144,.036,.114,BRASS,0,90)
 oval(-1.29,.986,.196,.074,.074,.049,"ffd671")


func stationery(parent):
 # A folded, foiled envelope. Model both faces so it reads even edge-on.
 b(0.,0.,0.,.35,.215,.028,"d68d66")
 b(0.,0.,.009,.35,.207,.021,IVORY)
 for j in [-1,1]:
  b(j*.085,.057,.021,.195,.014,.009,BRASS,26*j)
  b(j*.088,-.055,.021,.193,.009,.008,"eeaf85",-27*j)
  oval(.016*j,.007,.03,.028,.044,.014,ROSE,-39*j)
 b(0.,0.,-.016,.038,.209,.009,"d75039")
 return finish(parent,"Invitation")

func mobile(parent):
 b(0.,0.,0.,.132,.255,.037,INK)
 b(0.,.001,.021,.124,.241,.014,"d75634")
 b(0.,.005,-.021,.113,.203,.014,"76cfbe")
 for i in 2:
  tube(-.037,.094-i*.039,.035,.016,.013,INK,0,90)
  tube(-.037,.094-i*.039,.043,.008,.005,"628796",0,90)
 _metal(0.,-.026,.021,.026)
 return finish(parent,"Receiver")

func flute(parent):
 tube(0.,-.067,0.,.046,.014,"f9f4d6")
 tube(0.,.014,0.,.012,.16,BRASS)
 tapered(0.,.142,0.,.053,.124,"ffb642")
 tube(0.,.209,0.,.043,.014,IVORY)
 tube(.033,.204,0.,.026,.013,"ff825b",0,90)
 return finish(parent,"Toast")

func _table():
 for j in [-1,1]:
  for k in [-1,1]:b(j*.685,.35,k*.248,.088,.7,.087,BARK)
 b(0.,.656,0.,1.517,.112,.619,"894732")
 b(0.,.712,0.,1.64,.082,.724,lumber)

func _reception():
 # Heart medallions, festoon lights, fresh flowers, and a two-tier cake.
 b(0.,.699,0.,1.667,.123,.742,IVORY)
 b(0.,.598,.372,1.671,.171,.023,IVORY)
 b(0.,.532,.391,1.671,.027,.024,BRASS)
 for j in range(-6,7):oval(j*.129,.636,.385,.069,.09,.017,"e88e89")
 tube(0.,.774,0.,.236,.037,BRASS)
 for i in 2:
  var y=.842+i*.136
  var r=.186-.059*i
  tube(0.,y,0.,r,.136,"fff4d8")
  tube(0.,y-.039,0.,r+.006,.036,"ed7774")
  for j in 15:
   var a=j*TAU/15.
   oval(r*sin(a),y+.054,r*cos(a),.029,.026,.022,"fff9e9")
 for j in [-1,1]:
  oval(j*.027,1.104,0.,.046,.062,.019,ROSE,-42*j)
  tube(j*.622,.804,0.,.088,.082,"51a598")
  for k in 3:
   oval(j*.621,.91,.04,.041,.105,.058,LEAVES[k],-48+k*45)
   _bloom(j*.621+.061*(k-1),.945+.042*(k%2),.105,.052,[ROSE,BLUSH,IVORY][k])
  b(1.15*j,1.43,-1.26,.05,2.86,.065,BRASS)
  for k in 10:
   var y=.37+k*.246
   var x=(1.151+.077*sin(k*1.7))*j
   oval(x,y,-1.184,.075,.197,.113,LEAVES[k%4],k*21)
   if k%2:_bloom(x,y,-1.06,.128,IVORY if k%3==0 else ROSE)
 for k in range(-7,8):
  var y=1.926+.012*k*k
  b(.166*k,y,-1.226,.186,.018,.017,BARK,8*k)
  oval(.166*k,y-.047,-1.226,.039,.055,.039,"ffebac")

func _work(kind):
 b(0.,.764,0.,1.439,.022,.662,paint)
 b(0.,.779,0.,1.351,.013,.599,"b8d1bf")
 match kind:
  0:
   for i in 6:
    var x=-.243 if i<4 else .283
    var y=.823+.076*(i%4)
    var color=[ROSE,INK,BRASS,SEA][i%4]
    for j in [-1,1]:b(x,y+.031*j,0.,.423,.013,.308,color)
    b(x,y,0.,.39,.053,.296,IVORY)
    b(x-.204,y,0.,.02,.056,.306,color)
    b(x+.07,y,.167,.042,.027,.072,"ef7266")
  1:
   for j in [-1,1]:
    var x=.143*j
    tapered(x,.864,.039,.105,.149,"b85135")
    tube(x,.942,.039,.113,.041,"e78851")
    tube(x,.967,.039,.098,.017,BARK)
    for i in 6:
     oval(x+.065*sin(i),1.021+.042*sin(i*4),.039+.051*cos(i),.031,.071,.042,LEAVES[i%4],51*cos(i))
  2:
   b(0.,.874,0.,.581,.112,.281,ROSE)
   b(-.054,.947,0.,.269,.083,.205,INK)
   b(.211,.897,0.,.083,.118,.301,BRASS)
   b(-.269,.947,0.,.031,.163,.288,ROSE)
   b(-.268,1.023,0.,.085,.028,.419,ROSE)
   for j in [-1,1]:
    for k in [-1,1]:
     tube(.199*j,.864,k*.151,.082,.079,INK,0,90)
     tube(.199*j,.864,k*.201,.04,.014,IVORY,0,90)
  3:
   tube(0.,.892,0.,.196,.199,ROSE)
   tube(0.,.995,0.,.206,.027,IVORY)
   tube(0.,1.012,0.,.166,.027,"ea8528")
   for j in [-1,1]:
    b(.212*j,.932,0.,.131,.055,.072,INK)
    tube(.437*j,.821,0.,.133,.069,IVORY)
    for i in 5:oval(.437*j+.061*sin(i),.867+.032*cos(i*3),.048*cos(i),.049,.033,.046,LEAVES[i%4])
  4:
   b(0.,.802,0.,.824,.038,.423,IVORY)
   tube(-.231,.847,0.,.139,.073,SEA)
   tube(-.231,.89,0.,.083,.021,BRASS)
   for i in 5:
    tube(.014+.07*i,.856,0.,.026,.351-.035*i,BRASS,0,90)
    oval(.014+.07*i,.859,.179-.017*i,.021,.021,.022,ROSE)

func table(parent,wedding,kind):
 _table()
 if wedding:_reception()
 else:_work(kind)
 return finish(parent,"Reception" if wedding else "Workbench",0.,0.,1.209)

func tool(parent,kind):
 match kind:
  0:
   b(0.,.071,0.,.206,.217,.035,"bf4234")
   b(0.,.071,.024,.169,.175,.02,IVORY)
   b(0.,.106,.037,.121,.056,.01,SEA)
  1:
   tube(0.,.083,0.,.014,.336,LEAF)
   for j in [-1,1]:oval(.052*j,.213,0.,.091,.048,.043,LEAVES[2],34*j)
  2,4:
   tube(0.,0.,0.,.038,.164,ROSE)
   tube(0.,-.116,0.,.013,.217,INK)
   tube(0.,.031,0.,.039,.022,BRASS)
  3:
   tube(0.,-.021,0.,.016,.346,WOOD)
   oval(0.,-.202,0.,.067,.088,.029,WOOD)
 return finish(parent,"Working")


func pier(parent):
 # A second small set reuses the same lens, actors, lights and stage.
 # Distant scenery is scaled down like the bay's skyline in a diorama.
 b(0.,-.045,.918,8.,.086,5.23,BARK)
 for row in 13:
  b(0.,.003,-1.49+row*.398,8.,.032,.392,BOARDS[row%4])
 b(0.,.02,.913,1.884,.008,4.852,"ea9891")
 for j in [-1,1]:
  b(j*.9,.026,.915,.033,.002,4.852,"ffdfac")
  b(j*1.146,1.33,-.086,.06,2.66,.083,BRASS)
  for k in 7:
   var x=j*(1.153+.069*cos(2.9*k))
   var y=.177+k*.239
   oval(x,y,-.067,.098,.214,.074,LEAVES[k%4],k*61)
   if k%2==0:_bloom(x,y+.066,.028,.091,BLUSH if j==-1 else IVORY)
 for n in range(-10,11):
  var a=n*.154
  var x=1.16*sin(a)
  var y=1.477+.853*cos(a)
  b(x,y,-.073,.188,.059,.091,BRASS,-a*57.)
  oval(x,y,-.033,.15,.082,.079,LEAVES[posmod(n,4)],-a*56.)
  if n%2==0:_bloom(x,y-.041,.012,.105,IVORY if n%4==0 else ROSE)
 for i in range(-4,5):
  tube(.819*i,.337,-1.41,.062,.66,"a5623c")
  oval(.819*i,.695,-1.41,.079,.084,.079,"fec67b")
 b(0.,.606,-1.41,7.12,.067,.069,"fff0ca")
 b(0.,.427,-1.41,7.12,.042,.051,"bc8553")
 # The waterline and the smaller whitecaps recede toward a painted sky.
 b(0.,.276,-5.396,11.,2.02,.14,"376f94" if night else "52b9c3")
 for k in 32:
  var z=-5.298+.008*(k%3)
  var h=.206+fposmod(k*.734,1.053)
  b(3.88*sin(k*3.51),h,z,.121+.227*(k%4),.016,.036,"87b6bb" if night else "ace8dc")
 for j in [-1,1]:
  for k in 4:
   oval((3.71-k*.712)*j,1.284,-5.612,.842,.477+.169*sin(k*3.21+j),.211,"324958" if night else "68a1a3")
   oval(3.58*j-.271*k,2.36+j*.27,-5.4,.51,.152+.031*cos(k*2),.219,"7298b3" if night else IVORY)
 tube(-2.079,2.312,-5.99,.354,.037,"fff5b8",0,90)
 finish(parent,"WeddingPier")
 var boat=preload("res://assets/models/sailboat.glb").instantiate()
 parent.add_child(boat)
 boat.scale=Vector3.ONE*.216
 boat.position=Vector3(.03,1.083,-5.044)
 boat.rotation.y=.17
 return boat
