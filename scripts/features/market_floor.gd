extends RefCounted

# X/Z in metres. Keep the footprints aligned with art/market_hall.py.
const ENTRY=Vector2(0,11.3)
const TILL=12
const SERVICE=13
const BOUNDS=Rect2(-17.15,-12.95,34.3,25.9)
const STEP=.25
const REGION=Rect2i(-68,-51,137,103)
var grid=AStarGrid2D.new()
var boxes:Array[Rect2]=[]
var anchors:Array[Vector2]=[]
var initialized=false

func _init():
 for i in 12:
  anchors.append(Vector2(-13.2+8.8*(i%4),4.-6.*(i/4)))
 anchors.append(Vector2(7.8,9.9))
 anchors.append(Vector2(-7.8,9.9))
 for i in anchors.size():
  var half=Vector2(3.1,.85) if i<12 else Vector2(2.8,.75)
  boxes.append(Rect2(anchors[i]-half,half*2.))
 for side in [-1.,1.]:
  boxes.append(Rect2(Vector2(side*14.6,10.9)-Vector2(2,1.5),Vector2(4,3)))

func blocked(p:Vector2)->bool:
 if not BOUNDS.has_point(p):return true
 for box in boxes:
  if box.grow(.51).has_point(p):return true
 # Space behind the counters belongs to staff.
 return p.y>10. and absf(absf(p.x)-7.8)<1.05 and p.y<12.1

func nearest(p:Vector2)->int:
 var best=-1
 var distance=1.85
 for i in anchors.size():
  var gap=p.distance_to(p.clamp(boxes[i].position,boxes[i].end))
  if gap<distance:
   best=i
   distance=gap
 return best

func goal(index:int,p:Vector2,slot=-1)->Vector2:
 var a=anchors[index]
 if index>=12:return a+Vector2(0,-2.05)
 var x=clampf(p.x-a.x,-2.24,2.24) if slot<0 else (int(slot)%4-1.5)*1.5
 return a+Vector2(x,-2.05 if p.y<a.y else 2.05)

func picked(cam,pixel)->int:
 var eye=cam.project_ray_origin(pixel)
 var dir=cam.project_ray_normal(pixel)
 var index=-1
 var depth=INF
 for i in anchors.size():
  var box=boxes[i]
  var area=AABB(Vector3(box.position.x,.05,box.position.y),Vector3(box.size.x,1.97 if i<12 else 1.37,box.size.y))
  var hit=area.intersects_ray(eye,dir)
  if hit!=null and eye.distance_squared_to(hit)<depth:
   index=i
   depth=eye.distance_squared_to(hit)
 return index

func _build():
 grid.region=REGION
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 for x in range(REGION.position.x,REGION.end.x):
  for y in range(REGION.position.y,REGION.end.y):
   var cell=Vector2i(x,y)
   if blocked(Vector2(cell)*STEP):grid.set_point_solid(cell)
 initialized=true

func _nearest(p:Vector2):
 var cell=Vector2i((p/STEP).round()).clamp(REGION.position,REGION.end-Vector2i.ONE)
 if not grid.is_point_solid(cell):return cell
 for ring in range(1,14):
  for i in range(-ring,ring+1):
   for d in [Vector2i(i,ring),Vector2i(i,-ring),Vector2i(ring,i),Vector2i(-ring,i)]:
    var next=cell+d
    if grid.is_in_boundsv(next) and not grid.is_point_solid(next):return next
 return null

func _clear(a:Vector2,b:Vector2)->bool:
 if blocked(b):return false
 var n=ceili(a.distance_to(b)/.08)
 for j in range(1,n):
  if blocked(a.lerp(b,float(j)/n)):return false
 return true

func route(start:Vector2,dest:Vector2)->PackedVector2Array:
 var result=PackedVector2Array()
 if _clear(start,dest):
  result.append(dest)
  return result
 if not initialized:_build()
 var from=_nearest(start)
 var to=_nearest(dest)
 if from==null or to==null:return result
 var path=grid.get_point_path(from,to)
 if path.is_empty():return result
 if _clear(path[-1],dest):path.append(dest)
 # Drop intermediate cells only if the player's body can clear every corner.
 var i=0
 while i<path.size():
  var j=i
  while j+1<path.size() and _clear(start,path[j+1]):j+=1
  start=path[j]
  result.append(start)
  i=j+1
 return result
