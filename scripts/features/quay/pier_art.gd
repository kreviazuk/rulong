extends RefCounted

# Work in metres in the local frame of each structure. All static details
# sharing a primitive are batched together, including the light filaments.
const Batch=preload("res://scripts/features/coast_batch.gd")
const MILK="fff3ce"
const BRASS="ffb945"
const RED="e85241"
const SEA="238f90"
const INK="253e58"
const WOOD="b16a43"
const GLOW="ffe2a0"
const ICE="4afff2"
const ROSE="ff427d"
const SIDES=[-1.,1.]
const FABRIC=["e84249","7960bb","1b9bac","4269ac","ef7043","449766"]
var boxes=Batch.new()
var bars=Batch.new()
var bulbs=Batch.new()
var cylinder=CylinderMesh.new()
var globe=SphereMesh.new()

func _init():
 cylinder.height=1.
 cylinder.radial_segments=12
 cylinder.rings=0
 globe.radial_segments=10
 globe.rings=4

func _ball(p,size,c,tilt=0.):
 bulbs._piece(p,size,c,Basis(Vector3.BACK,tilt))

func _disk(p,r,h,c,direction=Vector3.UP):
 bars._piece(p,Vector3(2*r,h,2*r),c,Basis(Quaternion(Vector3.UP,direction)))

func _rod(a,b,r,c):
 _disk((a+b)*.5,r,a.distance_to(b)+r*.35,c,a.direction_to(b))

func _radial(a):
 return Vector3(cos(a),sin(a),0)

func _ring(p,r,line,c,plane=Basis.IDENTITY,n=20):
 var last=p+plane.x*r
 for i in range(1,n+1):
  var next=p+plane*_radial(TAU*i/n)*r
  _rod(last,next,line,c)
  last=next

func _batch(s,parent,bank,mesh,dist,detail=false):
 var node=MultiMeshInstance3D.new()
 node.multimesh=bank._mesh(mesh)
 node.material_override=s.mat(2)
 node.visibility_range_end=dist
 if detail and s.quality<2:node.layers=4
 if detail or bank==bulbs or s.quality==0:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func _finish(s,parent,dist,detail=false):
 for pair in [[boxes,boxes.cube],[bars,cylinder],[bulbs,globe]]:
  if not pair[0].pieces.is_empty():_batch(s,parent,pair[0],pair[1],dist,detail)

func _group(s,key,point):
 var node=Node3D.new()
 node.name=key
 node.position=Vector3(point.x,.15,point.y)
 s.add_child(node)
 return node

func _solid(s,group,x,y,z):
 var p=group.position
 s.clip_boxes.append(Rect2(p.x-x,p.z-z,x*2,z*2).grow(.32))
 s.district.landmarks.append([AABB(p-Vector3(x,0,z),Vector3(x*2,y,z*2)),group])

func _lantern(p,color,size=1.):
 _ball(p,Vector3(.39,.55,.39)*size,color)
 for side in SIDES:
  _disk(p+Vector3.UP*.243*side*size,.123*size,.083*size,INK)
  _disk(p+Vector3.UP*.19*side*size,.147*size,.027*size,BRASS)
 _disk(p-Vector3.UP*.328*size,.031*size,.138*size,RED)

# The walk plane stays at 0.15 m. Both ends of the deck feather down to
# the existing stone, including the cut in Coast Avenue's sea wall.
const RAIL_X=2.70
const DECK_TOP=.014
const RAMP=.52

func build(s,q):
 for i in q.SPANS.size():
  var span=q.SPANS[i]
  _pier(s,span[0],span[1],i==0)
 _gateway(s,q.SPANS[1][1]+Vector2(.18,0),q.NAME)
 _paving(s,q)

