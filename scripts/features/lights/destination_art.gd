extends "res://scripts/features/lights/destination_route.gd"

const Painter=preload("res://scripts/features/decor_room.gd")
const TIMBER="965237"
const BARK="643c35"
const EDGE="d38b50"
const DECK="eab174"
const SUN="ffb633"
const ROSE="e35753"
const JADE="388b71"
const TEAL="227878"
const PINE="215e53"
const MOSS="a2ce64"
const CREAM="fff0c7"
const WHITE="fffdfa"
const PLUM="404260"
const SEA="3fbfba"
const SKY="84dce0"
const SNOW="eaf7fc"
const GRASS="87ba61"
const INK="2b3241"

func painter():
 var p=Painter.new()
 p._primitives()
 var cone=CylinderMesh.new()
 cone.radial_segments=10
 cone.rings=0
 cone.top_radius=.05
 cone.bottom_radius=1.
 cone.height=1.
 p.shapes.append(cone.surface_get_arrays(0))
 return p

func cone(p,x,y,z,r,h,c):
 p.stamp(4,Vector3(x,y,z),Vector3(r,h,r),c,Vector3.ZERO)

func fir(p,x,z,s,snow=false):
 p.tube(x,.56*s,z,.14*s,1.1*s,BARK)
 for j in 3:
  var r=(1.18-j*.22)*s
  cone(p,x,(1.55+j*.76)*s,z,r,1.9*s,[PINE,JADE,"4eaa85"][j])
  if snow:cone(p,x,(1.76+j*.76)*s,z,r*.82,1.62*s,SNOW)

func palm(p,x,z,s):
 p.tube(x,.92*s,z,.112*s,1.9*s,TIMBER,-7)
 for j in 7:
  var a=j*TAU/7
  var yaw=-rad_to_deg(a)
  p.oval(x+(.11+.63*cos(a))*s,1.97*s,z+.63*sin(a)*s,.8*s,.11*s,.25*s,[PINE,JADE,"6eba64"][j%3],0,yaw)
  p.oval(x+(.11+1.16*cos(a))*s,1.73*s,z+1.16*sin(a)*s,.41*s,.1*s,.18*s,JADE,-37,yaw)
 for j in 3:p.oval(x+.18*s*j,1.81*s,z+.14*s*(j%2),.16*s,.16*s,.16*s,BARK)

func blossom(p,x,z,h,c):
 p.tube(x,h*.49,z,.026,h,JADE)
 p.oval(x-.06,h*.65,z,.098,.036,.066,"5e984c",-24)
 for j in 5:p.oval(x+.071*cos(j*1.257),h,z+.071*sin(j*1.257),.078,.053,.078,c)
 p.oval(x,h+.032,z,.061,.067,.061,SUN)

func fence(p,x,z,w):
 for side in [-1,1]:
  p.b(x+side*w*.47,.49,z,.154,.98,.139,TIMBER)
  p.b(x+side*w*.47,.981,z,.17,.09,.16,CREAM)
 for y in [.36,.74]:p.b(x,y,z,w,.116,.124,EDGE)

func lamp(p,x,z,tall=1.52):
 p.tube(x,tall*.5,z,.06,tall,BARK)
 p.b(x,tall,z,.51,.086,.51,BARK)
 p.tube(x,tall+.22,z,.194,.413,"ffce78")
 for side in [-1,1]:p.b(x+side*.183,tall+.22,z+.116,.039,.391,.052,TIMBER)
 p.b(x,tall+.45,z,.54,.076,.54,PLUM)
 cone(p,x,tall+.552,z,.31,.183,PLUM)

