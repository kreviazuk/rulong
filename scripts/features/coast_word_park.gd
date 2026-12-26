extends RefCounted

# The north end of the middle avenue. All pieces are local to the ticket
# plaza, just beyond the walking boundary, leaving the cross street clear.
const GATE=Vector2(68.,-82.)
const HUB=Vector3(-2.32,4.51,-7.85)
const RADIUS=2.86
const CABINS=10
const JADE="168b89"
const INK="204659"
const GOLD="ffb842"
const MILK="fff2cd"
const RED="eb5d4e"
const LAMP="ffe2a0"
const COLORS=[RED,GOLD,"37ada7","ed8294","6395cd"]
const Batch=preload("res://scripts/features/coast_batch.gd")
var boxes=Batch.new()
var pipes=Batch.new()
var beads=Batch.new()
var tube=CylinderMesh.new()
var ball=SphereMesh.new()
var rotor:Node3D
var pods=[]
var range_end=0.

static func at_gate(p):
 return absf(p.x-GATE.x)<4.45 and absf(p.y-GATE.y)<2.2

func build(s):
 tube.radial_segments=12
 tube.rings=0
 tube.height=1.
 ball.radial_segments=10
 ball.rings=4
 range_end=[41.,61.,80.][s.quality]
 var plaza=Node3D.new()
 plaza.name="WordPark"
 plaza.position=Vector3(GATE.x,.15,GATE.y)
 s.add_child(plaza)
 _wheel(s,plaza)
 _booth(s,plaza)
 for side in [-1.,1.]:
  s.model("tree_a",plaza.position+Vector3(5.85*side,0,-11.9),.72*side,1.3,3)
  s.model("hedge",plaza.position+Vector3(4.75*side,0,-10.9),0.,1.6,3)
 turn(0.)

func _batch(s,parent,bank,mesh):
 var node=MultiMeshInstance3D.new()
 node.multimesh=bank._mesh(mesh)
 node.material_override=s.mat(2)
 node.layers=4
 node.visibility_range_end=range_end
 if s.quality==0 or bank==beads:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func _finish(s,parent):
 for row in [[boxes,boxes.cube],[pipes,tube],[beads,ball]]:
  if not row[0].pieces.is_empty():_batch(s,parent,row[0],row[1])

func _disk(p,r,h,c,axis=Vector3.UP):
 pipes._piece(p,Vector3(r*2,h,r*2),c,Basis(Quaternion(Vector3.UP,axis)))

func _rod(a,b,r,c):
 _disk((a+b)*.5,r,a.distance_to(b)+r*.4,c,a.direction_to(b))

func _radial(angle):
 return Vector3(cos(angle),sin(angle),0.)

func _wheel(s,plaza):
 var base=Node3D.new()
 base.name="BigWheel"
 base.position=HUB
 plaza.add_child(base)
 # The hub, bearings and paired A-frames stay fixed behind the carriages.
 boxes._box(0,-4.37,0,6.44,.28,3.47,INK)
 boxes._box(0,-4.22,0,6.5,.09,3.52,MILK)
 for side in [-1.,1.]:
  for leg in [-1.,1.]:
   var foot=Vector3(leg*2.07,-4.14,side*1.36)
   _rod(Vector3(0,0,.93*side),foot,.157,JADE)
   _disk(foot+Vector3.UP*.13,.295,.28,GOLD)
  _disk(Vector3(0,0,1.04*side),.59,.23,GOLD,Vector3.BACK)
  _disk(Vector3(0,0,1.18*side),.51,.098,RED,Vector3.BACK)
 var hub=_batch(s,base,pipes,tube)
 boxes._words(s,hub,"ABC",Vector3(0,0,1.26),.82,.39)
 _finish(s,base)
 s.district.landmarks.append([AABB(plaza.position+HUB-Vector3(3.4,4.51,1.8),Vector3(6.8,7.8,3.6)),base])
 s.bulb(plaza.position+HUB+Vector3(0,.6,2.1),"ffd18b",6.,5.)
 rotor=Node3D.new()
 rotor.name="Rim"
 base.add_child(rotor)
 for side in [-1.,1.]:
  var plane=Vector3.BACK*.61*side
  for i in CABINS:
   var spoke=plane+_radial(i*TAU/CABINS)*RADIUS
   _rod(plane,spoke,.06,MILK)
   _rod(plane+_radial((i+1)*TAU/CABINS)*RADIUS*.52,spoke,.036,JADE)
   if side<0.:_rod(spoke,spoke+Vector3.BACK*1.22,.053,GOLD)
  for i in CABINS*4:
   var a=_radial(i*TAU/(CABINS*4))
   var b=_radial((i+1)*TAU/(CABINS*4))
   _rod(plane+a*RADIUS,plane+b*RADIUS,.078,JADE)
   _rod(plane+a*(RADIUS-.21),plane+b*(RADIUS-.21),.038,GOLD)
   beads._piece(plane+a*RADIUS+Vector3.BACK*.085*side,Vector3.ONE*.134,LAMP)
 _finish(s,rotor)
 # Each gondola uses a single batch pivoted at its suspension rod.
 for i in CABINS:
  var color=COLORS[i%COLORS.size()]
  for part in [[-.09,.053,.18,INK],[-.219,.395,.092,color],[-.312,.473,.116,color],
    [-.387,.473,.05,MILK],[-.572,.399,.333,"366176"],[-.782,.449,.083,MILK],
    [-.952,.45,.28,color],[-1.113,.383,.081,color],[-1.178,.271,.058,INK]]:
   _disk(Vector3.UP*part[0],part[1],part[2],part[3])
  for j in 6:_disk(Vector3(.403,-.57,0).rotated(Vector3.UP,j*TAU/6.),.023,.387,MILK)
  pods.append(_batch(s,base,pipes,tube))

