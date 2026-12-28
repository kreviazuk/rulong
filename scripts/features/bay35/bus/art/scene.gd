extends RefCounted

const Streets = preload("streets.gd")
const Coach = preload("coach.gd")
const Stops = preload("stops.gd")
var street
var coach
var stops
var camera: Camera3D
var wide = true
var riders
var chase_yaw := 0.
var last_pos := Vector2.INF

func mount(viewport, route, quality):
 release()
 street = Streets.new()
 viewport.add_child(street)
 street.layout(route,quality)
 coach = Coach.new()
 street.add_child(coach)
 coach.assemble(route.night)
 stops = Stops.new()
 street.add_child(stops)
 stops.install(route)
 riders = preload("passengers.gd").new()
 riders.populate(street,coach,stops)
 camera = Camera3D.new()
 camera.near = .045
 camera.far = 116
 street.add_child(camera)
 camera.current = true
 last_pos = Vector2.INF

func tick(shift,dt,cockpit,menu):
 if not is_instance_valid(street):return
 var size = camera.get_viewport().size
 wide = size.x>size.y*1.68
 coach.animate(shift,dt)
 riders.update(shift,dt,cockpit and not menu)
 var eye: Vector3
 var focus: Vector3
 var pose = coach.transform
 # Dampen short steering corrections separately from the wheel and cabin.
 # A new trip or a recovery must never sweep the camera through houses.
 if dt<=0. or shift.pos.distance_squared_to(last_pos)>12.:
  chase_yaw = shift.yaw
 else:
  chase_yaw = lerp_angle(chase_yaw,shift.yaw,1.-exp(-dt*6.6))
 last_pos = shift.pos
 if menu:
  eye = pose*Vector3(-6.12,2.218,-6.577)
  focus = pose*Vector3(0,1.348,0)
  focus -= eye.direction_to(focus).cross(Vector3.UP)*(2.12 if wide else 1.71)
  camera.fov = 38. if wide else 49.
 elif cockpit:
  var view = coach.shell_body.global_transform
  eye = view*Vector3(-.381,1.721,-1.477)
  focus = view*Vector3(.268,.884,-7.14)
  camera.fov = 56. if wide else 63.
 elif shift.phase in ["open","ready"]:
  eye = pose*Vector3(5.39,1.761,-4.39)
  focus = pose*Vector3(.68,1.034,-1.011)
  camera.fov = 39. if wide else 46.
 else:
  pose.basis = Basis(Vector3.UP,chase_yaw)
  eye = pose*Vector3(-1.386,4.612,9.481)
  focus = pose*Vector3(.505,1.042,-2.31)
  camera.fov = 46. if wide else 53.
 camera.position = eye
 camera.look_at(focus,Vector3.UP)
 street.track(shift,eye,focus)
 stops.track(shift,eye,focus)

func release():
 if is_instance_valid(street):street.queue_free()
 camera = null
 street = null
 coach = null
 stops = null
 riders = null
