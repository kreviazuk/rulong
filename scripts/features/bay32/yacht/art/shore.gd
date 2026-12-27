extends RefCounted

const CHALK = "fff4d7"
const RED = "dc4b3e"
const NAVY = "223959"
const GOLD = "f6a936"
const WARM = "ffbe5a08"
const WOOD = "895137"
const DARK = "663f33"
const SIDES = [-1,1]
const RELICS = [Vector3(-1.38,1.49,.17),Vector3(.28,.745,.72),Vector3(1.72,1.18,.388)]

# A broken wooden packet ship, grounded on a reef. Each clue is a
# separate 3D still life, in the same coordinates as its close-up.
func _wreck(stage,p,at):
 for i in 18:
  var x = (i-8.5)*.294
  var beam = 1.39-.098*x*x
  p.b(x,.478,0,.281,.223,beam*2,"975c3e" if i%2 else WOOD,0,0,cos(i)*2.)
  for s in SIDES:
   var h = .32+.059*x*x+.16*cos(i)
   p.b(x,.219,s*beam,.29,1.28,.118,DARK,0,s*x*-10.,-s*14.)
   if s < 0 or absf(x) > 2.:
    p.b(x,.789,s*(beam+.14),.282,h,.122,WOOD,i*13%19,0,-s*14.)
 for s in SIDES:
  p.rod(Vector3(-2.55,.71,.66*s),Vector3(-3.35,1.01,0),.129,WOOD)
  p.rod(Vector3(2.55,.72,.66*s),Vector3(3.1,.81,0),.098,WOOD)
 for i in 6:
  p.oval(-2.41+.99*i,.111,1.188-.109*pow(i-2.5,2),.53,.557,.461,"547570",i*27)
  p.oval(-2.49+.99*i,.301,1.185-.11*pow(i-2.5,2),.41,.451,.387,"70954c")
 p.rod(Vector3(-.652,.478,0),Vector3(-.313,4.032,-.72),.162,WOOD)
 p.rod(Vector3(-2.22,3.51,-.65),Vector3(.76,3.09,-.63),.076,WOOD)
 for i in 6:
  p.rod(Vector3(-2.44+.312*i,1.154,-1),Vector3(-.4,3.48,-.68),.019,"d2a371")
 for i in 7:
  p.b(-.257+i*.141,2.905-.065*sin(i),-.651,.136,.41+.19*sin(i),.039,
   RED if i < 3 else CHALK,-8)
 # Bell, clapper and angled bracket.
 p.b(-1.194,1.966,.17,1.151,.134,.143,WOOD)
 p.b(-1.389,1.836,.17,.081,.255,.081,DARK)
 p.oval(-1.38,1.636,.17,.209,.201,.211,GOLD)
 p.tapered(-1.38,1.527,.17,.249,.292,"e79c37")
 p.tube(-1.38,1.391,.17,.273,.079,"ffd378")
 p.tube(-1.38,1.345,.17,.229,.021,DARK)
 p.oval(-1.38,1.289,.17,.076,.094,.076,"cd823b")
 p.tube(-1.38,1.436,.17,.239,.029,CHALK)
 # Bound chart with rolled edges, route marks and a compass rose.
 p.b(.282,.644,.72,1.022,.114,.769,DARK)
 p.b(.282,.713,.72,.94,.031,.704,"f5d390")
 for s in SIDES:
  p.tube(.282+s*.412,.773,.72,.091,.788,"f4d095",0,90)
  p.tube(.282+s*.412,.773,1.118,.056,.011,WOOD,0,90)
 for j in 6:
  p.oval(.047+.071*j,.731,.716+.119*sin(j),.018,.007,.024,DARK)
 for s in SIDES:
  p.b(.522,.733,.542,.033,.008,.181,RED,0,s*45)
 p.oval(.179,.732,.526,.13,.006,.086,"8aab76",0,31)
 # Signal lamp in its wire guard, resting on a cargo crate.
 p.b(1.709,.741,.38,.681,.402,.571,WOOD)
 for s in SIDES:
  p.b(1.709,.743,.681,.567,.044,.049,"c88646",27*s)
  p.b(1.709+s*.283,.734,.683,.059,.39,.055,DARK)
 p.hoop(Vector3(1.72,1.422,.388),.15,.019,DARK,true,"",14)
 p.tube(1.72,1.224,.388,.153,.35,"ff512000")
 for i in 6:
  p.tube(1.72+.155*cos(i*PI/3.),1.22,.388+.155*sin(i*PI/3.),.018,.38,RED)
 for y in [1.,1.404]:
  p.tube(1.72,y,.388,.186,.091,"be2f26")
  p.tube(1.72,y+.044,.388,.176,.017,GOLD)
 p.tapered(1.72,1.462,.388,.126,.082,RED)
 stage.put("wreck",p,Vector3(at.x,0,at.y))
 for i in 5:
  var a = i*TAU/5.
  p.b(.297*sin(a),.297*cos(a),.0,.029,.106,.027,"fff9a900",-rad_to_deg(a))
 stage.put("glints",p)

