extends RefCounted

# Room 0 uses the same world (x,z) metres as art/coffeeroom.py.
const ENTRY=Vector2(.23,3.2)
const GUESTS=[Vector2(-5.05,1.05),Vector2(5.85,3.06),Vector2(-2.8,5.15)]
const YAW=[.78,-1.0,1.5]
const BOUNDS=Rect2(-8.1,-.57,16.2,8.15)
const TABLES=[
 Vector2(4.022,.778),Vector2(-3.858,2.61),
 Vector2(-4.27,6.13),Vector2(4.27,6.13)
]
const STOOLS=[
 Vector2(3.123,.815),Vector2(4.90,.815),Vector2(-3.852,3.51),Vector2(-6.323,.815)
]
const BOOTH_TABLES=[Vector2(7.222,.778),Vector2(7.222,2.599),Vector2(7.222,4.42)]
const SIDE_STOOLS=[Vector2(6.323,4.457),Vector2(3.33,6.13),Vector2(5.21,6.13)]
# Furniture footprints include space for the player's body. The two runs
# of benches and the two little tables by the entrance are symmetrical.
func blocked(p:Vector2)->bool:
 if not BOUNDS.has_point(p):return true
 var side=Vector2(absf(p.x),p.y)
 if side.x<4.25 and p.y<-.025:return true # till and pastry case
 if side.x>7.31 and p.y<5.68:return true # banquettes
 if side.x>1.09 and side.x<3.29 and p.y>7.10:return true # flower boxes
 if Rect2(6.17,5.70,2.3,1.62).has_point(p):return true # bookshelf
 if p.distance_squared_to(Vector2(-7.42,6.56))<.78*.78:return true
 for guest in GUESTS:
  if p.distance_squared_to(guest)<.70*.70:return true
 for table in TABLES:
  if p.distance_squared_to(table)<.96*.96:return true
 for stool in STOOLS:
  if p.distance_squared_to(stool)<.64*.64:return true
 if side.x<2.66:return false
 for table in BOOTH_TABLES:
  if side.distance_squared_to(table)<.96*.96:return true
 for stool in SIDE_STOOLS:
  if side.distance_squared_to(stool)<.64*.64:return true
 return false

const STEP=.20
const REGION=Rect2i(-40,-2,81,40)
var grid=AStarGrid2D.new()
var walkable:Array[Vector2i]=[]

# Only build the grid on the first tap that needs to pass furniture.
func _build():
 grid.region=REGION
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 for x in range(REGION.position.x,REGION.end.x):
  for z in range(REGION.position.y,REGION.end.y):
   var cell=Vector2i(x,z)
   if blocked(Vector2(cell)*STEP):grid.set_point_solid(cell)
   else:walkable.append(cell)

func _nearest(p:Vector2)->Vector2i:
 var cell=Vector2i((p/STEP).round()).clamp(REGION.position,REGION.end-Vector2i.ONE)
 if not grid.is_point_solid(cell):return cell
 # A tap on a guest, display or table ends on the closest free tile.
 var best=INF
 for candidate in walkable:
  var distance=p.distance_squared_to(Vector2(candidate)*STEP)
  if distance<best:
   cell=candidate
   best=distance
 return cell

func _clear(a:Vector2,b:Vector2)->bool:
 if blocked(b):return false
 var steps=ceili(a.distance_to(b)/.055)
 for i in range(1,steps):
  if blocked(a.lerp(b,float(i)/steps)):return false
 return true

func route(start:Vector2,target:Vector2)->Array:
 target=target.clamp(BOUNDS.position,BOUNDS.end-Vector2(.001,.001))
 if _clear(start,target):return [target]
 if walkable.is_empty():_build()
 var path=grid.get_point_path(_nearest(start),_nearest(target),true)
 if path.is_empty():return []
 if _clear(path[-1],target):path.append(target)
 # Prune grid corners only where the walker has full clearance.
 var result=[]
 var i=0
 while i<path.size():
  var far=path.size()-1
  while far>=i and not _clear(start,path[far]):far-=1
  if far<i:break
  start=path[far]
  result.append(start)
  i=far+1
 return result
