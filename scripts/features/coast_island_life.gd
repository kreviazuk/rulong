extends RefCounted

# Position the larger pieces separately so they can hide behind the camera
# without taking the neighbouring beach or garden with them.
const Batch=preload("res://scripts/features/coast_batch.gd")
const MILK="fff2ce"
const RED="dc4938"
const NAVY="254459"
const OAK="b47247"
const JADE="277f79"
const BRASS="ffb858"
const LAMP="ffe2a0"
const SIDES=[-1.,1.]
var boxes=Batch.new()
var posts=Batch.new()
var slopes=Batch.new()
var balls=Batch.new()
var cone=Batch.new()
var tube=CylinderMesh.new()
var taper=CylinderMesh.new()
var cap=CylinderMesh.new()
var oval=SphereMesh.new()

func build(s):
 for shape in [tube,taper,cap]:
  shape.height=1.
  shape.radial_segments=16
  shape.rings=0
 taper.top_radius=.45
 cap.top_radius=0.
 oval.radial_segments=8
 oval.rings=3
 _tower(s,Vector3(-55,.15,-9))
 _beach(s)
 _gazebo(s,Vector3(-63,.15,-67))
 _garden(s)

func _finish(s,label,p,r=0.,h=0.):
 var group=Node3D.new()
 group.name=label
 s.add_child(group)
 for pair in [[boxes,boxes.cube],[posts,tube],[slopes,taper],[balls,oval],[cone,cap]]:
  if pair[0].pieces.is_empty():continue
  var node=MultiMeshInstance3D.new()
  node.multimesh=pair[0]._mesh(pair[1])
  node.material_override=s.mat(2)
  if r>0.:
   node.visibility_range_end=[68.,98.,140.][s.quality]
  else:
   node.layers=4
   node.visibility_range_end=[24.,39.,56.][s.quality]
   if pair[0]==balls or s.quality==0:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  group.add_child(node)
 if r>0.:
  _block(s,p,r+.29)
  s.district.landmarks.append([AABB(p-Vector3(r,0,r),Vector3(r*2,h,r*2)),group])

func _block(s,p,r):
 s.obstacles.append([Vector2(p.x,p.z),r*r])

func _disk(p,r,h,c,axis=Vector3.UP):
 posts._piece(p,Vector3(r*2,h,r*2),c,Basis(Quaternion(Vector3.UP,axis)))

func _rod(a,b,r,c):
 _disk((a+b)*.5,r,a.distance_to(b),c,a.direction_to(b))

func _ring(p,r,n,height,c):
 for i in n:
  var a=TAU*i/n
  var u=p+Vector3(cos(a),0,sin(a))*r
  var v=p+Vector3(cos(a+TAU/n),0,sin(a+TAU/n))*r
  _rod(u,u+Vector3.UP*height,.035,c)
  for k in [.45,1.]:
   _rod(u+Vector3.UP*height*k,v+Vector3.UP*height*k,.035,c)

func _tower(s,p):
 _disk(p+Vector3.UP*.134,2.05,.268,NAVY)
 _disk(p+Vector3.UP*.307,1.91,.143,MILK)
 var r=1.76
 for i in 5:
  var start=.365+i*1.58
  slopes._piece(p+Vector3.UP*(start+.79),Vector3(r*2,1.58,r*2),MILK if i%2==0 else RED)
  if i>0:
   for j in 3:
    var outward=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3.+.25*sin(i*2.))
    var eye=p+Vector3.UP*(start+.867)+outward*r*.947
    _disk(eye,.345,.097,NAVY,outward)
    _disk(eye+outward*.06,.284,.053,BRASS,outward)
    _disk(eye+outward*.094,.232,.032,"224358",outward)
    _rod(eye+outward*.121-Vector3.UP*.229,eye+outward*.121+Vector3.UP*.229,.023,MILK)
    var side=outward.cross(Vector3.UP)*.216
    _rod(eye+outward*.122-side,eye+outward*.122+side,.023,MILK)
  r*=.9
 for row in [[8.29,1.34,.20,RED],[8.49,1.74,.24,NAVY],[8.64,1.72,.082,MILK],
   [8.84,.897,.32,RED],[9.07,.97,.126,NAVY],[9.673,.716,1.119,LAMP],[10.24,1.067,.14,NAVY]]:
  _disk(p+Vector3.UP*row[0],row[1],row[2],row[3])
 _ring(p+Vector3.UP*8.67,1.605,16,.794,NAVY)
 for i in 8:
  var a=TAU*i/8.
  _disk(p+Vector3(.763*cos(a),9.612,.763*sin(a)),.047,1.14,NAVY)
 cone._piece(p+Vector3.UP*10.834,Vector3(2.43,1.135,2.43),RED)
 _disk(p+Vector3.UP*11.535,.045,.468,NAVY)
 balls._piece(p+Vector3.UP*11.792,Vector3.ONE*.217,BRASS)
 # The arched doorway faces east towards the arrival point.
 for i in 2:
  var front=p+Vector3(1.672+i*.096,1.713,0)
  var shade=NAVY if i==0 else JADE
  _disk(front,.701-.121*i,.198,shade,Vector3.RIGHT)
  boxes._piece(front-Vector3.UP*.67,Vector3(.205,1.35,1.406-i*.247),shade)
 for i in range(-2,3):
  boxes._piece(p+Vector3(1.882,1.042,i*.193),Vector3(.026,1.316,.023),"195b59")
 _disk(p+Vector3(1.899,1.791,0),.254,.048,BRASS,Vector3.RIGHT)
 _disk(p+Vector3(1.925,1.791,0),.195,.025,LAMP,Vector3.RIGHT)
 balls._piece(p+Vector3(1.946,1.04,.364),Vector3.ONE*.115,BRASS)
 for i in 2:
  boxes._piece(p+Vector3(2.11-.205*i,.063+.096*i,0),Vector3(.617,.12,1.642-.122*i),MILK)
 s.bulb(p+Vector3(1.05,9.63,0),"ffdd96",5.7,4.2)
 s.bulb(p+Vector3(2.39,2.25,0),"ffb869",4.7,5.2)
 _finish(s,"Beacon",p,1.989,11.9)

