extends RefCounted

# Each shop worker has a single uniform/prop mesh and a separate head.
# Cache geometry, never transforms: the shop and close-up can pose independently.
const Painter=preload("res://scripts/features/decor_room.gd")
const NAMES=["Reed","Tess","Finn"]
const SKIN=["efb383","ffca9b","c78360"]
const CHEEK=["e88768","f79881","b66053"]
const BROW=["50434a","863e34","281e36"]
const EYES=["3d7b87","ac613c","547ab0"]
const APRON=["176173","258779","235598"]
const ACCENT=["ffc85a","ff9253","49dcc8"]
const INK="252039"
const MILK="fff9e8"
const GOLD="ffbf43"
const NECK=1.09
static var meshes={}
static var portrait

# The shelf canopy cuts across the speaker's eyes under the shop sun. Use a
# soft, camera-facing key and a warm rim only while the portrait is in focus.
const PORTRAIT="""
shader_type spatial;
render_mode unshaded;
uniform float blink = 0.0;
varying vec3 tint;
void vertex(){
 tint=pow(COLOR.rgb,vec3(.76));
 if(COLOR.a<.5){
  VERTEX.y=mix(VERTEX.y,1.399,blink*.93);
 }
}
void fragment(){
 vec3 n=normalize(NORMAL);
 float sky=dot(n,normalize(vec3(-.55,.84,.78)));
 float glow=pow(1.-max(dot(n,VIEW),0.),3.)*smoothstep(-.35,.88,n.y);
 vec3 light=mix(vec3(.72,.66,.72),vec3(1.09,1.035,.99),smoothstep(-.75,.92,sky));
 vec3 c=tint*light+glow*vec3(.23,.17,.11)+vec3(.012,.006,.009);
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
"""

static func close_up(actor,on):
 if on and not portrait:
  portrait=ShaderMaterial.new()
  portrait.shader=Shader.new()
  portrait.shader.code=PORTRAIT
 actor.material_override=portrait if on else null
 actor.get_node("Head").get_child(0).material_override=actor.material_override

static func build(id:int)->Node3D:
 if id not in range(NAMES.size()):return null
 if not meshes.has(id):
  var p=Painter.new()
  p._primitives()
  _uniform(p,id)
  match id:
   0:_clipboard(p)
   1:_bento(p)
   2:_paper_boat(p)
  var body_mesh=p._mesh()
  _face(p,id)
  match id:
   0:_reed(p)
   1:_tess(p)
   2:_finn(p)
  meshes[id]=[body_mesh,p._mesh()]
  p.camera.free()
  p.free()
 var body=MeshInstance3D.new()
 body.name=NAMES[id]
 body.mesh=meshes[id][0]
 var pivot=Node3D.new()
 pivot.name="Head"
 pivot.position.y=NECK
 body.add_child(pivot)
 var head=MeshInstance3D.new()
 head.mesh=meshes[id][1]
 head.position.y=-NECK
 pivot.add_child(head)
 return body

static func _roundness(p,n):
 var shape=SphereMesh.new()
 shape.radial_segments=n
 shape.rings=n/2
 shape.radius=1.
 shape.height=2.
 p.shapes[2]=shape.surface_get_arrays(0)

static func _join(p,a,b,r,color):
 var turn=Quaternion(Vector3.UP,a.direction_to(b)).get_euler()*180./PI
 p.stamp(1,(a+b)*.5,Vector3(r,a.distance_to(b),r),color,turn)

# Tilt a finished prop as a unit before it is batched into the body.
static func _pose(p,first,at,angles):
 var rotate=Basis.from_euler(angles)
 for i in range(first,p.vertices.size()):
  p.vertices[i]=rotate*p.vertices[i]+at
  p.normals[i]=rotate*p.normals[i]

