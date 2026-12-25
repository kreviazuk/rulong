extends RefCounted

# Metres in a bridge-local frame. +Z runs from the first island to the
# second, so the level walking surface is independent of shoreline yaw.
# The island planner owns the traversable strip and both abutments.
const Batch=preload("res://scripts/features/coast_batch.gd")
const CREAM="fff1d0"
const GOLD="edb35d"
const AMBER="ffe2a0"
const IRON="334553"
const RED="d43e32"
const WINE="8f2e32"
const MINT="47b7b6"
const SEA="23617a"
const TIMBER="794932"
const SIDES=[-1.,1.]
const RAIL=2.70
const TOP=.157
var body=Batch.new()
var trim=Batch.new()
var glass=Batch.new()
var frame:Transform3D
var length:float

func build(s,a:Vector2,b:Vector2,style:int):
 length=a.distance_to(b)
 var centre=(a+b)*.5
 frame=Transform3D(Basis(Vector3.UP,atan2(b.x-a.x,b.y-a.y)),Vector3(centre.x,0.,centre.y))
 _deck(style)
 for side in SIDES:
  var x=side*RAIL
  _rail(x,style)
  match style:
   0:_suspension(x)
   1:_boardwalk(x)
   2:_arch(x)
   3:_marina(x)
   4:_truss(x)
  for end in SIDES:
   var z=end*length*.415
   var y=1.49 if style==1 else 2.47
   _lamp(x,z,y,style)
   if s.quality>0 or side==end:
    s.bulb(frame*Vector3(x*.93,y-.07,z),"ffbf75",5.7,5.15)
 var sphere=SphereMesh.new()
 sphere.radial_segments=10
 sphere.rings=5
 _finish(s,body,body.cube,"BridgeSpan",false)
 _finish(s,trim,trim.cube,"BridgeTrim",true)
 _finish(s,glass,sphere,"BridgeLights",false)

func _finish(s,parts,mesh,label,small):
 var node=MultiMeshInstance3D.new()
 node.name=label
 node.transform=frame
 node.multimesh=parts._mesh(mesh)
 node.material_override=s.mat(2)
 node.visibility_range_end=([45.,76.,114.] if small else [117.,174.,245.])[s.quality]+length*.5
 if small or parts==glass or s.quality==0:
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if small and s.quality<2:node.layers=4
 s.add_child(node)

func _beam(parts,a,b,r,tint):
 var v=b-a
 parts._piece((a+b)*.5,Vector3(r,r,v.length()+minf(.03,r*.27)),tint,Basis(Quaternion(Vector3.BACK,v.normalized())))

func _bead(p,diameter):
 glass._piece(p,Vector3.ONE*diameter,AMBER)

func _deck(style):
 # The lower slab shows through the narrow grout / caulking joints.
 var edge=[RED,TIMBER,MINT,CREAM,"a7462d"][style]
 var underside=[WINE,"623b31",SEA,"876c53","663d32"][style]
 body._box(0.,-.082,0.,5.8,.35,length,underside)
 var boards=style in [1,3,4]
 var palette=["d89d63","d19358","e5b17d","cc8953"] if boards else ["e2ccb2","f4ddbd","debf9e","efd3ae"]
 var rows=ceili(length/(.31 if boards else .839))
 var step=length/rows
 var cols=1 if boards else 4
 for i in rows:
  var z=step*(i+.5)-length*.5
  for k in cols:
   var w=4.98/cols
   var tint=palette[posmod(3*i+k*5+floori(i*.29),4)]
   body._box(w*(k+.5-cols*.5),TOP-.037,z,w-.008,.074,step-.012,tint)
  if boards and i%2==0:
   for side in SIDES:trim._box(2.26*side,TOP+.003,z,.046,.006,.046,IRON)
 for side in SIDES:
  body._box(2.697*side,TOP-.037,0.,.406,.074,length,edge)
  body._box(RAIL*side,.224,0.,.329,.136,length,edge)
  body._box(2.893*side,-.031,0.,.064,.248,length,edge)
  trim._box(2.926*side,-.092,0.,.024,.043,length,GOLD)
  trim._box(2.381*side,TOP+.004,0.,.069,.008,length,CREAM if boards else edge)
 # Piers run below the waterline. Each crosshead carries the entire deck.
 for end in SIDES:
  var z=end*length*(.28 if style==0 else .337)
  body._box(0.,-.338,z,5.81,.208,1.13,IRON)
  for side in SIDES:
   var x=2.31*side
   body._box(x,-1.002,z,.82,1.34,.94,underside)
   body._box(x,-.515,z,1.03,.182,1.08,edge)
   trim._box(x,-.72,z,.971,.10,1.036,GOLD)

func _rail(x,style):
 var top=[1.16,.97,1.18,1.16,1.11][style]
 var enamel=[CREAM,TIMBER,CREAM,SEA,"924f36"][style]
 var cap=[GOLD,"e7b577",MINT,GOLD,GOLD][style]
 var n=ceili(length/2.14)
 var pitch=length/n
 body._box(x,top,0.,.146,.102,length,enamel)
 trim._box(x,top+.059,0.,.16,.038,length,cap)
 if style!=3:body._box(x,.477,0.,.077,.076,length,enamel)
 for j in n+1:
  var z=j*pitch-length*.5
  body._box(x,(top+.28)*.5,z,.141,top-.19,.148,enamel)
  trim._box(x,top+.126,z,.179,.099,.179,cap)
  trim._box(x,.34,z,.203,.127,.218,cap)
  if j==n:break
  if style==0:
   for k in [1.,2.,3.]:trim._box(x,.808,z+pitch*k*.25,.042,.625,.05,CREAM)
  elif style==1:
   for end in SIDES:
    _beam(trim,Vector3(x,.49,z+pitch*(.5+.41*end)),Vector3(x,.96,z+pitch*(.5-.41*end)),.058,"b37a4b")
  elif style==2:
   for end in SIDES:
    _beam(trim,Vector3(x,.48,z+pitch*.50),Vector3(x,1.15,z+pitch*(.5+.428*end)),.068,MINT)
  else:
   # Paired slack ropes with a real catenary-like sag between brass posts.
   for y in [.73,1.01]:
    var prev=Vector3(x,y,z)
    for k in range(1,5):
     var t=k*.25
     var pt=Vector3(x,y-.48*t*(1.-t),z+pitch*t)
     _beam(trim,prev,pt,.054,"e1b675")
     prev=pt

