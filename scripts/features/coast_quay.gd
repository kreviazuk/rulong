extends RefCounted

# Keep these IDs independent of both the old venue IDs and the Bay shore list.
const NAME="Lantern Quay"
const NAMES=["Ring Toss","Star Catch","Harbor Dash","Pin Break","Pier Hoops","Mole Meadow","Sky Wheel","Lantern Hall"]
const GOALS=[
 Vector2(-63,29),Vector2(-44,29),Vector2(-29,29),
 Vector2(-63,44),Vector2(-44,44),Vector2(-29,44),
 Vector2(-54,44),Vector2(-36,36)
]
const WHEEL=Vector2(-54,49.5)
const EAST_Z=10.
const SPANS=[
 [Vector2(-54,2),Vector2(-54,18.5),"Lantern Bridge"],
 [Vector2(-9.75,EAST_Z),Vector2(-22,EAST_Z),"Ribbon Pier"]
]
const HALF=2.27
const OUTLINE=[
 [-72,27],[-69,20],[-62,17],[-56,16],[-45,16],[-38,19],[-29,16],
 [-26,12],[-26,6],[-19,6],[-19,13],[-17,23],[-20,32],[-18,39],
 [-22,48],[-30,52],[-42,51],[-49,55],[-61,55],[-69,49],[-72,43],[-70,35]]
# Index 0 is the bank, then decks in SPANS order. Maps use the visible
# outlines, walking and routing share a smaller footprint on dry land.
var polygons=[]
var paths=[]
var art

func _init():
 var poly=PackedVector2Array()
 for p in OUTLINE:poly.append(Vector2(p[0],p[1]))
 for pass_index in 2:
  var next=PackedVector2Array()
  for i in poly.size():
   next.append(poly[i-1].lerp(poly[i],.18))
   next.append(poly[i-1].lerp(poly[i],.82))
  poly=next
 polygons.append(poly)
 paths.append(Geometry2D.offset_polygon(poly,-.55)[0])
 for i in SPANS.size():
  var a=SPANS[i][0]
  var b=SPANS[i][1]
  var n=a.direction_to(b).orthogonal()*HALF
  polygons.append(PackedVector2Array([a+n,b+n,b-n,a-n]))
  # Overlap the west pavement even after the route grid's safety inset.
  if i==1:a.x=-8.5
  paths.append(PackedVector2Array([a+n,b+n,b-n,a-n]))

func contains(p):
 if p.y<2. or p.y>55. or p.x< -72. or p.x> -8.5:return false
 for shape in paths:
  if Geometry2D.is_point_in_polygon(p,shape):return true
 return false

func label(p):
 for i in SPANS.size():
  if Geometry2D.is_point_in_polygon(p,polygons[i+1]):return SPANS[i][2]
 return NAME

func nearby(p):
 if p.y<26. or p.y>47.:return -1
 for i in GOALS.size():
  var diff=p-GOALS[i]
  if absf(diff.x)<2.68 and absf(diff.y)<2.25:return i
 return -1

func build(s):
 _sea_pinks(s)
 art=preload("res://scripts/features/quay/lantern_art.gd").new()
 art.build(s,self)

func frame(center,seconds,angle,lens):
 if not art:return 0.
 return art.frame(center,seconds,angle,lens)

# Small clumps on the rim outside the inset. Avoid the bridge mouths,
# and keep all flowers and strap leaves in one shadowless draw.
func _sea_pinks(s):
 var bank=preload("res://scripts/features/coast_batch.gd").new()
 var edge=polygons[0]
 for i in range(0,edge.size(),5):
  var mid=edge[i-1].lerp(edge[i],.5)
  if mid.distance_squared_to(SPANS[0][1])<16. or mid.distance_squared_to(SPANS[1][1])<25.:continue
  var tangent=edge[i-1].direction_to(edge[i])
  for j in 3:
   var p=mid+tangent*(j-1)*.4-tangent.orthogonal()*.19
   var base=Vector3(p.x,.14,p.y)
   var height=.24+.09*sin(7.*i+4.*j)
   for k in 6:
    var side=Basis(Vector3.UP,i+k*2.4)*Basis(Vector3.BACK,.55+.13*k)
    bank._piece(base+side.y*.16,Vector3(.093,.344,.055),["41866a","85ad50","518947"][k%3],side)
   bank._piece(base+Vector3.UP*height*.5,Vector3(.024,height,.024),"518947")
   bank._piece(base+Vector3.UP*height,Vector3(.122,.107,.122),["ff927b","ee658b","ffe8b3"][(i+j)%3])
 var oval=SphereMesh.new()
 oval.radial_segments=6
 oval.rings=2
 var tufts=MultiMeshInstance3D.new()
 tufts.name="SeaPinks"
 tufts.multimesh=bank._mesh(oval)
 tufts.material_override=s.mat(2)
 tufts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tufts.layers=4
 tufts.visibility_range_end=[29.,44.,58.][s.quality]
 s.add_child(tufts)
