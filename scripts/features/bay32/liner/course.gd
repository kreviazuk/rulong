extends RefCounted

# All coordinates here are X/Z in the ship's frame. Neither routes nor the
# current floor are ever passed to the street navigator.
const Layout = preload("art/layout.gd")
const Voyage = preload("rules/voyage.gd")
const STEP = .2
const REACH = 1.06
const PARTNER = Vector2(3.65,-1.1)
const LOOKOUT = Vector2(2,-3.8)
const STEWARD = Vector2(1.31,6.81)
var voyage = Voyage.new()
var floor_id := "deck"
var point := Vector2.ZERO
var route: Array[Vector2] = []
var move_axis := Vector2.ZERO
var mode := "walk"
var _grids := {}

func goal() -> String:
	match floor_id:
		"cabin":
			return "exit" if voyage.packed else "bag"
		"dining":
			if voyage.danced: return "exit"
			return "dance" if voyage.served else "meal"
	if not voyage.boarded: return "board"
	if not voyage.packed: return "cabin"
	return "return" if voyage.danced else "dining"

func stops() -> Array:
	match floor_id:
		"deck":
			if not voyage.boarded: return ["board"]
			return ["cabin","view","dining","return"]
		"cabin":
			return ["view","exit"] if voyage.packed else ["bag","view","exit"]
		"dining":
			if voyage.danced: return ["exit"]
			return ["dance","exit"] if voyage.served else ["meal","exit"]
	return []

func nearest() -> String:
	var best := REACH
	var result := ""
	for id in stops():
		var dest: Vector2 = Layout.POINTS[floor_id][id]
		var d := dest.distance_to(point)
		if d < best and absf(Layout.height(floor_id,point)-Layout.height(floor_id,dest)) < .4:
			result = id
			best = d
	return result

func _free(p: Vector2) -> bool:
	if not Layout.free_point(floor_id,p): return false
	if floor_id == "deck":
		if not voyage.boarded: return p.y >= 7.9
		# An early tap at the outer edge of check-in must not strand
		# the player on the sloping part of the bridge.
		if p.y > Layout.POINTS.deck.board.y + REACH: return false
		if p.y > 5.98 and absf(p.x) > 1.49: return false
		if p.distance_squared_to(STEWARD) < .39: return false
		if p.distance_squared_to(Vector2(1.135,-7.23)) < .46: return false
		return p.distance_squared_to(LOOKOUT) >= .44
	if floor_id == "dining":
		if p.y < -3.13 and p.x < 1.18: return false
		if p.x > 3.85 and p.y > .93: return false
		return p.distance_squared_to(PARTNER) >= .46
	return true

func _grid() -> AStarGrid2D:
	var key := floor_id if voyage.boarded else "pier"
	if _grids.has(key): return _grids[key]
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-39,-38,79,100)
	grid.cell_size = Vector2.ONE * STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			if not _free(Vector2(x,y)*STEP): grid.set_point_solid(Vector2i(x,y))
	_grids[key] = grid
	return grid

func _clear_path(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)/.075))
	for i in range(1,steps+1):
		if not _free(a.lerp(b,float(i)/steps)): return false
	return true

# Near a rail or a piece of furniture the closest rounded cell may be
# blocked even though the feet are on the walkable side.
func _snap(grid: AStarGrid2D, p: Vector2) -> Vector2i:
	var center := Vector2i((p/STEP).round())
	var best := Vector2i.MAX
	var dist := INF
	for x in range(-1,2):
		for y in range(-1,2):
			var cell := center+Vector2i(x,y)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
			var v := Vector2(cell)*STEP
			if v.distance_squared_to(p) < dist and _clear_path(p,v):
				dist = v.distance_squared_to(p)
				best = cell
	return best

func walk_to(id: String) -> bool:
	if id not in stops(): return false
	return _aim(Layout.POINTS[floor_id][id])

func _aim(dest: Vector2) -> bool:
	if mode != "walk" or not _free(dest): return false
	stop()
	if _clear_path(point,dest):
		route.push_back(dest)
		return true
	var grid := _grid()
	var a := _snap(grid,point)
	var b := _snap(grid,dest)
	if a == Vector2i.MAX or b == Vector2i.MAX: return false
	var path := grid.get_point_path(a,b)
	if path.is_empty(): return false
	path.append(dest)
	# String-pull the grid route so the character turns at the furniture,
	# instead of making a tiny turn every 20 cm.
	var from := point
	for i in range(1,path.size()):
		if _clear_path(from,path[i]): continue
		route.append(path[i-1])
		from = path[i-1]
	route.append(dest)
	return true

func stop():
	route.clear()
	move_axis = Vector2.ZERO

func _walk(dt: float, yaw: float) -> bool:
	var old := point
	var left := 3.55*dt
	if not move_axis.is_zero_approx():
		route.clear()
		var offset := move_axis.rotated(-yaw).limit_length()*left
		var slices := maxi(1,ceili(offset.length()/.06))
		for step in slices:
			var x := point + Vector2(offset.x/slices,0)
			if _free(x): point = x
			var z := point + Vector2(0,offset.y/slices)
			if _free(z): point = z
	while left > 0.0 and not route.is_empty():
		var dest: Vector2 = route[0]
		var next := point.move_toward(dest,left)
		if not _free(next):
			stop()
			break
		left -= next.distance_to(point)
		point = next
		if point.is_equal_approx(dest): route.pop_front()
		else: break
	return not old.is_equal_approx(point)
