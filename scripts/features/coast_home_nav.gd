extends RefCounted

# Horizontal positions are (world x, world z) in metres. The same clearance
# applies to thumbstick steering, tap destinations and the child's pursuit.
const EDGE=Rect2(-5.75,-3.55,11.5,7.3)
const BLOCKS=[
 Rect2(-6.,-3.8,3.5,.86),Rect2(-5.6,-.2,2.45,1.11),
 Rect2(-1.4,-3.3,2.8,1.15),Rect2(-2.12,-2.76,.5,.52),Rect2(1.65,-2.81,.51,.54),
 Rect2(-.56,-1.43,1.12,1.12),Rect2(1.27,.595,.78,.57),
 Rect2(3.8,-3.68,1.76,2.43),Rect2(3.02,-3.6,.68,.60),
 Rect2(4.35,.1,1.65,1.16),Rect2(2.29,-3.8,.2,2.66)
]
const STEP=.125
const REGION=Rect2i(-46,-28,93,58)
var grid=AStarGrid2D.new()
var expanded=[]

func _init():
 for box in BLOCKS:expanded.append(box.grow(.205))
 grid.region=REGION
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for x in range(REGION.position.x,REGION.end.x):
  for y in range(REGION.position.y,REGION.end.y):
   if not allowed(Vector2(x,y)*STEP):grid.set_point_solid(Vector2i(x,y))

func allowed(p:Vector2):
 if not EDGE.has_point(p):return false
 for box in expanded:
  if box.has_point(p):return false
 return true

func slide(p:Vector2,delta:Vector2):
 var n=maxi(1,ceili(delta.length()/.05))
 var d=delta/n
 for i in n:
  if allowed(p+Vector2(d.x,0.)):p.x+=d.x
  if allowed(p+Vector2(0.,d.y)):p.y+=d.y
 return p

func clear_line(a:Vector2,b:Vector2):
 if not allowed(b):return false
 var n=ceili(a.distance_to(b)/.05)
 for i in range(1,n):
  if not allowed(a.lerp(b,float(i)/n)):return false
 return true

func _node(p:Vector2):
 var mid=Vector2i((p/STEP).round()).clamp(REGION.position,REGION.end-Vector2i.ONE)
 for radius in range(18):
  var near=null
  var best=INF
  for x in range(-radius,radius+1):
   for y in range(-radius,radius+1):
    if maxi(absi(x),absi(y))!=radius:continue
    var q=mid+Vector2i(x,y)
    if not REGION.has_point(q) or grid.is_point_solid(q):continue
    var dist=p.distance_squared_to(Vector2(q)*STEP)
    if dist<best:
     best=dist
     near=q
  if near!=null:return near
 return null

func route(a:Vector2,b:Vector2):
 var result=PackedVector2Array()
 if clear_line(a,b):return PackedVector2Array([b])
 var first=_node(a)
 var last=_node(b)
 if first==null or last==null:return result
 var path=grid.get_point_path(first,last)
 if path.is_empty():return result
 if allowed(b) and clear_line(path[-1],b):path.append(b)
 var i=0
 while i<path.size():
  var far=path.size()-1
  while far>=i and not clear_line(a,path[far]):far-=1
  if far<i:return PackedVector2Array()
  a=path[far]
  result.append(a)
  i=far+1
 return result
