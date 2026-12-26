extends RefCounted

# One shoreline in X/Z metres for the 3D terrain, foot traffic and paper map.
# Land at the boardwalk, the garden, the lighthouse, then the airfield.
const Highlands=preload("res://scripts/features/coast_highlands.gd")
const Quay=preload("res://scripts/features/coast_quay.gd")
const SPANS=[
 [Vector2(-36,-54),Vector2(-51,-60),"Maple Bridge"],
 [Vector2(-30,-38.6),Vector2(-45,-19),"Tide Pier"],
 [Vector2(-74,-60),Vector2(-94,-46),"Sky Bridge"],
 [Vector2(-65,-11),Vector2(-92,-25),"Sea Breeze Bridge"],
 [Vector2(-63,-74),Highlands.LANDING,"Pine Ridge Bridge"]
]
const NAMES=["White Beach","Flower Island Park","Lighthouse Island","Bay Airport"]
const GOALS=[Vector2(-63,-60),Vector2(-48,-9),Vector2(-96,-34)]
const HALF=2.27
var highlands=Highlands.new()
var quay=Quay.new()
var shores=[]
var inland=[]
var decks=[]
var peninsula:PackedVector2Array

# Roads dip south through the shops, then swing north at the station.
# Keep this in step with the clay strips in ground.gdshader.
static func bend(x):
 return 4.2*smoothstep(24.,44.,x)*(1.-smoothstep(44.,68.,x))-8.*smoothstep(102.,142.,x)

static func along(p):
 return Vector2(p.x,p.y+bend(p.x))

func _init():
 shores=[
  _round([[-9.75,-63],[-17,-62],[-26,-65],[-38,-61],[-40,-53],[-39,-47],[-41,-42],[-36,-37],[-28,-36],[-19,-38],[-9.75,-36],[-9.75,-43],[-9.75,-56]]),
  _round([[-48,-61],[-48,-70],[-55,-74],[-60,-79],[-68,-77],[-77,-73],[-80,-62],[-75,-54],[-73,-49],[-63,-46],[-55,-49],[-51,-53]]),
  _round([[-37,-12],[-40,-22],[-47,-24],[-56,-28],[-64,-24],[-65,-19],[-71,-12],[-69,-4],[-60,3],[-51,5],[-47,1],[-40,0]]),
  _round([[-128,-59],[-126,-68],[-115,-69],[-111,-61],[-94,-58],[-88,-49],[-91,-38],[-88,-25],[-90,-14],[-99,-10],[-111,-11],[-115,1],[-126,0],[-128,-7],[-127,-24],[-130,-36],[-127,-48]])
 ]
 for poly in shores:
  inland.append(Geometry2D.offset_polygon(poly,-.54)[0])
 for bridge in SPANS:
  var a=bridge[0]
  var b=bridge[1]
  var n=(b-a).normalized().orthogonal()*HALF
  decks.append(PackedVector2Array([a+n,b+n,b-n,a-n]))
 peninsula=_round([[13.5,-123],[27,-116],[37,-97],[59,-93],[84,-105],[106,-96],[136,-111],[158,-104],[162,-86],[157,-65],[166,-43],[158,-21],[158,12],[143,22],[112,21],[82,34],[66,29],[40,39],[22,32],[13.5,50],[13.5,3],[13.5,-80]])

func _round(points):
 var outline=PackedVector2Array()
 for p in points:outline.append(Vector2(p[0],p[1]))
 for pass_id in 2:
  var smooth=PackedVector2Array()
  for i in outline.size():
   smooth.append(outline[i-1].lerp(outline[i],.17))
   smooth.append(outline[i-1].lerp(outline[i],.83))
  outline=smooth
 return outline

func contains(p):
 if p.y>=2. and quay.contains(p):return true
 if p.y< -80.:return Geometry2D.is_point_in_polygon(p,decks[-1]) or highlands.contains(p)
 if p.x< -131. or p.y>6.:return false
 for deck in decks:
  if Geometry2D.is_point_in_polygon(p,deck):return true
 for island in inland:
  if Geometry2D.is_point_in_polygon(p,island):return true
 return false

func label(p):
 if p.y>=2. and quay.contains(p):return quay.label(p)
 for i in decks.size():
  if Geometry2D.is_point_in_polygon(p,decks[i]):return SPANS[i][2]
 if p.y< -80. and highlands.contains(p):return highlands.label(p)
 for i in shores.size():
  if Geometry2D.is_point_in_polygon(p,shores[i]):return NAMES[i]
 return "Coast Avenue"

# Rasterise polygon spans once when the first route is requested. A small
# inset keeps the steering tolerance clear of shorelines and parapets.
func open_grid(grid,step):
 # An older map may only cover the first part of the island. Clip each
 # scanline to the caller's region without reopening cells outside it.
 var region=grid.region
 for shape in inland+decks+highlands.paths+quay.paths:
  var poly=Geometry2D.offset_polygon(shape,-.31)[0]
  var bounds=Rect2(poly[0],Vector2.ZERO)
  for p in poly:bounds=bounds.expand(p)
  var first=maxi(ceili(bounds.position.y/step),region.position.y)
  var end=mini(floori(bounds.end.y/step)+1,region.end.y)
  for y in range(first,end):
   var z=y*step
   var cuts=[]
   for k in poly.size():
    var a=poly[k-1]
    var b=poly[k]
    if (a.y>z)!=(b.y>z):cuts.append(lerpf(a.x,b.x,(z-a.y)/(b.y-a.y)))
   cuts.sort()
   for j in range(0,cuts.size(),2):
    var x=maxi(ceili(cuts[j]/step),region.position.x)
    var w=mini(floori(cuts[j+1]/step)+1,region.end.x)-x
    if w>0:grid.fill_solid_region(Rect2i(x,y,w,1),false)

