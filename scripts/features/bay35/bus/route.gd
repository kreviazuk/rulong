extends RefCounted

# Station services run on a copy of the district. Distances are metres along
# the *lane*, including the two radiused junctions and the original bends.
const Bay = preload("res://scripts/features/coast_bay.gd")
const District = preload("res://scripts/features/coast_district.gd")
const Roads = preload("res://scripts/features/coast_motor_roads.gd")
const LANE = 1.55
const BERTH = 0.62
const RADIUS = 6.0
const DOOR = 1.65

var night: bool
var stops := []
var length: float
var _points := PackedVector2Array()
var _metres := PackedFloat64Array()
var _origin := 0.0

func _init(late := false):
 night = late
 var x: float = District.XS[2 if night else 3]
 var north: float = District.ZS[2]
 var south: float = District.ZS[1]
 var line := PackedVector2Array()
 _straight(line, Vector2(141, north), Vector2(x + RADIUS, north))
 _corner(line, Vector2(x + RADIUS, north + RADIUS), -PI * 0.5, -PI)
 _straight(line, Vector2(x, north + RADIUS), Vector2(x, south - RADIUS))
 _corner(line, Vector2(x - RADIUS, south - RADIUS), 0.0, PI * 0.5)
 _straight(line, Vector2(x - RADIUS, south), Vector2(9, south))
 line.append(Bay.along(Vector2(8.75, south)))
 var distance := 0.0
 for i in range(1, line.size() - 1):
  var forward := (line[i + 1] - line[i - 1]).normalized()
  var center := line[i] + Vector2(-forward.y, forward.x) * LANE
  if i > 1: distance += _points[-1].distance_to(center)
  _points.append(center)
  _metres.append(distance)
 # The square is only a marker on this service, never a new world stop.
 _stop(14, "Station", _door(14))
 _stop(-1, "Square", Bay.along(Vector2(116, north - 4.5)))
 _stop(15, "North Park" if night else "South Park", Vector2(District.PARK.x, (north if night else south) - 4.5))
 _stop(2, "Market", _door(2))
 _stop(4, "Bakery", _door(4))
 _stop(10, "Florist", _door(10))
 length = stops[-1].s

func _straight(line: PackedVector2Array, a: Vector2, b: Vector2):
 var count := ceili(a.distance_to(b) * 4.)
 for i in count: line.append(Bay.along(a.lerp(b, float(i) / count)))

func _corner(line: PackedVector2Array, center: Vector2, a: float, b: float):
 for i in 48:
  line.append(Bay.along(center + Vector2.from_angle(lerpf(a, b, i / 48.)) * RADIUS))

func _door(id: int) -> Vector2:
 var lot: Array = District.ENTRIES[id]
 return Bay.along(Vector2(lot[0], lot[1] + lot[2] * 4.5))

func _stop(id: int, title: String, door: Vector2):
 # Project each actual shop entrance onto the platform edge. The front
 # door lines up with the sign, even where the street runs diagonally.
 var best := INF
 var at := 0.
 for i in range(1, _points.size() - 1):
  var f := (_points[i + 1] - _points[i - 1]).normalized()
  var gap := (_points[i] + Vector2(-f.y, f.x) * (BERTH + 1.18)).distance_squared_to(door)
  if gap < best:
   best = gap
   at = _metres[i] - DOOR
 if stops.is_empty(): _origin = at
 var p := pose(at - _origin)
 var right: Vector2 = Roads.right(p.yaw)
 var center: Vector2 = p.pos + right * BERTH
 stops.append({"id":id, "name":title, "s":at - _origin, "pos":center, "yaw":p.yaw,
  "platform":center + Roads.forward(p.yaw) * DOOR + right * 1.18})

func _sample(at: float) -> Vector2:
 var end := clampi(_metres.bsearch(at), 1, _metres.size() - 1)
 var t := inverse_lerp(_metres[end - 1], _metres[end], at)
 return _points[end - 1].lerp(_points[end], t)

func pose(s: float) -> Dictionary:
 var at := _origin + s
 var direction := _sample(at + 0.8) - _sample(at - 0.8)
 return {"pos":_sample(at), "yaw":atan2(-direction.x, -direction.y)}
