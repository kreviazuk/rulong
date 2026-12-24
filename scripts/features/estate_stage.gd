extends "res://scripts/features/estate_art.gd"
const Book=preload("res://scripts/features/estate_book.gd")
const Actors=preload("res://scripts/features/story_stage.gd")
const NODES=[Vector3(-5.91,0,-2.09),Vector3(-1.97,0,-2.09),Vector3(1.97,0,-2.09),Vector3(5.91,0,-2.09),
 Vector3(-4.37,0,2.08),Vector3(0,0,2.08),Vector3(4.37,0,2.08)]
var viewport:SubViewport
var markers=[]
var actors=[]
var bob=[]
var puppy
var tail
var ball
var airliner
var plane_home
var elapsed=0.
var delay=0.
var current=-1
var celebrate=false
var _skin
var op=""

func build(g,n,can_play=true,motion="",dish=-1):
 current=n
 op=motion
 celebrate=op in ["harvest","serve","find","pet","adopt"]
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.size=Vector2i(1192,596)
 g.add_child(viewport)
 viewport.add_child(self)
 _skin=Shader.new()
 _skin.code=Actors.ACTION_SHADER
 _illuminate()
 match n:
  -1:_map(g.s)
  0:_living(g)
  1:_garden(g,can_play)
  2:_villa(g,can_play)
  3:_diner(g,dish)
  4,5:_travel(n)
  6:_island(g,can_play)
 _motion()

func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport=null
 actors.clear()
 bob.clear()

func _illuminate():
 var pitch=.592 if current==-1 else .287
 var aim=.55 if current==-1 else 1.189
 if current==1:pitch=.378
 if current in [2,6]:pitch=.327
 if current==0:aim=1.24
 if current in [4,5]:
  aim=.96
  pitch=.455
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=7.98 if current==-1 else 5.1
 camera.near=.05
 camera.far=49.
 camera.position=Vector3(0,aim+18.*sin(pitch),18.*cos(pitch))
 camera.rotation.x=-pitch
 camera.current=true
 var node=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("7fd9e2")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("eff4ff")
 env.ambient_light_energy=.56
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 node.environment=env
 add_child(node)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-49,22,0)
 key.light_color=Color("fff1d7")
 key.light_energy=.414
 key.shadow_enabled=true
 key.shadow_opacity=.47
 key.shadow_bias=.044
 key.shadow_normal_bias=1.05
 key.directional_shadow_max_distance=34.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-38,144,0)
 rim.light_energy=.193
 rim.light_color=Color("ffe1ae")
 add_child(rim)
func _marker(p):
 markers.append(camera.unproject_position(p)/Vector2(viewport.size))
func _actor(g,id,pos,yaw,scale_value=1.):
 if id==16 and not g.sim.with_ruby():return
 var a=g.person(id,self)
 if id==16:g.style_ruby(a)
 a.node.position=pos
 a.node.rotation_degrees.y=yaw
 a.node.scale*=scale_value
 a.skin=ShaderMaterial.new()
 a.skin.shader=_skin
 for part in a.parts[0].find_children("*","MeshInstance3D",true,false):part.material_override=a.skin
 actors.append(a)
func _float(node,speed=1.):
 bob.append([node,node.position,node.rotation,speed])
