extends RefCounted

# X/Z in metres. Each knot has an outgoing handle and its opposite incoming
# handle. Closing with the same knot also matches the tangent at the seam.
const KNOTS={
 "fishing":[[-143,-44,-4,6],[-162,-29,-8,0],[-176,-45,0,-9],
            [-175,-67,2,-7],[-158,-79,9,0],[-140,-60,0,7]],
 "cargo":[[-58,78,13,0],[-29,99,0,12],[-56,122,-14,0],[-89,102,0,-14]],
 "ferry":[[-116,35,-3.75,-3.75],[-130.14,29.14,-5.3,0],[-151,29.14,-11,0],
          [-171,49.14,0,11],[-151,69.14,11,0],[-130.14,69.14,5.3,0],[-116,63.28,3.75,-3.75],[-110.14,49.14,0,-5.3]]
}
const SIZE={"fishing":Vector2(10,4),"cargo":Vector2(26,6.4),"ferry":Vector2(22,6)}
const CRUISE={"fishing":4.1,"cargo":3.6,"ferry":5.2}
# coast_stage.shops and seafront. The largest sloop is 2.3 times the
# 3.75 by 1.63 metre model. Keep a further metre around its mooring.
const MOORINGS=[
 Vector2(-48,-92),Vector2(-28,-11),Vector2(-93,7),Vector2(-84,-78),
 Vector2(-75,14),Vector2(-144,-21),Vector2(-101,-96),Vector2(-43,8),
 Vector2(-23.54,-34.48),Vector2(-18.06,-34.64)
]
const PIER=Vector2(-24,-32)
var curves={}

func _init():
 for kind in KNOTS:
  var curve=Curve2D.new()
  curve.bake_interval=.4
  var knots=KNOTS[kind]
  for i in knots.size()+1:
   var k=knots[i%knots.size()]
   var handle=Vector2(k[2],k[3])
   curve.add_point(Vector2(k[0],k[1]),-handle,handle)
  curves[kind]=curve

func length_of(kind:String)->float:
 return curves[kind].get_baked_length()

func sample(kind:String,distance:float)->Dictionary:
 var curve:Curve2D=curves[kind]
 var length=curve.get_baked_length()
 var d=fposmod(distance,length)
 var pos=curve.sample_baked(d)
 var dir=curve.sample_baked(fposmod(d-.7,length)).direction_to(curve.sample_baked(fposmod(d+.7,length)))
 # Read the bend from a few metres behind to beyond the bow. A heavy
 # vessel starts slowing down before the turn, then gathers way gradually.
 var span:float=SIZE[kind].x*.53
 var inbound=curve.sample_baked(fposmod(d-span,length)).direction_to(pos)
 var outbound=pos.direction_to(curve.sample_baked(fposmod(d+span*1.4,length)))
 var bend=absf(inbound.angle_to(outbound))
 var speed:float=CRUISE[kind]*lerpf(1.,.54,smoothstep(.22,1.05,bend))
 if kind=="fishing":
  # Coast in past the airport, idle by the landing and head back out.
  speed*=lerpf(.16,1.,smoothstep(1.,24.,minf(d,length-d)))
 return {"pos":pos,"dir":dir,"speed":speed}

func _radius(kind:String)->float:
 return SIZE[kind].length()*.5

func advance(kind:String,distance:float,dt:float,others:Array)->float:
 # Integrate long frames in short steps, so a delayed frame can't carry
 # the bow through a boat ahead. Leave the stern clear to move away.
 var d=fposmod(distance,length_of(kind))
 while dt>0.:
  var step=minf(dt,.2)
  var own=sample(kind,d)
  var speed:float=own.speed
  for ship in others:
   var offset:Vector2=ship.pos-own.pos
   if offset.dot(own.dir)<=0.:continue
   var gap=offset.length()-_radius(kind)-_radius(ship.kind)-1.
   if gap>CRUISE[kind]*3.:continue
   speed=minf(speed,own.speed*smoothstep(0.,CRUISE[kind]*3.,gap))
  d=fposmod(d+speed*step,length_of(kind))
  dt-=step
 return d

# Acceptance only. Offset the actual shoreline polygons out to encompass
# both the sloped banks and coast_bay._rocks (3.07 m displacement + 1 m
# rock radius). Include decks, so even the submerged piles are off limits.
func _exclusions()->Array:
 var bay=load("res://scripts/features/coast_bay.gd").new()
 var areas=[]
 for poly in bay.shores+[bay.peninsula,bay.highlands.shore,bay.quay.polygons[0]]:
  areas.append([poly,4.4,"shore"])
 for deck in bay.decks+bay.quay.polygons.slice(1):
  areas.append([deck,1.5,"bridge"])
 # Keep west of the full Coast Avenue slab and north of the southern
 # headlands and suspension bridge. West reefs extend east of the arch.
 # Bounds from coast_stage.avenue and tools/coast_study/*horizon*.py.
 for box in [Rect2(-10,-258,24,426),Rect2(-250,128,134,110),Rect2(-116,150,106,88),
             Rect2(-300,-200,102,328),Rect2(-198,-45,13,30)]:
  var a:Vector2=box.position
  var b:Vector2=box.end
  areas.append([PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),0.,"channel"])
 return areas

func audit()->Array:
 # The movement code interpolates linearly between baked points. Sweep
 # every segment, including the closing segment, against expanded hazards.
 # The half-diagonal encloses all four corners even while turning.
 var issues=[]
 var areas=_exclusions()
 var previous=[]
 for kind in curves:
  var chain:PackedVector2Array=curves[kind].get_baked_points()
  var radius=_radius(kind)+.3
  for area in areas+previous:
   for expanded in Geometry2D.offset_polygon(area[0],radius+area[1]):
    var hits=Geometry2D.intersect_polyline_with_polygon(chain,expanded)
    if not hits.is_empty():issues.append([kind,area[2],hits[0][0]])
  for at in MOORINGS+[PIER]:
   var keep=radius+(35. if at==PIER else 5.8)
   for i in range(1,chain.size()):
    var near=Geometry2D.get_closest_point_to_segment(at,chain[i-1],chain[i])
    if near.distance_to(at)<keep:
     issues.append([kind,at,near])
     break
  # Keep the loops disjoint for any relative departure time or speed.
  previous.append([chain,radius,kind])
 return issues
