extends "res://scripts/features/coast_home_furniture.gd"

# The same lacquered furniture as the seaside apartment, rebuilt to one
# footprint per editable tile. Fixed scenery is batched separately.
const PITCH=2.
const STYLES=["honey","ocean","plum","grove"]
const WOODS=["efbc80","e6cba3","f1c8a8","d9b481"]
const FLOWERS=["ffeec5","ff8378","fff8f2","ffbc4a","ff93aa"]
const MODELS=["","bed","sofa","pot","bath","toilet","","table","lamp",
 "tv","runner","","piano","canvas","computer","tank","bookshelf"]
const SCALE=[1.,.47,.464,.91,.636,.823,1.,.855,.72,.609,.595,1.,.61,.93,.673,.862,.715]
var theme=-1
var shift=Vector3.ZERO
var turn=0.

func prepare():
 _primitives()
 add_child(camera)

func swatch(index):
 if index==theme:return
 theme=index
 c=PALETTES[STYLES[theme]] if theme<3 else ["d4e8ae","acb579","3a826c","75ac8d","cb9354","81553e","fff7bf"]
 mesh_cache.clear()

func stamp(kind,pos,scale_value,color,rot):
 var p=pos if turn==0. else pos.rotated(Vector3.UP,turn)
 super.stamp(kind,p+shift,scale_value,color,rot+Vector3.UP*rad_to_deg(turn))

func _at(i):
 shift=Vector3((i%9-4)*PITCH,0.,(i/9-2.5)*PITCH)
 turn=0.

func foundation():
 # Chamfered lacquer tray over a small shelf of water.
 b(0,-.374,0,18.22,.51,12.23,WOOD)
 b(0,-.109,0,18.35,.119,12.33,c[6])
 b(0,-.056,0,18.23,.09,12.23,c[5])
 b(0,-.67,0,18.01,.108,12.02,BARK)
 b(0,-.932,0,72,.1,62,"429eae")
 for i in 102:
  var x=fposmod(i*7.238,24.)-12.
  var z=fposmod(i*4.39,18.)-9.
  if absf(x)<9.5 and absf(z)<6.3:continue
  oval(x,-.878,z,.175+fposmod(i*.713,.42),.008,.042,"86d1ce" if i%3 else "d6f4d7")
 for side_sign in [-1,1]:
  for i in 11:
   var x=side_sign*(9.2+fposmod(.73*i,.54))
   var z=1.32*i-6.7
   oval(x,-.64,z,.68,.42,.94,"4e8f61")
   for j in 4:
    var y=-.425+sin(i*54.+j+side_sign)*.2
    oval(x+cos(j*2.)*.381,y,z+sin(j*2.)*.524,.415,.348,.496,["78b86b","70aa5c","96c864","6faf77"][j])
    oval(x+cos(j*2.)*.381,y+.345,z+sin(j*2.)*.524,.08,.06,.071,FLOWERS[(i+j)%5])
 return _mesh()