func build(s):
 _land(s,peninsula,3,"Mainland")
 for i in shores.size():
  _land(s,shores[i],[4,5,4,6][i],"Island"+str(i))
 var bridges=preload("res://scripts/features/coast_spans.gd").new()
 for i in SPANS.size():bridges.build(s,SPANS[i][0],SPANS[i][1],i)
 _land(s,quay.polygons[0],2,"LanternQuay")
 quay.build(s)
 highlands.build(s)
 preload("res://scripts/features/coast_island_life.gd").new().build(s)
 preload("res://scripts/features/coast_airport.gd").new().build(s)
 # Shelter the terminal forecourt. Keep both bridge approaches clear.
 for loc in [[-95.,-17.],[-100.,-15.7],[-96.,-52.6],[-100.,-54.2],[-109.,-13.5]]:
  var at=Vector3(loc[0],.15,loc[1])
  s.model("tree_a",at,loc[0],1.28,3)
  s.model("coastal_bush",at,loc[1],1.31,3)
 for sign_x in [-1.,1.]:
  var row=-34.+sign_x*5.53
  s.model("palm_b",Vector3(-92.28,.15,row),sign_x*1.37,.84,3)
  var lamp=s.model("lamp",Vector3(-98.16,.15,-34.+sign_x*7.94),0.,1.,5)
  lamp.material_override=s.garden.lantern
  s.trees.append([lamp,Vector2(lamp.position.x,lamp.position.z)])
  s.bulb(lamp.position+Vector3.UP*2.55,"ffbb79",5.87,5.6)
 _rocks(s)

func _rocks(s):
 # Scatter low tide rocks just beyond the walking boundary, leaving room
 # under the bridge decks. The same seed is used on every quality setting.
 var bank=preload("res://scripts/features/coast_batch.gd").new()
 var stone=SphereMesh.new()
 stone.radial_segments=7
 stone.rings=3
 var rng=RandomNumberGenerator.new()
 rng.seed=207
 for poly in shores+[quay.polygons[0]]:
  for i in range(0,poly.size(),3):
   var mid=poly[i].lerp(poly[i-1],.5)
   if mid.x> -15.:continue
   var n=(poly[i]-poly[i-1]).normalized().orthogonal()
   if Geometry2D.is_point_in_polygon(mid+n*.35,poly):n=-n
   for j in rng.randi_range(2,5):
    var p=mid+n*rng.randf_range(1.24,2.47)+n.orthogonal()*rng.randf_range(-1.81,1.81)
    var scale_by=rng.randf_range(.5,1.4)
    bank._piece(Vector3(p.x,-.807,p.y),Vector3(1.41,.66,1.)*scale_by,["ae9884","83736a","8d847b","aa9f91"][j%4],Basis(Vector3.UP,rng.randf_range(0.,PI)))
 var rocks=MultiMeshInstance3D.new()
 rocks.multimesh=bank._mesh(stone)
 rocks.material_override=s.mat(2)
 rocks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rocks.layers=4
 s.add_child(rocks)

func _land(s,poly,kind,label_text):
 var top=SurfaceTool.new()
 top.begin(Mesh.PRIMITIVE_TRIANGLES)
 top.set_normal(Vector3.UP)
 top.set_tangent(Plane(1,0,0,1))
 for k in Geometry2D.triangulate_polygon(poly):
  var p=poly[k]
  top.add_vertex(Vector3(p.x,.15,p.y))
 var ground=MeshInstance3D.new()
 ground.mesh=top.commit()
 ground.name=label_text
 ground.material_override=s.mat(10+kind)
 ground.layers=2
 ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 s.add_child(ground)
 # Tapered bank with a waterline and a slender band of shallow surf.
 var side=SurfaceTool.new()
 side.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rim=[]
 var sandy=kind==4
 var colors=["e5bb7e","c59356","926b45","a0d9c9","fbf9d8","549e9a"] if sandy else ["92a66b" if kind==5 else "bdafa1","897863","726058","5c948e","9ed3c0","367e81"]
 # The quay's stone cap overhangs a glazed retaining wall. Build the
 # bevel and tidal bands into the bank, sharing its draw and normals.
 if kind==2:colors=["ffdfa3","dc9c5d","82523f","268685","215463","79c6bd","d3f6df","529b9b"]
 var clockwise=Geometry2D.is_polygon_clockwise(poly)
 for i in poly.size():
  var p=poly[i]
  var outward=(poly[(i+1)%poly.size()]-poly[i-1]).normalized().orthogonal()*(-1. if clockwise else 1.)
  var edge=[]
  var slope=(1.38 if sandy else .67)+.13*cos(i*3.7)
  var profile=[[0.,.15],[slope*.56,-.18],[slope,-.76]]
  if kind==2:profile=[[0.,.15],[.13,.115],[.13,-.042],[.055,-.08],[.055,-.57],[slope,-.76]]
  for tick in profile+[[slope+.18,-.781],[slope+.34,-.794],[slope+.85,-.845]]:
   var q=p+outward*tick[0]
   edge.append(Vector3(q.x,tick[1],q.y))
  rim.append(edge)
 for i in rim.size():
  for j in colors.size()-1:
   for k in [[i-1,j],[i,j],[i,j+1],[i-1,j],[i,j+1],[i-1,j+1]]:
    side.set_color(Color(colors[k[1]]).srgb_to_linear())
    side.add_vertex(rim[k[0]][k[1]])
 side.generate_normals()
 var bank=MeshInstance3D.new()
 bank.mesh=side.commit()
 bank.material_override=s.mat(2)
 bank.layers=2
 bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ground.add_child(bank)
