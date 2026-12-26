extends RefCounted

# One batch for the pier and one per moving part. Only the transforms change
# during a round. The game clock drives every animation, including the water.
const Live=preload("res://scripts/features/lights/live_stage.gd")
const Rules=preload("res://scripts/features/quay/rings_rules.gd")
const COLORS=["ff516d","28cae0","ffad25","9270eb","31c898","fa6b38"]
const INK="251e39"
const NAVY="18385b"
const CREAM="fff0ce"
const WHITE="fff9ed"
const GOLD="ffb327"
const RED="e54143"
const BLUSH="ff856e"
const WOOD="844339"
const SIDES=[-1,1]
const LANTERN=Vector3(5.04,.93,-2.31)
var scene=Live.new()
var view:SubViewport:
 get:return scene.view
var room:Node3D:
 get:return scene.room
var nodes:Dictionary:
 get:return scene.nodes

func mount(h,g):
 release()
 var minutes=720
 if h!=null and "s" in h and h.s is Dictionary:minutes=int(h.s.get("time",720))
 var night=minutes<360 or minutes>=1080
 scene.mount(g)
 scene.begin("ring toss",Rect2(0,0,1000,450))
 # Match Rules.screen exactly. Both axes must have the same pixel density.
 view.size=Vector2i(1280,576)
 scene.ortho(450./Rules.SCALE,Vector3(0,9,12))
 scene.camera.near=4.
 scene.camera.far=25.
 _lighting(night)
 var p=scene.painter()
 _harbor(p,night)
 _deck(p)
 _toys(p)
 _hoops(p)
 _contact(p,night)
 scene.finish(p)

func release():
 scene.release()

func paint(h):
 scene.paint(h)

func _lighting(night):
 for n in room.get_children():
  if n is WorldEnvironment:
   n.environment.ambient_light_energy=.42 if night else .48
   n.environment.ambient_light_color=Color("85affe" if night else "fff8f5")
  if n is DirectionalLight3D:
   n.light_energy=.39 if night else .59
   n.light_color=Color("efd4c7" if night else "fff2df")
   n.rotation_degrees=Vector3(-49,-41,0)
   n.shadow_bias=.047
   n.shadow_normal_bias=1.18
   n.shadow_enabled=true
   n.shadow_opacity=.56
   n.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
   n.directional_shadow_max_distance=23.
 if night:
  for side in SIDES:
   var lamp=OmniLight3D.new()
   lamp.position=Vector3(side*LANTERN.x,1.86,LANTERN.z+.3)
   lamp.omni_range=4.15
   lamp.light_color=Color("ffac57")
   lamp.light_energy=1.39
   room.add_child(lamp)

