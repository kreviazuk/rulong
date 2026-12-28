extends RefCounted

const Forms = preload("forms.gd")
const Tower = preload("tower.gd")
const Keeper = preload("keeper.gd")
const Bay = preload("bay.gd")
const Water = preload("res://assets/coast/bay35/beacon/art/water.gdshader")
const DomeMaterial = preload("res://assets/coast/bay35/beacon/art/sky.gdshader")
const Beam = preload("res://assets/coast/bay35/beacon/art/beam.gdshader")
const Glow = preload("res://assets/coast/bay35/beacon/art/glow.gdshader")

var camera: Camera3D
var _world: Node3D
var _tower
var _forms
var _bay
var _keeper
var _ocean: MeshInstance3D
var _sky: MeshInstance3D
var _beam: MeshInstance3D
var _lamp: MeshInstance3D
var _ships := []
var _shift := -1
var _clock := 0.
var _strength := 0.62

func _mesh(parent,mesh,shader,label):
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.name = label
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _glow(parent,at:Vector3,tint:Color,width:float):
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE*width
	var sprite = _mesh(parent,mesh,Glow,"Aura")
	sprite.position = at
	sprite.material_override.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
	return sprite

func mount(view:SubViewport,quality:int):
	release()
	_world = Node3D.new()
	_world.name = "NorthLight"
	view.add_child(_world)
	camera = Camera3D.new()
	_world.add_child(camera)
	camera.near = .058
	camera.far = 400.
	camera.current = true
	_forms = Forms.new()
	_bay = Bay.new()
	_tower = Tower.new()
	_bay.shore(_forms,_world)
	_tower.build(_forms,_world)
	_keeper = Keeper.new()
	_keeper.build(_forms,_world)
	var sky := SphereMesh.new()
	sky.radius = 328.
	sky.height = 656.
	_sky = _mesh(_world,sky,DomeMaterial,"Night")
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(304.,304.)
	ocean.subdivide_width = [92,151,213][quality]
	ocean.subdivide_depth = ocean.subdivide_width
	_ocean = _mesh(_world,ocean,Water,"Bay")
	_ocean.extra_cull_margin = 1.
	var cone := CylinderMesh.new()
	cone.top_radius = .048
	cone.bottom_radius = 1.
	cone.height = 1.
	cone.radial_segments = 32
	cone.rings = 0
	cone.cap_top = false
	cone.cap_bottom = false
	_beam = _mesh(_world,cone,Beam,"Optical cone")
	_lamp = _glow(_world,Tower.LAMP,Color("ffbe59"),8.)

func _fleet(s):
	if s.shift == _shift:
		return
	_shift = s.shift
	for ship in _ships:
		ship.body.free()
	_ships.clear()
	for spec in s.boats:
		var ship = _bay.boat(_forms,_world,spec)
		_ships.append(ship)
		for i in spec.count:
			var x: float = (i-(spec.count-1.)*.5)*1.72
			_glow(ship.marker,Vector3(x,0.,.62),ship.color,4.1)

func _wave(p:Vector2) -> float:
	return .092*sin(.49*p.x+.66*p.y+1.23*_clock) + .058*sin(-.91*p.x+.23*p.y-1.59*_clock) + .032*sin(.41*p.x-1.27*p.y+1.97*_clock)

func _sail(s):
	var speed := Vector2.ZERO
	for i in _ships.size():
		var spec = s.boats[i]
		var ship = _ships[i]
		var p := Vector2.UP.rotated(deg_to_rad(spec.bearing))*float(spec.distance)
		var forward := Vector2.UP.rotated(deg_to_rad(spec.heading))
		var pitch := (_wave(p+forward*2.) - _wave(p-forward*2.))*.25
		var roll := (_wave(p+forward.orthogonal()) - _wave(p-forward.orthogonal()))*.5
		ship.body.position = Vector3(p.x,_wave(p),p.y)
		ship.body.rotation = Vector3(pitch,-deg_to_rad(spec.heading),roll)
		var facing: Vector3 = camera.position-ship.marker.global_position
		ship.marker.global_basis = Basis(Vector3.UP,atan2(facing.x,facing.z))
		var suffix := "_a" if i==0 else "_b"
		_ocean.material_override.set_shader_parameter("hull"+suffix,Vector4(p.x,p.y,-forward.x,-forward.y))
		_ocean.material_override.set_shader_parameter("color"+suffix,Vector3(ship.color.r,ship.color.g,ship.color.b))
		speed[i] = clampf(spec.get("speed",0.)*.3,0.,1.)
	_ocean.material_override.set_shader_parameter("speeds",speed)

