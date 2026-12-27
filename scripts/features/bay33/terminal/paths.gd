extends RefCounted

# Positions are feet on the XZ plane. A stop is the space in front of
# a fixture. Walking assistance and manual movement use the same geometry.
const STOPS = {
 "desk":Vector2(-5,4), "drop":Vector2(5,4), "security":Vector2(0,.6),
 "gate0":Vector2(-8,-8), "gate1":Vector2(0,-8), "gate2":Vector2(8,-8),
 "door":Vector2(0,-4), "seat0":Vector2(0,2), "seat1":Vector2(0,-.5), "seat2":Vector2(0,-3)
}
const ZONES = {
 "hall":["desk","drop","security","gate0","gate1","gate2"],
 "bridge":["door"], "cabin":["seat0","seat1","seat2"]
}
const BOUNDS = {
 "hall":Rect2(-11.6,-9.6,23.2,19.2), "bridge":Rect2(-1.4,-5,2.8,10),
 "cabin":Rect2(-.48,-5,.96,10)
}
const CELL = .2
var zone = ""
var limits = Rect2()
var blocked = []
var grid = AStarGrid2D.new()

func configure(room,fixtures,cleared):
 zone = room
 blocked.clear()
 limits = BOUNDS[zone]
 for footprint in fixtures:
  blocked.append(footprint.grow(.30))
 if zone=="hall":
  # Only one lane connects the public and airside concourses. Even a
  # long diagonal tap through a queue cannot cross a closed checkpoint.
  if cleared:
   blocked.append(Rect2(-12,-1.65,10.9,1.10))
   blocked.append(Rect2(1.1,-1.65,10.9,1.10))
  else:
   blocked.append(Rect2(-12,-10,24,9.45))
 grid.region = Rect2i(Vector2i((limits.position/CELL).floor()),Vector2i((limits.size/CELL).ceil())+Vector2i.ONE)
 grid.cell_size = Vector2.ONE*CELL
 grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
 grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 grid.fill_solid_region(grid.region,false)
 for box in blocked:
  var a = Vector2i((box.position/CELL).ceil())
  var b = Vector2i((box.end/CELL).floor())
  var area = Rect2i(a,b-a+Vector2i.ONE).intersection(grid.region)
  if area.has_area():grid.fill_solid_region(area,true)

func free_at(point:Vector2):
 if not point.is_finite() or not limits.has_point(point):return false
 for box in blocked:
  if box.has_point(point):return false
 return true

func clear_line(a:Vector2,b:Vector2):
 if not free_at(b):return false
 # The separating axes of a segment and an axis-aligned box are X, Z
 # and the segment normal. Include tangencies when smoothing a path.
 var center = (a+b)*.5
 var delta = (b-a)*.5
 var normal = delta.orthogonal()
 for box in blocked:
  var half = box.size*.5
  var offset = center-box.get_center()
  if absf(offset.x)>half.x+absf(delta.x) or absf(offset.y)>half.y+absf(delta.y):continue
  if absf(normal.dot(offset))<=normal.abs().dot(half):return false
 return true

func slide(a:Vector2,delta:Vector2):
 if clear_line(a,a+delta):return a+delta
 for axis in [Vector2.RIGHT,Vector2.DOWN]:
  var q = a+axis*delta
  if clear_line(a,q):return q
 return a

func _cell(point:Vector2):
 var id = Vector2i((point/CELL).round())
 var best = INF
 var chosen = null
 # The closest grid centre may be inside a chair, behind glass or
 # outside the narrow cabin aisle. Never snap through the divider.
 for dx in range(-2,3):
  for dz in range(-2,3):
   var next = id+Vector2i(dx,dz)
   if not grid.region.has_point(next) or grid.is_point_solid(next):continue
   var at = Vector2(next)*CELL
   var cost = at.distance_squared_to(point)
   if cost<best and clear_line(point,at):
    chosen = next
    best = cost
 return chosen

func route(a:Vector2,b:Vector2):
 if not free_at(a) or not free_at(b):return []
 if clear_line(a,b):return [b]
 var src = _cell(a)
 var dst = _cell(b)
 if src==null or dst==null:return []
 var points = grid.get_point_path(src,dst)
 if points.is_empty():return []
 points.append(b)
 var result = []
 var from = a
 var i = 0
 while i<points.size():
  var j = points.size()-1
  while j>=i and not clear_line(from,points[j]):j-=1
  if j<i:return []
  from = points[j]
  result.append(from)
  i = j+1
 return result

func nearby(point):
 var distance = .99 if zone=="cabin" else 1.37
 var stop = ""
 for id in ZONES[zone]:
  var d = point.distance_to(STOPS[id])
  if d<distance and clear_line(point,STOPS[id]):
   distance = d
   stop = id
 return stop
