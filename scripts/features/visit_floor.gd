extends "res://scripts/features/market_floor.gd"

# Display dimensions and standing points come from the same generator as the GLB.
# The back strip remains behind the shop counter. Furniture blocks movement even
# when it has no text, but only named objects are selectable.
const LIMITS=Rect2(-8.1,0.,16.2,7.45)
const DOOR=Vector2(0.,6.86)
const SPAWN=Vector2(0.,4.6)
const CLEARANCE=.4
var stops=[]
var heights=[]
var targets=[]
var seen={}

func load_plan(plan):
 boxes.clear()
 anchors.clear()
 stops.clear()
 heights.clear()
 targets.clear()
 seen.clear()
 initialized=false
 for row in plan:
  var b=row.box
  var half=Vector2(b[2],b[3])*.5
  var center=Vector2(b[0],b[1])
  boxes.append(Rect2(center-half,half*2.))
  if not row.has("stand"):continue
  stops.append(row)
  anchors.append(center)
  heights.append(b[4])
  targets.append(Vector2(row.stand[0],row.stand[1]))

func blocked(p:Vector2)->bool:
 if not LIMITS.has_point(p):return true
 for box in boxes:
  if box.grow(CLEARANCE).has_point(p):return true
 return false

func goal(index:int,_from:Vector2,_slot=-1)->Vector2:
 return targets[index]

func nearest(p:Vector2)->int:
 var best=-1
 var gap=1.34
 for i in stops.size():
  var dist=p.distance_to(targets[i])
  if dist<gap:
   gap=dist
   best=i
 return best

func picked(cam,pixel)->int:
 var from=cam.project_ray_origin(pixel)
 var dir=cam.project_ray_normal(pixel)
 var best=INF
 var index=-1
 for i in stops.size():
  var box=boxes[i]
  var area=AABB(Vector3(box.position.x,.08,box.position.y),Vector3(box.size.x,heights[i],box.size.y))
  var hit=area.intersects_ray(from,dir)
  if hit!=null and from.distance_squared_to(hit)<best:
   best=from.distance_squared_to(hit)
   index=i
 return index

# Keep a low viewing angle on open floor. Raise the lens if a nearer display
# would otherwise hide the walker.
func elevation(pos:Vector2,yaw:float)->float:
 var tilt=.56
 var toward=Vector2(sin(yaw),cos(yaw))
 for i in stops.size():
  var diff=pos.clamp(boxes[i].position,boxes[i].end)-pos
  if diff.dot(toward)>.10 and absf(diff.cross(toward))<.68:
   tilt=maxf(tilt,atan2(maxf(0.,heights[i]-.68),diff.length()))
 return minf(tilt,1.14)

func detail_angle(index:int,yaw:float)->float:
 var box=boxes[index]
 var tilt=.43 if heights[index]>1.85 else .57
 var toward=Vector2(sin(yaw),cos(yaw))
 for i in stops.size():
  if i==index:continue
  var other=boxes[i]
  var gap=other.position.y-box.end.y
  if gap<=0 or gap>4.:continue
  var dx=box.get_center().x+toward.x*(other.position.y-box.get_center().y)/toward.y-other.get_center().x
  if absf(dx)>other.size.x*.5+box.size.x*.25:continue
  tilt=maxf(tilt,atan2(heights[i]-heights[index]*.22,gap+.26*box.size.y))
 return minf(tilt,.84)
