extends RefCounted

# Local X runs along the frontage, local +Z faces the arrivals plaza (+X
# in world space). The landing strip uses the same axes, with north at +X.
const Batch=preload("res://scripts/features/coast_batch.gd")
const IVORY="fff0ce"
const BLUE="1f5871"
const AQUA="30878a"
const RED="cf4938"
const BRASS="e6ad58"
const DARK="283849"
const LIGHT="ffe2a0"
const GLASS="78c8dc"
const SIDES=[-1.,1.]
var across=Basis(Vector3.BACK,PI*.5)
var forward=Basis(Vector3.RIGHT,PI*.5)
var boxes=Batch.new()
var balls=Batch.new()
var pipes=Batch.new()
var cones=Batch.new()
var panes=Batch.new()
var globe=SphereMesh.new()
var tube=CylinderMesh.new()
var taper=CylinderMesh.new()

func build(s):
 globe.radial_segments=14
 globe.rings=7
 for mesh in [tube,taper]:
  mesh.radial_segments=20
  mesh.rings=1
  mesh.height=1.
  mesh.top_radius=.5
  mesh.bottom_radius=.5
 taper.bottom_radius=.095
 _strip(s)
 _terminal(s)
 _tower(s)
 _airliner(s)

func _base(s,x,z,label):
 var group=MultiMeshInstance3D.new()
 group.name=label
 group.position=Vector3(x,.15,z)
 group.rotation.y=PI*.5
 group.visibility_range_end=[78.,112.,156.][s.quality]
 group.material_override=s.mat(2)
 if s.quality==0:group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 s.add_child(group)
 return group

func _finish(s,group,bounds=null):
 group.multimesh=boxes._mesh(boxes.cube)
 for row in [[balls,globe],[pipes,tube],[cones,taper]]:
  if row[0].pieces.is_empty():continue
  var mesh=MultiMeshInstance3D.new()
  mesh.multimesh=row[0]._mesh(row[1])
  mesh.material_override=group.material_override
  mesh.visibility_range_end=group.visibility_range_end
  mesh.cast_shadow=group.cast_shadow
  group.add_child(mesh)
 if bounds!=null:s.district.landmarks.append([bounds,group])

func _box(x,y,z,w,h,d,tint,turn=Basis.IDENTITY):
 boxes._piece(Vector3(x,y,z),Vector3(w,h,d),tint,turn)

func _oval(x,y,z,w,h,d,tint,turn=Basis.IDENTITY):
 balls._piece(Vector3(x,y,z),Vector3(w,h,d),tint,turn)

func _post(x,y,z,w,h,d,tint,turn=Basis.IDENTITY):
 pipes._piece(Vector3(x,y,z),Vector3(w,h,d),tint,turn)

func _strip(s):
 var group=_base(s,-120.,-34.,"Runway")
 group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _box(0.,.008,0.,59.,.028,8.9,"47505b")
 for j in range(-6,7):_box(j*3.5,.029,0.,1.72,.01,.16,IVORY)
 for edge in SIDES:
  _box(0.,.03,edge*3.88,57.,.012,.12,IVORY)
  for j in range(-9,10):
   _post(j*3.,.057,edge*4.18,.22,.087,.22,DARK)
   _oval(j*3.,.102,edge*4.18,.156,.118,.156,LIGHT if abs(j)<8 else "4afff2")
  for side in SIDES:
   for j in 4:_box(edge*27.,.03,side*(.57+j*.82),2.85,.012,.48,IVORY)
   _box(edge*22.7,.03,side*2.54,1.73,.013,.77,IVORY)
 # Taxi centreline and stopping bar in front of the parked aircraft.
 _box(13.8,.029,7.,.10,.018,5.1,BRASS)
 _box(13.8,.029,13.74,2.65,.018,.16,BRASS)
 for j in 6:_box(13.8,.029,10.+j*.62,.10,.018,.38,BRASS)
 _finish(s,group)

