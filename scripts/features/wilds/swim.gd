extends RefCounted

# White Beach faces north. Two sand channels through the existing tide rocks
# share a marked bay with the rescue boat. The pavement grid stays dry.
const Stroke=preload("res://scripts/features/wilds/swim_stroke.gd")
const Marks=preload("res://scripts/features/wilds/swim_marks.gd")
const SEA=-.84
const SAND=.15
const SHORE=Vector2(-27.5,-60.5)
const EAST=Vector2(-21.5,-60.5)
const BUOY=Vector2(-27.5,-81.)
const PIER_Z=-101.5
const FORESHORE=1.42
const FLOAT_DEPTH=.915
const PERIMETER=[
 Vector2(-30.28,-59.75),Vector2(-30.28,-66.15),Vector2(-32.2,-67.65),
 Vector2(-41.3,-68.15),Vector2(-43.25,-74.),Vector2(-43.25,-82.),
 Vector2(-40.75,-89.),Vector2(-39.65,-94.),Vector2(-36.,-98.2),
 Vector2(-17.,-98.2),Vector2(-13.4,-94.),Vector2(-13.4,-69.2),
 Vector2(-15.8,-66.2),Vector2(-20.22,-65.7),Vector2(-20.22,-59.75),
 Vector2(-22.55,-59.75),Vector2(-22.55,-66.78),Vector2(-23.45,-67.85),
 Vector2(-25.42,-67.85),Vector2(-26.62,-66.78),Vector2(-26.62,-59.75)]
var patrol:WeakRef
var enabled=false
var allowed=true
var _channel=PackedVector2Array(PERIMETER)
var _lip=PackedVector2Array()
var _stroke=Stroke.new()
var marks=Marks.new()

func setup(stage,solo):
 enabled=solo
 if not enabled:return
 # Intersect the actual tapered north bank at the current east-west
 # coordinate. Use the same shore vertices as the walkable island mesh.
 for vertex in stage.district.bay.shores[0]:
  if vertex.y< -60. and vertex.x>=-36. and vertex.x<=-18.:_lip.append(vertex)
 marks.build(stage,PERIMETER,BUOY,SEA)

func contains(p:Vector2)->bool:
 if not enabled or p.y> -59.75 or p.y< -98.2 or p.x< -43.25 or p.x> -13.4:return false
 return Geometry2D.is_point_in_polygon(p,_channel)

func _offshore(p:Vector2)->float:
 if p.y<=-68.:return 4.
 for i in range(1,_lip.size()):
  var a=_lip[i-1]
  var b=_lip[i]
  if p.x<=a.x and p.x>=b.x:
   return lerpf(a.y,b.y,(p.x-a.x)/(b.x-a.x))-p.y
 # At the wide end of either channel beyond the rocks.
 return 4.

# wet includes the sloping bank so that cycling cannot start on the ramp.
func wet(p:Vector2)->bool:
 return contains(p) and _offshore(p)>-.6

func deep(p:Vector2)->bool:
 return contains(p) and _offshore(p)>=3.05

func height(p:Vector2)->float:
 var d=_offshore(p)
 if d<=0.:return SAND
 if d<.78:return lerpf(SAND,-.18,d/.78)
 if d<FORESHORE:return lerpf(-.18,-.76,(d-.78)/(FORESHORE-.78))
 # Wading, then floating. The head remains above water at rest and in motion.
 return lerpf(-.76,SEA-FLOAT_DEPTH,smoothstep(FORESHORE,3.55,d))

func speed(p:Vector2)->float:
 var d=_offshore(p)
 return lerpf(2.42,1.68,smoothstep(.5,2.9,d))*(1.+.115*sin(_stroke.phase*TAU)*smoothstep(2.9,3.55,d))

func clear_water(p:Vector2,pad=0.)->bool:
 var site=patrol.get_ref() if patrol!=null else null
 return site==null or not site.blocks(p,pad)

func can_enter(stage,p:Vector2)->bool:
 return allowed and stage.travel!="bike" and stage.motor==null and stage.family.family.size()==1 \
  and stage.family.walk_leader==null and contains(p) and clear_water(p)

func before_walk():
 _stroke.restore()

func update(stage,dt:float,p:Vector2,yaw:float,moving:bool):
 if not enabled:return
 var motion=stage.family
 var water=wet(p) and motion.show_pair and motion.family.size()==1 and motion.walk_leader==null and stage.travel!="bike"
 var depth=maxf(0.,SEA-height(p)) if water else 0.
 if depth>0.:
  var weight=smoothstep(.38,FLOAT_DEPTH,depth)
  _stroke.pose(motion.family[0],dt,yaw,moving,weight)
 else:_stroke.effort=0.
 marks.update(stage.seconds,p,yaw,depth,_stroke.phase,_stroke.effort)