func landscape(p):
 var island=area==ISLAND
 var winter=area==2
 var base=["94b877","95c76d","e2eefb","ffe4aa"][area]
 if island:
  p.b(0,-.56,0,75,.21,75,"289da8")
  p.oval(0,-.52,0,20,.28,17,"4dbec1")
  p.oval(0,-.4,0,17,.24,15,"89ded1")
  p.b(0,-.21,0,24,.39,20,base)
  for i in 42:
   var a=TAU*i/42.
   var x=11.85*clampf(cos(a)*1.41,-1.,1.)
   var z=9.87*clampf(sin(a)*1.41,-1.,1.)
   p.oval(x,-.242,z,1.83,.21,1.52,base)
   p.oval(x*1.09,-.373,z*1.1,1.91,.16,1.77,"f2ce97")
   p.oval(x*1.15,-.287,z*1.19,1.31,.028,.393,"dcf7e4",0,-rad_to_deg(a)+90)
  for i in 28:
   var x=sin(i*1.45)*(14.6+i%5)
   var z=cos(i*1.45)*(13.6+i%7)
   p.oval(x,-.418,z,.28+i%4*.27,.024,.1,SKY)
  for i in 4:palm(p,-10+i*6.6,-9.2,1.12+i%2*.2)
  for k in 2:palm(p,-11.91+23.82*k,3.2,1.29)
  for j in 15:p.b(0,.012,9.4+j*.37,3.14,.092,.355,DECK if j%2 else EDGE)
  for side in [-1,1]:
   for j in 3:p.tube(1.42*side,.156,10.2+j*2,.124,.84,TIMBER)
 else:
  p.b(0,-.18,0,47,.34,37,base)
  for j in 8:
   var h=4.9+sin(j*5.46)*2.
   var x=-19+j*5.5
   cone(p,x,h*.45,-13.-(j%3),5.54,h,"8da5bd" if winter else "68a179")
   if winter:cone(p,x,h*.82,-13.-(j%3),1.78,h*.33,WHITE)
  for j in 17:
   var x=-17.6+j*2.2
   var z=-7.9-sin(j*8.74)*.7
   fir(p,x,z,.83+.42*(.5+.5*cos(j*18.3)),winter)
  for side in [-1,1]:
   for j in 8:
    var x=side*(10.89+.54*sin(j*7.4))
    fir(p,x,-6.+j*2.25,.98+.23*cos(j*29.),winter)
  if area==1:
   for i in 6:fence(p,-8.3+3.31*i,-6.88,3.31)
  if winter:
   for i in 3:
    var x=(i-1)*6.5
    p.b(x,.003,-2,4.93,.015,8.9,"f7fcff")
    for side in [-1,1]:
     for j in 3:
      var cx=x+side*2.14
      p.b(cx,.49,-5.5+j*2.64,.062,.98,.06,TIMBER)
      p.b(cx-side*.233,.827,-5.5+j*2.64,.43,.271,.058,ROSE if i!=1 else TEAL)
  else:
   for j in 32:
    var x=-9.68+(j%16)*1.29
    var z=.25+int(j/16)*5.62
    p.oval(x,.003,z,.99,.017,1.215,"d9c886" if area==1 else "c5bda1")
    p.b(x,.019,z,1.15,.021,1.14,"efdaac" if area==1 else "d6d3bd",0,sin(j)*8)
  if area==0:
   for side in [-1,1]:lamp(p,side*3.21,-1.25)
   for i in 9:
    p.oval(-8.+2*i,.245,-6.18,.834,.558,.711,["5e8377","5d8972"][i%2])
    p.oval(-7.7+2*i,.59,-5.99,.45,.42,.451,"8aaa5e")
 if island:
  for i in 3:
   var z=-3.75+i*5.75
   for j in 36:p.b((j-17.5)*.58,.009,z,.567,.028,1.41,["f0b77b","f2bf85","efb373"][j%3])
   for j in 3:
    for k in 9:p.b((j-1)*5.5,.011,z+1.05+k*.48,1.31,.024,.469,DECK if k%2 else EDGE)