func _terminal(s):
 var hall=_base(s,-104.,-34.,"AirportTerminal")
 # Raised sandstone plinth, blue glass curtain wall and clerestory.
 _box(0.,.22,0.,17.94,.44,7.98,"c5875f")
 panes._box(0.,2.12,0.,17.68,3.52,7.75,GLASS)
 for y in [.46,2.43,3.8]:_box(0.,y,0.,17.83,.12,7.92,IVORY)
 for j in range(-7,8):
  if abs(j)>1:_box(j*1.237,2.06,0.,.125,3.58,8.02,IVORY)
 for side in SIDES:
  for j in range(-3,4):_box(8.83*side,2.08,j*1.19,.145,3.48,.116,IVORY)
 # Vaulted copper roof with rolled ends and raised seam bands.
 _box(0.,3.93,0.,18.32,.29,8.38,BLUE)
 _post(0.,4.,0.,2.64,18.32,8.36,AQUA,across)
 for j in range(-6,7):_post(j*1.51,4.,0.,2.72,.087,8.45,"85bdb1",across)
 _box(0.,3.93,4.23,18.31,.13,.12,BRASS)
 # Sliding entry, brass handles and a shallow cantilevered awning.
 _box(0.,1.35,3.99,4.12,2.7,.28,BLUE)
 for side in SIDES:
  panes._box(side*.97,1.31,4.132,1.78,2.49,.063,GLASS)
  _box(side*.97,.97,4.179,1.78,.108,.035,IVORY)
  _box(side*.16,1.09,4.214,.055,.63,.064,BRASS)
  for j in [2.18,6.47]:
   _post(side*j,1.37,5.22,.17,2.74,.17,BLUE)
   _post(side*j,.29,5.22,.30,.58,.30,BRASS)
   _post(side*j,2.56,5.22,.27,.22,.27,IVORY)
  for j in range(4):
   _oval(side*(3.1+j*.88),2.59,5.28,.24,.13,.24,LIGHT)
 _box(0.,2.779,4.84,14.6,.257,1.84,RED)
 _box(0.,2.653,4.84,14.62,.069,1.86,IVORY)
 _box(0.,2.821,5.76,14.63,.054,.036,BRASS)
 boxes._words(s,hall,"DEPARTURES",Vector3(-4.31,3.26,4.055),3.27,.36)
 boxes._words(s,hall,"ARRIVALS",Vector3(4.31,3.26,4.055),2.91,.36)
 for side in SIDES:
  _box(side*4.31,3.26,3.989,3.92,.59,.105,BLUE)
  _box(side*4.31,.256,4.76,3.44,.49,.63,"b86039")
  _box(side*4.31,.49,4.76,3.56,.098,.74,IVORY)
  for j in 10:
   var x=side*(2.94+j*.302)
   _oval(x,.630,4.76,.61,.52+.12*cos(j*2.),.62,["548849","8ba449","34764f"][j%3])
   var y=.92+.105*sin(j*2.6)
   _box(x,y-.13,4.96,.024,.32,.028,"7ea046")
   _oval(x-.077,y-.137,5.,.16,.079,.085,"a9c652",Basis(Vector3.BACK,-.64))
   for k in 5:
    var p=Vector2.from_angle(k*TAU/5.)*.071
    _oval(x+p.x,y+p.y,5.02,.105,.105,.073,["ffcf48","fb755a","fffbda","ffa6a1"][j%4])
   _oval(x,y,5.063,.089,.089,.08,BRASS)
  s.bulb(Vector3(-98.28,2.58,-34.+side*3.28),"ffba71",5.8,5.24)
 _lobby(s,hall)
 # Roundel with a raised winged silhouette, lit independently of the sky.
 _box(0.,4.45,3.94,9.38,1.41,.51,BLUE)
 for side in SIDES:
  _box(0.,4.45+side*.656,4.205,9.36,.058,.048,BRASS)
  _post(side*4.61,4.45,3.94,.55,1.41,.55,BLUE)
 boxes._words(s,hall,"A I R P O R T",Vector3(.80,4.43,4.241),6.68,.90)
 _post(-3.53,4.45,4.26,1.72,.157,1.72,BRASS,forward)
 _post(-3.53,4.45,4.36,1.56,.09,1.56,RED,forward)
 var turn=Basis(Vector3.BACK,-.59)
 for item in [[0.,0.,.146,1.20],[0.,-.40,.46,.092],[-.27,.05,.59,.125],[.27,.05,.59,.125]]:
  var p=Vector3(-3.53,4.45,4.435)+turn*Vector3(item[0],item[1],0.)
  var tilt=-signf(item[0])*.37
  boxes._piece(p,Vector3(item[2],item[3],.052),LIGHT,turn*Basis(Vector3.BACK,tilt))
 s.clip_boxes.append(Rect2(-108.28,-43.25,8.81,18.50))
 for z in [-40.47,-36.18,-31.82,-27.53]:s.clip_boxes.append(Rect2(-99.52,z-.37,1.06,.74))
 for z in [-38.31,-29.69]:s.clip_boxes.append(Rect2(-99.52,z-1.96,.85,3.92))
 _finish(s,hall,AABB(Vector3(-108.2,.15,-43.15),Vector3(8.42,5.31,18.30)))