func _harbor(p,night):
 p.b(0,-1.,0,20,.2,23,"1c4262" if night else "258faa")
 for side in SIDES:
  for j in 4:
   var x=side*6.48
   var z=j*2.29-3.95
   p.tube(x,-.39,z,.19,1.47,WOOD)
   p.tube(x,.33,z,.205,.126,"ae664b")
   for k in 3:p.tube(x,.24-k*.066,z,.204,.054,"deb575")
   p.tube(x,.4,z,.137,.016,"d68f5c")
   p.tube(x,.412,z,.095,.012,"b36c48")
  p.tube(side*6.48,.94,-3.95,.078,1.35,NAVY)
  p.oval(side*6.48,1.61,-3.95,.112,.105,.112,GOLD)
 scene.put("harbor",p)
 # Broken bands of reflected light and a little sailboat beyond the pier.
 var ripples=["377991","33708c","f9b269","27658a"] if night else ["7bdbce","46b3bd","aae3d7","3684aa"]
 for j in 175:
  var x=(j*19%97-48)*.17
  var z=(j*37%89-44)*.183
  if absf(x)<6.22 and z> -5.:continue
  p.oval(x,-.892,z,.126+.079*(j%4),.013,.052,ripples[j%4])
 scene.put("water",p).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 p.oval(0,.04,0,.58,.17,.232,WOOD)
 p.oval(0,.14,0,.623,.105,.24,CREAM)
 p.oval(0,.21,0,.53,.051,.19,RED)
 p.b(0,.63,0,.036,.89,.039,NAVY)
 for i in 12:
  var width=.48-.036*i
  p.b(-width*.5,.274+i*.06,0,width,.061,.024,GOLD if i<4 else WHITE)
  if i<9:p.b(width*.42,.274+i*.06,.01,width*.79,.061,.026,CREAM)
 p.b(.11,1.03,0,.23,.116,.035,RED)
 scene.put("boat",p,Vector3(7.17,-.87,-2.75))
 _lantern(p)
 scene.put("east",p,LANTERN)
 scene.copy("west","east",LANTERN*Vector3(-1,1,1))
 # Scalloped string lights hang high enough to leave both crowns in silhouette.
 for j in 32:
  var x=(j-15.5)*.405
  var sway=cos(x*TAU/3.24)
  p.b(x,1.025-.244*sway,-4.03,.442,.026,.026,NAVY,24.*sin(x*TAU/3.24))
  p.tube(x,.957-.244*sway,-4.03,.043,.132,NAVY)
 scene.put("cord",p)
 for j in 32:
  var x=(j-15.5)*.405
  p.oval(x,.876-.244*cos(x*TAU/3.24),-4.03,.075,.092,.075,"ffd250" if j%2 else "ffffcf")
 for side in SIDES:
  for j in 10:p.oval(side*6.216,.151,-3.61+.76*j,.069,.072,.069,CREAM if j%2 else GOLD)
 var lamps=scene.put("lights",p)
 lamps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 lamps.material_override=p.mat.duplicate()
 lamps.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func _lantern(p):
 p.oval(0,0,0,.347,.463,.332,"fa6138")
 for j in 6:
  var y=(j-2.5)*.127
  p.tube(0,y,0,.347*sqrt(1.-pow(y/.463,2)),.018,"bd3837")
 for side in SIDES:
  p.tube(0,.433*side,0,.174,.089,NAVY)
  p.tube(0,.392*side,0,.192,.039,GOLD)
 p.tube(0,1.111,0,.018,1.283,NAVY)
 p.tube(0,-.55,0,.025,.163,GOLD)
 p.tapered(0,-.687,0,.08,.161,RED)
 for j in 5:
  var a=j*TAU/5.
  p.oval(sin(a)*.094,cos(a)*.094,.318,.059,.074,.028,CREAM,-rad_to_deg(a))
 p.oval(0,0,.347,.055,.055,.023,GOLD)

