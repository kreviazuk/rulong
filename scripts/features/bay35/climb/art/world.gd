extends RefCounted

const Paint = preload("palette.gd")
const Ridge = preload("crag.gd")
const Player = preload("climber.gd")
const Panorama = preload("panorama.gd")

var ridge := Ridge.new()
var climber := Player.new()
var vista := Panorama.new()
var camera: Camera3D

func build(root: Node3D, cam: Camera3D, quality: int, m: Dictionary):
	camera = cam
	camera.near = .06
	camera.far = 360.
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_light(root, quality, m)
	var p := Paint.new()
	vista.build(root, p, quality, m.night)
	ridge.build(root, p, m.s)
	climber.build(root, p)

func _light(root: Node3D, quality: int, m: Dictionary):
	var scene := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var palette := ProceduralSkyMaterial.new()
	palette.sky_top_color = Color("14214c" if m.night else ("5c85ac" if m.rain else "0562bc"))
	palette.sky_horizon_color = Color("8777ac" if m.night else ("cfdae0" if m.rain else "c4f1f4"))
	palette.sky_curve = .184
	palette.ground_horizon_color = palette.sky_horizon_color
	palette.ground_bottom_color = Color("274a67")
	sky.sky_material = palette
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("95afe8" if m.night else "d1e3ff")
	env.ambient_light_energy = .435 if m.night else .626
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 5.
	env.fog_depth_end = 213.
	env.fog_density = .76
	env.fog_light_color = Color("485287" if m.night else "bbdfed")
	scene.environment = env
	root.add_child(scene)
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.light_energy = .29 if m.night else .58
	key.light_color = Color("b4c9ff" if m.night else "fff1d7")
	key.rotation_degrees = Vector3(-38.,-43.,0.)
	key.shadow_enabled = quality > 0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 9.
	key.shadow_bias = .046
	key.shadow_opacity = .76
	if m.night or m.rain:
		var lamp := OmniLight3D.new()
		root.add_child(lamp)
		lamp.position = Vector3(1.,3.41,2.02)
		lamp.light_color = Color("ffb661")
		lamp.light_energy = 3.5
		lamp.omni_range = 7.

func sync(m: Dictionary, _dt: float):
	climber.pose(m,ridge.summit)
	ridge.sync(m,climber)
	vista.sync(.0 if m.calm else m.clock)
	_frame(m)

func _frame(m: Dictionary):
	var aspect: float = m.size.x / m.size.y
	var still: bool = m.phase in ["lesson","select"]
	var summit: bool = m.phase == "summit"
	var zoom := clampf(1.91-aspect,0.,1.)
	var target := climber.hip + Vector3(0,.188,-.116)
	var eye := target + Vector3(.09,.04,3.86)
	camera.fov = 44. + zoom*2.
	if still:
		camera.fov = 41.
		var angle := -.646
		var pan := Vector3(cos(angle),0,-sin(angle))*aspect*.406
		eye = target + Vector3(3.91*sin(angle),.376,3.91*cos(angle)) + pan
		target += pan
	elif m.side:
		eye = target + Vector3(2.67,.467,2.92)
	elif summit:
		var crest := smoothstep(0.,1.,m.crest)
		var yaw: float = m.yaw + sin(PI*crest)*.728 + (1.-crest)*.024
		var axis := Vector3(sin(yaw),0,cos(yaw))
		var pan := Vector3(axis.z,0,-axis.x)*aspect*.176*crest
		var body := climber.rig.transform * climber.hip
		target = body + Vector3(0,.188,-.116) + pan
		target = target.lerp(ridge.summit+Vector3(0,1.052,0)+pan,crest)
		var rise := .04 + .563*crest + .78*sin(PI*crest)
		eye = target + Vector3(0,rise,0) + axis*(3.86-.09*crest)
		camera.fov = lerpf(camera.fov,48.5,crest)
	camera.position = eye
	camera.look_at(target)