func _beacon(p,x,z):
 for j in 5:
  p.tapered(x,3.22+j*1.47,z,1.82-j*.171,1.54,CHALK if j%2 == 0 else RED)
  p.tube(x,3.41+j*1.47,z+1.53-j*.171,.23,.16,NAVY,0,90)
 p.tube(x,10.013,z,1.584,.293,NAVY)
 p.tube(x,10.741,z,.957,1.26,WARM)
 for i in 8:
  p.tube(x+.974*cos(i*PI/4),10.741,z+.974*sin(i*PI/4),.058,1.3,NAVY)
 p.oval(x,11.448,z,1.31,.871,1.31,RED)
 p.tube(x,12.694,z,.065,1.26,NAVY)
 p.b(x+.684,12.958,z,1.4,.529,.047,RED)

func _islands(stage,p,boat):
 for j in boat.ROCKS.size():
  var r = boat.ROCKS[j].z
  var x = boat.ROCKS[j].x
  var z = boat.ROCKS[j].y
  p.oval(x,-.31,z,r,3.11,r,"927662")
  p.oval(x,.62,z,r*.88,2.22,r*.86,"6c974d")
  for i in 10:
   var a = i*PI/5.
   var u = x+cos(a)*r*.746
   var v = z+sin(a)*r*.746
   p.oval(u,.087,v,r*.267,.83+.35*sin(i*2.),r*.271,"ad8b76" if i%2 else "886e62",17*i,18)
   if i%3:
    p.oval(u,1.347,v,.956,1.+.36*sin(i),1.032,"8cbe47" if i%2 else "508e51")
  if j == 0:
   _beacon(p,x,z)
  else:
   for i in j+1:
    var px = x+sin(i*2.45)*r*.33
    var pz = z+cos(i*2.45)*r*.33
    p.tube(px,2.988,pz,.157,2.3,WOOD)
    p.oval(px,4.+sin(i)*.32,pz,1.22,1.5,1.24,"296457")
    p.oval(px+.371,4.66+sin(i)*.32,pz,1.,1.337,1.057,"5eaa59")
  stage.put("reef"+str(j),p)