func turn(seconds):
 # Keep the cars upright. A lap takes one minute at every frame rate.
 var angle=seconds*TAU/60.
 rotor.rotation.z=angle
 for i in pods.size():pods[i].position=_radial(i*TAU/CABINS+angle)*RADIUS

func _booth(s,plaza):
 var booth=Node3D.new()
 booth.name="TicketOffice"
 booth.position=Vector3(2.26,0,-4.3)
 plaza.add_child(booth)
 boxes._box(0,.096,0,4.23,.19,2.74,INK)
 boxes._box(0,1.315,0,3.8,2.33,2.12,JADE)
 boxes._box(0,1.678,1.076,3.28,1.32,.063,"366176")
 for x in [-1.66,-.79,.79,1.66]:
  boxes._box(x,1.69,1.14,.084,1.42,.083,MILK)
 for x in [-1.85,1.85]:
  _disk(Vector3(x,1.38,1.08),.095,2.48,GOLD)
  beads._piece(Vector3(x,2.08,1.285),Vector3.ONE*.235,LAMP)
 for i in 21:
  boxes._box((i-10)*.168,.574,1.091,.146,.736,.07,"278b7e" if i%2 else "359585")
 boxes._box(0,1.025,1.25,3.76,.116,.592,"a45534")
 boxes._box(0,1.104,1.25,3.81,.061,.625,GOLD)
 # Little clothbound books on the counter.
 for i in 9:
  var h=.254+.05*(i%4)
  boxes._box(.78+i*.089,1.14+h*.5,1.262,.085,h,.27,COLORS[i%5])
  boxes._box(.78+i*.089,1.176,1.401,.082,.022,.014,MILK)
 boxes._box(0,2.63,0,4.17,.36,2.45,RED)
 boxes._box(0,2.84,0,4.22,.09,2.54,MILK)
 for i in range(-6,7):
  var tint=MILK if i%2 else RED
  boxes._box(i*.318,2.56,1.34,.318,.092,1.07,tint,.37)
  beads._piece(Vector3(i*.318,2.304,1.839),Vector3(.345,.344,.112),tint)
 # Raised name plates, lit bulbs, and a balloon bouquet beside the roof.
 boxes._box(0,3.405,.742,3.96,1.069,.254,MILK)
 boxes._box(0,3.405,.893,3.84,.932,.085,INK)
 boxes._box(0,.622,1.177,2.59,.493,.103,INK)
 for side in [-1.,1.]:
  _rod(Vector3(0,2.12,1.15),Vector3(.39*side,1.83,1.15),.012,GOLD)
 boxes._box(0,1.66,1.16,1.131,.457,.055,MILK)
 boxes._box(0,1.66,1.2,1.054,.378,.05,RED)
 for side in [-1.,1.]:
  for i in range(-7,8):
   beads._piece(Vector3(i*.25,3.401+side*.408,.963),Vector3.ONE*.069,LAMP)
 for i in 5:
  var point=Vector3(1.89+.361*cos(i*2.4),4.168+.366*sin(i*2.4),.368+.287*cos(i*3.))
  _rod(Vector3(1.67,2.81,.105),point,.012,MILK)
  beads._piece(point,Vector3(.51,.626,.51),COLORS[i])
 var fascia=_batch(s,booth,boxes,boxes.cube)
 boxes._words(s,fascia,"Word Park",Vector3(0,3.415,.97),3.39,.56)
 boxes._words(s,fascia,"W O R D   P A R K",Vector3(0,.622,1.25),2.245,.303,0.,GOLD)
 boxes._words(s,fascia,"OPEN",Vector3(0,1.66,1.236),.769,.236)
 _finish(s,booth)
 var center=plaza.position+booth.position
 s.district.landmarks.append([AABB(center-Vector3(2.12,0,1.4),Vector3(4.24,4.,3.32)),booth])
 s.bulb(center+Vector3(0,2.045,1.987),"ffd780",4.89,5.5)
 # A rope of coloured pennants leads the eye from the wheel to the counter.
 _disk(Vector3(-5.08,1.422,-3.23),.061,2.844,JADE)
 beads._piece(Vector3(-5.08,2.86,-3.23),Vector3.ONE*.224,LAMP)
 var prev=Vector3(-5.08,2.74,-3.23)
 var flags=Batch.new()
 for i in 13:
  var t=float(i+1)/13.
  var p=Vector3(lerpf(-5.08,.34,t),2.74-.516*sin(t*PI),-3.23)
  _rod(prev,p,.015,INK)
  var tilt=atan2(p.y-prev.y,p.x-prev.x)
  flags._piece(p.lerp(prev,.5)-Vector3.UP*.162,Vector3(.321,.344,.024),COLORS[i%5],Basis(Vector3.BACK,PI+tilt))
  beads._piece(p,Vector3.ONE*.096,LAMP)
  prev=p
 _batch(s,plaza,flags,PrismMesh.new())
 for i in 14:
  boxes._box(-.3,.009,-2.36-i*.289,10.76,.018,.282,"deba83" if i%2 else "e9c493")
 for i in 7:
  _disk(Vector3(-5.08+i*.49,.464,-3.23),.05,.93,MILK)
  beads._piece(Vector3(-5.08+i*.49,.93,-3.23),Vector3.ONE*.153,GOLD)
 for height in [.36,.77]:
  boxes._box(-3.61,height,-3.23,2.978,.091,.086,MILK)
 _finish(s,plaza)
 for x in [-5.08,-4.14,.33,4.39]:
  s.model("coastal_bush",plaza.position+Vector3(x,0,-2.68),x,.72,3)