func _light(s,steady,dt):
	var bearing := deg_to_rad(s.bearing)
	var axis := Vector2.UP.rotated(bearing)
	var focus := float(s.focus)
	var radius := tan(deg_to_rad(s.tolerance))*focus
	var destination := Vector3(axis.x*focus,0.,axis.y*focus)
	var depth := float(s.depth)
	if s.blocked:
		# All qualities stop at the near face of the rock, even at full throw.
		focus = 32.*cos(bearing)-sqrt(maxf(0.,9.-pow(32.*sin(bearing),2.)))
		destination = Vector3(axis.x*focus,2.9,axis.y*focus)
		radius = 1.61
		depth = 2.2
	var span: Vector3 = Tower.LAMP - destination
	var orientation := Basis(Quaternion(Vector3.UP,span.normalized()))
	_beam.transform = Transform3D(orientation.scaled_local(Vector3(radius,span.length(),radius)),destination+span*.5)
	_strength = .68 if steady else move_toward(_strength,1. if s.pressed else .55,dt*1.64)
	_lamp.material_override.set_shader_parameter("power",_strength+.14)
	_beam.material_override.set_shader_parameter("blocked",float(s.blocked))
	for mat in [_forms.mat,_beam.material_override,_ocean.material_override,_sky.material_override]:
		mat.set_shader_parameter("mist",s.fog)
		if mat != _forms.mat:
			mat.set_shader_parameter("clock",_clock)
		if mat != _sky.material_override:
			mat.set_shader_parameter("intensity",_strength)
		if mat == _ocean.material_override or mat == _forms.mat:
			mat.set_shader_parameter("aim",Vector3(axis.x,axis.y,focus))
			mat.set_shader_parameter("spread",Vector2(radius,depth))
	_tower.lens.rotation.y = -bearing
	_tower.wheel.rotation.z = -bearing*3.
	_tower.dial.rotation.z = .08*(58.-s.focus)
	_tower.handle.rotation.x = -.25 if s.pressed else .32

func _frame(mode:String,t:float,s):
	var ratio: float = camera.get_viewport().size.aspect()
	var target := Vector3.ZERO
	_keeper.move(mode,t,_tower,_clock)
	_tower.inside.visible = mode=="stairs"
	_tower.housing.visible = mode=="sea"
	_tower.deck.visible = mode!="stairs"
	_lamp.visible = mode!="stairs" and mode!="gallery"
	_beam.visible = mode!="stairs"
	_tower.scope.position = Vector3(-1.05,12.87,-5.) if mode=="gallery" else Vector3(-1.78,12.76,-4.31)
	match mode:
		"stairs":
			camera.position = Tower.stair(t+1.22/Tower.ARC,2.35) + Vector3.UP*.37
			target = Tower.stair(t,1.76) + Vector3.UP*.925
			camera.fov = 60.
		"room":
			camera.position = Vector3(1.14,13.35,3.09)
			target = Vector3(.66,12.18,.15)
			camera.fov = maxf(68.,93./ratio)
		"gallery":
			camera.position = Vector3(0.,13.48,-3.76)
			target = Vector3(0.,2.28,-51.)
			camera.fov = maxf(42.,rad_to_deg(2.*atan(.78/ratio)))
			if s.phase in ["return","docked","done"]:
				var boat: Dictionary = s.boats[s.target]
				var p := Vector2.UP.rotated(deg_to_rad(boat.bearing))*float(boat.distance)
				var follow := 1.-smoothstep(24.,47.,-p.y)
				camera.position += Vector3(1.4,0.,-.41)*follow
				target = target.lerp(Vector3(p.x,1.18,p.y),follow)
				camera.fov = lerpf(camera.fov,35.,follow)
		"sea":
			# The eastern crossing watch has a longer, more oblique sight line.
			var reach := 34. if s.shift==1 else 40.
			var setback := maxf(56.,108./ratio) if s.shift==1 else maxf(65.,126./ratio)
			camera.position = Vector3(setback,9.4,-reach)
			target = Vector3(0.,6.,-reach)
			camera.fov = 47.
	camera.look_at(target)
	_sky.position = camera.position

func project(index:int) -> Vector2:
	if not is_instance_valid(camera) or index<0 or index>=_ships.size():
		return Vector2(-1.,-1.)
	var p: Vector3 = _ships[index].body.position + Vector3.UP*2.
	if camera.is_position_behind(p):
		return Vector2(-1.,-1.)
	return camera.unproject_position(p)/Vector2(camera.get_viewport().size)

func sync(s:Dictionary,camera_mode:String,climb:float,steady:bool,dt:float):
	if not is_instance_valid(_world):
		return
	_clock += dt
	_fleet(s)
	_light(s,steady,dt)
	_frame(camera_mode,clampf(climb,0.,1.),s)
	_sail(s)

func release():
	if is_instance_valid(_world):
		_world.free()
	_world = null
	camera = null
	_keeper = null
	_tower = null
	_forms = null
	_bay = null
	_ships.clear()
	_shift = -1
	_clock = 0.
	_strength = .62
