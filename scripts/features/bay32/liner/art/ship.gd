extends RefCounted
# All ship props share one opaque surface per distinct mesh. Only the requested
# room is drawn. Passenger nodes go under ship, outside the room visibility tree.
const BASE = "res://assets/coast/bay32/liner/"
const FINISH = preload(BASE+"finish.gdshader")
const HORIZON = preload(BASE+"horizon.gdshader")
const GRAIN = preload("res://assets/coast/grain.res")
const SHADOWS = preload(BASE+"shadows.res")
const DECK = preload(BASE+"deck.res")
const CABIN = preload(BASE+"cabin.res")
const DINING = preload(BASE+"dining.res")
const BAG = preload(BASE+"luggage.res")
const ISLES = preload(BASE+"isles.res")
const SAIL = preload(BASE+"sail.res")
const GULLS = preload(BASE+"gulls.res")
const PLATES = [preload(BASE+"plate0.res"),preload(BASE+"plate1.res"),preload(BASE+"plate2.res")]
const DRINKS = [preload(BASE+"drink0.res"),preload(BASE+"drink1.res"),preload(BASE+"drink2.res")]

var ship:Node3D
var _world:Node3D
var _sun:DirectionalLight3D
var _env:Environment
var _lamps:Array[OmniLight3D] = []
var _rooms:Dictionary = {}
var _current := ""
var _clock := 0.
var _phase := 0.
var _quality := 1
var _finish:ShaderMaterial
var _water:ShaderMaterial
var _sky:ShaderMaterial
var _bag:MeshInstance3D
var _plate:MeshInstance3D
var _drink:MeshInstance3D
var _boat:MeshInstance3D
var _birds:MeshInstance3D

func build(parent:Node3D,quality:int):
	release()
	_quality = quality
	_world = Node3D.new()
	_world.name = "LinerWorld"
	parent.add_child(_world)
	ship = Node3D.new()
	ship.name = "Promenade"
	_world.add_child(ship)
	_finish = ShaderMaterial.new()
	_finish.shader = FINISH
	_finish.set_shader_parameter("grain",GRAIN)
	_finish.set_shader_parameter("shadows",SHADOWS)
	_finish.set_shader_parameter("detail",quality>0)
	_scenery()
	_lighting()
	for key in ["deck","cabin","dining"]:
		var room := Node3D.new()
		room.name = key.capitalize()
		ship.add_child(room)
		_rooms[key] = room
	_add(_rooms.deck,DECK)
	_add(_rooms.cabin,CABIN)
	_add(_rooms.dining,DINING)
	_bag = _add(_rooms.cabin,BAG)
	_plate = _add(_rooms.dining,PLATES[0])
	_drink = _add(_rooms.dining,DRINKS[0])
	show_floor("deck",0)
	tick(0.,0.,false,false)