func _deck(p):
 p.b(0,-.334,-.2,12.65,.57,7.96,WOOD)
 for j in 23:
  var z=(j-11)*.345-.2
  p.b(0,-.065,z,12.62,.123,.338,["c5794e","d88957","e19561","cf8153"][j%4])
  for i in 5:
   var x=(((j*17+i*7)%41)-20)*.285
   p.b(x,-.003,z+.114*sin(j+i),.263+.48*absf(sin(x)),.004,.013,"b66843")
 for side in SIDES:
  p.b(side*6.216,.036,-.2,.185,.13,7.93,WOOD)
  p.b(side*6.216,.101,-.2,.07,.034,7.93,"f7b659")
 p.b(0,.111,-4.109,12.56,.241,.147,RED)
 p.b(0,.249,-4.109,12.56,.055,.167,CREAM)
 # Inlaid fabric lanes and twin rails recessed into the middle lane.
 for row in 3:
  var z=Rules.spot([0,4,7][row],0.).y
  var length=[11.83,10.68,8.64][row]
  var border=["e05a43","149e9e","e69125"][row]
  p.b(0,.001,z,length,.011,1.996,WOOD)
  p.b(0,.01,z,length-.091,.01,1.912,["e6a986","83c9c2","e3bb73"][row])
  for side in SIDES:
   p.b(0,.017,z+side*.899,length-.091,.008,.096,border)
   p.b(0,.017,z+side*.795,length-.091,.008,.028,CREAM)
   for k in 18:
    p.b((k-8.5)*(length-.17)/18.,.023,z+side*.899,.156,.004,.022,CREAM)
   p.b(side*(length*.5-.104),.017,z,.119,.009,1.867,border)
   if row==1:
    p.b(0,.018,z+side*.134,9.92,.009,.098,"4e6467")
    p.b(0,.024,z+side*.153,9.92,.004,.021,"deffef")
    for j in SIDES:
     p.b(side*5.01,.02,z+j*.146,.086,.011,.365,WHITE,0,side*j*37)
 # Counter and woven launch mat.
 for j in 31:
  p.b((j-15)*.525,-.141,4.99,.519,.382,2.43,"a64542" if j%2 else "ae4c4a")
 p.b(0,.072,3.833,16,.084,.117,GOLD)
 p.b(0,.061,3.962,16,.022,.057,CREAM)
 p.b(0,.068,4.99,2.78,.062,2.42,"23546a")
 for side in SIDES:
  p.b(side*1.301,.105,4.99,.031,.007,2.42,GOLD)
  p.b(side*1.222,.105,4.99,.014,.007,2.42,CREAM)
 scene.put("pier",p)

func _toys(p):
 # Extra segments are reserved for the plush silhouettes.
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=14
 ball.rings=7
 p.shapes[2]=ball.surface_get_arrays(0)
 for i in 9:
  var row=Rules.row(i)
  var source=[0,4,7][row]
  if i==source:
   _drum(p,row)
   scene.put(i,p)
  else:scene.copy(i,source)
  match i:
   0:_crab(p)
   1:_penguin(p)
   2:_turtle(p)
   3:_octopus(p)
   4:_seal(p)
   5:_puffer(p)
   6:_otter(p)
   7,8:_cetacean(p,i==8)
  scene.put("toy"+str(i),p,Vector3.ZERO,nodes[i])

func _drum(p,row):
 var r=Rules.RADII[row]
 var color=[RED,"0d9596",GOLD][row]
 p.tube(0,.065,0,r,.083,color)
 p.tube(0,.126,0,r,.051,CREAM)
 p.tube(0,.163,0,r,.037,color)
 p.tube(0,.19,0,r-.049,.019,CREAM)
 for j in 10:
  var a=j*TAU/10.
  p.oval((r-.036)*sin(a),.186,(r-.036)*cos(a),.024,.015,.024,GOLD if row!=2 else RED)

func _eyes(p,x,y,z,cheeks=true):
 for side in SIDES:
  p.oval(side*x,y,z,.066,.083,.055,INK,0,side*14,-18)
  p.oval(side*x-.013,y+.038,z+.042,.021,.023,.016,WHITE)
  p.oval(side*x+.019,y-.012,z+.052,.012,.011,.01,"b5829e")
  if cheeks:p.oval(side*(x+.084),y-.079,z-.048,.071,.036,.039,BLUSH,0,side*22,-16)

func _smile(p,y,z):
 p.oval(0,y,z,.068,.063,.039,INK,0,0,-15)
 p.oval(0,y-.023,z+.032,.041,.022,.014,"ff7773")

func _crab(p):
 var shell="f24c40"
 for side in SIDES:
  for j in 3:
   p.oval(side*(.2+.088*j),.296+.037*j,.207-.162*j,.102,.113,.096,shell,side*25)
  p.oval(side*.484,.671,0,.091,.235,.1,shell,-side*36)
  p.oval(side*.584,.843,.031,.132,.164,.128,"fd6f46")
  for finger in SIDES:
   p.oval(side*.584+finger*.079,.95,.031,.062,.12,.095,"fd6f46",-finger*26)
  p.oval(side*.206,.868,.079,.142,.175,.138,shell)
  p.oval(side*.206,.9,.153,.125,.136,.131,CREAM)
 p.oval(0,.593,0,.475,.349,.353,shell)
 p.oval(0,.477,.18,.329,.205,.201,"ffb779")
 _eyes(p,.206,.931,.264,false)
 for side in SIDES:p.oval(side*.24,.705,.284,.087,.045,.038,"ffac93")
 _smile(p,.677,.341)

