extends RefCounted

const Batch=preload("res://scripts/features/coast_batch.gd")
const OAK="a55c38"
const BARK="603e33"
const JADE="247165"
const NAVY="243d4d"
const BRASS="f6bc61"
const MILK="ffefcb"
const TEAL_GLASS="5abac1"
const LAMP="ffe2a0"
const SIDES=[-1.,1.]
var boxes=Batch.new()
var posts=Batch.new()
var tube=CylinderMesh.new()

func build(s,hills):
 tube.height=1.
 tube.radial_segments=14
 tube.rings=0
 _waymarks(s,hills)
 _fork(s,hills,hills.FORK+Vector2(-1.55,-4.4))
 _summit(s,hills,hills.SUMMIT+Vector2(-.66,-4.21))
 _scope(s,hills,hills.SUMMIT+Vector2(1.3,3.72))

func _disc(p,r,h,tint,axis=Vector3.UP):
 posts._piece(p,Vector3(2.*r,h,2.*r),tint,Basis(Quaternion(Vector3.UP,axis)))

func _place(s,hills,label,p,turn,width,height):
 var node=MultiMeshInstance3D.new()
 node.name=label
 node.position=Vector3(p.x,hills.height(p),p.y)
 node.rotation.y=turn
 node.multimesh=boxes._mesh(boxes.cube)
 node.material_override=s.mat(2)
 node.layers=4
 node.visibility_range_end=[45.,76.,108.][s.quality]
 s.add_child(node)
 if not posts.pieces.is_empty():
  var rods=MultiMeshInstance3D.new()
  rods.multimesh=posts._mesh(tube)
  rods.material_override=node.material_override
  rods.visibility_range_end=node.visibility_range_end
  rods.layers=4
  node.add_child(rods)
 var size=Vector3(width,height,width)
 s.district.landmarks.append([AABB(node.position-Vector3(width*.5,0,width*.5),size),node])
 s.obstacles.append([p,pow(width*.5+.24,2.)])
 return node

# Luminous caps share the façade shader's dusk palette and cost no local
# lights. Keep posts outside the playable strip, including at hairpins.
func _clear(hills,p):
 if hills.CLEARING.grow(1.).has_point(p) or p.distance_to(hills.PLAZA)<9.:return false
 if p.distance_to(hills.FORK)<6. or p.distance_to(hills.SUMMIT)<8.:return false
 if p.distance_to(hills.LANDING)<6.:return false
 for trail in hills.TRAILS:
  for k in range(1,trail.size()):
   if Geometry2D.get_closest_point_to_segment(p,trail[k-1],trail[k]).distance_to(p)<3.51:return false
 return true

func _waymarks(s,hills):
 for trail in hills.TRAILS:
  var next=8.
  var side=1.
  for i in range(1,trail.size()):
   var a=trail[i-1]
   var b=trail[i]
   var length=a.distance_to(b)
   var direction=a.direction_to(b)
   while next<length:
    for sign_side in [side,-side]:
     var p=a+direction*next+direction.orthogonal()*sign_side*3.74
     if not _clear(hills,p):continue
     var base=Vector3(p.x,hills.height(p),p.y)
     for row in [[.28,.23,1.09,OAK],[.15,.25,.19,BARK],[.82,.27,.105,BRASS],[.975,.192,.223,LAMP],[1.122,.3,.082,JADE]]:
      boxes._piece(base+Vector3.UP*row[0],Vector3(row[1],row[2],row[1]),row[3])
     break
    next+=10.6
    side=-side
   next-=length
 var markers=MultiMeshInstance3D.new()
 markers.name="TrailLanterns"
 markers.multimesh=boxes._mesh(boxes.cube)
 markers.material_override=s.mat(2)
 markers.layers=4
 markers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 s.add_child(markers)

func _fork(s,hills,p):
 boxes._box(0,1.12,0,.22,2.82,.22,BARK)
 boxes._box(0,2.58,0,.33,.14,.33,BRASS)
 boxes._box(0,2.76,0,.23,.23,.23,LAMP)
 boxes._box(0,2.92,0,.43,.092,.43,JADE)
 for side in SIDES:
  var y=1.77-side*.322
  boxes._box(0,y,.171,2.58,.583,.176,OAK)
  boxes._box(0,y,.267,2.49,.51,.045,JADE if side<0 else "aa512a")
  for j in SIDES:
   var turn=Basis(Vector3.BACK,-side*j*.74)
   boxes._piece(Vector3(side*1.035,y+j*.084,.307),Vector3(.272,.068,.053),MILK,turn)
 var node=_place(s,hills,"PassSigns",p,.09,2.54,3.)
 boxes._words(s,node,"Cloud Peak",Vector3(.173,2.09,.308),1.84,.37)
 boxes._words(s,node,"Sun Pyramid",Vector3(-.173,1.45,.308),1.84,.37)
 s.bulb(node.position+Vector3(0,2.6,.92),"ffd198",4.,3.9)