func _floor(t,i):
 var wood=WOODS[theme]
 match t:
  0:
   b(0,-.026,0,2.,.052,2.,"a3ca6a" if i%2 else "abcd6b")
   for j in 6:
    var x=fposmod(i*.76+j*.573,1.76)-.88
    var z=fposmod(i*.47+j*.947,1.72)-.86
    oval(x,.014,z,.075,.019,.035,"81b25b",0,j*28)
    if (i+j)%5==2:oval(x,.043,z,.053,.031,.052,FLOWERS[i%5])
  1,2,5,10:
   var tone=Color(wood)
   if t==2:tone=tone.lerp(Color(c[0]),.45)
   if t==5:tone=tone.lerp(Color(WOOD),.37)
   if t==10:tone=Color("d68d57")
   for j in 5:
    var shade=tone.darkened(.018*posmod(i*7+j*3,5))
    b(0,-.028,-.8+j*.4,1.995,.056,.391,shade)
    if (i+j)%3==0:
     b(.164 if i%2 else -.269,.005,-.8+j*.4,.011,.01,.393,shade.darkened(.17))
    if t==10:
     for x in [-.88,.88]:oval(x,.006,-.8+j*.4,.032,.012,.032,"a65c3d")
  3,4:
   for x in 3:
    for z in 3:
     var tone="ffe4ac" if t==3 else "b3dfcf"
     if (x+z+i)%2==1:tone="fff5dd" if t==3 else "d7efe4"
     b((x-1)*.6667,-.034,(z-1)*.6667,.656,.068,.656,tone)
  6:
   b(0,-.035,0,1.991,.07,1.991,"96adab")
   for x in [-.83,.83]:b(x,.002,0,.083,.004,1.947,BUTTER)
  7:
   b(0,-.03,0,2,.06,2,"c2b593")
   for x in [-.5,.5]:
    for z in [-.5,.5]:b(x,.004,z,.96,.016,.96,"ffe3af" if x==z else "edd4a8")
  8:
   b(0,-.03,0,2.,.06,2.,"9dc96a" if i%2 else "a8ce68")
   for j in 6:
    var x=fposmod(i*.87+j*.652,1.72)-.86
    var z=fposmod(i*.556+j*.948,1.76)-.88
    oval(x,.029,z,.123,.031,.058,"6fa75b",0,j*29)
    oval(x,.079,z,.067,.05,.067,FLOWERS[(j+i)%5])
    oval(x,.127,z,.032,.023,.032,"ffbe50")
  9:
   b(0,-.03,0,2.,.06,2.,"79a4a0")
   for j in 9:
    var x=(j%3-1)*.66
    var z=(j/3-1)*.66
    oval(x,.006,z,.314,.044,.295,["dee5da","acd0c2","b7cfc7"][(i+j)%3],0,j*29)
  11:
   b(0,-.03,0,2.,.06,2.,"f7d292" if i%2 else "f5d399")
   for j in 5:
    var x=fposmod(.73*i+j*.58,1.4)-.7
    var z=fposmod(.85*i+j*.431,1.78)-.89
    oval(x,.007,z,.173,.011,.031,"ffeaba",0,-12)
    oval(x+.212,.014,z-.051,.046,.029,.059,"dc9c64")

func _window(warm,tall):
 var high=1.61 if tall else .374
 var y=.424 if tall else .106
 b(0,y/2.,0,2.,y,.16,c[1])
 for x in [-.919,0.,.919]:
  b(x,y+high*.5,0,.118,high,.116,WHITE)
 for x in [-.45,.45]:
  b(x,y+high*.5,0,.821,high,.083,"ffcd65" if warm else "8acee6")
  b(x,y+high*.63,.047,.824,.051,.032,WHITE)
  if tall:
   b(x-.14,y+.521,.047,.087,.581,.017,"fff2b0" if warm else "c9eff4",-23)
 for s in [-1,1]:
  b(.829*s,y+high*.52,.119,.233,high,.171,c[3],-s*6)
  b(.805*s,y+high*.38,.123,.299,.089,.18,GOLD)
 b(0,y+high+.033,0,2.,.093,.236,c[5])
 b(0,y-.028,.043,2.,.083,.328,WHITE)

func _wall(id,tall,locked):
 if not id:return
 var high=2.15 if tall else .54
 match id:
  1,7:
   b(0,high*.5,0,2.,high,.145,c[0] if id==1 else c[2])
   b(0,high-.051,0,2.,.114,.19,c[5])
   b(0,.114,0,2.,.228,.168,c[1])
   if tall:
    for x in [-.8,-.4,0.,.4,.8]:b(x,.429,.089,.363,.526,.037,c[6])
    b(0,.74,.078,2.,.09,.159,c[1])
    _print(0,1.398,.087,.411)
  2:
   # Open jambs and a brass threshold leave the actual path visible.
   for s in [-1,1]:
    b(.813*s,high*.55,0,.282,high*1.1,.249,c[5])
    b(.813*s,high*1.1,0,.341,.114,.351,c[6])
   b(0,.017,0,1.594,.036,.241,BRASS)
   if tall:b(0,high*1.1,0,2.,.183,.288,c[1])
   if locked:
    b(0,.3,0,1.399,.594,.109,c[3])
    b(0,.61,0,1.391,.074,.151,WHITE)
    b(0,.461,.078,.337,.25,.103,GOLD)
    tube(0,.494,.148,.048,.086,BARK,0,90)
  3,6:_window(id==6,tall)
  4:
   for n in 5:
    oval((n-2)*.385,.311,0,.303,.406,.277,LEAF if n%2 else GREEN)
    oval((n-2)*.385,.698,0,.081,.066,.094,FLOWERS[n])
  5:
   for n in 5:b((n-2)*.39,.284,0,.093,.568,.093,c[5])
   b(0,.58,0,2.,.086,.118,WHITE)