func _penguin(p):
 p.oval(0,.633,-.035,.393,.439,.342,NAVY)
 p.oval(0,.591,.141,.311,.355,.218,WHITE)
 for side in SIDES:
  p.oval(side*.192,.272,.126,.164,.094,.203,GOLD,0,side*18)
  p.oval(side*.378,.606,.002,.102,.216,.11,NAVY,side*29)
  p.oval(side*.069,1.233,-.021,.067,.164,.056,NAVY,-side*28)
 p.oval(0,.722,0,.401,.094,.367,RED)
 p.oval(-.176,.609,.297,.079,.178,.065,RED,-23)
 p.oval(0,.977,-.012,.435,.348,.369,NAVY)
 for side in SIDES:p.oval(side*.14,.954,.193,.228,.259,.199,WHITE)
 _eyes(p,.158,1.008,.373)
 p.oval(0,.919,.398,.104,.057,.097,GOLD)
 p.oval(0,.887,.394,.077,.036,.074,"ea772c")

func _turtle(p):
 var mint="84d27b"
 for side in SIDES:
  p.oval(side*.246,.3,.107,.151,.129,.149,mint)
  p.oval(side*.397,.52,-.049,.132,.24,.107,mint,side*45)
 p.oval(0,.635,-.148,.44,.424,.353,"32885f")
 for j in 7:
  var a=j*TAU/7.
  p.oval(.34*cos(a),.64+.309*sin(a),-.19,.131,.146,.173,"56af64")
 p.oval(0,.51,.123,.328,.287,.236,"ffe499")
 p.oval(0,.944,.075,.46,.369,.39,mint)
 p.oval(0,.85,.295,.331,.209,.171,"d2eb94")
 _eyes(p,.193,1.004,.411)
 _smile(p,.896,.467)
 for j in 5:
  var a=j*TAU/5.
  p.oval(-.239+.092*sin(a),1.224+.082*cos(a),.125,.06,.071,.044,"fc796f",-rad_to_deg(a))
 p.oval(-.239,1.229,.165,.057,.057,.051,GOLD)

func _octopus(p):
 var violet="ac6bd3"
 for j in 8:
  var a=j*TAU/8.
  p.oval(sin(a)*.341,.299,cos(a)*.341,.114,.089,.166,"ffb4cf",0,rad_to_deg(a))
  p.oval(sin(a)*.321,.36,cos(a)*.321,.123,.127,.18,violet,0,rad_to_deg(a))
 p.oval(0,.783,0,.452,.476,.435,violet)
 for j in 3:p.oval(-.256+.076*j,1.099+.041*j,.192,.039,.034,.036,"f6acce")
 _eyes(p,.195,.864,.393)
 p.oval(0,.744,.446,.114,.103,.124,"f082aa")
 p.oval(0,.767,.544,.06,.057,.036,"702c60")
 for side in SIDES:p.oval(.249+side*.099,1.158,.054,.116,.091,.057,RED,side*23)
 p.oval(.249,1.153,.101,.076,.077,.054,GOLD)

