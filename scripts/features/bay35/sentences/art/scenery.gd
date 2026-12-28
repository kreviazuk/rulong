extends "res://scripts/features/bay35/sentences/art/players.gd"

func dress(room,quality):
 _daylight(quality,room=="beach")
 _table(room)
 if room=="beach":_beach()
 else:
  b(0,1.97,-2.97,15,5.5,.2,"ffd9ad" if room=="kitchen" else "ffdfb7")
  for i in 18:b(0,-.043,i*.43-3.13,16,.083,.427,"dfaa72" if i%2 else "e5b379")
  if room=="kitchen":_kitchen()
  else:_classroom()
 part("Setting")

func _daylight(quality,outside):
 var env = Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("a0e6fa")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("fff8f4")
 env.ambient_light_energy = .601 if outside else .54
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 camera.environment = env
 var sun = DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48,-31,0)
 sun.light_color = Color("fff0d5")
 sun.light_energy = .68
 sun.shadow_enabled = quality>0
 sun.shadow_opacity = .59
 sun.shadow_bias = .016
 sun.shadow_normal_bias = 1.06
 sun.shadow_blur = 1.65
 sun.directional_shadow_max_distance = 15.
 sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 add_child(sun)
 var rim = DirectionalLight3D.new()
 rim.rotation_degrees = Vector3(-24.,152.,0.)
 rim.light_color = Color("fff4d5")
 rim.light_energy = .34
 add_child(rim)

func _table(room):
 var desk = room=="classroom"
 var beach = room=="beach"
 var base = "41a599" if not desk else "65819a"
 for s in [-1,1]:
  for t in [-1,1]:
   soft(1.64*s,.431,.435+t*.625,.174,.864,.159,base)
   soft(1.64*s,.06,.435+t*.625,.187,.109,.17,SLATE)
  soft(0,.765,.435+s*.624,3.41,.174,.101,base)
 soft(0,.875,.427,4.04,.156,1.72,"be7c50")
 if beach:
  for i in 5:soft(0,.922,-.243+i*.337,4.07,.076,.328,"ffd798" if i%2 else "f6c98a")
 else:soft(0,.922,.427,4.07,.076,1.727,"edbd84" if desk else "ffdb9d")
 for i in 11:
  for s in [-1,1]:
   var x = 1.481+.217*sin(i*51.+s)
   var z = -.271+.131*i
   b(s*x,.9608,z,.079+.224*absf(cos(i*2.71)),.001,.006,"dba868")
 if not desk:
  for i in 9:
   b(-1.321+i*.173,.9616,1.106,.172,.002,.13,"f47465" if i%2 else MILK)
   b(-1.321+i*.173,.9616,1.228,.172,.002,.113,MILK if i%2 else "f47465")
   b(-1.321+i*.173,.804,1.292,.172,.305,.013,"f47465" if i%2 else MILK)
   b(-1.321+i*.173,.705,1.302,.172,.022,.009,MILK)
 else:
  for i in 9:
   b(-1.11+.131*i,.9616,1.177,.125,.002,.054,["2c729a","6a958e","ed8449"][i%3])

func _pot(x,y,z):
 lathe(x,y,z,[[.116,0],[.156,.231],[.172,.231],[.172,.26],[0,.26,BARK]],"dc7151",14)
 for i in 11:
  var dir = Vector2.from_angle(i*TAU/11)
  var h = .31+.077*cos(i*18.33)
  var p = Vector3(x+.148*dir.x,y+h+.105,z+.148*dir.y)
  rod(Vector3(x,y+.2,z),p,.023,MOSS)
  oval(p.x,p.y,p.z,.151,.047,.066,[MOSS,SAGE,"508e53"][i%3],43,-i*360./11)