func _lamp(x,z,y,style):
 var post=[WINE,TIMBER,SEA,IRON,TIMBER][style]
 body._box(x,(y+.036)*.5,z,.154,y-.27,.154,post)
 trim._box(x,y-.218,z,.24,.086,.24,GOLD)
 glass._piece(Vector3(x,y,z),Vector3(.365,.441,.365),AMBER)
 trim._box(x,y+.213,z,.291,.081,.291,post)
 trim._box(x,y+.278,z,.169,.059,.169,GOLD)
 _bead(Vector3(x,y+.336,z),.091)

func _suspension(x):
 var tower=length*.28
 for end in SIDES:
  var z=tower*end
  body._box(x,4.06,z,.467,7.85,.549,RED)
  body._box(x,.72,z,.663,1.37,.773,WINE)
  for y in [1.41,5.76,7.53,7.98]:
   trim._box(x,y,z,.536,.111,.65,GOLD)
  trim._box(x,8.11,z,.355,.239,.425,RED)
  _bead(Vector3(x,8.32,z),.254)
  if x>0.:
   for y in [5.93,7.4]:
    body._box(0.,y,z,5.45,.29,.388,RED)
    trim._box(0.,y-.147,z,5.44,.054,.401,GOLD)
   for i in 4:
    _beam(body,Vector3(-2.49+i*1.245,6.01 if i%2==0 else 7.31,z),Vector3(-2.49+(i+1)*1.245,7.31 if i%2==0 else 6.01,z),.134,RED)
  # Backstays terminate on the two end anchors, outside the walkway.
  var foot=Vector3(x,1.27,end*length*.487)
  body._box(x,.787,foot.z,.41,1.18,.475,WINE)
  _beam(body,foot,Vector3(x,7.81,z),.133,RED)
 var prev=Vector3(x,7.81,-tower)
 for i in range(1,21):
  var t=i*.05
  var knot=Vector3(x,7.81-18.35*t*(1.-t),tower*(2.*t-1.))
  _beam(body,prev,knot,.152,RED)
  if i<20 and i%2==0:
   _beam(body,knot,Vector3(x,1.22,knot.z),.061,WINE)
   _bead(knot,.202)
  prev=knot

func _boardwalk(x):
 # Cross braces and timber piles in the shallow water.
 for j in range(-2,3):
  var z=j*length*.158
  body._box(x,-.36,z,.291,1.994,.31,TIMBER)
  for y in [-.51,-.401,.36]:trim._box(x,y,z,.328,.073,.346,"e2b378")
  if j in [-1,0,1]:_bead(Vector3(x,1.08,z),.149)

func _arch(x):
 var span=length*.81
 var prev=Vector3(x,.34,-span*.5)
 for i in range(1,25):
  var t=i/24.
  var pt=Vector3(x,.34+18.9*t*(1.-t),span*(t-.5))
  _beam(body,prev,pt,.294,MINT)
  var stripe=Vector3(signf(x)*.15,0.,0.)
  _beam(trim,prev+stripe,pt+stripe,.074,CREAM)
  if i%3==0 and i<24:
   _beam(body,Vector3(x,1.2,pt.z),pt,.112,CREAM)
   _bead(pt+Vector3(-signf(x)*.168,0.,0.),.173)
   if x>0. and i in [9,12,15]:
    body._box(0.,pt.y,pt.z,5.42,.117,.16,CREAM)
  prev=pt

func _marina(x):
 # Enamel life rings fixed to the rail, in vertical planes on either side.
 for j in [-1.,0.,1.]:
  var offset=Vector3(x-signf(x)*.114,.768,j*length*.255)
  var last=offset+Vector3.UP*.305
  for k in range(1,21):
   var angle=TAU*k/20.
   var p=offset+Vector3(0.,cos(angle),sin(angle))*.305
   _beam(trim,last,p,.119,"f45b3d" if k%5 in [0,1,2] else CREAM)
   last=p
  trim._box(x,1.165,offset.z,.18,.129,.18,GOLD)
  _bead(Vector3(x,1.354,offset.z),.251)

# Weathered timber trestle. The open centre frames the mountain pass.
func _truss(x):
 var end=length*.36
 for side in SIDES:
  var z=side*end
  var head=Vector3(x,4.42,z)
  body._box(x,2.23,z,.37,4.48,.36,TIMBER)
  trim._box(x,4.58,z,.46,.13,.45,GOLD)
  _bead(head+Vector3.UP*.34,.33)
  for dir in SIDES:
   _beam(body,head,Vector3(x,1.13,z+dir*3.93),.169,"a7462d")
  if x>0.:
   body._box(0,4.24,z,5.74,.31,.33,TIMBER)
   trim._box(0,4.39,z,5.84,.086,.39,GOLD)
   for sign_side in SIDES:
    _beam(body,Vector3(x*sign_side,2.71,z),Vector3(x*sign_side*.46,4.19,z),.203,TIMBER)