static func _uniform(p,id):
 var apron=APRON[id]
 var trim=ACCENT[id]
 var jeans=["313349","4d3950","354667"][id]
 _roundness(p,10)
 p.oval(0,.524,0,.218,.107,.167,jeans)
 p.oval(0,.824,0,.243,.302,.181,MILK)
 p.tube(0,1.105,0,.112,.127,SKIN[id])
 # Bib with a coloured hem and contrast ties behind the waist.
 p.stamp(3,Vector3(0,.716,0),Vector3(.276,.451,.207),apron,Vector3.ZERO)
 p.stamp(1,Vector3(0,.511,0),Vector3(.277,.025,.208),trim,Vector3.ZERO)
 p.stamp(1,Vector3(0,.751,0),Vector3(.257,.036,.192),"f3e5c9",Vector3.ZERO)
 for side in [-1.,1.]:
  var x=side*.119
  p.tube(x,.345,0,.1,.442,jeans,side*3)
  p.tube(x*1.06,.181,0,.104,.055,"22273b")
  p.oval(x*1.09,.05,.037,.112,.05,.176,MILK,0,side*10)
  p.oval(x*1.09,.102,.043,.113,.073,.17,apron,0,side*10)
  for j in 2:p.oval(x*1.09,.144+j*.012,.121-j*.037,.053,.009,.013,MILK)
  p.oval(side*.118,1.022,.127,.064,.091,.023,"f6e3c6",side*24,side*20)
  p.oval(side*.157,.962,.109,.036,.122,.041,apron,-side*18,side*24)
  p.oval(side*.141,.93,.126,.018,.018,.012,GOLD,0,side*24)
  p.oval(side*.06,.747,-.201,.086,.043,.035,apron,side*23)
  p.b(side*.045,.656,-.211,.046,.196,.028,apron,side*15)
  var shoulder=Vector3(.215*side,.961,0)
  var elbow=Vector3(.328*side,.73,.074)
  var palm=Vector3(side*.25,.705,.34)
  if id==0:palm=Vector3(-.242,.769,.314) if side<0 else Vector3(.315,.691,.305)
  if id==2:palm=Vector3(side*.176,.707,.339)
  p.oval(shoulder.x,shoulder.y,0,.109,.102,.108,MILK)
  _join(p,shoulder,elbow,.098,MILK)
  _join(p,shoulder.lerp(elbow,.62),shoulder.lerp(elbow,.74),.101,apron)
  _join(p,shoulder.lerp(elbow,.74),shoulder.lerp(elbow,.82),.101,trim)
  p.oval(elbow.x,elbow.y,elbow.z,.093,.091,.091,SKIN[id])
  _join(p,elbow,palm,.073,SKIN[id])
  p.oval(palm.x,palm.y,palm.z,.083,.078,.086,SKIN[id])
  p.oval(palm.x-.028*side,palm.y+.044,palm.z+.054,.042,.049,.042,SKIN[id],side*19)
 # Enamel name tag on the upper edge of the apron.
 var start=p.vertices.size()
 p.b(0,0,0,.15,.069,.019,MILK)
 p.oval(-.049,0,.011,.017,.018,.006,trim)
 p.b(.022,.009,.011,.078,.011,.006,INK)
 p.b(.011,-.01,.011,.056,.007,.006,apron)
 _pose(p,start,Vector3(.079,.866,.158),Vector3(-.12,.32,.02))
 if id==0:
  # Gold ferry pin worn opposite Reed's staff badge.
  start=p.vertices.size()
  p.tube(0,0,0,.067,.021,GOLD,0,90)
  p.tube(0,0,.012,.057,.006,"214781",0,90)
  _folds(p,.166,.016,["fffaa9","ef8b23","ffc52b"])
  _pose(p,start,Vector3(-.097,.864,.155),Vector3(-.11,-.405,0))

static func _clipboard(p):
 var first=p.vertices.size()
 p.b(0,0,0,.345,.367,.036,"884434")
 p.b(0,0,.02,.301,.324,.009,MILK)
 p.b(0,.159,.024,.133,.054,.025,"385170")
 p.b(0,.163,.036,.085,.014,.008,"aacedd")
 p.b(-.035,.099,.026,.162,.021,.005,"297e8c")
 for j in 4:
  var y=.037-j*.046
  p.b(-.098,y,.026,.023,.023,.005,"ee8e49" if j==3 else "49af9e")
  p.b(.017,y,.026,.159-j*.018,.008,.005,"57758a")
 p.oval(.158,-.067,.042,.04,.054,.026,SKIN[0],-17)
 _pose(p,first,Vector3(.143,.668,.36),Vector3(-.25,-.22,.099))
 p.tube(-.236,.812,.346,.019,.241,INK,13)
 p.tube(-.257,.906,.346,.019,.029,GOLD,13)
 p.oval(-.251,.76,.378,.069,.044,.034,SKIN[0])