func _map(s):
 water()
 # All seven plots share a shoreline. Keep silhouettes legible before
 # unlocking, while completed lots get their flag, flowers and full color.
 for i in NODES.size():
  var at=NODES[i]
  var owned=Book.owned(s,i)
  oval(0,.018,0,1.96,.076,1.51,"b9efe0")
  oval(0,.03,0,1.868,.137,1.422,Beach)
  oval(0,.116,0,1.73,.116,1.315,Beach if i in [5,6] else "a3cf53")
  b(0,.148,1.331,.518,.101,.617,Teak)
  for j in 5:b(0,.21,1.092+.113*j,.567,.044,.097,Stone)
  for side_ in [-1,1]:
   tube(.245*side_,.126,1.544,.054,.326,Cocoa)
   tube(.245*side_,.282,1.544,.058,.034,Cream)
  if owned:
   flag(-1.313,.128,.496,1.03,Tomato)
   flower(.962,.233,.631,.692,Shell)
   flower(1.14,.211,.528,.829,Peach)
  match i:
   0:
    house(.034,.241,-.146,1.976,1.166,Orange)
    maple(-1.15,.173,.031,.731)
    _plant(1.172,.214,.221,.656)
    b(.461,.374,.648,.498,.313,.205,Ocean)
    b(.468,.462,.704,.435,.102,.205,Shell)
   1:
    maple(-1.168,.197,-.202,.861)
    for j in 4:
     b((j-1.5)*.506,.297,.024,.47,.167,1.327,Teak)
     for k in 3:
      spray((j-1.5)*.5,.372,(k-1)*.357,.609)
      oval((j-1.5)*.5,.502,(k-1)*.357,.107,.116,.118,[Tomato,Sun,Orange,Petal][j])
    for j in 11:b((j-5)*.217,.488,-.736,.134,.647,.081,Cream)
    b(0,.59,-.692,2.376,.057,.058,Shell)
    shrub(1.123,.204,-.105,.853)
   2:
    villa(.031,.246,-.159)
    shrub(-1.159,.187,.482,.432)
    shrub(1.211,.181,.472,.419)
   3:
    house(0,.234,-.298,2.14,1.32,Tomato,true)
    beach_brella(1.192,.174,.191,.757)
    for u in [-1,1]:
     tube(.854*u,.404,.732,.056,.399,Teak)
     tube(.854*u,.581,.732,.251,.094,Cream)
   4:city()
   5:
    b(0,.251,0,2.744,.129,.819,Ink)
    for j in 7:b((j-3)*.417,.343,0,.24,.034,.08,Shell)
    b(-1.132,.727,-.443,.347,1.007,.363,Cream)
    b(-1.132,1.214,-.443,.627,.356,.619,Ocean)
    b(-1.132,1.416,-.443,.694,.106,.682,Tomato)
   6:
    palm(-1.137,.172,.146,.852)
    palm(.984,.192,-.367,1.173)
    house(-.208,.231,-.215,1.319,.997,Sun)
    beach_brella(.836,.201,.53,.523)
  var obj=bake(at,1.,[9.,-9.,-8.,-7.,9.,0.,-13.][i])
  if not owned:
   var surface_mat=mat.duplicate()
   surface_mat.albedo_color=Color("a7c0c7")
   obj.material_override=surface_mat
  if i==5:
   plane()
   airliner=bake(at+Vector3(.177,1.086,.187),.674,45)
   plane_home=airliner.position
  _marker(at+Vector3(0,.02,1.087))
 for sign_ in [-1,1]:
  boat(Tomato if sign_<0 else Sun)
  _float(bake(Vector3(sign_*6.868,.031,1.307),.708,sign_*18),sign_)
 for i in range(8):
  var x=(i-3.5)*1.96
  var y=.35+.108*sin(float(i))
  var z=-.111+.144*sin(5.*i)
  for side_ in [-1,1]:b(x+side_*.054,y,z,.132,.031,.069,Shell,side_*21)
 bake(Vector3.ZERO,1.,0.,true)

func _living(g):
 var s=g.s
 c=PALETTES[["ocean","honey","plum"][Book.theme(s)]]
 backdrop()
 # Wide opening, wood inlay floor and two narrow gallery walls.
 for j in 21:
  var x=(j-10)*.517
  b(x,-.064,.69,.511,.126,6.122,c[4] if j%3 else Stone)
 b(0,.398,-2.107,10.64,.818,.176,c[0])
 b(0,.801,-2.,10.64,.126,.362,Shell)
 b(0,3.552,-2.107,10.64,.81,.207,c[0])
 for side_ in [-1,1]:
  var x=side_*3.664
  b(x,1.768,-2.127,3.31,3.605,.199,c[0])
  for j in range(10):b(x+.309*(j-4.5),1.78,-2.02,.017,3.512,.033,c[1])
  b(side_*4.798,1.459,-.249,.209,3.934,4.079,c[1])
  b(side_*2.054,2.,-1.994,.153,2.396,.191,Shell)
  b(side_*.77,2.,-1.976,.058,2.392,.136,Shell)
  for j in range(3):
   b(side_*(1.88-.139*j),2.06,-1.881,.151,2.418,.135,c[2] if j%2 else c[5],side_*3)
   b(side_*(1.913-.139*j),1.736,-1.819,.149,.118,.15,Brass)
  _print(x,1.988,-1.901,.734)
  _plant(side_*4.27,0,-1.367,1.14)
  b(side_*4.793,.197,.118,.174,.409,4.427,Cream)
  b(side_*3.682,.122,-1.89,3.28,.203,.192,Cream)
 tube(0,3.274,-.627,.041,.924,Ink)
 tapered(0,2.806,-.627,.322,.309,Sun)
 oval(0,2.665,-.627,.118,.119,.118,Shell)
 bake()
 _furniture("rug")
 bake(Vector3(0,.02,1.108),1.142)
 for i in 3:
  var x=2.767*(i-1)
  var pos=Vector3(x,.049,-.49)
  var item=Book.furnishing(s,i)
  _furniture(item)
  bake(pos,.689 if i==1 else .772,-(i-1)*11)
  _marker(pos+Vector3(0,.088,1.136))
 _actor(g,0,Vector3(-1.388,.081,1.415),27,.922)
 _actor(g,16,Vector3(1.334,.081,1.274),-31)
 for side_ in [-1,1]:
  b(side_*4.425,.083,2.741,.725,.151,.886,c[5])
  b(side_*4.425,.164,2.741,.674,.03,.775,Cream)
 bake()
