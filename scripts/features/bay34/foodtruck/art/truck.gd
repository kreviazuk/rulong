extends "model.gd"

const SUN="ffaf36"
const SEA="18414f"
const ROSE="dc5341"
var shutter
var fascia
var exterior
var terrace
var wet

func assemble(quality):
 exterior=group(self,"Seafront")
 terrace=group(self,"Pier")
 _promenade(quality)
 _van()
 halos(exterior)
 lamps.clear()
 _awning()
 _worktop()
 _planters()
 halos(fascia)
 lamps.clear()

func _van():
 # Two-tone enamel body with a recessed serving window.
 pad(0,.656,0,4.44,.66,1.95,.117,JADE)
 pad(0,.893,0,4.45,.073,1.976,.026,AMBER)
 pad(0,.394,.012,4.54,.112,1.993,.04,ALU)
 pad(0,1.58,-.92,4.4,1.35,.1,.04,VANILLA)
 for j in [-1,1]:
  pad(j*1.947,1.568,0,.517,1.43,1.944,.087,VANILLA)
  pad(j*1.953,1.586,.96,.394,1.167,.076,.036,RED)
  pad(j*1.953,1.586,.988,.306,1.101,.076,.036,AMBER)
  for k in 8:oval(j*1.953,1.118+.132*k,1.03,.041,.041,.03,VANILLA)
 pad(0,2.258,0,4.485,.311,2.,.119,AQUA)
 pad(0,2.381,0,4.522,.112,2.051,.05,VANILLA)
 pad(0,2.215,1.,3.65,.17,.101,.044,AMBER)
 # Cab. Chrome bumper, windshield, handle, wipers and mirror.
 pad(2.779,.717,0,1.31,.77,1.78,.141,AQUA)
 pad(2.726,1.372,0,1.166,.77,1.706,.135,VANILLA)
 pad(2.726,1.413,0,1.101,.54,1.774,.094,SEA)
 pad(2.767,1.413,0,1.142,.538,1.54,.104,SEA)
 pad(2.716,1.802,0,1.266,.187,1.847,.08,VANILLA)
 pad(2.72,.894,.886,1.286,.081,.054,.019,AMBER)
 pad(2.393,.979,.908,.222,.047,.067,.023,ALU)
 b(2.504,1.42,.896,.069,.492,.02,ALU)
 for i in 2:b(2.908+i*.104,1.422,.895,.06 if not i else .027,.43,.012,"44718a",-25)
 for j in [-1,1]:
  rod(Vector3(3.04,1.186,j*.813),Vector3(3.15,1.412,j*1.08),.023,IRON)
  pad(3.156,1.418,j*1.083,.071,.236,.189,.033,ALU)
  pad(3.448,.848,j*.628,.092,.222,.233,.045,"fff6bc")
  rod(Vector3(3.33,1.21,j*.68),Vector3(3.337,1.34,j*.128),.016,IRON)
 for i in 4:pad(3.438,.703+.077*i,0,.046,.042,.919,.019,IRON)
 pad(3.446,.445,0,.169,.18,1.789,.072,ALU)
 for x in [-1.406,2.721]:
  for j in [-1,1]:
   roundel(x,.421,j*.925,.423,.262,IRON,0,90)
   roundel(x,.421,j*1.065,.291,.056,VANILLA,0,90)
   roundel(x,.421,j*1.093,.226,.055,JADE,0,90)
   bun(x,.421,j*1.121,.135,.135,.078,ALU)
   for i in 6:tube(x+.175*cos(TAU*i/6.),.421+.175*sin(TAU*i/6.),j*1.131,.021,.023,VANILLA,0,90)
 for k in 11:
  b(k*.154-.759,.627,.976,.066,.202,.028,INK,12)
 for x in [-1.37,1.37]:b(x,2.622,0,.066,.512,.095,IRON)
 pad(0,2.707,.05,3.445,.578,.236,.105,AMBER)
 pad(0,2.707,.157,3.338,.486,.163,.074,RED)
 for x in [-1.514,1.514]:bun(x,2.703,.245,.064,.064,.03,VANILLA)
 # Crown the roof with an oversized lit sandwich.
 bun(-1.,2.706,.306,.271,.124,.156,"ec8d23")
 for i in 5:oval(-1.117+.056*i,2.769,.431,.027,.011,.014,VANILLA,i*22)
 bun(-1.,2.673,.348,.294,.041,.146,"65ae45")
 bun(-1.,2.612,.349,.265,.053,.145,BROWN)
 bun(-1.,2.56,.314,.246,.047,.116,"ffb536")
 pack(exterior,"MintTruck")
 caption(exterior,.329,2.716,.256,"BAY  BITES",1.991)
 bulbs(exterior,0,3.39,1.636,10.,.318,19)

