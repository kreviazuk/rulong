extends RefCounted

# Metres in the outdoor stage's own coordinate system. Aim at the lantern,
# arch, pier deck, wheel hub and glazed control room, not the map entrances.
const MARKS = {
 "lighthouse": Vector3(-55, 7.85, -9),
 "bridge": Vector3(-84, 5.07, -53),
 "pier": Vector3(-15.875, 1.12, 10),
 "wheel": Vector3(-54, 11.87, 49.5),
 "tower": Vector3(-106, 6.82, -21)
}
const FOV = 29.0
const EYE = Vector3(0, 1.65, 0)
const RING = 0.115

static func basket(flight) -> Vector3:
 return Vector3(flight.pos.x, flight.altitude + 0.15, flight.pos.y)

# Yaw zero looks south. Both positive angles look in the direction of a drag.
static func angles(flight, id: String) -> Vector2:
 var gap: Vector3 = MARKS[id] - basket(flight) - EYE
 return Vector2(atan2(-gap.x, gap.z), atan2(-gap.y, Vector2(gap.x, gap.z).length()))

static func frame(cam: Camera3D, a) -> String:
 var origin := basket(a.flight)
 var board: bool = a.phase == "board"
 var heading: float = 0.55 if board else a.yaw
 var front := Vector3(-sin(heading), 0, cos(heading))
 if a.aiming:
  cam.fov = FOV
  cam.position = origin + EYE
  cam.look_at(cam.position + front * cos(a.pitch) + Vector3.DOWN * sin(a.pitch))
  return _closest(cam)

 # Track the rig from outside the envelope. Translate the whole camera
 # parallel to the image plane so the launch pass can sit on the right.
 var preview: bool = board or a.phase == "review"
 var air := smoothstep(0., 12., a.flight.altitude)
 var elevation: float = 0.165 if board else a.pitch + air * 0.18
 var distance := 20.5 if preview else lerpf(23., 29., air)
 var center := origin + Vector3.UP * (6.0 if preview else lerpf(5.7, 4.4, air))
 cam.fov = 43.0 if preview else 45.0
 if a.close:
  # Inspect the basket and twin burners without affecting steering.
  center = origin + Vector3.UP * 1.67
  elevation = (a.pitch - 0.16) * 0.66
  distance = 6.05
  cam.fov = 44.
 if board:
  var half_width: float = tan(deg_to_rad(cam.fov * 0.5)) * distance * a.field.size.aspect()
  center += front.cross(Vector3.UP) * half_width * 0.37
 cam.position = center + (Vector3.UP * sin(elevation) - front * cos(elevation)) * distance
 cam.look_at(center)
 return ""

# Project through the same lens that the player sees. Behind-camera points
# must never be counted, even if they project onto the reticle.
static func _closest(cam: Camera3D) -> String:
 var size := cam.get_viewport().get_visible_rect().size
 var best := size.y * RING
 var result := ""
 for id in MARKS:
  var point: Vector3 = MARKS[id]
  if cam.is_position_behind(point): continue
  var gap := cam.unproject_position(point).distance_to(size * 0.5)
  if gap <= best:
   result = id
   best = gap
 return result

# Keep three small, session-only prints. No OS camera, gallery or save I/O.
static func print_photo(view: SubViewport) -> ImageTexture:
 if DisplayServer.get_name() == "headless": return null
 var image := view.get_texture().get_image()
 if image == null or image.is_empty(): return null
 var h := roundi(image.get_height() * 0.76)
 var crop := Vector2i(roundi(h * 4.0 / 3.0), h)
 var detail := image.get_region(Rect2i((image.get_size() - crop) / 2, crop))
 detail.resize(400, 300, Image.INTERPOLATE_BILINEAR)
 return ImageTexture.create_from_image(detail)