func _tower(s):
 var group=_base(s,-106.,-21.,"ControlTower")
 _post(0.,.32,0.,3.09,.64,3.09,BLUE)
 _post(0.,3.31,0.,2.34,5.77,2.34,IVORY)
 for y in [1.,4.82,5.39]:_post(0.,y,0.,2.4,.26,2.4,RED)
 for y in [1.85,2.94,4.03]:
  _post(0.,y,0.,2.375,.45,2.375,GLASS)
 for k in 10:
  var angle=k*TAU/10.
  var axis=Vector3(sin(angle),0,cos(angle))
  boxes._piece(axis*1.17+Vector3.UP*3.,Vector3(.089,3.58,.09),IVORY,Basis(Vector3.UP,angle))
  boxes._piece(axis*1.798+Vector3.UP*6.82,Vector3(.095,1.47,.125),BLUE,Basis(Vector3.UP,angle))
  boxes._piece(axis*2.125+Vector3.UP*6.29,Vector3(.05,.61,.05),BRASS)
  var mid=angle+TAU/20.
  _box(2.022*sin(mid),6.59,2.022*cos(mid),1.328,.056,.056,BRASS,Basis(Vector3.UP,mid))
 _post(0.,5.93,0.,4.56,.29,4.56,BLUE)
 panes._piece(Vector3(0.,6.82,0.),Vector3(3.58,1.55,3.58),GLASS)
 _glazing(s,group,tube)
 _post(0.,7.64,0.,4.11,.21,4.11,IVORY)
 _post(0.,7.86,0.,4.25,.25,4.25,RED)
 _post(0.,7.58,0.,4.02,.063,4.02,LIGHT)
 _post(0.,8.23,0.,1.64,.58,1.64,IVORY)
 _post(0.,9.05,0.,.105,1.22,.105,DARK)
 _oval(0.,9.74,0.,.26,.32,.26,"ff427d")
 _oval(.86,8.49,.74,.98,.98,.98,IVORY)
 s.clip_boxes.append(Rect2(-107.87,-22.87,3.74,3.74))
 _finish(s,group,AABB(Vector3(-107.56,.15,-22.56),Vector3(3.12,8.66,3.12)))

func _airliner(s):
 var group=_base(s,-112.,-47.8,"BayAir")
 # Short-haul twin turboprop, facing east. Separate nose, pressurised cabin
 # and rising tail cone keep the profile readable even from the promenade.
 _post(0.,1.51,.36,1.73,5.26,1.70,IVORY,forward)
 _oval(0.,1.51,2.97,1.73,1.70,2.48,IVORY)
 cones._piece(Vector3(0,1.80,-3.56),Vector3(1.73,2.70,1.70),IVORY,Basis(Vector3.RIGHT,PI*.5+.208))
 _oval(0.,1.39,3.88,1.02,.83,.70,RED)
 _box(0.,2.61,-4.03,.165,1.93,1.18,RED,Basis(Vector3.RIGHT,-.37))
 _box(0.,3.43,-4.36,.199,.241,1.22,IVORY,Basis(Vector3.RIGHT,-.37))
 _box(0.,2.025,-4.02,3.44,.14,.86,AQUA)
 # Wing roots and tips, landing gear, cabin portholes and propeller hubs.
 for side in SIDES:
  _oval(side*.45,1.94,3.516,.52,.446,.764,BLUE,Basis(Vector3.UP,side*-.58))
  _box(side*.84,1.29,.33,.068,.182,5.29,AQUA)
  _oval(side*.091,2.80,-4.09,.05,.66,.66,IVORY)
  for j in 6:
   var z=-1.77+j*.694
   _oval(side*.842,1.694,z,.094,.45,.334,BLUE)
   _oval(side*.866,1.747,z,.076,.273,.208,"548396")
  _box(side*2.63,1.057,-.006,4.88,.18,1.76,AQUA,Basis(Vector3.UP,.126*side))
  _box(side*4.94,1.12,-.289,.39,.27,1.75,RED,Basis(Vector3.UP,.126*side))
  _oval(side*5.088,1.2,-.29,.14,.14,.15,LIGHT if side>0. else "ff427d")
  var x=side*2.02
  _post(x,1.12,.62,.81,2.16,.83,IVORY,forward)
  _post(x,1.12,1.589,.828,.291,.838,RED,forward)
  _post(x,1.12,1.75,.704,.074,.704,DARK,forward)
  for j in 3:
   var turn=Basis(Vector3.BACK,j*TAU/3.+side*.33)
   var hub=Vector3(x,1.12,1.86)
   balls._piece(hub+turn.y*.532,Vector3(.173,.88,.084),DARK,turn)
   boxes._piece(hub+turn.y*.866,Vector3(.114,.125,.078),BRASS,turn)
  _oval(x,1.12,1.97,.356,.356,.51,RED)
  _post(x,.55,-.32,.124,.71,.124,DARK)
  _post(x,.282,-.32,.56,.277,.56,DARK,across)
  _post(x,.282,-.32,.273,.303,.273,BRASS,across)
 _post(0.,.54,2.68,.102,.71,.102,BLUE)
 _post(0.,.23,2.68,.46,.216,.46,DARK,across)
 _post(0.,.23,2.68,.23,.24,.23,BRASS,across)
 s.clip_boxes.append(Rect2(-117.18,-49.78,9.74,3.96))
 s.clip_boxes.append(Rect2(-113.58,-53.22,3.97,10.84))
 _finish(s,group,AABB(Vector3(-117.,.15,-49.46),Vector3(9.24,3.56,3.32)))