func _awning():
 shutter=group(self,"HingedAwning")
 shutter.position=Vector3(0,2.207,1.073)
 for i in 17:
  var x=(i-8)*.217
  var col=RED if i%2==0 else VANILLA
  b(x,-.535,0,.217,1.075,.052,col)
  bun(x,-1.073,.006,.109,.106,.04,col)
  pad(x,-.942,.009,.216,.027,.073,.01,AMBER)
 for side in [-1,1]:
  tube(side*1.826,-.517,-.03,.021,1.056,ALU)
  roundel(side*1.824,0.,0.,.052,.054,AMBER,90)
 pack(shutter,"CandyStripe")
 fascia=group(self,"WindowLights")
 bulbs(fascia,0,2.073,1.722,3.476,.113,12)

func _planters():
 for side in [-1,1]:
  var x=-2.4 if side<0 else 2.117
  var z=1.417
  tapered(x,.21,z,.243,.42,"bf493b")
  tube(x,.42,z,.254,.117,RED)
  tube(x,.438,z,.26,.024,AMBER)
  tube(x,.484,z,.208,.018,BROWN)
  for i in 22:
   var a=i*2.397
   var dx=x+.212*sin(a)
   var dz=z+.205*cos(a)
   var y=.703+.255*sin(i*4.1)
   rod(Vector3(x,.46,z),Vector3(dx,y,dz),.011,LEAF)
   oval(dx,(y+.5)*.5,dz,.126,.076,.063,[LEAF,GREEN,"26826a"][i%3],a*41)
   for k in 5:oval(dx+.041*sin(k*1.257),y+.041*cos(k*1.257),dz,.036,.038,.023,[VANILLA,PINK,AMBER][i%3])
   oval(dx,y,dz+.024,.024,.024,.021,AMBER)
 var x=-1.588
 for j in [-1,1]:
  for k in [-1,1]:b(x+j*.406,.618,1.79+k*.173,.056,1.256,.067,BROWN,0,0,-k*16)
 pad(x,.694,1.97,.88,1.062,.105,.031,OAK)
 pad(x,.696,2.026,.78,.966,.05,.024,INK)
 for j in 4:
  var word=["MENU","Burger   12","Hot dog   9","Corn        7"][j]
  caption(exterior,x,1.01-.208*j,2.058,word,.481 if not j else .601,SUN if not j else VANILLA)
 pack(exterior,"FlowersAndBoard")

func _worktop():
 pad(0,.865,.667,3.719,.112,1.304,.043,BROWN)
 for i in 7:b(0,.922,.111+i*.183,3.643,.034,.18,["be6937","cf8347","d98b50"][i%3])
 for side in [-1,1]:
  var x=side*.536
  pad(x,.953,.735,.971,.054,.858,.026,IRON)
  pad(x,.986,.735,.95,.074,.834,.023,ALU)
  pad(x,1.021,.735,.898,.035,.782,.017,"363341")
  for k in 14:b(x+.06*(k-6.5),1.042,.735,.027,.016,.731,"4d4546")
  for k in [-1,1]:
   roundel(x+.321*k,1.038,.364,.05,.079,IRON,0,90)
   b(x+.321*k,1.059,.32,.013,.027,.016,VANILLA)
  for k in 3:
   var dz=.411+.315*k
   var dx=side*1.269
   pad(dx,.975,dz,.394,.087,.291,.034,"b7cae3")
   b(dx,1.018,dz,.344,.018,.253,IRON)
   for j in 6:
    var p=dx+.104*(j%3-1)
    var q=dz+.104*(j/3-.5)
    if k==0:
     pad(p,1.049+.007*j,q,.132,.043,.142,.013,SUN,Vector3(0,.23*j,0))
    elif k==1:
     roundel(p,1.052+.004*j,q,.057,.043,"a969ac")
     roundel(p,1.075+.004*j,q,.044,.009,"fbd4ef")
     roundel(p,1.081+.004*j,q,.026,.006,"bf80ab")
    else:
     bun(p,1.061,q,.067,.064,.067,RED)
     oval(p,1.121,q,.037,.012,.04,GREEN)
  for k in 2:
   var dx=side*1.587
   var dz=.576+.224*k
   roundel(dx,1.102,dz,.086,.32,[RED,SUN][k])
   roundel(dx,1.255,dz,.083,.049,VANILLA)
   tapered(dx,1.303,dz,.033,.059,RED)
  # A chalk illustrated menu fixed to each window post.
  pad(side*1.553,1.436,1.135,.302,.64,.066,.025,AMBER)
  pad(side*1.553,1.436,1.135,.275,.605,.073,.022,INK)
  for j in [-1,1]:
   var t=side*1.553
   bun(t,1.613,1.135+j*.046,.103,.052,.015,SUN)
   bun(t,1.58,1.135+j*.046,.116,.014,.021,GREEN)
   bun(t,1.561,1.135+j*.046,.095,.018,.021,BROWN)
   bun(t,1.543,1.135+j*.046,.099,.015,.02,AMBER)
   for i in 4:b(t,1.465-i*.061,1.135+j*.046,.181-.024*(i%2),.012,.015,VANILLA)
 pack(self,"TwinGrills")