func _parasol(s,p,col,turn):
 var frame=Basis(Vector3.UP,turn)
 _disk(p+Vector3.UP*1.276,.048,2.552,OAK)
 _disk(p+Vector3.UP*.087,.274,.17,MILK)
 balls._piece(p+Vector3.UP*2.6,Vector3.ONE*.158,BRASS)
 # Twelve panels fall away from the hub, with scallops on the edge.
 cone._piece(p+Vector3.UP*2.273,Vector3(3.026,.661,3.026),MILK)
 for i in 12:
  var angle=TAU*i/12.
  var side=Basis(Vector3.UP,angle)
  var end=p+side*Vector3(0,1.958,1.439)
  var hue=col if i%2 else MILK
  balls._piece(end,Vector3(.811,.339,.201),hue,side)
  _rod(p+Vector3.UP*2.509,end,.017,OAK)
  if i%2:
   for j in 5:
    var t=(j+.5)/5.
    boxes._piece(p+side*Vector3(0,2.619-.657*t,1.476*t),Vector3(.796*t,.038,.36),col,side*Basis(Vector3.RIGHT,.415))
 for d in SIDES:
  var chair=p+frame*Vector3(d*.949,0,.622)
  var basis=frame*Basis(Vector3.UP,-d*.187)
  for k in range(-2,3):
   var fabric=col if k%2 else MILK
   boxes._piece(chair+basis*Vector3(.139*k,.372,.194),Vector3(.14,.046,1.319),fabric,basis)
   boxes._piece(chair+basis*Vector3(.139*k,.758,-.64),Vector3(.14,.92,.043),fabric,basis*Basis(Vector3.RIGHT,-.445))
  for sign_x in SIDES:
   var edge=chair+basis*Vector3(.374*sign_x,0,0)
   _rod(edge+basis*Vector3(0,1.214,-.858),edge+basis*Vector3(0,.343,-.437),.036,OAK)
   _rod(edge+basis*Vector3(0,.343,-.437),edge+basis*Vector3(0,.327,.875),.037,OAK)
   for k in SIDES:_rod(edge+basis*Vector3(0,0,.154+k*.461),edge+basis*Vector3(0,.348,.154-k*.377),.034,OAK)
 _block(s,p+frame*Vector3(0,0,.42),1.921)

func _beach(s):
 _parasol(s,Vector3(-50,.15,-4.1),"f36553",.226)
 _parasol(s,Vector3(-58.4,.15,-4.76),"32b8bb",-.516)
 for tree in [[-61.,-7.3,.79],[-58.,-11.1,.627],[-52.7,-18.5,.738],[-45.1,-6.78,.72]]:
  s.model("palm_a",Vector3(tree[0],.15,tree[1]),tree[0],tree[2],3)
 for i in 18:
  var angle=i*2.4
  var p=Vector3(-53+cos(angle)*9.5,.166,-11+sin(angle)*9.)
  var col=["ffc3a5","ff805b",MILK][i%3]
  for j in 5:
   var basis=Basis(Vector3.UP,j*TAU/5.+angle if i%2 else (j-2)*.321+angle)
   balls._piece(p+basis*Vector3(0,0,.084),Vector3(.063,.06,.199),col,basis)
 _finish(s,"BeachSets",Vector3.ZERO)

