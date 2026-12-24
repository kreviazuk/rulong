extends RefCounted

# X/Z in metres. A plot is keyed by its cross street, side (-1 north)
# and house number. Only registered plots open a venue. Other façades are
# deliberately left free for new places without changing the walking grid.
const XS=[9.,32.,68.,104.,140.]
const ZS=[12.,-18.,-48.,-78.]
const LOTS=[23.,44.,56.,80.,92.,116.,128.]
const PARK=Vector2(86,-33)
const BEACH=Vector2(-26,-48)
const ENTRIES={
 10:[23.,-18.,-1.],4:[44.,-18.,-1.],2:[56.,-18.,-1.],
 11:[44.,-18.,1.],7:[56.,-18.,1.],8:[80.,-18.,1.],
 12:[116.,-18.,-1.],3:[23.,12.,1.],13:[92.,12.,-1.],
 1:[44.,-48.,-1.],5:[56.,-48.,-1.],14:[128.,-48.,-1.],
 6:[44.,-78.,-1.],9:[80.,-78.,1.]
}
const BOUNDS=Rect2(7.,-83.8,137.8,101.6)
const SAND=Rect2(-38.,-62.,29.5,25.)
const CROSSING=Rect2(-10.,-51.6,2.,7.2)
var buildings=[]
var river=preload("res://scripts/features/coast_river.gd").new()
var signs=preload("res://scripts/features/coast_signs.gd").new()
var urban=preload("res://scripts/features/coast_urban.gd").new()
var addresses={}
var plots=[]
const AREA="神室町"
const PARK_NAME="西公园"
const COAST="海岸大道"
const BEACH_NAME="白沙滩"
# From south to north, then west to east. The anchors are actual walkable
# points on each street, shared by the map pins and the route planner.
const ROWS=["昭和大街","泰平大街","七福大街","公园前大街"]
const COLUMNS=["天下第一大街","中道大街","粉红大街","千两大街"]
const STREETS=ROWS+COLUMNS
const SIDES=["剧场前广场","冠军街","天下第一大街支路","中道大街支路"]
const SIDE_STOPS=[Vector2(50,-62),Vector2(121,-33),Vector2(50,-33),Vector2(86,-3)]
# From one public street to the next, including the two staggered alleys.
const LANES=[
 [Vector2(32,-63),Vector2(68,-63)],
 [Vector2(104,-33),Vector2(140,-33)],
 [Vector2(50,-48),Vector2(50,-18)],
 [Vector2(86,-18),Vector2(86,12)],
 [Vector2(119,-48),Vector2(119,-33)],
 [Vector2(122,-33),Vector2(122,-18)]
]
const STOPS=[
 Vector2(116,ZS[0]),Vector2(49,ZS[1]),Vector2(50,ZS[2]),Vector2(116,ZS[3]),
 Vector2(XS[1],8),Vector2(XS[2],-4),Vector2(XS[3],-33),Vector2(XS[4],-63)
]

func area_at(p):
 if p.y<BOUNDS.position.y:return river.AREA
 if p.x<12.:return ""
 return AREA

func name_at(p):
 if p.y<BOUNDS.position.y:return river.name_at(p)
 if SAND.has_point(p):return BEACH_NAME
 if p.x<12.:return COAST
 if absf(p.x-PARK.x)<16. and absf(p.y-PARK.y)<14.:return PARK_NAME
 if Rect2(37,-67,26,8).has_point(p):return SIDES[0]
 for i in range(1,LANES.size()):
  var lane=LANES[i]
  if Geometry2D.get_closest_point_to_segment(p,lane[0],lane[1]).distance_squared_to(p)>6.25:continue
  if i==1 and (p.x<107. or p.x>137.):continue
  if i!=1 and (absf(p.y-lane[0].y)<2. or absf(p.y-lane[1].y)<2.):continue
  return SIDES[1 if i>3 else i]
 # At a crossing prefer the cross street, just like the doors along it.
 var near=INF
 var label=AREA
 for i in ZS.size():
  var gap=absf(p.y-ZS[i])
  if gap<near:
   near=gap
   label=ROWS[i]
 for i in COLUMNS.size():
  var gap=absf(p.x-XS[i+1])
  if gap<near:
   near=gap
   label=COLUMNS[i]
 return label

func door(id):
 if id==0:return Vector2(9.04,1.33)
 var lot=ENTRIES[id]
 return Vector2(lot[0],lot[1]+lot[2]*4.5)

func entrance(point):
 for id in ENTRIES:
  var gap=point-door(id)
  if absf(gap.x)<2.17 and absf(gap.y)<2.37:return id
 return -1