func _kitchen():
 b(0,1.62,-2.84,10,1.44,.059,"fbf6e5")
 for i in 33:b(-5+.31*i,1.62,-2.796,.015,1.44,.038,"bdcebc")
 for i in 5:b(0,.968+i*.31,-2.796,10,.017,.038,"bdcebc")
 b(0,.516,-2.405,12,1.038,.772,"498675")
 soft(0,1.046,-2.388,12,.109,.918,"b47341")
 soft(0,1.111,-2.388,12,.076,.92,FLOUR)
 for i in range(-7,8):
  soft(i*.756,.536,-2.014,.727,.938,.092,"8ec2a2")
  soft(i*.756,.536,-1.961,.59,.784,.043,"71ad96")
  oval(i*.756,.824,-1.904,.046,.046,.045,SUN)
  soft(i*.756,2.986,-2.569,.748,1.457,.584,"508678")
  soft(i*.756,2.986,-2.251,.731,1.427,.091,"78bca6")
  soft(i*.756,2.986,-2.199,.587,1.284,.041,"62ab95")
  oval(i*.756,2.42,-2.143,.044,.044,.049,SUN)
 soft(0,2.225,-2.537,10,.096,.729,TEAK)
 # Framed countryside and gingham canopy
 soft(1.344,2.297,-2.176,1.998,2.103,.176,TEAK)
 b(1.344,2.297,-2.067,1.85,1.942,.061,"88cedd")
 for i in 7:
  oval(.61+i*.244,1.539+.101*sin(i*4.),-2.018,.237,.271,.05,"8bc475" if i%2 else MOSS)
 ball(1.732,2.67,-2.024,.174,.177,.044,"ffdf74")
 for i in 3:
  b(.423+.923*i,2.316,-1.961,.067,2.02,.073,MILK)
  b(1.344,1.37+.932*i,-1.961,1.93,.067,.073,MILK)
 soft(1.344,1.273,-1.987,2.23,.116,.365,TEAK)
 for i in 10:
  var color = "ee7658" if i%2 else MILK
  b(.393+i*.211,3.164,-1.875,.211,.433,.126,color)
  oval(.393+i*.211,2.948,-1.875,.105,.098,.069,color)
 _pot(1.95,1.326,-1.862)
 tube(-1.913,1.345,-2.151,.183,.401,"e46748")
 for i in 4:
  var x = -2.138+.14*i
  rod(Vector3(-1.91,1.32,-2.14),Vector3(x,1.766,-2.192),.024,TEAK)
  oval(x,1.787,-2.182,.065,.113,.035,HONEY,16-11*i)
 for i in 3:
  var x = -.391+i*.256
  tube(x,1.313,-2.158,.114,.333,["fca458",SAGE,MILK][i])
  tube(x,1.496,-2.158,.119,.05,TEAK)
  b(x,1.33,-2.041,.112,.094,.021,FLOUR)
 soft(-2.531,1.267,-2.18,.473,.228,.491,SEA)
 soft(-2.531,1.488,-2.18,.474,.217,.486,"fcf3d6")
 tube(-2.531,1.635,-2.181,.218,.075,"d55b47")

func _classroom():
 soft(.01,2.155,-2.707,4.146,2.156,.137,HONEY)
 soft(.01,2.155,-2.628,3.946,1.983,.044,"2e695e")
 soft(.01,1.131,-2.483,4.297,.119,.433,TEAK)
 # Chalk diagrams for the lesson. Never print the answer on the board.
 for i in 5:
  var x = .141+i*.276
  var p = Vector3(x,2.094+sin(i*1.29)*.147,-2.581)
  var q = Vector3(x+.276,2.094+sin((i+1)*1.29)*.147,-2.581)
  rod(p,q,.011,"f0e4bf")
  oval(p.x,p.y,p.z,.034,.034,.013,SUN)
 ring(.56,2.597,-2.581,.154,.099,.154,"ef9b70",0,0,90)
 for s in [-1,1]:b(1.163+s*.113,2.548,-2.58,.024,.436,.016,MILK,-32*s)
 b(1.163,2.371,-2.58,.47,.024,.017,MILK)
 for i in 3:
  b(.39+i*.332,1.533,-2.575,.231,.017,.022,"92cac3")
  tube(-.117+i*.154,1.214,-2.406,.022,.136,[MILK,SUN,CORAL][i],90)
 for i in 12:
  var x = -2.69+i*.45
  var y = 3.082+.066*x*x
  rod(Vector3(x,y,-2.476),Vector3(x+.45,3.082+.066*(x+.45)*(x+.45),-2.476),.011,BARK)
  for j in 5:
   b(x+.21,y-.059*j,-2.469,.349-j*.068,.061,.017,[ROSE,SUN,"61c6d5",SAGE][i%4])
 soft(2.407,.512,-2.27,2.507,1.029,.779,HONEY)
 for i in 13:
  var h = .346+.228*absf(cos(i*1.53))
  var x = 1.44+i*.132
  soft(x,1.037+.5*h,-2.129,.126,h,.35,[SEA,SUN,CORAL,SLATE,ROSE][i%5])
  b(x,1.203,-1.941,.097,.049,.02,MILK)
 _pot(2.322,1.029,-2.586)
 for i in 3:
  soft(-2.446+i*.456,1.844,-2.841,.421,.579,.033,[FLOUR,CORAL,MILK][i])
  oval(-2.446+i*.456,2.094,-2.808,.034,.037,.024,ROSE)