func _seal(p):
 var fur="b5d8ea"
 p.oval(0,.58,-.057,.401,.396,.348,fur)
 p.oval(0,.543,.169,.3,.304,.144,WHITE)
 for side in SIDES:
  p.oval(side*.371,.509,0,.129,.215,.126,fur,side*38)
  p.oval(side*.179,.289,.132,.164,.09,.192,fur)
 p.oval(0,.878,0,.47,.411,.39,fur)
 _eyes(p,.197,.948,.347)
 for side in SIDES:
  p.oval(side*.08,.825,.379,.128,.111,.083,WHITE)
  for j in 3:p.oval(side*(.082+j*.029),.837-(j%2)*.034,.462,.011,.011,.011,INK)
 p.oval(0,.894,.46,.072,.042,.045,INK)
 p.tube(0,1.219,0,.242,.112,NAVY)
 p.tube(0,1.301,0,.255,.117,WHITE)
 p.tube(0,1.352,0,.274,.038,"2968ae")
 p.oval(0,1.306,.25,.044,.055,.033,GOLD)
 for side in SIDES:p.oval(side*.085,.562,.328,.097,.066,.045,RED,side*18)
 p.oval(0,.563,.362,.053,.052,.046,GOLD)

func _puffer(p):
 var saffron="ffaa29"
 for j in 12:
  var a=j*TAU/12.
  p.oval(.486*sin(a),.704+.468*cos(a),-.023,.057,.124,.064,"f87b23",-rad_to_deg(a))
 p.oval(0,.722,0,.512,.502,.478,saffron)
 p.oval(0,.564,.119,.45,.353,.385,CREAM)
 for side in SIDES:
  p.oval(side*.516,.597,.098,.098,.181,.139,"ff8827",-side*46)
  p.oval(side*.329,1.013,.196,.052,.049,.064,CREAM)
  p.oval(side*.211,1.091,.201,.038,.047,.066,CREAM)
 _eyes(p,.212,.846,.405)
 p.oval(0,.741,.481,.094,.086,.083,"fe6960")
 p.oval(0,.76,.554,.052,.046,.027,INK)

func _otter(p):
 var fur="b56842"
 p.oval(0,.59,-.039,.383,.429,.352,fur)
 p.oval(0,.544,.134,.308,.338,.183,"ffd799")
 for side in SIDES:
  p.oval(side*.196,.304,.132,.141,.106,.156,"894432")
  p.oval(side*.357,1.125,0,.128,.14,.128,fur)
  p.oval(side*.365,1.138,.058,.087,.092,.082,"ffb686")
 p.oval(0,.933,0,.482,.406,.407,fur)
 p.oval(0,.884,.153,.412,.305,.272,"ffdda7")
 _eyes(p,.189,.986,.381)
 for side in SIDES:
  p.oval(side*.077,.879,.397,.117,.094,.068,CREAM)
  p.oval(side*.264,.574,.208,.106,.175,.119,fur,-side*39)
 p.oval(0,.934,.447,.071,.052,.048,"542d2a")
 # Tiny scallop held in both paws.
 for j in range(-2,3):p.oval(.056*j,.561,.342,.046,.122,.061,"f87878" if j%2 else "ffb294",-j*17)

func _cetacean(p,orca):
 var skin="27315f" if orca else "3686df"
 p.oval(0,.696,-.012,.57,.487,.535,skin)
 p.oval(0,.519,.136,.503,.309,.427,CREAM)
 for side in SIDES:
  p.oval(side*.532,.583,-.009,.201,.101,.145,skin,side*(-37 if orca else 24))
  p.oval(side*.167,.934,-.468,.199,.089,.111,skin,side*24)
  if orca:p.oval(side*.391,.919,.307,.082,.142,.074,WHITE,-side*37)
 if not orca:
  p.oval(-.223,1.002,.338,.086,.039,.061,"bce8ff",29)
  p.oval(-.345,.911,.312,.041,.038,.056,"bce8ff")
 _eyes(p,.221,.808,.479,not orca)
 _smile(p,.682,.533)
 _crown(p,"23cfc7" if orca else RED)

func _crown(p,jewel):
 p.tube(0,1.199,0,.303,.152,GOLD)
 p.tube(0,1.141,0,.316,.043,"de7820")
 p.tube(0,1.265,0,.316,.036,"ffe775")
 for j in 5:
  var a=j*TAU/5.
  p.tapered(.223*sin(a),1.338,.223*cos(a),.097,.179,GOLD)
  p.oval(.225*sin(a),1.449,.225*cos(a),.061,.059,.061,"ffe277")
 p.oval(0,1.211,.302,.078,.087,.044,jewel)
 p.oval(-.018,1.238,.345,.022,.021,.013,WHITE)