func contains(p):
 if p.y<BOUNDS.position.y:return p.x>=river.LEFT and p.x<river.RIGHT and p.y>=river.LIMIT
 if p.x< -9.02:return SAND.has_point(p) and (p.x< -10. or CROSSING.has_point(p))
 if p.x<7.:return p.y>=BOUNDS.position.y and p.y<BOUNDS.end.y
 if not BOUNDS.has_point(p):return false
 if p.x>11.67 and p.x<19.:
  for z in ZS:
   if absf(p.y-z)<3.85:return true
  return false
 return true

func setup(s):
 river.ground(s)
 s.floorplate(Vector3(-27.,.15,-49.5),Vector2(34.5,27.),4)
 s.slab(Vector3(-27.,-.43,-49.5),Vector3(34.5,1.15,27.),s.pigment("d3aa73"),2,false)
 for id in ENTRIES:
  var lot=ENTRIES[id]
  addresses[Vector3(lot[0],lot[1],lot[2])]=id
 var index=0
 for z in ZS:
  for side in [-1.,1.]:
   for x in LOTS:
    if absf(x-86.)<10. and absf(z+side*8.5+33.)<13.:continue
    # Keep both active doors on 七福大街. The opposite pair of lots
    # opens onto a pedestrian square and the theatre's south façade.
    if x in [44.,56.] and z==-78. and side>0.:continue
    var address=Vector3(x,z,side)
    var id=addresses.get(address,-1)
    var kind="cottage"+str(posmod(index+int(x)+int(side),6))
    if id>=0:kind=Life.KEY[id]
    var scale_by=1.19 if id>=0 else 1.04+.15*(index%3)
    var spot=Vector2(x,z+side*8.65)
    var yaw=0. if side<0 else PI
    var champion=x in [116.,128.] and absf(spot.y+33.)<13.
    var passage=(x in [44.,56.] and absf(spot.y+33.)<13.) or (x in [80.,92.] and absf(spot.y+3.)<13.)
    if champion and z==-48.:spot.x-=3.
    if champion or passage:scale_by=minf(scale_by,1.19)
    var facade=house(s,kind,spot,yaw,scale_by,id>=0)
    if id<0:urban.dress(s,facade,index)
    plots.append({"address":address,"id":id,"model":kind,"position":spot})
    for dir in [-1.,1.]:
     if champion:continue
     if passage and (dir>0.)==(x in [44.,80.]):continue
     var base=Vector3(x+dir*4.86,.15,z+side*(5.35+.53*((index+int(dir))%3)))
     if base.x<19.:continue
     if dir>0 or id>=0:
      s.model("tree_a",base,index+dir,1.17+.18*(index%3),3)
      s.model("coastal_bush",base,.32,.82,3)
     else:
      s.model("verge",base,yaw,1.,3)
      s.clip_boxes.append(Rect2(base.x-1.,base.z-1.98,2.,3.96))
    index+=1
 var theater=preload("res://scripts/features/coast_playhouse.gd").new().build(s)
 theater.position=Vector3(50.,.15,-71.)
 s.clip_boxes.append(Rect2(41.2,-74.2,17.6,6.4).grow(.33))
 buildings.append([AABB(Vector3(41.2,0,-74.2),Vector3(17.6,11.,6.4)),theater])
 for side in [-1.,1.]:
  var x=50.+side*11.5
  s.model("bench",Vector3(x,.15,-65.),-side*PI*.5)
  s.model("tree_a",Vector3(x,.15,-67.),side,1.5,3)
  s.clip_boxes.append(Rect2(x-.66,-67.5,1.32,3.8))
 # East end of each street, with room for more blocks behind the terminus.
 for z in ZS:
  for offset in [-10.,0.,10.]:
   var end=house(s,"cottage"+str(posmod(int(z/10.+offset/10.),6)),Vector2(149.,z+offset),-PI*.5,1.25)
   urban.dress(s,end,index)
   index+=1
  for x in [32.,68.,104.,140.]:
   for side in [-1.,1.]:
    var at=Vector3(x-3.24*side,.15,z+3.24*side)
    var post=s.model("lamp",at,0.,1.,5)
    post.material_override=s.garden.lantern
    # Keep the wide side of the plate clear of the bunting poles.
    var cross=side>0
    if z==ZS[1] and x in [68.,140.]:cross=not cross
    signs.plate(s,post,ROWS[ZS.find(z)] if cross else COLUMNS[XS.find(x)-1],not cross)
    post.visibility_range_end=[21.,38.,52.][s.quality]
    s.trees.append([post,Vector2(at.x,at.z)])
    s.obstacles.append([Vector2(at.x,at.z),.42*.42])
    if side>0:s.bulb(at+Vector3.UP*2.53,"ffc375",5.,5.)
 for x in [17.,35.5,65.,107.5,137.]:
  var flags=s.model("bunting",Vector3(x,.15,-18.),PI*.5,1.,5)
  flags.visibility_range_end=[25.,42.,63.][s.quality]
  for side in [-1.,1.]:
   var foot=Vector2(x,-18.+side*4.78)
   s.obstacles.append([foot,.38*.38])
 # Inner courtyards and leafy end stops for the north/south streets.
 for z in [-94.,-63.,-33.,-3.,28.]:
  for x in LOTS:
   if z==-33. and x!=23.:continue
   if z==-63. and x in [44.,56.]:continue
   if z==-3. and x in [80.,92.]:continue
   var pos=Vector3(x-1.5,.15,z)
   s.model("tree_a",pos,x,1.82,3)
   s.model("hedge",pos,0.,1.3,3)
   s.clip_boxes.append(Rect2(pos.x-2.22,z-.9,4.44,1.8))
   s.model("tree_a",pos+Vector3(3.,0.,.7),z,1.57,3)
 for z in [-89.,23.]:
  for x in XS.slice(1):
   for j in [-1.,1.]:
    s.model("tree_a",Vector3(x+j*1.64,.15,z),x*z,2.12,3)
 for i in ZS.size():
  var z=ZS[i]
  var pole=s.model("directions",Vector3(12.42,.15,z+2.81),-PI*.5,1.,5)
  pole.visibility_range_end=38.
  s.trees.append([pole,Vector2(12.42,z+2.81)])
  s.obstacles.append([Vector2(12.42,z+2.81),.46*.46])
 var parks=preload("res://assets/coast/parks.scn").instantiate()
 s.add_child(parks)
 for row in parks.get_meta("props"):
  var prop=s.model.callv(row)
  if row[0]=="lamp":
   prop.material_override=s.garden.lantern
   s.trees.append([prop,Vector2(prop.position.x,prop.position.z)])
 for row in parks.get_meta("lights"):s.bulb.callv(row)
 s.obstacles.append_array(parks.get_meta("obstacles"))
 for node in parks.get_children():
  if node.has_meta("occluder"):s.trees.append([node,node.get_meta("occluder")])
  if s.quality<2:
   node.layers=4
   node.visibility_range_end=minf(node.visibility_range_end,34. if s.quality==0 else 52.)
   if node is MultiMeshInstance3D:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if node is MeshInstance3D:
   var mat=node.mesh.surface_get_material(0)
   if mat.has_meta("strength"):s.lightmats.append([mat,mat.get_meta("strength")])
 river.setup(s)
 signs.setup(s,self)
 preload("res://scripts/features/coast_lanes.gd").new().setup(s)