func shell_for(cells,level,locks):
 for i in 54:
  _at(i)
  var id=i+54*level
  var row=cells[id]
  _floor(int(row[0]),i)
  shift.z-=1.
  _wall(int(row[2]),i<9,locks.has(str(id)))
  shift.z+=1.
  shift.x-=1.
  turn=PI*.5
  _wall(int(row[3]),false,locks.has(str(id)))
  if row.size()==6:
   shift.x+=2.
   _wall(int(row[4]),false,false)
   _at(i)
   shift.z+=1.
   _wall(int(row[5]),false,false)
 shift=Vector3.ZERO
 turn=0.
 return _mesh()

func fixture(kind,growth):
 var key=kind*4+(growth if kind in [17,18] else 0)
 if not mesh_cache.has(key):
  if kind<MODELS.size() and MODELS[kind]!="":
   var id=MODELS[kind]
   if kind==3:_unit(id)
   elif kind in [4,5,10,14]:_appliance(id)
   else:_furniture(id)
  else:
   match kind:
    6:_fridge()
    11:_arcade()
    17,18:_greenery(kind,growth)
    19,20,24:_water(kind)
    21:_lounger()
    22:_kennel()
    23:_car()
    25:_toys()
    26:_washer()
    27:_furniture("wardrobe")
    28:_furniture("desk")
    29:_furniture("bed")
    30:_climber()
    31:_unit("oven")
    32:_furniture("table")
  mesh_cache[key]=_mesh()
 var unit=MeshInstance3D.new()
 unit.mesh=mesh_cache[key]
 if kind<SCALE.size():
  unit.scale=Vector3.ONE*SCALE[kind]
  if kind==2:unit.scale.y=.617
  if kind==7:unit.scale.y=1.119
 elif kind>=27:
  unit.scale=Vector3.ONE*[.754,.621,.467,1.,.83,.687][kind-27]
  if kind==29:unit.scale.x=.611
 return unit

func _fridge():
 b(0,.988,0,1.278,1.93,.998,"367d79")
 for i in 2:
  var h=.684 if i==1 else 1.12
  var y=1.555 if i==1 else .622
  b(0,y,.498,1.302,h,.188,"9ed9c5")
  b(-.516,y,.628,.078,h*.532,.149,IVORY)
 b(.231,1.499,.61,.434,.319,.023,WHITE,-12)
 tube(.263,1.638,.642,.067,.036,TOMATO,0,90)
 b(0,1.961,0,1.28,.064,1.,IVORY)

func _arcade():
 b(0,.572,0,1.259,1.09,.83,c[3])
 b(0,1.218,-.127,1.31,1.043,.73,NAVY)
 b(0,1.267,.253,1.12,.677,.082,BLUE)
 for j in 6:b((j-3)*.135,1.212+sin(j*1.07)*.136,.311,.098,.092,.06,GOLD)
 b(0,1.798,-.104,1.428,.347,.941,TOMATO)
 for j in 3:
  b((j-1)*.304,1.79,.377,.183,.183,.04,IVORY,45)
 b(0,.894,.328,1.414,.156,.618,OAK)
 tube(-.308,1.084,.439,.035,.28,NAVY)
 oval(-.308,1.213,.44,.097,.094,.098,CORAL)
 for i in 3:tube(.071+.172*i,.989,.461,.064,.038,[BLUE,GOLD,GREEN][i])