func chalet(p,x,z,wall,roof,w=3.22,h=1.93,winter=false):
 p.b(x,h*.5,z,w,h,1.85,wall)
 p.b(x,.193,z+.12,w+.33,.38,2.29,TIMBER)
 for side in [-1,1]:
  p.b(x+side*w*.492,h*.5,z+.958,.133,h,.19,BARK)
  p.b(x+side*w*.298,h*.63,z+.963,w*.267,h*.46,.082,CREAM)
  p.b(x+side*w*.298,h*.63,z+1.02,w*.227,h*.373,.056,SKY if not winter else SUN)
  p.b(x+side*w*.298,h*.63,z+1.07,.065,h*.392,.055,TIMBER)
  p.b(x+side*w*.298,h*.63,z+1.075,w*.222,.066,.044,TIMBER)
  p.b(x+side*w*.298,h*.37,z+1.034,w*.307,.081,.223,BARK)
  for k in 3:p.oval(x+side*w*.298+(k-1)*.203,h*.407,z+1.12,.117,.112,.124,[JADE,ROSE,MOSS][k])
 p.b(x,h*.4,z+.986,.774,h*.81,.099,BARK)
 p.b(x,h*.4,z+1.052,.624,h*.735,.044,TIMBER)
 p.oval(x+.211,h*.396,z+1.102,.061,.063,.058,SUN)
 p.b(x,.112,z+1.305,1.016,.212,.353,EDGE)
 for i in 7:
  p.b(x,h+.124+i*.107,z,w+.71-i*.255,.131,2.63-i*.297,roof if not winter or i==0 else SNOW)
 p.b(x,h+.85,z,w-.78,.13,.8,BARK if not winter else WHITE)
 p.b(x-.738,h+.702,z-.271,.387,.817,.41,BARK)
 p.b(x-.738,h+1.13,z-.271,.491,.16,.518,EDGE)

func table(p,x,z,c=DECK):
 for side in [-1,1]:p.b(x+.824*side,.435,z,.121,.873,.69,BARK)
 p.b(x,.865,z,2.14,.156,.874,c)

func cup(p,x,z,c):
 p.tapered(x,1.081,z,.136,.275,c)
 p.tube(x,1.23,z,.105,.021,BARK)
 p.oval(x+.128,1.074,z,.061,.092,.059,c)

func pool(p,x,z,wood,fruit=false):
 p.oval(x,.116,z,1.796,.223,1.299,TIMBER if wood else "7e858a")
 for i in 18:
  var a=TAU*i/18.
  var cx=x+1.594*cos(a)
  var cz=z+1.138*sin(a)
  if wood:p.b(cx,.342,cz,.274,.68,.539,EDGE if i%2 else DECK,0,-rad_to_deg(a))
  else:p.oval(cx,.223,cz,.361,.287,.373,["959794","a8ada1","777e85"][i%3])
 var water=.56 if wood else .318
 p.oval(x,water,z,1.548,.097,1.105,SEA)
 p.oval(x,water+.058,z,1.199,.057,.784,SKY)
 for i in 5:
  var a=TAU*i/5.
  p.oval(x+1.03*cos(a),water+.09,z+.67*sin(a),.154,.102 if fruit else .018,.122 if fruit else .049,SUN if fruit else CREAM)

func hot_springs(p,i):
 match i:
  0,1,2:
   pool(p,0,0,i==1,i==0)
   lamp(p,-1.56,-.762,1.21)
   if i==0:
    p.tube(1.53,.867,-.89,.109,1.732,TIMBER)
    p.oval(1.54,1.703,-.878,.71,.631,.711,"65a753")
    for j in 5:p.oval(1.542+.53*cos(j*1.25),1.708+.531*sin(j*1.25),-.542,.124,.126,.121,SUN)
   elif i==1:
    p.tube(1.38,1.12,-.625,.111,2.23,MOSS)
    p.tube(1.1,1.388,-.423,.106,1.04,JADE,62)
    p.tube(.663,.959,-.423,.047,.53,SKY)
   else:
    p.b(0,.488,1.103,2.017,.155,.491,DECK)
    for j in 3:p.b(.421,.623+j*.092,1.115,.682,.091,.44,WHITE if j!=1 else CREAM)
  3,4:
   chalet(p,0,-.2,CREAM,TEAL if i==3 else ROSE)
   table(p,0,1.017)
   for j in 4:cup(p,(j-1.5)*.47,1.,WHITE if i==3 else JADE)
  5:
   for side in [-1,1]:p.b(.54*side,1.052,0,.095,2.11,.093,TIMBER,-side*17)
   p.b(0,1.412,.042,1.67,1.292,.137,EDGE)
   p.b(0,1.423,.161,1.515,1.12,.132,CREAM)
   p.b(0,1.54,.248,1.433,.778,.055,SKY)
   p.b(-.167,1.368,.287,.763,.39,.063,JADE,-26)
   p.b(.245,1.368,.289,.863,.39,.063,PINE,23)
   p.tube(.437,1.725,.291,.15,.05,SUN,0,90)
   for j in 4:blossom(p,-1.227+j*.314,.819,.35+j*.06,[ROSE,CREAM][j%2])

