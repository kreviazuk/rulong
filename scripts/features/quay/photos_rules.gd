extends RefCounted

# Match the fixed film gate and Camera3D.KEEP_HEIGHT. Only the desk around
# the photograph changes shape on another device.
const FILM = 16.0 / 9.0
const HIDDEN = Vector2(-1, -1)
const STEP = 0.25

# A click on the rail, pan dial or lens ring. Hints use the same movements
# as the actual camera, including the sign convention for a right turn.
static func adjusted(pose: Dictionary, offset: Vector3i) -> Dictionary:
 var eye: Vector3 = pose.eye + Vector3.RIGHT * (offset.x * STEP)
 var direction: Vector3 = pose.target - pose.eye
 direction = direction.rotated(Vector3.UP, deg_to_rad(-offset.y))
 return {"eye": eye, "target": eye + direction, "fov": pose.fov + offset.z}

static func _direction(pose: Dictionary) -> Vector3:
 return pose.eye.direction_to(pose.target)

# XY is the normalized centre; Z is the projected radius in photo heights.
static func _project(pose: Dictionary, mark: Dictionary, walls: Array) -> Vector3:
 var ray: Vector3 = mark.pos - pose.eye
 var forward := _direction(pose)
 var depth := ray.dot(forward)
 if depth < 0.05 or absf(forward.y) >= 1.0 or pose.fov <= 0 or pose.fov >= 180:
  return Vector3(-1, -1, 0)
 var right := forward.cross(Vector3.UP).normalized()
 var up := right.cross(forward)
 var span := 2.0 * depth * tan(deg_to_rad(pose.fov) * 0.5)
 var x := 0.5 + ray.dot(right) / (span * FILM)
 var y := 0.5 - ray.dot(up) / span
 if x < 0 or x > 1 or y < 0 or y > 1:
  return Vector3(-1, -1, 0)
 for wall: AABB in walls:
  if wall.intersects_segment(pose.eye, mark.pos) != null:
   return Vector3(-1, -1, 0)
 return Vector3(x, y, mark.radius / span)

static func evaluate(site: Dictionary, pose: Dictionary, _aspect: float = FILM) -> Dictionary:
 var walls: Array = site.get("occluders", [])
 var points: Array[Vector2] = []
 var goals: Array[Vector2] = []
 var aligned: Array[bool] = []
 var visible := 0
 var matched := 0
 var quality := 0.0
 var angle := rad_to_deg(_direction(site).angle_to(_direction(pose)))
 for mark in site.marks:
  # Occlusion affects the new shot only. Keep the old landmark as a guide
  # even when a foreground object blocks the player's view.
  var old := _project(site, mark, [])
  var now := _project(pose, mark, walls)
  var goal := Vector2(old.x, old.y)
  var point := Vector2(now.x, now.y)
  goals.append(goal)
  points.append(point)
  if now.z <= 0 or old.z <= 0:
   aligned.append(false)
   continue
  visible += 1
  var distance := ((point - goal) * Vector2(FILM, 1)).length()
  var size_error := absf(log(now.z / old.z))
  var good := distance <= 0.035 and size_error <= 0.055 and angle <= 2.1
  aligned.append(good)
  if good:
   matched += 1
  # Continuous feedback even far from the target. Log scale treats a
  # doubled and a halved landmark equally. No camera coordinates in score.
  var error := Vector3(distance / 0.10, size_error / 0.19, angle / 9.0)
  quality += 1.0 / (1.0 + error.length_squared())
 # Require evidence from at least three landmarks. A perfect shot of just
 # one out of three can earn at most 111 points.
 var total := maxi(3, points.size())
 var score := roundi(1000.0 * quality * visible / (total * total))
 return {"score": score, "matched": matched, "visible": visible,
  "points": points, "goals": goals, "aligned": aligned}

static func hint(site: Dictionary, pose: Dictionary, level: int) -> String:
 var result := evaluate(site, pose)
 if result.score == 1000:
  return "Take the shot!"
 if level <= 1:
  for i in site.marks.size():
   var label: String = site.marks[i].name.to_lower()
   if result.points[i] == HIDDEN:
    return "Find the %s in the frame." % label
   if not result.aligned[i]:
    return "Line up the %s." % label
  return "Check the edges of the photo."
 # A turn can compensate for a step. Choose the most helpful *next* click
 # among those that reduce the number of clicks left, avoiding hint loops.
 var shift: float = site.eye.x - pose.eye.x
 var turn := _direction(pose).signed_angle_to(_direction(site), Vector3.UP)
 var zoom: float = site.fov - pose.fov
 var moves := {}
 if absf(shift) > STEP * 0.5:
  moves[Vector3i(signf(shift), 0, 0)] = [
   "Step to line up near and far details.", "Step right" if shift > 0 else "Step left"]
 if absf(rad_to_deg(turn)) > 0.5:
  moves[Vector3i(0, -signf(turn), 0)] = [
   "Turn until the middle lines up.", "Turn left" if turn > 0 else "Turn right"]
 if absf(zoom) > 0.5:
  moves[Vector3i(0, 0, signf(zoom))] = [
   "Match the size of the landmarks.", "Zoom in" if zoom < 0 else "Zoom out"]
 var best := -1
 var tip := "Find a clear view."
 for move in moves:
  var value: int = evaluate(site, adjusted(pose, move)).score
  if value > best:
   best = value
   tip = moves[move][0 if level == 2 else 1]
 return tip