func _add(parent:Node3D,mesh:Mesh,mat:ShaderMaterial=null,casts:=true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat if mat!=null else _finish
	if !casts:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _scenery():
	_sky = ShaderMaterial.new()
	_sky.shader = HORIZON
	_sky.set_shader_parameter("detail",_quality>0)
	_water = _sky.duplicate() as ShaderMaterial
	_water.set_shader_parameter("sea",true)
	var dome := SphereMesh.new()
	dome.radius = 172.
	dome.height = 344.
	dome.radial_segments = 36
	dome.rings = 15
	_add(_world,dome,_sky,false)
	var sea := PlaneMesh.new()
	sea.size = Vector2(292.,292.)
	_add(_world,sea,_water,false).position.y = -2.
	_add(_world,ISLES,null,false)
	_boat = _add(_world,SAIL,null,false)
	if _quality>0:
		_birds = _add(_world,GULLS,null,false)

func _lighting():
	var sky := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("83c4d2")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	sky.environment = _env
	_world.add_child(sky)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = _quality>0
	_sun.shadow_opacity = .43
	_sun.shadow_normal_bias = 1.15
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 32.
	_world.add_child(_sun)
	for i in (1 if _quality==0 else 3):
		var light := OmniLight3D.new()
		light.light_color = Color("ffba7a")
		light.omni_range = 6.5
		light.omni_attenuation = .91
		ship.add_child(light)
		_lamps.append(light)

func show_floor(floor_id:String,cabin:int):
	if !_rooms.has(floor_id):return
	_current = floor_id
	for key in _rooms:
		_rooms[key].visible = key==floor_id
	_finish.set_shader_parameter("coral",floor_id=="cabin" and cabin==602)
	_finish.set_shader_parameter("ballroom",floor_id=="dining")
	_finish.set_shader_parameter("suite",floor_id=="cabin")
	var at := [Vector3(0,3.3,4.89),Vector3(-4.7,3.1,.65),Vector3(4.7,3.1,.65)]
	if floor_id=="cabin":
		at = [Vector3(.05,3.,-.65),Vector3(-2.,2.22,-2.),Vector3(4.1,2.2,.42)]
	elif floor_id=="dining":
		at = [Vector3(2.55,2.9,-1.1),Vector3(-2.57,2.74,-1.54),Vector3(0,2.03,3.21)]
	for i in _lamps.size():
		_lamps[i].position = at[i]
		_lamps[i].light_color = Color("ffb6ae") if i==0 and floor_id=="dining" else Color("ffc084")
	_tint(_phase)

func order(food:int,drink:int):
	if is_instance_valid(_plate) and food>=0 and food<PLATES.size():
		_plate.mesh = PLATES[food]
	if is_instance_valid(_drink) and drink>=0 and drink<DRINKS.size():
		_drink.mesh = DRINKS[drink]

func _tint(phase:float):
	var dusk := minf(1.,phase)
	var night := maxf(0.,phase-1.)
	_env.ambient_light_color = Color("f7faff").lerp(Color("ffebdf"),dusk).lerp(Color("a5b3f7"),night)
	_env.ambient_light_energy = .551-.068*dusk-.034*night
	_sun.rotation_degrees = Vector3(-54.+25.*dusk,31.+21.*dusk,0.)
	_sun.light_color = Color("fff1de").lerp(Color("ffc799"),dusk).lerp(Color("c9c6fa"),night)
	_sun.light_energy = .501+.022*dusk-.231*night
	var interior := .122 if _current!="deck" else 0.
	for lamp in _lamps:
		lamp.light_energy = interior+.028+.108*dusk+.762*night
	for material in [_sky,_water,_finish]:
		material.set_shader_parameter("phase",phase)

func tick(dt:float,phase:float,packed:bool,served:bool):
	if !is_instance_valid(ship):return
	_clock += dt
	if !is_equal_approx(_phase,phase):
		_phase = clampf(phase,0.,2.)
		_tint(_phase)
	ship.position.y = .037*sin(_clock*.773)
	ship.rotation = Vector3(.0031*sin(_clock*.691),0.,.0054*sin(_clock*.93))
	_bag.visible = packed
	_plate.visible = served
	_drink.visible = served
	# Keep the sails outside the sight line from the bow scope to the beacon.
	_boat.position = Vector3(4.+sin(_clock*.069+.38)*9.,-2.+.097*sin(_clock*1.41),-31.+.871*sin(_clock*.116))
	_boat.rotation.z = .046*sin(_clock*.815)
	_water.set_shader_parameter("hull",Vector2(_boat.position.x,_boat.position.z))
	if is_instance_valid(_birds):
		_birds.position = Vector3(31.*sin(_clock*.142-.31),3.24+sin(_clock*.921),-24.+5.*cos(_clock*.142))
		_birds.rotation.y = _clock*.142
		_birds.rotation.x = .19*sin(_clock*.891)
	for material in [_sky,_water,_finish]:
		material.set_shader_parameter("clock",_clock)

func release():
	if is_instance_valid(_world):
		_world.queue_free()
	_lamps.clear()
	_rooms.clear()
	_world = null
	ship = null
	_birds = null
	_boat = null
	_bag = null
	_plate = null
	_drink = null
	_env = null
	_sun = null
	_sky = null
	_water = null
	_finish = null
	_current = ""
	_phase = 0.
	_clock = 0.

# Interaction anchors measured on the baked beacon and mast. The sloop's
# transform also accounts for its vertical bob and heel in the current frame.
func landmark() -> Vector3:
	return _world.to_global(Vector3(-15.1,2.836,-42.))

func yacht() -> Vector3:
	return _boat.to_global(Vector3(0.,3.08,0.))
