extends RefCounted

const FIELD := Vector2(1000, 450)
const FRAME := Rect2(282, 83, 436, 284)
# Full body dimensions including the fins or trailing ribbons, in model space.
const SIZE := [
	Vector3(2, 1.1, .76), Vector3(2, 1.1, .74), Vector3(1.58, 1.7, .62),
	Vector3(2, 1.1, 1.25), Vector3(2, 1.15, 1.1), Vector3(1.44, 1.7, 1.44)
]
const SPEED := [.162, .185, .143, .126, .177, .112]
const SPAN := [5.4, 5.55, 4.95]
const PHASE := [-.186, 2.505, -.875, 2.67, -.29, -.31]
const LAYER := [0., .86, -.86]

var fish: Array = []
var rocks: Array = []
var elapsed := 0.0
var _credited := {}

func reset():
	_credited.clear()
	set_tank(0)

func set_tank(tank: int):
	if tank not in [0, 1]:
		return
	elapsed = 0.
	var side := 1. if tank == 0 else -1.
	rocks = [
		{"pos": Vector3(-2.25 * side, -2.32, 1.95), "size": Vector3(1.65, 2.35, 1.12)},
		{"pos": Vector3(3.15 * side, -2.12, 1.95), "size": Vector3(1.9, 2.7, 1.12)}
	]
	fish = []
	for lane in 3:
		fish.append({"id": 3 * tank + lane, "pos": Vector3.ZERO, "yaw": 0., "scale": 1.})
	_swim()

func tick(dt: float):
	if dt > 0.:
		elapsed += dt
		_swim()

# Independent loops with a gradual turn at either end. Derive the pose from
# time so a long frame cannot skip a turn or change the next crossing.
func _swim():
	for actor in fish:
		var lane: int = actor.id % 3
		var phase: float = elapsed * SPEED[actor.id] + PHASE[actor.id]
		var lift: float = LAYER[lane] * 1.13 + .32 * sin(.55 * elapsed + .32 * lane)
		actor.pos = Vector3(SPAN[lane] * sin(phase), lift, LAYER[lane] + .29 * cos(phase))
		actor.yaw = atan2(.21 * sin(phase), cos(phase))
	# Resolve the neighbors again when all three meet at the same x.
	for pass_index in 3:
		for i in fish.size():
			for j in range(i + 1, fish.size()):
				_avoid(fish[i], fish[j])
		for actor in fish:
			actor.pos.y = clampf(actor.pos.y, -1.44, 1.44)
			actor.pos.z = clampf(actor.pos.z, -1.25, 1.25)

# Swimmers steer up/down and into the depth of the tank during a pass.
func _avoid(a: Dictionary, b: Dictionary):
	var clearance: Vector3 = (SIZE[a.id] + SIZE[b.id]) * .5 + Vector3(.42, .25, .22)
	var gap: Vector3 = (b.pos - a.pos) / clearance
	if gap.length_squared() >= 1.:
		return
	var side := Vector3(0., gap.y, gap.z)
	var offset := .5 * (sqrt(1. - gap.x * gap.x) - side.length()) * side.normalized() * clearance
	a.pos -= offset
	b.pos += offset

func shoot(camera: Camera3D, target: int) -> Dictionary:
	var result := evaluate(camera, target)
	if result.ok:
		_credited[target] = true
	return result

func _miss(reason: String, message: String, box := Rect2()) -> Dictionary:
	return {"ok": false, "points": 0, "reason": reason, "message": message, "box": box}

# Map the actual lens to desk coordinates, independent of render resolution.
func _project(camera: Camera3D, pos: Vector3, size: Vector3, yaw: float) -> Rect2:
	var lens := camera.get_camera_transform()
	var depth := (lens.origin - pos).dot(lens.basis.z)
	if depth <= camera.near or depth >= camera.far:
		return Rect2()
	var axes := Basis(Vector3.UP, -yaw) * lens.basis
	var width := (axes.x * size).length()
	var height := (axes.y * size).length()
	var scale := FIELD / Vector2(camera.get_viewport().size)
	var center := camera.unproject_position(pos) * scale
	var corner := camera.unproject_position(pos + .5 * (lens.basis.x * width + lens.basis.y * height))
	var radius := (corner * scale - center).abs()
	return Rect2(center - radius, radius * 2.)