func _farm_bed(x,phase,crop):
 var z=.481
 b(x,.054,z,2.27,.262,1.94,Teak)
 b(x,.178,z,2.169,.113,1.808,"583731" if phase==2 else Cocoa)
 for side_ in [-1,1]:
  b(x+1.098*side_,.234,z,.105,.117,1.966,Honey)
  b(x,.234,z+.897*side_,2.23,.127,.109,Stone)
  b(x+1.012*side_,.154,z+1.,.135,.326,.112,Teak)
 for i in 6:
  var px=x+(i%3-1)*.612
  var pz=z+(i/3-.5)*.743
  if phase==0:
   oval(px,.231,pz,.123,.036,.161,Teak)
   continue
  spray(px,.238,pz,.88 if phase==1 else 1.061)
  if phase==2:
   oval(px+.081,.429,pz,.034,.05,.038,SkyBlue)
  if phase!=3:continue
  if crop==0:
   tube(px,.628,pz,.036,.695,Pine)
   oval(px,.736,pz,.211,.191,.211,Tomato)
   spray(px,.883,pz,.411)
  elif crop==1:
   tapered(px,.486,pz,.182,.422,Orange)
   spray(px,.636,pz,.697)
  else:
   oval(px,.602,pz,.172,.211,.164,Tomato,8)
   spray(px,.783,pz,.524)
   for j in range(3):oval(px+(j-1)*.064,.621+.051*(j%2),pz+.146,.012,.021,.012,Brass)
  if i%2:flower(px+.181,.253,pz+.212,.666,Shell)
 _marker(Vector3(x,.06,z+1.394))

const SkyBlue="95ecfc"
func _garden(g,can_play):
 backdrop()
 b(0,-.074,.43,11.2,.16,6.818,"a5d457")
 for j in range(33):
  var x=(j-16)*.339
  b(x,.414,-2.27,.202,.827,.134,Shell)
  b(x,.831,-2.27,.156,.153,.132,Shell,45)
 for y in [.22,.627]:b(0,y,-2.31,11.524,.103,.108,Stone)
 for side_ in [-1,1]:
  maple(side_*4.374,.013,-1.706,1.632,side_<0)
  shrub(side_*3.977,.015,-.705,1.353)
  for j in 8:
   flower(side_*(3.266-.294*j),.024,-1.861,.93+.471*(j%3),[Shell,Petal,Sun][j%3])
   spray(side_*(3.34-.286*j),.026,-1.92,.69)
  for j in 8:
   spray(side_*(4.216+.076*(j%3)),.019,-.26+.437*j,.913)
   flower(side_*(4.24-.174*(j%3)),.018,-.174+.447*j,1.17,[Petal,Shell,Sun][j%3])
 for i in 3:
  var phase=Book.phase(g.s,i) if can_play else 3
  _farm_bed((i-1)*2.707,phase,int(Book.plot(g.s,i).get("crop",i)))
 bake()
 _actor(g,16,Vector3(.375,.017,-1.224),-24)
 _actor(g,0,Vector3(-.882,.017,-1.259),20,.946)