# A single sheet material keeps the sky-blue glazing lit under the canopy,
# outside the random office-window lighting used on the taller buildings.
func _glazing(s,group,shape):
 var glass=MultiMeshInstance3D.new()
 glass.name="Glazing"
 glass.multimesh=panes._mesh(shape)
 glass.material_override=s.pigment(GLASS,.40)
 glass.visibility_range_end=group.visibility_range_end
 group.add_child(glass)

func _lobby(s,hall):
 _glazing(s,hall,panes.cube)
 _box(0.,3.26,3.94,4.56,.61,.09,AQUA)
 boxes._words(s,hall,"M A P L E   B A Y",Vector3(0.,3.26,4.02),3.05,.29)
 _box(0.,2.56,5.61,14.35,.049,.056,LIGHT)
 for side in SIDES:
  # Frosted kick plates, highlights and brass rails on the sliding doors.
  _box(side*.97,.46,4.172,1.76,.77,.027,"58a1b9")
  for w in [0.,.21]:
   _box(side*.97+w,1.91,4.176,.061 if w>0. else .142,1.18,.016,"baeaf1",Basis(Vector3.BACK,-.45))
  for j in range(2,7):
   var x=side*(j+.5)*1.237
   _box(x,1.14,3.902,1.18,.065,.038,IVORY)
   _box(x,2.13,3.914,1.18,.052,.044,BLUE)
   _box(x,2.274,3.914,.713,.053,.044,LIGHT)
   _box(x,.776,3.9,1.18,.51,.038,"529aaa")
   if j in [2,5,6]:_box(x,1.614,3.912,.148,.83,.014,"bce8ed",Basis(Vector3.BACK,-.55))
  # Backlit destination board with row-by-row flight status lights.
  var board=4.34*side
  _box(board,1.768,4.008,2.48,1.14,.171,BRASS)
  _box(board,1.768,4.1,2.415,1.08,.044,DARK)
  for j in 3:
   var y=2.08-.31*j
   _box(board,y-.155,4.129,2.21,.016,.025,"5a7587")
   _box(board+.96,y,4.132,.16,.115,.028,LIGHT if j==1 else "4afff2")
   var name=["08:15  TOKYO","10:00  SEOUL","10:30  PARIS"][j] if side<0. else ["08:30  OSAKA","10:20  TAIPEI","11:10  LONDON"][j]
   boxes._words(s,hall,name,Vector3(board-.14,y,4.15),1.83,.18,0.,IVORY)
  # Suitcases stay entirely inside the occupied plinth under the windows.
  _case(7.85*side,.53,.84,.98,RED)
  _case(7.04*side,.53,.55,.71,"f6b134")
  _case(7.89*side,1.62,.70,.44,AQUA)
  _box(7.54*side,.225,4.17,1.79,.45,.422,"c88450")
  _box(7.54*side,.452,4.17,1.89,.05,.455,IVORY)
  # Flush inlays point to departures and away from arrivals.
  for j in 2:
   var z=6.1+j*1.01
   for wing in SIDES:
    _box(side*1.36+wing*.183,.019,z,.555,.012,.152,BLUE,Basis(Vector3.UP,wing*side*.72))
  _box(side*1.92,.018,6.59,.057,.013,2.32,BRASS)

func _case(x,y,w,h,tint):
 var z=4.168
 _box(x,y+h*.5,z,w,h,.326,tint)
 for side in SIDES:
  _box(x+side*w*.31,y+h*.5,z,w*.064,h+.031,.347,BRASS)
  _box(x+side*.12,y+h+.05,z,.046,.107,.057,DARK)
  _oval(x+side*w*.32,y-.041,z,.079,.081,.088,DARK)
 _box(x,y+h+.106,z,.28,.054,.062,DARK)
 _box(x,y+h*.66,z+.174,.191,.113,.028,IVORY,Basis(Vector3.BACK,.32))