func _pier(s,a:Vector2,b:Vector2,north:bool):
 var parent=_group(s,"LanternBridge" if north else "RibbonPier",(a+b)*.5)
 parent.rotation.y=atan2(b.x-a.x,b.y-a.y)
 var length=a.distance_to(b)
 var finish=RED if north else SEA
 var base="923435" if north else "235475"
 var bays=8 if north else 6
 var pitch=length/bays
 var usable=length-2.*RAMP
 var plank_count=ceili(usable/.32)
 _boards(usable,plank_count,north,base)
 for side in SIDES:
  var x=RAIL_X*side
  # The walking strip alone does not block sideways entry through the
  # parapet at the four places where the bridge overlaps a bank.
  var rail=a.direction_to(b).orthogonal()*x
  s.clip_boxes.append(Rect2(a+rail,Vector2.ZERO).expand(b+rail).grow(.38))
  boxes._box(x,-.091,0,.4,.39,length,base)
  boxes._box(x,.099,0,.362,.085,length,finish)
  boxes._box(x,.972,0,.154,.137,length,finish)
  boxes._box(x,.286,0,.096,.112,length,finish)
  boxes._box(x,1.05,0,.174,.041,length,BRASS)
  boxes._box(2.902*side,-.127,0,.034,.055,length,BRASS)
  for j in bays+1:
   if not north and j==bays:continue # The gate takes the last post's place.
   var z=j*pitch-length*.5
   boxes._box(x,.615,z,.204,1.06,.204,base)
   boxes._box(x,1.145,z,.239,.081,.239,BRASS)
   if j!=1 and j!=bays-1:_ball(Vector3(x,1.237,z),Vector3.ONE*.194,GLOW)
   if j%2==1:
    # Timber piles, stone collars and diagonal knees below the waterline.
    boxes._box(x,-.737,z,.39,1.746,.425,base)
    boxes._box(x,-.33,z,.48,.153,.492,finish)
    boxes._box(x,-.696,z,.436,.082,.468,BRASS)
    if side>0.:boxes._box(0,-.351,z,5.78,.226,.413,INK)
    for sign_z in SIDES:
     boxes._box(x,-.449,z+.456*sign_z,.186,.158,1.053,base,-.48*sign_z)
 _finish(s,parent,[112.,156.,212.][s.quality])
 for side in SIDES:
  var x=RAIL_X*side
  for j in bays+1:
   if not north and j==bays:continue
   var z=j*pitch-length*.5
   _disk(Vector3(x,.19,z),.154,.053,BRASS)
   if j<bays:_tracery(x,z+pitch*.5,pitch,north)
  for j in range(0,plank_count,2):
   var z=usable*((j+.5)/plank_count-.5)
   boxes._box(2.302*side,DECK_TOP+.003,z,.065,.008,.065,INK)
 _finish(s,parent,[31.,52.,81.][s.quality],true)
 for side in SIDES:
  for end in SIDES:
   var point=parent.transform*Vector3(RAIL_X*side,0,end*(length*.5-pitch))
   _pier_lamp(s,point,north,base,s.quality>0 or side==end)

func _boards(usable,count,north,base):
 boxes._box(0,-.152,0,5.18,.184,usable+2.*RAMP,base)
 var step=usable/count
 var wood=["dfa267","edbc82","d2985b","e8ac74"] if north else ["edc793","f1d7a9","deb786","fad9ae"]
 for i in count:
  var z=(i+.5)*step-usable*.5
  var seam=[-1.17,.1,1.24,-.59,.81][i%5]
  for side in SIDES:
   var x=(2.50*side+seam)*.5
   var tone=(i*3+floori(.32*i)+(1 if side>0. else 0))%4
   boxes._box(x,DECK_TOP-.041,z,absf(2.5*side-seam)-.012,.082,step-.016,wood[tone])
 for end in SIDES:
  var z=end*(usable+RAMP)*.5
  boxes._box(0,DECK_TOP-.047,z,5.,.082,RAMP,"d8a869",end*.012/RAMP)
  boxes._box(0,DECK_TOP-.017,end*(usable*.5+.045),5.01,.048,.088,BRASS)
  boxes._box(2.416*end,DECK_TOP+.002,0,.068,.011,usable,MILK)

func _tracery(x,z,pitch,north):
 # Pierced lozenges on the north span, two interwoven ribbons on the east.
 var center=Vector3(x,.625,z)
 if north:
  for side in SIDES:
   var tip=center+Vector3.BACK*(pitch*.45*side)
   for h in [-.29,.29]:_rod(tip,center+Vector3.UP*h,.036,MILK)
  _disk(center,.144,.097,BRASS,Vector3.RIGHT)
  _disk(center,.087,.114,RED,Vector3.RIGHT)
 else:
  for side in SIDES:
   var prev=center+Vector3(0,0,-pitch*.47)
   for k in range(1,9):
    var t=k/8.
    var pt=center+Vector3(0,side*.25*sin(TAU*t),pitch*.94*(t-.5))
    _rod(prev,pt,.039,MILK if side>0. else "4ec2b0")
    prev=pt
  _ball(center,Vector3.ONE*.176,BRASS)