func lamb(p,x,z,kid=false):
 for side in [-1,1]:
  for foot in [-1,1]:p.tube(x+side*.257,.292,z+.184*foot,.072,.57,BARK)
 p.oval(x,.712,z,.62,.449,.497,CREAM)
 if not kid:
  for j in 9:p.oval(x+.39*cos(j*.701),.78+.247*sin(j*.701),z+.255,.246,.257,.241,WHITE)
 var c="ca8d55" if kid else PLUM
 p.oval(x-.48,.938,z+.239,.342,.396,.345,c)
 for side in [-1,1]:
  p.oval(x-.48+side*.235,.964,z+.489,.061,.072,.047,INK)
  p.oval(x-.483+side*.229,.986,z+.529,.026,.027,.019,WHITE)
  p.oval(x-.48+side*.319,1.103,z+.246,.22,.088,.108,c,side*22)
  if kid:p.tube(x-.483+side*.156,1.386,z+.263,.044,.293,BARK,-side*23)
 p.oval(x-.476,.802,z+.572,.133,.093,.076,"efa792")
 p.oval(x-.46,1.258,z+.323,.218,.129,.209,WHITE)

func duck(p,x,z):
 p.oval(x,.504,z,.269,.169,.178,SUN)
 p.oval(x+.165,.687,z,.15,.152,.154,SUN)
 p.oval(x+.29,.664,z,.127,.057,.103,ROSE)
 p.oval(x+.229,.716,z+.126,.035,.038,.025,INK)
 p.oval(x-.08,.51,z+.125,.173,.096,.084,CREAM)

func farm(p,i):
 match i:
  0,5:
   fence(p,0,-1.12,3.722)
   lamb(p,.5,.212,i==5)
   lamb(p,-.813,-.48,i==5)
   for j in 5:blossom(p,1.063+j*.16,-.32+j*.32,.32+.2*sin(j),ROSE if j%2 else CREAM)
  1:
   pool(p,0,0,false)
   for j in 3:duck(p,(j-1)*.698,.36*cos(j*2.3))
  2:
   chalet(p,0,-.36,ROSE,PLUM,3.326,1.586)
   for j in 3:
    p.tapered((j-1)*.992,.243,.976,.435,.479,EDGE)
    for k in 4:p.oval((j-1)*.992+.185*cos(k*1.57),.493,.976+.193*sin(k*1.57),.113,.15,.113,WHITE)
  3:
   chalet(p,0,-.319,CREAM,ROSE)
   table(p,0,1.09)
   for j in 3:
    p.tube((j-1)*.641,.982,1.09,.286,.069,CREAM)
    p.tube((j-1)*.641,1.079,1.09,.247,.127,EDGE)
    for k in 3:p.b((j-1)*.641+(k-1)*.127,1.163,1.09,.053,.047,.383,DECK)
  4:
   p.b(0,.604,0,2.784,.242,1.521,TIMBER)
   for side in [-1,1]:
    for w in [-1,1]:
     p.tube(side*.949,.461,w*.839,.467,.136,BARK,0,90)
     p.tube(side*.949,.461,w*.922,.291,.04,EDGE,0,90)
    for j in 3:p.b(0,.843+j*.221,side*.692,2.619,.17,.131,EDGE)
   for j in 3:p.b((j-1)*.836,1.143,0,.781,.868,1.114,SUN,0,(j-1)*7)