func _gazebo(s,p):
 # Brass-capped pavilion, seen from the path to its south.
 _disk(p+Vector3.UP*.091,2.518,.182,"d9ad79")
 _disk(p+Vector3.UP*.24,2.353,.136,MILK)
 _disk(p+Vector3.UP*.314,2.233,.037,OAK)
 for i in 8:
  var a=TAU*(i+.5)/8.
  var base=p+Vector3(cos(a),0,sin(a))*2.03
  _disk(base+Vector3.UP*1.779,.101,3.006,MILK)
  for h in [.48,3.11]:
   _disk(base+Vector3.UP*h,.149,.274,JADE)
   _disk(base+Vector3.UP*(h+.123),.157,.065,BRASS)
  var next=p+Vector3(cos(a+PI*.25),0,sin(a+PI*.25))*2.03
  if i!=1:
   for y in [.498,1.098]:
    _rod(base+Vector3.UP*y,next+Vector3.UP*y,.053,MILK)
   for j in range(1,6):_disk(base.lerp(next,j/6.)+Vector3.UP*.8,.026,.59,JADE)
  for j in 4:
   var at=base.lerp(next,(j+.5)/4.)+Vector3.UP*(2.918-.139*sin(PI*(j+.5)/4.))
   _rod(at,at+Vector3.UP*.483,.01,OAK)
   balls._piece(at,Vector3(.128,.145,.128),LAMP)
  _rod(base+Vector3.UP*3.298,p+Vector3.UP*4.817,.042,BRASS)
 _disk(p+Vector3.UP*3.277,2.653,.157,JADE)
 _disk(p+Vector3.UP*3.387,2.678,.069,BRASS)
 cone._piece(p+Vector3.UP*4.077,Vector3(5.416,1.367,5.416),"428f88")
 _disk(p+Vector3.UP*4.711,.405,.295,MILK)
 cone._piece(p+Vector3.UP*5.096,Vector3(1.177,.586,1.177),JADE)
 balls._piece(p+Vector3.UP*5.415,Vector3.ONE*.226,BRASS)
 _rod(p+Vector3.UP*3.327,p+Vector3.UP*2.504,.034,OAK)
 balls._piece(p+Vector3.UP*2.442,Vector3.ONE*.439,LAMP)
 s.bulb(p+Vector3(0,2.46,1.13),"ffcf8e",6.4,6.3)
 _finish(s,"IslandPavilion",p,2.392,5.62)

func _bed(s,p,hue,phase):
 _disk(p+Vector3.UP*.093,1.228,.185,"bf8057")
 _disk(p+Vector3.UP*.193,1.229,.07,"edd4a2")
 _disk(p+Vector3.UP*.223,1.122,.071,"6d573f")
 _block(s,p,1.481)
 for i in 20:
  var a=phase+2.39996*i
  var r=sqrt(i/20.)*1.013
  var base=p+Vector3(cos(a)*r,.256,sin(a)*r)
  var head=base+Vector3(.051*sin(a),.327+.291*(1.-r)+.094*sin(7.21*i),.071*cos(a))
  _rod(base,head,.014,"358455")
  for side in SIDES:
   var turn=Basis(Vector3.UP,a)*Basis(Vector3.BACK,side*.96)
   balls._piece(base+turn*Vector3.UP*.19,Vector3(.146,.469,.098),"82be4e" if side>0 else "479854",turn)
  var flower=Basis(Vector3.UP,.236*sin(i))*Basis(Vector3.RIGHT,-.38-.373*cos(a))
  for k in 5:
   var turn=flower*Basis(Vector3.BACK,a+k*TAU/5.)
   balls._piece(head+turn*Vector3.UP*.097,Vector3(.113,.171,.064),hue if i%4 else MILK,turn)
  balls._piece(head+flower*Vector3.BACK*.033,Vector3.ONE*.124,BRASS)

func _garden(s):
 for side in SIDES:
  for loc in [[4.46,-64.21,"ff678c"],[8.6,-63.19,"b88ef2"],[5.94,-56.86,"ffab4f"],[1.52,-54.67,"ed5e77"]]:
   _bed(s,Vector3(-63+side*loc[0],.15,loc[1]),loc[2],loc[0]*side)
  for tree in [[6.82,-68.56,1.327],[3.68,-70.64,.89],[9.04,-57.74,1.04],[4.29,-53.787,1.135]]:
   var base=Vector3(-63+side*tree[0],.15,tree[1])
   s.model("tree_a",base,side*tree[0],tree[2],3)
   s.model("coastal_bush",base,side,.721,3)
  s.model("bench",Vector3(-63+side*3.28,.15,-57.081),PI+side*.16)
  var post=Vector3(-63+side*2.553,.15,-62.8)
  _disk(post+Vector3.UP*1.044,.049,2.088,NAVY)
  _disk(post+Vector3.UP*.133,.162,.266,JADE)
  _disk(post+Vector3.UP*2.08,.169,.072,BRASS)
  balls._piece(post+Vector3.UP*2.276,Vector3(.366,.454,.366),LAMP)
  cone._piece(post+Vector3.UP*2.563,Vector3(.525,.297,.525),JADE)
  _block(s,post,.441)
  s.bulb(post+Vector3.UP*2.233,"ffd68d",4.88,4.1)
 _finish(s,"FlowerGarden",Vector3.ZERO)