func _pier_lamp(s,point,north,base,lit):
 # Cull the lantern alone when orbiting through a post, never the deck.
 var post=_group(s,"BridgeLantern",Vector2(point.x,point.z))
 _disk(Vector3.UP*1.508,.076,.716,base)
 _disk(Vector3.UP*1.815,.167,.079,BRASS)
 _disk(Vector3.UP*1.886,.241,.065,base)
 _disk(Vector3.UP*2.109,.185,.404,GLOW)
 for h in [1.966,2.25]:_disk(Vector3.UP*h,.195,.023,BRASS)
 _disk(Vector3.UP*2.34,.257,.072,base)
 _disk(Vector3.UP*2.411,.166,.086,RED if north else SEA)
 _disk(Vector3.UP*2.478,.055,.121,BRASS)
 _finish(s,post,[59.,87.,113.][s.quality])
 s.district.landmarks.append([AABB(point+Vector3(-.23,1.15,-.23),Vector3(.46,1.38,.46)),post])
 if lit:s.bulb(point+Vector3.UP*2.1,"ffbb78",5.66,5.2)

func _gateway(s,at,title):
 # The two oak columns sit entirely on the existing parapet strips.
 # Only the lens needs a box across the opening, above the walking lane.
 var gate=_group(s,"QuayGateway",at)
 gate.rotation.y=PI*.5
 var reach=[112.,156.,212.][s.quality]
 var oak="96442f"
 for side in SIDES:
  var post=Node3D.new()
  post.position=Vector3(side*RAIL_X,0,0)
  gate.add_child(post)
  _disk(Vector3.UP*2.,.158,3.82,oak)
  for trim in [[.31,.191,.406,INK],[.53,.193,.062,BRASS],[1.09,.185,.108,BRASS],
     [3.38,.182,.075,BRASS],[3.61,.192,.286,SEA],[3.772,.197,.104,BRASS]]:
   _disk(Vector3.UP*trim[0],trim[1],trim[2],trim[3])
  for face in SIDES:_disk(Vector3(0,2.25,face*.153),.022,2.24,BRASS)
  _finish(s,post,reach)
  var foot=gate.transform*post.position
  s.district.landmarks.append([AABB(foot-Vector3(.2,0,.2),Vector3(.4,3.8,.4)),post])
 # Twin enamel panels in a stepped timber frame. The return face points
 # back to the avenue, visible when leaving from the island.
 boxes._box(0,4.487,0,5.93,1.294,.351,oak)
 boxes._box(0,4.47,0,5.81,1.144,.407,BRASS)
 boxes._box(0,4.47,0,5.71,1.044,.446,"145361")
 boxes._box(0,3.862,0,6.12,.129,.502,INK)
 boxes._box(0,3.82,0,6.14,.055,.526,BRASS)
 for face in SIDES:
  for side in SIDES:
   var seal=Vector3(side*2.578,4.47,face*.244)
   _disk(seal,.257,.086,BRASS,Vector3.BACK)
   _disk(seal,.201,.105,RED,Vector3.BACK)
   for turn in [-.7854,.7854]:
    boxes._piece(seal+Vector3.BACK*face*.061,Vector3(.194,.194,.048),GLOW,Basis(Vector3.BACK,turn*.5))
  for i in 17:_ball(Vector3((i-8)*.266,3.878,face*.268),Vector3.ONE*.073,GLOW)
  # A shallow pitched, folded-metal hood with a rolled lip and a brass ridge.
  boxes._box(0,5.234,face*.328,6.464,.164,.744,RED,face*.344)
  boxes._box(0,5.09,face*.668,6.512,.112,.094,oak)
  boxes._box(0,5.134,face*.712,6.524,.039,.047,BRASS)
  for i in range(-5,6):
   boxes._box(i*.568,5.312,face*.355,.039,.036,.701,"a73c2c",face*.344)
  _disk(Vector3(face*3.051,5.412,0),.087,.221,BRASS)
  _ball(Vector3(face*3.051,5.576,0),Vector3.ONE*.211,GLOW)
 boxes._box(0,5.377,0,6.517,.126,.157,BRASS)
 _disk(Vector3.UP*5.478,.364,.123,INK)
 _disk(Vector3.UP*5.563,.286,.085,BRASS)
 _lantern(Vector3.UP*6.023,GLOW,1.69)
 _disk(Vector3.UP*6.507,.273,.094,RED)
 _ball(Vector3.UP*6.624,Vector3.ONE*.181,BRASS)
 var panel=_batch(s,gate,boxes,boxes.cube,reach)
 boxes._words(s,panel,title,Vector3(0,4.46,.269),4.45,.748)
 boxes._words(s,panel,"Coast Avenue",Vector3(0,4.46,-.269),4.45,.748,PI)
 _finish(s,gate,reach)
 var beam=AABB(gate.position+Vector3(-.729,3.79,-3.27),Vector3(1.458,2.941,6.54))
 s.district.landmarks.append([beam,gate])
 s.bulb(gate.position+Vector3.UP*3.626,"ffbf72",5.26,5.04)