static func _bento(p):
 _roundness(p,8)
 var first=p.vertices.size()
 p.b(0,0,0,.486,.115,.302,"ac3136")
 p.b(0,-.036,0,.489,.013,.307,GOLD)
 p.b(0,.058,0,.5,.023,.313,"541c2b")
 p.b(-.103,.074,0,.223,.033,.257,MILK)
 for x in 3:
  for z in 4:p.oval(-.172+.066*x,.092,-.093+.059*z,.042,.018,.043,MILK)
 p.oval(-.104,.116,.001,.039,.027,.038,"d92532")
 for j in 3:
  p.oval(.064+j*.056,.1,.069,.033,.039,.052,"ffc532")
  p.oval(.059+j*.056,.132,.071,.018,.009,.033,"fff4a5")
  p.oval(.074+cos(j*TAU/3.)*.031,.116,-.064+sin(j*TAU/3.)*.032,.039,.04,.04,"50a64e")
 p.oval(.17,.111,-.06,.052,.054,.052,"f64531")
 p.oval(.17,.164,-.06,.029,.009,.021,"58a547")
 _pose(p,first,Vector3(0,.751,.359),Vector3(.365,0,0))

# Flat, two-sided folds catch light differently on either half of the paper.
# The enamel pin and Finn's boat echo the same clue on the handover sheet.
static func _panel(p,a,b,c,color):
 var n=(c-a).cross(b-a).normalized()
 var base=Color(color)
 var tint=base.lerp(base.srgb_to_linear(),.54).darkened(.055)
 for side in [1,-1]:
  var first=p.vertices.size()
  for point in ([a,b,c] if side==1 else [c,b,a]):
   p.vertices.append(point)
   p.normals.append(n*side)
   p.colors.append(tint)
   p.indices.append(first)
   first+=1

static func _folds(p,k,z,colors):
 var offset=Vector3(0,0,z)
 var peak=offset+Vector3(0,.181,0)*k
 for side in [1.,-1.]:
  var fold=offset+Vector3(0,-.033,.103*side)*k
  var left=offset+Vector3(-.282,.051,0)*k
  var right=offset+Vector3(.282,.051,0)*k
  var a=offset+Vector3(-.169,-.11,.059*side)*k
  var b=offset+Vector3(.169,-.11,.059*side)*k
  _panel(p,peak,fold,offset+Vector3(-.167,-.049,0)*k,colors[0])
  _panel(p,peak,fold,offset+Vector3(.167,-.049,0)*k,colors[1])
  _panel(p,left,a,fold,colors[0])
  _panel(p,right,b,fold,colors[2])
  _panel(p,fold,a,b,colors[1])
  _panel(p,right,b,offset+Vector3(.169,-.11,0)*k,colors[1])
  _panel(p,left,a,offset+Vector3(-.169,-.11,0)*k,colors[1])

static func _paper_boat(p):
 var first=p.vertices.size()
 _folds(p,1.,0.,["91e3fb","2478c8","44b7ef"])
 _pose(p,first,Vector3(0,.88,.365),Vector3(.15,-.17,.064))

static func _face(p,id):
 _roundness(p,32)
 p.oval(0,1.427,.021,.345,.337,.304,SKIN[id])
 _roundness(p,12)
 for side in [-1.,1.]:
  p.oval(side*.338,1.367,.013,.064,.084,.068,SKIN[id])
  p.oval(side*.36,1.363,.058,.03,.049,.021,CHEEK[id])
  # The irises sit on the face tangent, with two fixed highlights per eye.
  var x=side*.131
  var yaw=side*21
  var eye=p.colors.size()
  p.oval(x,1.399,.299,.054,.064,.018,MILK,0,yaw)
  p.oval(x,1.403,.309,.046,.059,.018,INK,0,yaw)
  p.oval(x,1.385,.319,.036,.034,.011,EYES[id],0,yaw)
  p.oval(x,1.414,.322,.034,.04,.012,"201a2a",0,yaw)
  p.oval(x-.012,1.427,.334+.004*side,.014,.015,.006,"ffffff")
  p.oval(x+.013,1.384,.33-.004*side,.006,.006,.004,MILK)
  if id==1:p.oval(x+side*.045,1.436,.297,.024,.01,.01,INK,23*side,yaw)
  # Alpha marks only the moving eye and lash, never the glasses.
  for v in range(eye,p.colors.size()):p.colors[v].a=0.
  p.oval(side*.141,1.514,.284,.061,.016 if id==1 else .021,.016,BROW[id],-side*9,yaw)
  p.oval(side*.211,1.318,.246,.055,.025,.012,CHEEK[id],0,side*35)
  if id==2:
   for j in 3:p.oval(side*(.189+.022*j),1.322+.009*(j%2),.27-.015*j,.006,.006,.006,"793c37")
  p.oval(side*.034,1.252,.276,.035,.008,.01,"823836",side*22,side*7)
 p.oval(0,1.241,.275,.024,.008,.01,"823836")
 p.oval(0,1.336,.314,.036,.027,.03,CHEEK[id])