func _dog(n):
 var coat=Honey if n==0 else "556076"
 var ears=Cocoa if n==0 else Ink
 oval(0,.353,-.113,.267,.218,.397,coat)
 for side_ in [-1,1]:
  for pz in [-.286,.128]:
   oval(.147*side_,.192,pz,.102,.163,.109,coat)
   oval(.147*side_,.078,pz+.014,.113,.089,.129,Cream)
 oval(0,.465,.087,.255,.076,.244,Tomato if n==0 else Aqua)
 tube(0,.45,.324,.071,.047,Sun,0,90)
 oval(0,.663,.194,.315,.297,.296,coat)
 oval(0,.718,.41,.062,.161,.064,Cream)
 for side_ in [-1,1]:
  oval(.261*side_,.716,.143,.143,.255,.131,ears,side_*24)
  oval(.124*side_,.694,.446,.047,.061,.042,Ink)
  oval(.122*side_,.708,.48,.015,.018,.013,Shell)
  oval(.067*side_,.573,.461,.1,.079,.093,Cream)
 oval(0,.61,.543,.063,.046,.041,Ink)
 oval(0,.51,.521,.053,.062,.022,Petal)
 puppy=bake(Vector3(.17,.035,.716),1.102,-14)
 oval(0,.132,-.124,.099,.117,.249,coat,0,0,39)
 oval(0,.243,-.241,.081,.069,.091,Shell)
 tail=bake(Vector3(0,.41,-.427))
 tail.reparent(puppy,false)
func _villa(g,can_play):
 backdrop()
 oval(0,-.326,-.37,6.24,.522,4.238,Beach)
 oval(0,-.241,-.4,5.826,.475,3.502,Moss)
 for j in range(7):
  oval(-1.642+.162*j,.247,-1.13+.494*j,.272,.026,.213,Cream)
 bake()
 villa(0,0,0)
 bake(Vector3(-2.017,.219,-1.278),1.322,8)
 for side_ in [-1,1]:
  palm(side_*4.176,.133,-1.266,1.712)
  shrub(side_*3.868,.164,-.458,1.218)
  for j in 4:
   shrub(side_*(3.97-.532*j),.151,1.237+.132*j,.823)
   flower(side_*(3.883-.531*j),.243,1.478+.106*j,1.219,[Tomato,Shell,Petal,Sun][j])
 for p in range(8):
  b(1.958+p*.302,.492,-2.5,.168,.677,.124,Shell)
 b(3.,.559,-2.433,2.21,.132,.098,Honey)
 tube(1.116,.356,.927,.261,.199,Tomato)
 tube(1.116,.464,.927,.201,.038,Shell)
 if op=="feed":
  for j in 7:oval(1.116+.096*cos(j),.527,.927+.102*sin(j),.067,.057,.057,Teak)
 bake()
 _actor(g,0,Vector3(-1.261,.255,.042),33,.904)
 _actor(g,16,Vector3(1.697,.242,-.096),-38)
 var n=Book.pet(g.s) if can_play else 0
 if n>=0:
  _dog(n)
 else:
  for i in range(2):
   _dog(i)
   puppy.position=Vector3(-.47+i*.98,.226,.682)
   puppy.rotation_degrees.y=12.-i*22.
  puppy=null
  tail=null
 oval(0,0,0,.162,.162,.162,Orange)
 oval(0,0,0,.164,.052,.164,Shell,38)
 ball=bake(Vector3(-.63,.382,1.064))
 boat()
 _float(bake(Vector3(3.453,.028,-3.602),.856,-13))
func _food(i):
 tube(0,.033,0,.599,.077,Cream)
 tube(0,.079,0,.537,.038,Ocean)
 tube(0,.103,0,.49,.028,Shell)
 match i:
  0:
   tube(0,.203,0,.385,.223,Cream)
   tube(0,.307,0,.432,.057,Tomato)
   tube(0,.338,0,.413,.027,Shell)
   tube(0,.359,0,.368,.018,"ee4122")
   for v in [-1,1]:oval(.066*v,.384,0,.124,.029,.047,Pine,0,v*26)
   for j in 6:oval(.209*cos(j),.373,.21*sin(j),.026,.012,.019,Shell)
  1:
   oval(-.207,.174,-.126,.211,.152,.276,Shell)
   oval(.147,.182,.066,.187,.11,.358,Orange,0,-29)
   for j in range(-1,2):b(.142-.036*j,.285,.079+.078*j,.252,.021,.025,Teak,0,-17)
   for i_ in 2:oval(-.21+.112*i_,.186,.265,.093,.048,.069,Pine)
  2:
   tube(0,.183,0,.368,.14,Teak)
   tube(0,.27,0,.385,.074,Honey)
   tube(0,.299,0,.325,.042,Shell)
   for j in range(9):
    var a=j*TAU/9.
    oval(.241*cos(a),.365,.242*sin(a),.086,.09,.086,Tomato if j%2 else Berry)
   oval(0,.39,0,.121,.092,.129,Shell)
   oval(0,.47,0,.069,.081,.073,Tomato)