func _promenade(quality):
 var floor_node=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(64.,42.)
 floor_node.mesh=plane
 wet=ShaderMaterial.new()
 wet.shader=preload("quay.gdshader")
 wet.set_shader_parameter("drizzle",quality>0)
 floor_node.material_override=wet
 add_child(floor_node)
 # A double-sided promenade: the van faces the harbour, the player
 # approaches from the pier and then serves from inside.
 for s in [-1,1]:
  for k in 23:
   var x=1.075*(k-11)
   var h=.89+fposmod(k*5.969,2.921)
   var z=s*(10.+sin(k*2.39))
   b(x,h*.5,z,1.047,h,.645,["224463","38365b","114760"][k%3])
   for j in int(h/.362):
    for n in [-1,0,1]:
     if (k*3+j+n)%4!=0:b(x+.273*n,.262+j*.347,z-.333*s,.172,.171,.026,["508ab4","fdbf69","fc7341","85daca"][(j+n+3)%4])
  var shore=terrace if s>0 else exterior
  pack(shore,"Shore",true)
  bulbs(shore,0,2.82,4.59*s,8.,.731,17)
  for side in [-1,1]:
   var x=side*3.162
   var z=s*4.651
   pad(x,.546,z,1.656,1.055,1.237,.063,["eb6e45","167683"][1 if side>0 else 0])
   pad(x,.986,z,1.752,.105,1.326,.045,OAK)
   for i in [-1,1]:
    for j in [-1,1]:tube(x+i*.781,1.586,z+j*.513,.036,1.214,OAK)
   for i in 9:
    var col=VANILLA if i%2 else (RED if side>0 else JADE)
    b(x+i*.217-.868,2.266,z,.217,.832,1.62,col)
    oval(x+i*.217-.868,1.854,z-s*.792,.109,.109,.087,col)
   for j in 6:
    var t=x+.243*(j-2.5)
    tube(t,1.132,z,.115,.177,BROWN)
    for n in 3:oval(t+.029*n,1.265+.059*n,z,.066,.067,.074,[AMBER,RED,GREEN][j%3])
   for k in [-1,1]:
    var bulb=Vector3(x+.574*k,1.641,z-.669*s)
    bun(bulb.x,bulb.y,bulb.z,.121,.168,.121,"ff8c22")
    lamps.append([bulb,.84,Color("ff9622")])
   for i in 2:
    var tx=side*(4.68+1.62*i)
    var tz=s*(1.2+2.114*i)
    tube(tx,.976,tz,.142,1.962,BROWN)
    for n in 14:
     var a=2.397*n
     oval(tx+.622*sin(a),2.32+.587*sin(n*5.),tz+.526*cos(a),.689,.584,.865,["204856","297c62","37786b"][n%3])
  pack(shore,"NightMarket")
  halos(shore)
  lamps.clear()
 # Festoon arch and railing behind queue
 for i in 13:
  var x=(i-6)*.646
  tube(x,.506,6.206,.041,.99,INK)
  oval(x,1.031,6.206,.061,.086,.061,AMBER)
 for i in 3:b(0,.383+i*.294,6.206,10.,.046,.044,IRON)
 pack(terrace,"HarbourRail")
 var shade=StandardMaterial3D.new()
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.albedo_color=Color(.024,.033,.082,.67)
 shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 oval(.48,.004,0.,3.23,.004,1.464,"000000")
 for x in [-1.406,2.721]:
  oval(x,.009,1.004,.504,.007,.224,"000000")
 var contact=pack(self,"TyreShadows")
 contact.material_override=shade
 contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