func _greenery(kind,growth):
 if kind==17:
  b(0,.129,0,1.738,.247,1.418,WOOD)
  b(0,.247,0,1.762,.082,1.451,OAK)
  b(0,.292,0,1.617,.033,1.287,BARK)
  for i in 9:
   var x=(i%3-1)*.527
   var z=(i/3-1)*.41
   var h=.382+.128*growth+.086*sin(i*5.)
   tube(x,(h+.28)*.5,z,.027,h-.28,LEAF)
   for s in [-1,1]:oval(x+.098*s,h-.062,z,.146,.071,.117,GREEN,-s*25)
   if growth>0:
    oval(x,h+.074,z,.161,.123,.155,FLOWERS[i%5])
    oval(x,h+.167,z,.084,.053,.089,GOLD)
  return
 tube(0,.465,0,.156,.921,WOOD)
 oval(0,1.404,0,.737,.506,.657,"9ac65a")
 for i in 6:
  var x=.452*cos(TAU*i/6.)
  var z=.454*sin(TAU*i/6.)
  var y=1.133+.082*sin(i*3.)
  oval(x,y,z,.562,.528,.52,["6da447","85ba52","659b4e"][i%3])

  if i<=growth+1:
   oval(x*1.72,y-.095,z*1.75,.141,.141,.141,CORAL)
   oval(x*1.72+.049,y+.048,z*1.75,.052,.055,.054,PINK)
   oval(x*1.72+.053,y+.047,z*1.75+.116,.052,.055,.054,PINK)

func _water(kind):
 if kind==19:
  tube(0,.097,0,.95,.19,"94a6a3")
  tube(0,.186,0,.831,.068,"3699a0")
  for j in 13:
   var a=TAU*j/13
   oval(.842*cos(a),.237,.842*sin(a),.157,.12,.235,"ced3bc" if j%2 else "91afb1",0,-rad_to_deg(a))
  for s in [-1,1]:
   oval(.268*s,.224,-.241*s,.18,.05,.076,CORAL,0,41)
   tube(.512*s,.23,.193*s,.174,.025,LEAF)
   oval(.512*s,.279,.193*s,.086,.083,.091,PINK)
 elif kind==20:
  b(0,.093,0,1.901,.213,1.901,IVORY)
  b(0,.203,0,1.718,.032,1.718,"36a9cd")
  for i in 5:b(.175*sin(i),.222,(i-2)*.283,.79,.013,.039,"7fdfe6")
  for x in [-.242,.242]:
   tube(x,.425,-.746,.043,.435,NAVY)
   tube(x,.425,-.473,.043,.435,NAVY)
   b(x,.644,-.61,.087,.076,.328,NAVY)
  for y in [.308,.527]:b(0,y,-.473,.526,.056,.059,IVORY)
 else:
  for j in 2:
   tube(0,.127+j*.495,0,.866-j*.368,.216,IVORY)
   tube(0,.241+j*.496,0,.73-j*.35,.035,SKY)
   tube(0,.425+j*.436,0,.123,.461,c[1])
  oval(0,1.079,0,.212,.173,.212,BRASS)
  for j in 6:
   var a=TAU*j/6.
   for k in 7:
    var r=.39+.034*k
    oval(r*cos(a),.74-.012*k*k,r*sin(a),.042,.071,.046,"bcf0ea")

func _lounger():
 for s in [-1,1]:
  for end in [-1,1]:b(.512*s,.198,.607*end,.097,.394,.084,WOOD)
 for j in range(-3,4):
  b(j*.154,.359,.324,.144,.134,1.078,IVORY if j%2 else TOMATO)
  b(j*.154,.684,-.483,.144,.135,.93,IVORY if j%2 else TOMATO,0,0,46)
 b(0,.966,-.423,.82,.244,.212,WHITE,0,0,28)

func _kennel():
 b(0,.462,0,1.369,.921,1.202,"fac676")
 b(0,.279,.612,.61,.56,.072,BARK)
 tube(0,.54,.617,.309,.079,BARK,0,90)
 for s in [-1,1]:
  b(s*.414,1.174,0,1.08,.148,1.54,TOMATO,-s*32)
  b(s*.396,1.108,.758,1.031,.111,.041,IVORY,-s*32)
 oval(0,.948,.647,.092,.09,.054,WHITE)
 b(0,.913,.647,.378,.076,.049,WHITE)
 for s in [-1,1]:oval(.168*s,.912,.649,.078,.089,.042,WHITE)