func _diner(g,dish):
 backdrop(true)
 # Boardwalk, fabric canopy and scalloped edging.
 for j in range(21):
  b(.53*(j-10),-.071,.189,.517,.145,5.082,Stone if j%3 else Honey)
 for side_ in [-1,1]:
  b(side_*3.955,1.51,-.821,.21,3.073,.215,Teak)
  b(side_*3.955,.274,-.821,.35,.572,.341,Cream)
  _plant(side_*3.377,0,-.904,1.397)
  _plant(side_*4.601,0,-1.282,1.084)
 for j in 22:
  var x=.49*(j-10.5)
  var col=Tomato if j%2 else Cream
  b(x,3.135,-.66,.495,.154,1.446,col,0,0,14)
  oval(x,2.936,.029,.249,.177,.063,col)
 for k in range(15):b((k-7)*.687,.429,-2.011,.09,.864,.099,Cream)
 b(0,.836,-2.011,10.248,.088,.148,Cream)
 for j in 9:
  var x=(j-4)*.846
  var y=2.308+.027*pow(j-4,2)
  b(x,y,-.588,.891,.026,.029,Ink,(j-4)*3.237)
  tube(x,y-.048,-.588,.044,.119,Ink)
  oval(x,y-.191,-.588,.095,.13,.094,"ffefaf")
 b(0,.419,1.117,8.77,.833,1.327,Teak)
 for j in 30:b((j-14.5)*.285,.36,1.802,.264,.71,.055,Ocean if j%2 else Aqua)
 b(0,.879,1.11,8.927,.162,1.643,Stone)
 b(0,.827,1.941,8.934,.058,.054,Cream)
 bake()
 _actor(g,Book.request(g.s,-1 if dish>=0 else 0)[3],Vector3(0,.333,-.17),-12,1.072)
 _actor(g,16,Vector3(2.206,.382,-.291),-27)
 if Book.staff(g.s):_actor(g,18,Vector3(-2.398,.301,-.15),21)
 else:
  b(-2.58,1.228,.74,.834,.526,.371,Ink)
  b(-2.58,1.261,.955,.65,.311,.113,Mint)
  b(-2.58,1.033,.899,.957,.142,.648,Ink)
  for j in range(3):b(-2.8+.213*j,1.151,1.148,.147,.062,.123,[Cream,Tomato,Sun][j])
  bake()
 for i in 3:
  var x=(i-1)*2.385
  var pos=Vector3(x,.982,1.336)
  _food(i)
  bake(pos,1.22 if i==dish else 1.)
  _marker(Vector3(x,.621,2.206))
 boat()
 _float(bake(Vector3(2.813,.036,-3.48),.653,-9))
func _travel(n):
 water()
 oval(0,.003,0,4.64,.168,2.384,Mint)
 oval(0,.038,0,4.435,.339,2.291,Beach)
 oval(0,.173,0,4.246,.279,2.133,Moss)
 for side_ in [-1,1]:palm(side_*3.216,.272,-.406,1.127)
 bake()
 if n==4:
  city()
  bake(Vector3(0,.447,0),1.207,-11)
 else:
  b(0,.429,0,6.186,.12,1.407,Ink)
  for j in range(11):b((j-5)*.549,.503,0,.316,.031,.088,Shell)
  b(-2.103,1.067,-.718,.535,1.324,.594,Cream)
  b(-2.103,1.686,-.718,.846,.594,.872,Ocean)
  b(-2.103,2.006,-.718,.911,.161,.916,Tomato)
  bake()
  plane()
  airliner=bake(Vector3(.374,1.452,.557),1.28,46)
  plane_home=airliner.position
 for side_ in [-1,1]:
  boat()
  _float(bake(Vector3(4.053*side_,.046,1.629),.768,-21*side_))
