extends RefCounted

# Geometry and pathfinding live in world metres. The screen and the player's
# route use the same approach points, even in the high camera view.
const ISLAND=3
const GRID=.25
const DOCK=Vector2(0,8.75)
var area=0
var marks=[]
var blocks=[]
var limits=Rect2()
var point=Vector2.ZERO
var trail=PackedVector2Array()
var stick=Vector2.ZERO
var goal=-1
var grid=AStarGrid2D.new()

func layout(kind,lots=[]):
 area=kind
 marks.clear()
 blocks.clear()
 stop()
 limits=Rect2(-11.25,-8.25,22.5,17.5) if kind==ISLAND else Rect2(-9.5,-6.5,19,13.5)
 if kind==ISLAND:
  for i in 12:
   var p=Vector2((i%4-1.5)*5.5,(i/4-1)*5.75)
   marks.append(p)
   if lots[i]:blocks.append(Rect2(p-Vector2(1.83,1.48),Vector2(3.66,2.96)))
  point=DOCK
 else:
  for i in 6:
   var p=Vector2((i%3-1)*6.5,-3.75 if i<3 else 3.)
   marks.append(p)
   if kind!=2 or i>=3:blocks.append(Rect2(p-Vector2(2.08,1.53),Vector2(4.16,3.06)))
  point=Vector2(0,.75)
 grid.region=Rect2i(-45,-33,91,71)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.cell_size=Vector2(GRID,GRID)
 grid.update()
 grid.fill_solid_region(grid.region,false)
 for x in range(-45,46):
  for y in range(-33,38):
   var key=Vector2i(x,y)
   if not free_point(Vector2(key)*GRID):grid.set_point_solid(key)

func free_point(p):
 if not limits.has_point(p):return false
 for box in blocks:
  if box.has_point(p):return false
 return true

func approach(i):
 if i==12:return DOCK
 return marks[i]+Vector2(0,2.)

func near(p):return point.distance_to(p)<1.12

func nearest():
 var idx=-1
 var distance=1.12
 for i in marks.size()+int(area==ISLAND):
  var d=point.distance_to(approach(i))
  if d<distance:
   distance=d
   idx=i
 return idx

func stop():
 trail.clear()
 goal=-1
 stick=Vector2.ZERO

func aim(p,index=-1):
 stop()
 var start=Vector2i((point/GRID).round())
 var end=Vector2i((p/GRID).round())
 if not grid.is_in_boundsv(end) or grid.is_point_solid(end):return false
 if grid.is_point_solid(start):
  var found=false
  for v in [Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]:
   if grid.is_in_boundsv(start+v) and not grid.is_point_solid(start+v):
    start+=v
    found=true
    break
  if not found:return false
 trail=grid.get_point_path(start,end)
 if trail.is_empty():return false
 goal=index
 return true

func walk(dt):
 var distance=dt*(6.4 if area==2 else 5.)
 var previous=point
 if stick:
  var move=stick*distance
  var x=point+Vector2(move.x,0)
  if free_point(x):point=x
  var y=point+Vector2(0,move.y)
  if free_point(y):point=y
 else:
  while distance>0 and not trail.is_empty():
   var target=trail[0]
   var length=point.distance_to(target)
   point=point.move_toward(target,distance)
   if length<=distance:trail.remove_at(0)
   distance-=length
 return previous!=point