# One thin mosaic mesh. The unpainted centre of each lane keeps the stone
# shader's contact shadows and wet reflections, even on low settings.
const TILE_Y=.162
const CLAY="b65f47"
const REEF="248086"

func _paving(s,q):
 var tiles=SurfaceTool.new()
 tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
 tiles.set_normal(Vector3.UP)
 tiles.set_tangent(Plane(1,0,0,1))
 # Northern flare, the two alleys and the short approach to Lantern Hall.
 for side in SIDES:
  var x=-54.+1.8*side
  _line(tiles,Vector2(-54.+2.38*side,18.5),Vector2(x,21.),CLAY)
  _line(tiles,Vector2(x,21.02),Vector2(x,27.57),CLAY)
  _line(tiles,Vector2(x,30.43),Vector2(x,42.57),CLAY)
  var hall=-36.+1.3*side
  _line(tiles,Vector2(hall,34.58),Vector2(hall,42.57),REEF)
 for z in [27.7,30.3,42.7,45.3]:
  var east=-24.6 if z<32. else -25.8
  var gap=0. if z==27.7 or z==45.3 else (4. if z==30.3 else 1.3)
  var spans=[[-63.,-55.8],[-52.2,east]]
  if gap>0.:spans=[[-63.,-55.8],[-52.2,-36.-gap],[-36.+gap,east]]
  for span in spans:_line(tiles,Vector2(span[0],z),Vector2(span[1],z),CLAY)
 for z in [29.,44.]:_curve(tiles,Vector2(-63.,z),1.3,PI*.5,PI,CLAY)
 # Turn the east landing through a quarter circle into the second row.
 _line(tiles,Vector2(-22.,7.59),Vector2(-24.6,7.59),REEF)
 _line(tiles,Vector2(-24.6,7.72),Vector2(-24.6,27.57),REEF)
 _line(tiles,Vector2(-24.6,30.43),Vector2(-24.6,41.5),REEF)
 _line(tiles,Vector2(-22.,12.51),Vector2(-22.,41.5),REEF)
 for r in [1.2,3.8]:_curve(tiles,Vector2(-25.8,41.5),r,0.,PI*.5,REEF)
 var palette=FABRIC+["d94d6f","098d8d"]
 for i in q.GOALS.size():_mosaic(tiles,q.GOALS[i],palette[i],.91)
 _mosaic(tiles,Vector2(-54,29),INK,1.2)
 _mosaic(tiles,Vector2(-23.3,10),REEF,.96)
 var strip=MeshInstance3D.new()
 strip.name="QuayMosaic"
 strip.mesh=tiles.commit()
 strip.material_override=s.mat(2)
 strip.layers=2
 strip.visibility_range_end=[52.,79.,103.][s.quality]
 strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 s.add_child(strip)

func _tile(tiles,p,q,r,t,tint):
 tiles.set_color(Color(tint).srgb_to_linear())
 for v in [p,q,r,p,r,t]:tiles.add_vertex(Vector3(v.x,TILE_Y,v.y))

func _line(tiles,a,b,tint):
 var count=ceili(a.distance_to(b)/.81)
 var side=a.direction_to(b).orthogonal()*.123
 for i in count:
  var p=a.lerp(b,(i+.014)/count)
  var q=a.lerp(b,(i+.986)/count)
  _tile(tiles,p+side,q+side,q-side,p-side,BRASS if i%6==2 else tint)

func _curve(tiles,center,radius,start,angle,tint):
 var count=ceili(radius*angle/.49)
 for i in count:
  var a=Vector2.from_angle(start+angle*(i+.015)/count)
  var b=Vector2.from_angle(start+angle*(i+.985)/count)
  _tile(tiles,center+a*(radius-.123),center+a*(radius+.123),center+b*(radius+.123),center+b*(radius-.123),BRASS if i%5==2 else tint)

func _mosaic(tiles,at,tint,r):
 # Inlaid eight-point wind rose and brass keys around each coloured disc.
 for j in 24:
  var a=Vector2.from_angle(TAU*j/24.)*r
  var b=Vector2.from_angle(TAU*(j+1)/24.)*r
  _tile(tiles,at+a*.78,at+a,at+b,at+b*.78,BRASS if j%3==1 else tint)
  _tile(tiles,at+a*.68,at+a*.78,at+b*.78,at+b*.68,GLOW if j%3==1 else MILK)
 for j in 8:
  var angle=TAU*j/8.
  var p=at+Vector2.from_angle(angle)*r*(.62 if j%2==0 else .42)
  var a=at+Vector2.from_angle(angle-PI/8.)*r*.197
  var b=at+Vector2.from_angle(angle+PI/8.)*r*.197
  _tile(tiles,at,a,p,b,tint if j%2==0 else BRASS)