static func _reed(p):
 # A dark swept part above silver temples, and copper-rimmed glasses.
 _roundness(p,16)
 p.oval(0,1.496,-.07,.367,.348,.312,"514756")
 for side in [-1.,1.]:
  for j in 3:
   p.oval(side*(.311+.015*j),1.545-j*.045,.097-j*.075,.061,.14,.104,
    ["aea5a1","8e8590","6b6068"][j],-side*18,side*12,9)
  p.oval(side*.335,1.454,.081,.031,.061,.043,"d2c5b9",side*9)
 for j in 5:
  var x=-.251+.084*j
  p.oval(x,1.739+.047*j-.009*j*j,.087,.118,.107,.211,
   ["54434c","635056","51404a","685459","503d46"][j],-19+x*74,x*84,-16)
 p.oval(-.092,1.713,.218,.199,.09,.112,"59444b",21,-13)
 p.oval(-.162,1.659,.218,.129,.052,.086,"68515c",31,-17)
 p.oval(.213,1.694,.159,.144,.084,.141,"5a474c",-44,17)
 var rims=TorusMesh.new()
 rims.inner_radius=.091
 rims.outer_radius=.112
 rims.rings=32
 rims.ring_segments=8
 p.shapes.append(rims.surface_get_arrays(0))
 var copper="86462e"
 for side in [-1.,1.]:
  p.stamp(p.shapes.size()-1,Vector3(.135*side,1.408,.348),Vector3.ONE,copper,Vector3(90,side*17,0))
  var hinge=Vector3(.241*side,1.421,.316)
  _join(p,hinge,Vector3(.359*side,1.422,.046),.011,copper)
  p.oval(hinge.x,hinge.y,hinge.z,.016,.017,.016,GOLD)
 _join(p,Vector3(-.04,1.422,.376),Vector3(.04,1.422,.376),.011,copper)

static func _tess(p):
 _roundness(p,16)
 p.oval(0,1.467,-.09,.373,.367,.332,"913a31")
 p.oval(0,1.748,-.22,.187,.161,.169,"bc5135")
 p.oval(0,1.683,-.208,.192,.047,.18,GOLD)
 for side in [-1.,1.]:
  p.oval(.327*side,1.339,-.11,.108,.233,.16,"9c392c",side*7)
  p.oval(.31*side,1.528,.108,.068,.183,.112,"c45732",side*8,side*22)
  p.oval(.3*side,1.448,.142,.043,.145,.086,"df6c3e",side*13,side*22)
  p.oval(side*.356,1.29,.068,.025,.028,.023,GOLD)
 for j in 6:
  var x=(j-2.5)*.092
  p.oval(x,1.725-absf(x)*.23,.066,.122,.13,.231,
   ["c95430","d96637","bd4a2e","d16139","bd5330","ab3d28"][j],x*80,x*92,-18)
  p.oval(x,1.672-absf(x)*.15,.245-absf(x)*.261,.073,.103,.074,
   ["c95430","db693c","c65432"][j%3],x*65-22,x*84,-14)
 # A daisy pin with a golden centre.
 for j in 6:
  var a=j*TAU/6.
  p.oval(.304+.047*cos(a),1.566+.047*sin(a),.24-.024*cos(a),.027,.026,.022,MILK)
 p.oval(.308,1.566,.253,.03,.03,.025,GOLD)

static func _finn(p):
 _roundness(p,16)
 p.oval(0,1.468,-.078,.373,.344,.324,"332d49")
 for side in [-1.,1.]:
  for j in 4:
   p.oval(side*(.301+.027*sin(j)),1.523-.036*j,.124-.102*j,.084,.131,.109,
    ["382b45","463653","2f253e","362d4b"][j],-side*21,side*15)
 for j in 5:
  var x=(j-2)*.106
  p.oval(x,1.649-.038*cos(j),.214-absf(x)*.182,.088,.081,.074,
   ["392f49","453754","362b46"][j%3],23+x*68,x*63.)
 # Two-tone peaked cap with an enamel wave.
 p.oval(0,1.646,-.017,.397,.241,.358,APRON[2])
 p.oval(0,1.887,-.017,.046,.024,.047,ACCENT[2])
 p.oval(.024,1.622,.28,.356,.037,.197,ACCENT[2],-3,4,-5)
 p.oval(.024,1.632,.282,.356,.035,.198,APRON[2],-3,4,-5)
 for side in [-1.,1.]:
  p.oval(.035*side,1.735,.318,.053,.017,.013,MILK,-side*24,side*7,-21)