func _beach():
 b(0,-.043,1.58,34,.083,8.65,"ffdb99")
 b(0,-.108,-16.639,62,.098,28.25,"38b5c5")
 for row in 9:
  b(0,-.051,-3.134-row*.726,46,.022,.725,["7cdacb","62ced0","4cc3ce","3ab8cc","38acc8","329ec1","3497bd","2f93bb","2b92bc"][row])
  for i in 11:
   var x = (i-5)*1.227+.629*sin(i*719.43+row*.91)
   b(x,-.031,-2.891-row*.726+.289*cos(i*9.+row*1.934),.297+.21*sin(i+row),.017,.067,"e4ffef")
 for i in 18:
  oval((i-9)*.672,.003,-2.78+.067*sin(i*5.31),.571,.038,.233,"fffde6")
 for s in [-1,1]:
  for i in 4:
   var x = 4.667*s+(i-1)*1.968
   oval(x,-.046,-10.54,2.516,1.063+.638*sin(i*8.77),1.767,"679d97" if i%2 else "96bc8b")
   oval(x,.001,-9.688,2.43,.373,1.286,"ffdc98")
 for i in 4:
  var x = 1.263+i*.329
  b(x,.399,-1.28,.299,.047,1.36,MILK if i%2 else "4285bc")
  b(x,.697,-1.893,.299,.051,.831,MILK if i%2 else "4285bc",0,0,56)
 for s in [-1,1]:
  rod(Vector3(1.767+s*.571,0,-.621),Vector3(1.767+s*.571,.409,-1.829),.036,TEAK)
  rod(Vector3(1.767+s*.571,0,-1.829),Vector3(1.767+s*.571,.409,-.621),.036,TEAK)
 tube(1.907,1.272,-2.061,.046,2.55,TEAK)
 _canopy(Vector3(1.907,2.598,-2.061))
 ball(1.907,2.622,-2.061,.135,.109,.135,SUN)
 tube(-2.391,1.25,-1.76,.161,2.69,TEAK,11)
 for i in 8:
  var a = i*TAU/8
  for j in 6:
   var r = .158+j*.211
   oval(-2.651+r*cos(a),2.631+.24*sin(j*.85),-1.76+r*sin(a),.256,.092,.197,
    MOSS if i%2 else SAGE,39*cos(j*.855),-i*45)
 for i in 7:
  oval(-1.937+i*.652,.024,-1.044+.322*sin(i*66.93),.084,.034,.066,"e7ac72")



# Curved, double-sided fabric gores with a scalloped valance. The reverse
# winding keeps the underside visible from the low angle for “under”.
func _canopy(center):
 for i in 12:
  var cloth = Color(MILK if i%2 else ROSE)
  var tint = cloth.lerp(cloth.srgb_to_linear(),.54)
  var first = vertices.size()
  for row in 7:
   var r = minf(1.,.2*row)
   for col in 7:
    var u = col/6.
    var a = (i+u)*TAU/12.
    var arch = sin(u*PI)
    var dir = Vector3(cos(a),0,sin(a))
    var y = -.57*r*r+.036*r*arch
    if row==6:y -= .075+.093*arch
    vertices.append(center+dir*1.21*r+Vector3.UP*y)
    normals.append((Vector3.UP+dir*r).normalized() if row!=6 else dir)
    colors.append(tint)
  for row in 6:
   for col in 6:
    var j = first+row*7+col
    indices.append_array(PackedInt32Array([j,j+1,j+7,j+1,j+8,j+7,j,j+7,j+1,j+1,j+7,j+8]))
  var edge = Vector3(cos(i*TAU/12.),0,sin(i*TAU/12.))
  rod(center-Vector3.UP*.313,center+edge*1.192-Vector3.UP*.574,.014,TEAK)