func _quay(stage,p,boat):
 for pier in boat.PIERS:
  var center = pier.get_center()
  p.b(center.x,.078,center.y,pier.size.x,1.08,pier.size.y,"7c4834")
  var n = int(pier.size.y/.4)
  for i in n:
   p.b(center.x,.663,pier.position.y+(i+.5)*pier.size.y/n,pier.size.x,.127,pier.size.y/n-.017,
    "d59761" if i%3 else "db9e6a")
 p.b(-7.6,.552,26.02,10.91,.139,.128,CHALK)
 for x in [-12.791,-2.352]:
  for i in 6:
   var z = 26.28+i*4.03
   p.tube(x,.512,z,.227,2.287,NAVY)
   p.tube(x,1.612,z,.236,.196,"ffda6200")
   p.tube(x,1.286,z,.239,.165,CHALK)
   if i > 0:
    p.tube(x,.373,z-2.,.239,1.223,WOOD)
    p.hoop(Vector3(x+.169,.392,z-2.),.274,.089,NAVY)
 for z in [34.5,43.5]:
  p.b(-2.205,.727,z,.436,.109,1.127,"ffc33600")
 # Rope rail, lamps, life belt and a teal berth flag.
 p.tube(-2.815,2.236,33.015,.079,3.312,NAVY)
 p.b(-3.555,3.416,33.015,1.41,.801,.075,"079788")
 for s in SIDES:
  p.b(-3.555+s*.177,3.416,33.062,.401,.081,.026,CHALK,s*35)
 for i in 7:
  p.tube(-10.,1.348,29.+2.189*i,.085,1.42,NAVY)
  p.oval(-10.,2.06,29.+2.189*i,.142,.141,.14,WARM)
  if i:
   p.b(-10.,1.709,27.906+2.189*i,.083,.076,2.217,"db9358")
 p.hoop(Vector3(-4.,1.247,38.),.356,.103,RED,true,CHALK)
 p.b(-4.,1.092,37.91,.167,.851,.091,NAVY)
 for i in 3:
  p.tube(-5.-i*.75,1.151,28.,.339,.889,WOOD)
  for y in [.879,1.438]:p.tube(-5.-i*.75,y,28.,.354,.083,NAVY)
 # Southern seawall is kept low to leave the return camera unobstructed.
 for i in 26:
  var x = -62.+i*4.96
  p.tube(x,1.397,48.,.093,1.42,NAVY)
  p.oval(x,2.104,48.,.169,.171,.169,WARM)
  p.b(x,1.703,48.,4.958,.081,.075,"83503c")
  p.b(x,.468,47.,4.958,.114,.071,CHALK)
 stage.put("dock",p)
 p.tube(0,.187,0,.517,.389,RED)
 p.tube(0,.375,0,.543,.113,CHALK)
 p.tapered(0,.875,0,.289,.963,RED)
 p.tube(0,.897,0,.271,.162,CHALK)
 p.tube(0,1.436,0,.144,.282,NAVY)
 p.oval(0,1.626,0,.174,.198,.174,WARM)
 stage.meshes.marker = p._mesh()
 for i in boat.BUOYS.size():
  stage.copy(i,"marker")
 # Outer yellow floats mark the non-navigable edge.
 for s in SIDES:
  for i in 21:
   var z = 46.-i*5.
   p.tube(boat.LIMIT.x*s,.26,z,.343,.739,"ffb63255")
   p.tube(boat.LIMIT.x*s,.273,z,.361,.156,NAVY)
 for i in 25:
  var x = -60.+5*i
  p.tube(x,.26,-boat.LIMIT.y,.343,.739,"ffb63255")
  p.tube(x,.273,-boat.LIMIT.y,.361,.156,NAVY)
 stage.put("perimeter",p)


func _townhouse(p,x,z,i):
 var w = 6.7
 var h = 4.9+i%3*1.472
 var roof = ["ae4133","235568","ca6b47","54859c"][i%4]
 var walls = ["e9a472","ebe3ba","91bea8","e79e91","82bace"][i%5]
 p.b(x,h*.5,z,w,h,6.,walls)
 p.b(x,h-.163,z,w+.308,.32,6.2,CHALK)
 for s in SIDES:
  p.b(x,h+.995,z+1.588*s,w+.743,.451,4.063,roof,0,0,s*32)
  for j in [-1,0,1]:
   for k in 2:
    var y = h-1.425-k*2.23
    p.b(x+j*1.83,y,z+3.055*s,1.424,1.57,.165,CHALK)
    p.b(x+j*1.83,y,z+3.131*s,1.154,1.336,.147,"3c687d" if (i+j+k)%3 else "ffce7433")
    p.b(x+j*1.83,y,z+3.221*s,.079,1.371,.074,CHALK)
  for j in 3:
   p.b(x+s*w*.5,h+.324+.637*j,z,.123,.68,4.711-1.71*j,walls)
 p.tube(x+1.76,h+1.528,z+.796,.36,1.72,roof)
 for j in 9:
  p.b(x+(j-4)*.675,2.728,z-3.71,.674,.168,1.682,roof if j%2 else CHALK,0,0,-14)