func _car():
 b(0,.421,0,1.824,.488,1.104,TOMATO)
 b(.026,.724,0,1.113,.519,1.07,TOMATO)
 for s in [-1,1]:
  for i in [-1,1]:
   tube(.519*s,.264,.546*i,.232,.198,IRON,0,90)
   tube(.519*s,.264,.651*i,.128,.026,WHITE,0,90)
   oval(.892*s,.494,.368*i,.072,.105,.115,BUTTER)
   b(.281*s,.774,.54*i,.42,.29,.038,"77bfc1")
  b(.56*s,.766,0,.037,.31,1.056,SKY,-13*s)

func pet(kind,young_coat=""):
 var dog=kind==2
 var coat=young_coat if young_coat!="" else ("b88656" if dog else "ef9146")
 oval(0,.384,-.062,.239,.235,.373,coat)
 oval(0,.655,.176,.344,.306,.276,coat)
 for s in [-1,1]:
  oval(.221*s,.449,.077,.057,.07,.098,IVORY)
  if dog:oval(.323*s,.683,.11,.124,.23,.124,BARK,s*25)
  else:
   b(.202*s,.871,.172,.212,.212,.143,coat,45)
   b(.202*s,.87,.248,.111,.115,.035,PINK,45)
  for i in [-1,1]:oval(.147*s,.155,.175*i,.094,.137,.094,IVORY)
  oval(.128*s,.668,.432,.046,.054,.039,"272640")
  oval(.128*s+.009,.694,.462,.013,.015,.012,WHITE)
  oval(.056*s,.583,.461,.093,.071,.045,IVORY)
 oval(0,.611,.497,.048,.032,.037,NAVY if dog else TOMATO)
 if young_coat!="":
  oval(0,.812,.361,.047,.104,.053,IVORY)
  oval(0,.418,-.233,.262,.135,.127,IVORY)
 tube(0,.456,.142,.241,.061,BLUE if young_coat=="" else TOMATO)
 oval(0,.393,.376,.061,.069,.056,GOLD)
 oval(0,.514,-.414,.071,.274,.075,coat,0,0,-28)
 return _mesh()

func _toys():
 b(0,.264,0,1.464,.521,1.011,c[3])
 b(0,.534,0,1.563,.097,1.079,c[6])
 b(0,.397,.531,.392,.1,.044,NAVY)
 for i in 3:
  b((i-1)*.464,.736,.173,.293,.309,.33,[CORAL,GREEN,GOLD][i],0,-7+i*15)
  tube((i-1)*.464,.901,.173,.063,.039,IVORY)
 oval(.311,.977,-.214,.398,.409,.409,PINK)
 for s in [-1,1]:oval(.311+.271*s,1.248,-.214,.129,.135,.109,CORAL)
 for s in [-1,1]:oval(.311+.129*s,1.086,.148,.045,.054,.043,IRON)

func _washer():
 b(0,.657,0,1.422,1.303,1.107,"bfdfdd")
 b(0,1.111,.563,1.361,.292,.079,IVORY)
 for x in [-.511,-.312,.52]:tube(x,1.094,.616,.069,.046,IRON,0,90)
 tube(0,.522,.552,.411,.139,WHITE,0,90)
 tube(0,.522,.628,.339,.04,NAVY,0,90)
 tube(0,.522,.656,.297,.04,BLUE,0,90)
 oval(.058,.62,.668,.145,.074,.02,SKY,37)
 for i in 2:b(0,1.367+i*.119,.024,.956,.107,.691,c[2] if i else IVORY)

func _climber():
 b(0,.079,0,1.38,.143,1.061,c[2])
 for s in [-1,1]:
  var high=1.105+s*.42
  tube(s*.394,.5*high,0,.094,high,BUTTER)
  for j in int(high*10.):tube(s*.394,.1*j,0,.098,.018,OAK)
  tube(s*.394,high,0,.428,.111,c[2])
  oval(.394*s,high+.051,0,.428,.137,.431,WHITE)
 tube(.149,1.213,.283,.018,.534,WOOD)
 oval(.149,.973,.283,.109,.115,.109,CORAL)