func skiing(p,i):
 if i<3:
  for side in [-1,1]:
   p.tube(side*1.26,.926,.369,.061,1.866,BARK)
   p.b(side*1.26,.845,.37,.191,1.4,.097,[ROSE,TEAL,SUN][i])
  p.b(0,1.957,.374,2.78,.428,.13,[ROSE,TEAL,SUN][i])
  for j in 6:p.b((j-2.5)*.4,1.953,.45,.17,.266,.051,CREAM,-27)
 elif i==3:
  chalet(p,0,-.281,EDGE,ROSE,3.36,1.951,true)
  table(p,0,1.101)
  for j in 3:cup(p,(j-1)*.545,1.08,ROSE)
 elif i==4:
  for j in 12:
   var a=TAU*j/12
   p.oval(.92*cos(a),.139,.92*sin(a),.267,.209,.245,PLUM)
  for side in [-1,1]:
   p.b(0,.28,0,1.64,.255,.243,BARK,0,side*39)
   cone(p,.139*side,.672,0,.316,.848,"ff7d38")
   cone(p,.162*side,.582,.125,.195,.572,SUN)
   p.b(1.384*side,.553,0,.61,.212,1.802,EDGE)
   p.b(1.583*side,.274,0,.112,.549,1.404,TIMBER)
 else:
  for j in 3:p.oval(0,.469+j*.687,0,.649-j*.118,.602-j*.119,.651-j*.126,WHITE)
  for side in [-1,1]:
   p.oval(side*.155,1.923,.36,.049,.054,.049,INK)
   p.tube(side*.733,1.318,0,.043,.829,BARK,-side*56)
  p.tube(0,1.835,.456,.068,.353,"ec7a39",0,90)
  p.tube(0,2.211,0,.435,.118,TEAL)
  p.tube(0,2.38,0,.326,.338,TEAL)
  p.tube(0,1.51,0,.448,.146,ROSE)
  p.b(.23,1.29,.468,.182,.498,.096,ROSE,15)

func resort(p,code):
 var i=int(code)%10
 var rank=int(code)/10
 if not i:
  for side in [-1,1]:
   for x in [-1,1]:p.tube(x*1.485,.18,side*1.16,.061,.379,EDGE)
  p.oval(0,.011,0,1.67,.056,1.14,"f4cd8c")
  return
 if i in [1,2,3]:
  chalet(p,0,-.239,[CREAM,"ffd298","f7ede1"][i-1],[EDGE,TEAL,ROSE][i-1],2.771 if i==1 else 3.12,1.643+rank*.205)
  if i==2:
   p.b(0,.113,1.062,3.291,.213,.678,DECK)
   for side in [-1,1]:
    p.b(1.51*side,.503,1.269,.124,.971,.124,WHITE)
    p.b(1.147*side,.72,1.269,.836,.151,.125,WHITE)
  if i==3:
   table(p,0,1.086)
   for j in 3:cup(p,(j-1)*.542,1.083,JADE)
 elif i==4:
  palm(p,-.937,-.621,1.25)
  palm(p,1.016,.087,.942)
  p.b(0,.561,.18,1.677,.126,.565,DECK)
  p.b(0,.788,-.089,1.677,.591,.125,EDGE)
  for side in [-1,1]:p.b(.684*side,.282,.18,.079,.548,.35,TIMBER)
 elif i==5:
  p.oval(0,.015,0,1.83,.066,1.387,SEA)
  for j in 10:p.b(-1.38+j*.308,.127,-.725,.288,.14,.942,DECK)
  for side in [-1,1]:
   p.oval(.137*side,.235,.512+.369*side,1.171,.206,.313,ROSE if side==1 else SUN)
   p.oval(.137*side,.399,.512+.369*side,.423,.09,.163,BARK)
 elif i==6:pool(p,0,0,false)
 elif i==7:
  for j in 3:
   p.b(0,.121,(j-1)*.793,3.065,.259,.609,EDGE)
   for k in 7:blossom(p,(k-3)*.395,(j-1)*.793,.673+.148*cos(j*2.33+k*1.75),["d65495","9b75de","ff9566"][j])
 else:
  for side in [-1,1]:
   for j in [-1,1]:p.tube(side*1.013,1.,j*.719,.089,2.,TIMBER)
  for j in 7:p.b(0,.176+j*.195,1.266-j*.246,1.701,.189,.366,DECK)
  p.b(0,1.388,0,2.476,.226,1.84,EDGE)
  cone(p,0,2.766,0,1.856,1.217,TEAL)
  p.b(0,1.642,-.741,2.391,.103,.096,CREAM)
 if rank>=2:lamp(p,-1.49,1.003,1.04)
 if rank>=3:
  for j in 5:blossom(p,1.497,.243+j*.242,.592+.13*cos(j),ROSE)