func _island(g,can_play):
 backdrop()
 oval(0,-.381,-.386,5.142,.476,3.814,"adeddc")
 oval(0,-.326,-.418,4.786,.574,3.811,Beach)
 oval(.068,-.108,-1.746,3.446,.446,1.513,Moss)
 house(0,.342,-1.581,2.243,1.338,Orange)
 palm(-2.871,.141,-1.249,1.576)
 palm(1.877,.223,-1.723,1.82)
 shrub(-1.789,.314,-1.041,1.221)
 shrub(1.562,.268,-1.173,.782)
 beach_brella(-2.602,.193,.153,1.017)
 for side_ in [-1,1]:
  for j in range(3):
   var p=side_*(3.547+.206*j)
   oval(p,.144,-.659+.26*j,.196,.149,.209,"849fb5")
   spray(p,.224,-.629+.26*j,.794)
 for i in 3:
  var x=(i-1)*2.58
  for p in 3:oval(x+.167*(p-1),.241,1.056+.057*(p%2),.157,.049,.111,"deaa61")
  _marker(Vector3(x,.174,1.078))
 for j in mini(6,Book.shells(g.s) if can_play else 6):conch((j-2.5)*.384,.282,.369,.927,j)
 bake()
 boat(Ocean)
 _float(bake(Vector3(2.702,.254,.136),.932,18),.667)
 _actor(g,16,Vector3(-1.342,.286,.068),28)
 _actor(g,0,Vector3(1.113,.286,.08),-24,.93)
 if op=="find":
  var id=(Book.shells(g.s)-1)%6
  conch(0,0,0,2.112,id)
  _float(bake(Vector3((Book.CLUES[id][2]-1)*2.588,.763,1.14)),1.946)

func _motion():
 for item in bob:
  var node=item[0]
  var t=elapsed*item[3]+item[1].x
  node.position=item[1]+Vector3(.093*sin(t*.72),.047*sin(2.116*t),0)
  node.rotation.z=item[2].z+.057*sin(t*1.324)
 if is_instance_valid(airliner):
  airliner.position=plane_home+Vector3(.112*sin(elapsed*.94),.071*cos(elapsed*1.266),.083*sin(elapsed*.94))
  airliner.rotation.z=.056*sin(elapsed*1.784)
 for a in actors:
  var t=elapsed*2.8+a.id
  var cheer=sin(PI*minf(1.,elapsed*.847)) if celebrate else 0.
  a.rig.position.y=.009*sin(t)+cheer*.083*absf(sin(7.41*elapsed))
  a.rig.rotation.z=.017*cos(t)
  a.skin.set_shader_parameter("turn",Vector3(.035+.029*cos(t*.86),.124*sin(t*.53),.046*sin(t*.68)))
  a.skin.set_shader_parameter("blink",clampf(1.-absf(fposmod(elapsed+.313*a.id,3.6)-2.06)*15.,0.,1.))
  a.skin.set_shader_parameter("smile",.916)
  a.skin.set_shader_parameter("voice",.17+cheer*.617)
  for i in 2:
   var arm=a.parts[i+1]
   arm.rotation.z=(i*2-1)*(.201+.057*sin(t)+cheer*2.03)
   arm.rotation.x=-.076+.13*sin(t+i)
 if is_instance_valid(puppy):
  var t=elapsed
  var walk=0.
  var run=0.
  if op=="fetch":
   walk=smoothstep(.275,1.265,t)-smoothstep(1.582,2.811,t)
   run=smoothstep(.175,.49,t)-smoothstep(2.689,2.96,t)
   var toss=smoothstep(.06,1.141,t)-smoothstep(1.582,2.811,t)
   ball.position=Vector3(-.633-toss*1.79,.382+.816*sin(PI*minf(1.,t/.973)),1.086)
  elif op=="feed":walk=-.261*(smoothstep(.08,.92,t)-smoothstep(2.101,2.864,t))
  var petting=.067*sin(13.*t) if op=="brush" else 0.
  puppy.position=Vector3(.17-2.418*walk,.235+.015*sin(t*6.2)+.117*absf(sin(t*9.))*run,.719+.353*absf(walk))
  puppy.rotation.y=-.233+sin(2.3*t)*.125+run*1.29*(2.*smoothstep(1.276,1.658,t)-1.)
  puppy.rotation.z=petting+run*.061*cos(t*26.)
  tail.rotation.y=.914*sin(t*10.7)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(dt):
 if not is_instance_valid(viewport):return
 elapsed+=dt
 delay-=dt
 if delay>0.:return
 delay=1./30.
 _motion()
