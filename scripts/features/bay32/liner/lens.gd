extends RefCounted

# Keep the camera off the rocking hull. Raycasts and labels both use its
# current transform, so the same spot is clickable while the ship rolls.
const Layout = preload("art/layout.gd")
const FIELD = Vector2(1000,450)
var camera: Camera3D
var hull: Node3D
var ratio: Vector2
var yaw := 0.0
var tilt := 0.0
var _initialized := false

func mount(scene,ship,size):
	camera = Camera3D.new()
	scene.add_child(camera)
	camera.current = true
	camera.set_perspective(45.,.045,320.)
	hull = ship
	ratio = Vector2(size)/FIELD

func pixel(level,p,dy=0.):
	var mark = hull.to_global(Vector3(p.x,Layout.height(level,p)+dy,p.y))
	if camera.is_position_behind(mark): return Vector2.INF
	return camera.unproject_position(mark)/ratio

func floor_point(level,p):
	var eye = hull.to_local(camera.project_ray_origin(p*ratio))
	var ray = hull.global_basis.inverse()*camera.project_ray_normal(p*ratio)
	if ray.y >= -.005: return Vector2.INF
	var floor_y := 0.
	var hit: Vector2
	# The rising stairs are in front of the plane, so walk the ray from
	# the camera rather than snapping through a landing to the deck below.
	if level == "deck":
		for i in range(1,62):
			floor_y = 1.6-i*.04
			var at = eye + ray*((floor_y-eye.y)/ray.y)
			hit = Vector2(at.x,at.z)
			if Layout.free_point(level,hit) and Layout.height(level,hit) >= floor_y:
				return hit
		return Vector2.INF
	var at = eye - ray*(eye.y/ray.y)
	return Vector2(at.x,at.z)

func pan(offset: Vector2,viewing: bool,deck: bool):
	var limit = .82 if deck else .33
	if viewing: limit = .66 if deck else .16
	yaw = clampf(yaw-offset.x*.004,-limit,limit)
	tilt = clampf(tilt-offset.y*.002,-.15,.22)

func aim_scope(offset: Vector2):
	yaw = clampf(yaw+offset.x*.002,-.77,.77)
	tilt = clampf(tilt-offset.y*.002,-.23,.18)

func offset_from_center(at: Vector3) -> Vector2:
	return camera.unproject_position(at)/ratio - FIELD*.5

func reset():
	yaw = 0.0
	tilt = 0.0

func frame(m,dt,snap=false):
	var deck = m.floor_id == "deck"
	var p = m.point
	var target := Vector3(p.x,Layout.height(m.floor_id,p)+1.06,p.y)
	var distance := 6.0 if deck else 5.48
	var pitch := .29+tilt
	var fov := 51.0
	var heading := yaw
	if deck:
		target.x *= .86
		target.z -= .94
		if not m.voyage.boarded: pitch = .21+tilt
	else:
		target.x *= .58 if m.floor_id == "dining" else .78
		target.z -= .51
	match m.mode:
		"ticket":
			target = Vector3(2.1+.45*p.x,1.,7.43+.5*(p.y-8.2))
			heading = .05
			pitch = .205
			distance = 3.85+.75*maxf(p.y-8.2,0.)+.55*absf(p.x)
		"view":
			pitch = clampf(.083+tilt,-.07,.23)
			target = Vector3(-.63,1.65,-6.53) if deck else Vector3(.42,1.64,-2.43)
			distance = 2.52 if deck else 3.34
			fov = 51.
		"meal":
			target = Vector3(-1.39,.99,-.62)
			distance = 4.11
			heading = -.24
			pitch = .23
		"dance":
			target = Vector3(2.51,1.02,-.87)
			distance = 4.86
			heading = 0.
			pitch = .156
			fov = 43.
		"postcard":
			target = Vector3(1.99,1.15,6.13)
			heading = -.13
			pitch = .14
			distance = 4.3
		"walk":
			if m.gesture == "eat" and m.gesture_time > 0.:
				# Briefly show what was served. Walking or dragging takes
				# the camera back immediately.
				target = Vector3(-2.59,1.02,-1.42)
				heading = .69
				pitch = .44
				distance = 3.36
				fov = 42.
	var eye = target+Vector3(sin(heading)*cos(pitch),sin(pitch),cos(heading)*cos(pitch))*distance
	if m.mode == "scope":
		eye = hull.to_global(Vector3(1.135,1.42,-7.82))
		target = eye + Vector3.FORWARD.rotated(Vector3.RIGHT,-tilt).rotated(Vector3.UP,yaw)
		fov = 32.
	if deck and p.y < -1.2 and absf(p.x) < 2.6 and m.mode != "scope":
		# Do not orbit through the solid stair houses beside the bow.
		eye.x = clampf(eye.x,-2.26,2.26)
	if not deck:
		var limit = 4.85 if m.floor_id == "cabin" else 5.86
		eye.x = clampf(eye.x,-limit,limit)
	var t := 1. if not _initialized or snap else 1.-exp(-dt*9.)
	camera.position = camera.position.lerp(eye,t)
	camera.quaternion = camera.quaternion.slerp(Basis.looking_at(target-eye).get_rotation_quaternion(),t)
	camera.fov = lerpf(camera.fov,fov,t)
	_initialized = true