func _skyline(stage,p):
 # A chain of distant slopes, stepped rocky capes and a fishing village.
 for i in 36:
  var a = i*TAU/36.
  p.oval(cos(a)*141.,.488,sin(a)*141.,34.,27.+14.*cos(i*2.38),37.,"698b9e",-17*cos(i))
  p.oval(cos(a)*108.,-2.,sin(a)*108.,22.,15.+9.*cos(i*3.46),23.,"608e7e",19*cos(i))
  if i%2 == 0:
   for j in 3:
    p.oval(cos(a)*159.+8.*j,27.+11.*sin(i)+3.*j,sin(a)*159.,19.,4.+2.*j,11.,"fff9ee88")
 stage.put("hills",p)
 for i in 14:
  _townhouse(p,-54.+i*8.13,60.+2.01*cos(i),i)
  p.oval(-52.+i*8.13,1.7,54.,2.912,1.966,2.56,"437956")
  p.oval(-50.+i*8.13,3.51,55.,2.45,2.54,2.48,"6db958")
 p.b(0,.027,65.,154.,1.08,26.,"c99566")
 stage.put("village",p)
 for s in SIDES:
  for i in 8:
   var x = s*(78.+3.26*sin(i))
   var z = -60.+i*14.7
   p.oval(x,-.097,z,11.1,4.483,13.78,"a7896d")
   p.oval(x,1.039,z,10.8,4.88,12.54,"6aa657")
   for j in 4:
    p.tapered(x-5.*s,5.692+sin(i+j),z+j*1.99,1.46,3.1+sin(i+j),"2b6a58")
  stage.put("cap"+str(s),p)
 # Suspension bridge facing the starting line.
 p.b(0,6.91,-83.,143.,1.322,3.51,"b7513e")
 p.b(0,6.185,-83.,143.,.263,4.182,"643d43")
 for s in SIDES:
  var x = s*29.
  p.tube(x,.275,-83.,3.62,2.208,"656577")
  p.b(x,12.45,-83.,2.36,24.29,3.911,"ad4133")
  for y in [7.,15.,24.,25.]:p.b(x,y,-83.,2.91,.523,4.03,"dd784d")
  for i in 26:
   var x1 = s*i*2.81
   var x2 = s*(i+1)*2.81
   var y1 = 8.33+16.4*pow(maxf(0.,1.-absf(x-x1)/29.),2.)
   var y2 = 8.33+16.4*pow(maxf(0.,1.-absf(x-x2)/29.),2.)
   p.rod(Vector3(x1,y1,-82.),Vector3(x2,y2,-82.),.191,RED)
   p.tube(x1,(y1+7.48)*.5,-82.,.061,y1-7.48,NAVY)
   p.oval(x1,7.73,-81.31,.214,.21,.212,WARM)
 for s in SIDES:
  p.oval(s*66.,.747,-83.,17.,7.61,11.52,"8a7763")
  p.oval(s*66.,3.543,-83.,16.6,6.71,11.35,"6f974c")
 stage.put("bridge",p)
 for i in 11:
  var a = i*PI/10.
  p.oval(-48.+10.*cos(a),11.*sin(a),-63.,3.64,3.41,3.17,
   "ab795c" if i%3 else "bd9672",i*13)
  if i > 2 and i < 8:
   p.oval(-48.+10.*cos(a),2.68+11.*sin(a),-63.,3.14,1.11,2.713,"84a04c")
 stage.put("arch",p)
 # Small trawler in the outer port.
 p.oval(41.,.48,-68.,6.16,1.42,2.67,NAVY)
 p.oval(41.,1.266,-68.,6.55,.688,2.879,RED)
 p.b(42.,2.48,-68.,4.01,2.471,3.107,CHALK)
 p.b(42.,3.09,-68.,4.08,.83,3.158,NAVY)
 p.b(42.,3.76,-68.,4.61,.27,3.51,CHALK)
 p.tube(38.,4.3,-68.,.147,7.18,WOOD)
 p.b(38.,7.366,-68.,4.47,.272,.28,WOOD)
 p.b(42.6,4.742,-68.,1.042,1.854,1.2,RED)
 stage.put("trawler",p)

func build(stage,p,boat):
 _skyline(stage,p)
 _quay(stage,p,boat)
 _wreck(stage,p,boat.WRECK)
 _islands(stage,p,boat)