func _body(camera: Camera3D, actor: Dictionary) -> Rect2:
	return _project(camera, actor.pos, SIZE[actor.id] * actor.scale, actor.yaw)

# A foreground object can hide the subject even when its own center is
# outside the shot. Test the center, then a ring of points on the body.
func _hidden(box: Rect2, masks: Array) -> float:
	if masks.is_empty():
		return 0.
	var covered := 0
	for i in 13:
		var p := box.get_center()
		if i > 0:
			p += Vector2.from_angle(i * TAU / 12.) * .34 * box.size
		for mask: Rect2 in masks:
			if ((p - mask.get_center()) / mask.size).length_squared() <= .25:
				if i == 0:
					return 1.
				covered += 1
				break
	return covered / 13.

func evaluate(camera: Camera3D, target: int) -> Dictionary:
	if _credited.has(target):
		return _miss("duplicate", "Photo already taken.")
	var subject := {}
	for actor in fish:
		if actor.id == target:
			subject = actor
			break
	if subject.is_empty():
		return _miss("tank", "Try the other tank.")
	var box := _body(camera, subject)
	if not box.has_area() or not FRAME.has_point(box.get_center()):
		return _miss("outside", "Center the matching animal.", box)
	var fill := maxf(box.size.x / FRAME.size.x, box.size.y / FRAME.size.y)
	if fill > 1.:
		return _miss("large", "Zoom out a little.", box)
	if not FRAME.encloses(box):
		return _miss("cropped", "Keep the whole animal in.", box)
	if fill < .26:
		return _miss("small", "Zoom in a little.", box)

	var lens := camera.get_camera_transform()
	var depth: float = (lens.origin - subject.pos).dot(lens.basis.z)
	var offset := box.get_center().distance_to(FRAME.get_center())
	var masks := []
	var company := 0.
	var other_centered := false
	for actor in fish:
		if actor.id == target:
			continue
		var other := _body(camera, actor)
		var in_front: bool = (lens.origin - actor.pos).dot(lens.basis.z) < depth
		if other.intersects(box) and in_front:
			masks.append(other)
		if other.has_area() and FRAME.has_point(other.get_center()):
			if not in_front and ((other.get_center() - box.get_center()) / box.size).length_squared() <= .25:
				continue
			company += .5
			if other.get_center().distance_to(FRAME.get_center()) + 8. < offset:
				other_centered = true
	for rock in rocks:
		if (lens.origin - rock.pos).dot(lens.basis.z) < depth:
			var mask := _project(camera, rock.pos, rock.size, 0.)
			if mask.intersects(box):
				masks.append(mask)
	var hidden := _hidden(box, masks)
	if hidden > .25:
		return _miss("blocked", "Wait for a clear view.", box)
	if other_centered:
		return _miss("other", "Center the matching animal.", box)

	# Favor a clear side view with breathing room around the subject.
	var range_m := lens.origin.distance_to(subject.pos)
	var profile := 1. if target == 5 else absf(cos(subject.yaw))
	# Keep the review tip tied to the largest deduction on this exact shot.
	var zoom_tip := "Try a closer zoom" if fill < .665 else "Leave room around it"
	var range_tip := "Wait for it to come near" if range_m > 9. else "Wait for it to move back"
	var deductions := {
		"Center your subject": 28. * smoothstep(5., 145., offset),
		zoom_tip: 25. * smoothstep(.05, .36, absf(fill - .665)),
		range_tip: 9. * smoothstep(.68, 1.8, absf(range_m - 9.)),
		"Wait for a side view": 12. * (1. - profile),
		"Watch the foreground": 18. * hidden,
		"Try a solo shot": 10. * company
	}
	var points := 100.
	var tip := ""
	var largest := 0.
	for hint in deductions:
		points -= deductions[hint]
		if deductions[hint] > largest:
			largest = deductions[hint]
			tip = hint
	var score := clampi(roundi(points), 1, 100)
	return {"ok": true, "points": score, "reason": "hit", "box": box,
		"message": "Great framing!" if points > 88. else "Photo captured!",
		"tip": "Perfect framing!" if score == 100 else tip}