func _hoops(p):
 var torus=TorusMesh.new()
 torus.inner_radius=Rules.INNER
 torus.outer_radius=Rules.OUTER
 torus.rings=72
 torus.ring_segments=10
 p.shapes.append(torus.surface_get_arrays(0))
 p.mat=p.mat.duplicate()
 p.mat.roughness=.39
 for j in COLORS.size():
  p.stamp(p.shapes.size()-1,Vector3.ZERO,Vector3.ONE,COLORS[j],Vector3.ZERO)
  for k in 4:
   for edge in SIDES:
    var a=k*PI*.5+edge*.095
    var center=Vector3(sin(a),0,cos(a))*(Rules.INNER+Rules.TUBE)
    p.stamp(1,center,Vector3(Rules.TUBE+.004,.126,Rules.TUBE+.004),CREAM,Vector3(0,rad_to_deg(a),90))
  scene.meshes["band"+str(j)]=p._mesh()
 scene.copy("hoop","band0")
 for i in 9:scene.copy("won"+str(i),"band0").visible=false

func sync(game):
 if not is_instance_valid(view):return
 var time=game.clock
 nodes.water.position.x=.09*sin(time*1.3)
 nodes.boat.position.y=-.87+.061*sin(time*1.95)
 nodes.boat.rotation.z=.089*sin(time*1.95+.66)
 nodes.east.rotation.z=.067*sin(time*2.2)
 nodes.west.rotation.z=.061*sin(time*2.2+.61)
 for i in 9:
  var at=game.spot(i)
  nodes[i].position=Vector3(at.x,0,at.y)
  var toy=nodes["toy"+str(i)]
  var impact=game.phase=="rest" and game.target==i
  var rise=sin(PI*clampf(game.elapsed/.47,0.,1.)) if impact else 0.
  var caught=game.rings.has(i)
  toy.position.y=.226*rise if impact and game.winner==i else 0.
  toy.rotation.x=-.19
  toy.position.z=.14
  toy.rotation.z=.026*sin(time*2.5+i*1.13)+.162*rise*sin(game.elapsed*19.)
  toy.rotation.y=.093*sin(time*1.29+i*.66) if Rules.row(i)==1 and not caught else 0.
  var won=nodes["won"+str(i)]
  won.visible=caught
  var shade=nodes["shade"+str(i)]
  shade.visible=caught
  if caught:
   won.mesh=scene.meshes["band"+str(game.ring_colors[i])]
   won.position=game.ring_position() if impact and game.winner==i else Rules.contact(at)
   shade.position=Vector3(won.position.x+.027,.029,won.position.z-.018)
 var hoop=nodes.hoop
 hoop.visible=not game.done and not (game.phase=="rest" and game.winner>=0)
 if not hoop.visible:return
 var used=Rules.COUNT-game.left
 var flying=game.phase in ["air","rest"]
 var index=used-1 if flying else used
 hoop.mesh=scene.meshes["band"+str(index)]
 hoop.position=game.ring_position()
 var spin=0.
 var tilt=0.
 var size=1.
 if game.phase=="air":
  spin=game.elapsed*8.
  tilt=.127*sin(PI*game.elapsed/game.duration)
 elif game.phase=="rest":
  var u=game.elapsed/Rules.REST
  spin=game.duration*8.+(2.-u)*u
  # A glancing contact only wobbles. A solid deflection kicks one edge up.
  var height=maxf(0.,hoop.position.y-Rules.FLOOR)
  tilt=height*(.89 if game.outcome=="bounce" else .51)
  size=1.-smoothstep(.75,1.,u)
 hoop.scale=Vector3.ONE*maxf(.001,size)
 hoop.rotation=Vector3(-tilt,spin,0)