const Life=preload("res://scripts/life.gd")

func house(s,key,p,yaw,scale_by,storefront=false):
 var model=s.model(key,Vector3(p.x,.15,p.y),yaw,scale_by,2,1. if storefront else 2.)
 model.visibility_range_end=[51.,79.,107.][s.quality]
 var ext=Vector2(3.53,2.55)*scale_by
 if absf(sin(yaw))>.5:ext=Vector2(ext.y,ext.x)
 var box=Rect2(p-ext,ext*2.)
 s.clip_boxes.append(box.grow(.33))
 buildings.append([AABB(Vector3(box.position.x,0,box.position.y),Vector3(box.size.x,8.9,box.size.y)),model])

 if storefront:
  # Street and river shops share their flower pots, shade and door light.
  var side=-cos(yaw)
  var trim=s.model("shop_garden",Vector3(p.x,.15,p.y-side*2.47),yaw,1.,5)
  trim.visibility_range_end=[17.,30.,42.][s.quality]
  trim.layers=4
  trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  buildings[-1].append(trim)
  s.bulb(Vector3(p.x,2.46,p.y-side*3.79),"ffb462",5.8,5.6)
  for k in [-1.,1.]:s.obstacles.append([Vector2(p.x+k*3.46,p.y-side*3.37),.78*.78])
 return model

func sight(start,end):
 # Hide only the façade between the lens and Alex. A wall behind the
 # avatar should stay visible even if the camera is very close to it.
 _occlude(buildings,start,end)
 _occlude(river.strings,start,end)

func _occlude(rows,start,end):
 for row in rows:
  var occludes=row[0].grow(.23).intersects_segment(start,end)!=null
  for i in range(1,row.size()):
   if row[i].visible==occludes:row[i].visible=not occludes