# A folded, swallow-tailed red pennant. The two tips and lower ribbon
# stream away from the open view towards the pyramid.
func _pennant(node):
 var cloth=SurfaceTool.new()
 cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
 var last=[]
 for i in 15:
  var t=i/14.
  var edge=[]
  for row in [[0.,0.],[.059,0.],[.47,.48],[.86,.06],[.923,.06],[1.03,.13],[1.17,.02]]:
   var x=(2.25-row[1])*t
   var y=4.59-row[0]-.067*x+.086*sin(x*4.)
   edge.append(Vector3(-x,y,.194*sin(3.5*x+row[0]*.21)))
  if i>0:
   for j in [0,1,2,3,5]:
    cloth.set_color(Color(["ffb538","d32d24","ea392d","ffb538","","f37e36"][j]).srgb_to_linear())
    for v in [last[j],edge[j],last[j+1],last[j+1],edge[j],edge[j+1]]:cloth.add_vertex(v)
  last=edge
 cloth.generate_normals()
 var flag=MeshInstance3D.new()
 flag.mesh=cloth.commit()
 flag.material_override=node.material_override
 flag.layers=4
 node.add_child(flag)

func _summit(s,hills,p):
 _disc(Vector3(0,2.21,0),.071,4.99,BARK)
 for y in [.12,.43,3.42,4.64]:_disc(Vector3(0,y,0),.105,.11,BRASS)
 _disc(Vector3(0,4.816,0),.124,.232,LAMP)
 boxes._box(0,.2,0,.57,.4,.57,OAK)
 boxes._box(0,1.61,.15,2.36,.829,.176,BARK)
 boxes._box(0,1.61,.249,2.24,.722,.062,OAK)
 for side in SIDES:
  boxes._box(side*1.02,1.61,.292,.084,.083,.043,BRASS)
  boxes._box(0,1.61+side*.363,.28,2.32,.051,.092,BRASS)
 var node=_place(s,hills,"SummitFlag",p,-PI*.55,2.33,4.92)
 boxes._words(s,node,"Cloud Peak",Vector3(0,1.61,.303),1.79,.53)
 _pennant(node)
 s.bulb(node.position+Vector3(-.91,2.45,0.),"ffc371",4.1,4.21)

func _scope(s,hills,p):
 # A binocular viewer on a fluted brass pedestal. Local -Z
 # points at the capstone, just below the horizon from this altitude.
 for row in [[.083,.51,.166,NAVY],[.203,.418,.084,BRASS],[.333,.242,.181,JADE],
   [.846,.125,.924,NAVY],[1.206,.188,.126,BRASS],[1.36,.232,.16,JADE]]:
  _disc(Vector3.UP*row[0],row[1],row[2],row[3])
 for j in 8:
  var a=TAU*j/8.
  _disc(Vector3(.122*cos(a),.79,.122*sin(a)),.019,.696,BRASS)
 var centre=Vector3(0,1.74,0)
 var pitch=Basis(Vector3.RIGHT,-.16)
 boxes._box(0,1.412,0,.974,.12,.188,NAVY)
 boxes._piece(centre,Vector3(.712,.29,.32),BRASS,pitch)
 for side in SIDES:
  boxes._box(.444*side,1.608,0,.094,.443,.19,NAVY)
  _disc(centre+Vector3.RIGHT*.503*side,.104,.096,BRASS,Vector3.RIGHT)
  for row in [[-.481,.185,.11,NAVY],[-.551,.159,.038,TEAL_GLASS],[-.38,.19,.094,BRASS],
    [-.063,.174,.573,JADE],[.246,.138,.108,BRASS],[.37,.105,.174,NAVY],[.466,.077,.033,TEAL_GLASS]]:
   _disc(centre+pitch*Vector3(.205*side,0,row[0]),row[1],row[2],row[3],pitch*Vector3.BACK)
 var view=hills.PYRAMID-p
 _place(s,hills,"Lookout",p,atan2(-view.x,-view.y),1.18,2.05)