# Soft, local contact patches survive even when shadow maps are disabled.
# A radial profile also gives a caught ring a hollow centre. Each patch is
# baked once as coloured vertices, including the small bulbs' additive halos.
func _patch(p,center,rx,rz,color,profile,steps=24,face=false):
 var stride=profile.size()
 var vertical=Vector3(0,.8,-.6) if face else Vector3.BACK
 for j in steps+1:
  var a=TAU*j/steps
  var ray=Vector3.RIGHT*(rx*cos(a))+vertical*(rz*sin(a))
  for k in stride:
   var tone=Color(color)
   tone.a=profile[k].y
   p.vertices.append(center+ray*profile[k].x)
   p.colors.append(tone)
   p.normals.append(Vector3.UP)
   if j==0 or k==0:continue
   var last=p.vertices.size()-1
   for index in [last-stride-1,last-stride,last,last-stride-1,last,last-1]:p.indices.append(index)

func _contact(p,night):
 p.mat=p.mat.duplicate()
 p.mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 p.mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 p.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 p.mat.render_priority=-2
 var dark="18102f" if night else "522128"
 var soft=[Vector2(0,.38),Vector2(.46,.25),Vector2(.79,.081),Vector2(1,0)]
 var tight=[Vector2(0,.61),Vector2(.57,.51),Vector2(.73,.207),Vector2(1,0)]
 for i in 9:
  var row=Rules.row(i)
  var key="base_shadow"+str(row)
  if i in [0,4,7]:
   var r=Rules.RADII[row]
   _patch(p,Vector3(.18,.027,-.145),r+.391,r+.245,dark,soft)
   _patch(p,Vector3(0,.028,0),r*1.59,r*1.54,dark,tight)
   _patch(p,Vector3(0,.202,0),r-.046,r-.046,dark,soft)
   scene.meshes[key]=p._mesh()
  var disk=scene.copy("contact"+str(i),key,Vector3.ZERO,nodes[i])
  disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var hoop_r=Rules.INNER+Rules.TUBE
 var edge=[Vector2(.838,0),Vector2(.913,.23),Vector2(.978,.47),Vector2(1.042,.51),Vector2(1.09,.213),Vector2(1.14,0)]
 _patch(p,Vector3.ZERO,hoop_r,hoop_r,dark,edge,64)
 scene.meshes["rim_shadow"]=p._mesh()
 for i in 9:
  var shade=scene.copy("shade"+str(i),"rim_shadow")
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  shade.visible=false
 for side in SIDES:
  _patch(p,Vector3(side*LANTERN.x+.16,.006,LANTERN.z-.14),.612,.48,dark,soft)
  for j in 4:_patch(p,Vector3(side*6.48,-.885,j*2.29-3.95),.49,.53,dark,soft)
 _patch(p,Vector3(7.17,-.884,-2.75),.727,.374,dark,soft)
 scene.put("dock_shadows",p).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if not night:return
 p.mat=p.mat.duplicate()
 p.mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 var amber=[Vector2(0,.42),Vector2(.34,.26),Vector2(.73,.051),Vector2(1,0)]
 for side in SIDES:
  var lantern=Vector3(side*LANTERN.x,0,LANTERN.z)
  _patch(p,lantern+Vector3(0,.009,0),1.22,1.18,"ff691d",amber)
  _patch(p,lantern+Vector3(0,LANTERN.y+.3,.4),.87,.923,"ff821e",amber,32,true)
  for j in 10:_patch(p,Vector3(side*6.216,.218,-3.525+.76*j),.26,.26,"ffac49",amber,12,true)
 for j in 32:
  var x=(j-15.5)*.405
  var y=.948-.244*cos(x*TAU/3.24)
  _patch(p,Vector3(x,y,-3.93),.315,.349,"ffb440",amber,12,true)
 scene.put("halo",p).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
