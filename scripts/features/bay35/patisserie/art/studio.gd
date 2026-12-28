extends RefCounted

const Counter = preload("counter.gd")
const Motion = preload("res://scripts/features/coast_motion.gd")
const Crumb = preload("res://assets/coast/bay35/patisserie/art/crumb.gdshader")
const Grain = preload("res://assets/coast/grain.res")
const CUT = ["cut","result"]
const DISPLAY = ["order","confirm"]
const MASK = 160
const DISTANCE = 7.8

var viewport:SubViewport
var room
var wheel
var body
var piping
var slice
var portion
var cut_cream
var bag
var spatula
var knife
var camera
var sun
var rim
var customer
var quality = 1
var phase = ""
var top = 0.
var angle = 0.
var stopped = false
var _night = false
var _field = Vector2(1000,500)
var _span = 3.
var _mat = []
var _spread:Image
var _texture:ImageTexture
var _sample = []
var _frost = []
var _flowers = []
var _shape = []
var _revision = -1
var _clock = 0.
var _elapsed = 0.
var _landing = 0.
var _last_lift = -1.
var _tool = ""
var _held = false
var _cursor = Vector2.ZERO
var _happy = false

func start(g, level:int):
	clear()
	quality = clampi(level,0,2)
	viewport = SubViewport.new()
	viewport.name = "PatisserieView"
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if quality>0:
		viewport.msaa_3d = Viewport.MSAA_2X
	g.add_child(viewport)
	room = Counter.new()
	viewport.add_child(room)
	room.init(quality)
	camera = room.camera
	_light()
	_materials()
	room.workbench()
	room.shop()
	wheel = room.group(room,"Turntable")
	room.board(wheel)
	body = MeshInstance3D.new()
	body.name = "LayerCake"
	wheel.add_child(body)
	body.material_override = _mat[0]
	piping = room.group(wheel,"HandPiped")
	slice = room.group(wheel,"Slice")
	portion = MeshInstance3D.new()
	portion.name = "CutFace"
	slice.add_child(portion)
	portion.material_override = _mat[0]
	cut_cream = room.group(slice,"SharedPiping")
	bag = room.bag(room)
	spatula = room.tool_knife(room,false)
	knife = room.tool_knife(room,true)
	var skin = ShaderMaterial.new()
	skin.shader = preload("res://assets/coast/actors.gdshader")
	skin.set_shader_parameter("grain",Grain)
	skin.set_shader_parameter("role",7)
	customer = Motion.new()._spawn(room,preload("res://assets/coast/actors/mini_mia.glb"),"Mia",skin)
	_sample = _display_cake()
	resize(_field)

func _light():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	camera.environment = env
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54,-37,0)
	sun.shadow_enabled = quality>0
	sun.shadow_opacity = .45
	sun.shadow_bias = .021
	sun.shadow_normal_bias = .92
	sun.directional_shadow_max_distance = 12.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	room.add_child(sun)
	rim = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-29,139,0)
	room.add_child(rim)
	_lighting(false)
	if quality == 0:
		return
	var screen = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(2,2)
	screen.mesh = quad
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.extra_cull_margin = 25.
	var lens = ShaderMaterial.new()
	lens.shader = preload("res://assets/coast/terrace_lens.gdshader")
	lens.render_priority = 126
	lens.set_shader_parameter("clip_m",Vector2(.1,24.))
	lens.set_shader_parameter("focus_m",DISTANCE)
	lens.set_shader_parameter("high",quality==2)
	lens.set_shader_parameter("handheld",OS.has_feature("mobile"))
	lens.set_shader_parameter("portrait",1.)
	screen.material_override = lens
	camera.add_child(screen)
	screen.position.z = -.3

func _lighting(night):
	_night = night
	var env = camera.environment
	env.background_color = Color("233452" if night else "fff2cb")
	env.ambient_light_color = Color("ced4f9" if night else "fff5f0")
	env.ambient_light_energy = .36 if night else .5
	sun.light_color = Color("ffc394" if night else "fff0d8")
	sun.light_energy = .82 if night else .62
	rim.light_color = Color("ffc977" if night else "ffdccb")
	rim.light_energy = .45 if night else .33

func _materials():
	_spread = Image.create(MASK,MASK,false,Image.FORMAT_R8)
	_texture = ImageTexture.create_from_image(_spread)
	room.mask = _spread
	for clip in [0,-1,1]:
		var mat = ShaderMaterial.new()
		mat.shader = Crumb
		mat.set_shader_parameter("clip",clip)
		mat.set_shader_parameter("spread",_texture)
		mat.set_shader_parameter("grain",Grain)
		_mat.append(mat)

func _display_cake():
	var deco = []
	for i in 24:
		var p = Vector2.RIGHT.rotated(TAU*i/24.)*.817
		deco.append({"tool":"cream" if i%2==0 else "pink","width":.082,"points":[p]})
	for i in 7:
		var p = Vector2.RIGHT.rotated(TAU*i/7.)
		deco.append({"tool":"berry","width":.146,"points":[p*.416]})
		deco.append({"tool":"mint","width":.082,"points":[p.rotated(.4)*.491]})
	deco.append({"tool":"cream","width":.131,"points":[Vector2.ZERO]})
	return deco

# One fixed-size mask, updated only for new dabs. Undo and replacement
# rebuild it from the retained strokes. No texture or node per dab.
func _paint(points, sample):
	var reset = _frost.size()>points.size() or sample
	if _shape.is_empty() or sample!=_shape[1]:
		reset = true
	if not reset:
		for i in _frost.size():
			if points[i]!=_frost[i]:
				reset = true
				break
	if not reset and points.size()==_frost.size():
		return false
	if reset:
		_spread.fill(Color.WHITE if sample else Color.BLACK)
		_frost.clear()
	var r = roundi(MASK*.12)
	for i in range(_frost.size(),points.size()):
		var p = Vector2i((points[i]+Vector2.ONE)*(MASK*.5))
		for dy in range(-r,r+1):
			var y = p.y+dy
			if y<0 or y>=MASK:
				continue
			var extent = roundi(sqrt(float(r*r-dy*dy)))
			var left = maxi(0,p.x-extent)
			var right = mini(MASK,p.x+extent+1)
			_spread.fill_rect(Rect2i(left,y,right-left,1),Color.WHITE)
	_frost = points.duplicate()
	_texture.update(_spread)
	return true

func _cake(state, sample, split):
	var fills = ["berry","honey"] if sample else state.fills
	var strokes = _sample if sample else state.strokes
	var points = []
	var decor = []
	for stroke in strokes:
		if stroke.tool=="ice":
			points.append_array(stroke.points)
		else:
			decor.append(stroke)
	var shape = [fills.duplicate(),sample,split]
	var redo = _paint(points,sample)
	if _shape!=shape:
		if phase=="stack" and not _shape.is_empty() and fills.size()>_shape[0].size():
			_landing = .24
		body.mesh = room.stratify(fills,-1 if split else 0)
		portion.mesh = room.stratify(fills,1) if split else null
		slice.visible = split
		top = Counter.DECK + Counter.SPONGE + fills.size()*(Counter.SPONGE+Counter.FILLING)+Counter.COAT
		_shape = shape
		redo = true
	# Only the active ribbon changes on a drag. Keep every earlier mesh,
	# including across camera moves, so long drawings do not rebuild per frame.
	while piping.get_child_count()>decor.size():
		piping.get_child(-1).free()
	while cut_cream.get_child_count()>(decor.size() if split else 0):
		cut_cream.get_child(-1).free()
	for i in decor.size():
		if not redo and i<_flowers.size() and _flowers[i]==decor[i]:
			continue
		var mesh = room.stroke_mesh(decor[i],top)
		var node = piping.get_child(i) if i<piping.get_child_count() else room.packed(piping,"Stroke"+str(i),mesh)
		node.mesh = mesh
		node.material_override = _mat[1] if split else _mat[0]
		if split:
			var other = cut_cream.get_child(i) if i<cut_cream.get_child_count() else room.packed(cut_cream,"Stroke"+str(i),mesh)
			other.mesh = mesh
			other.material_override = _mat[2]
	_flowers = decor.duplicate(true)

func sync(state:Dictionary):
	if not is_instance_valid(viewport):
		return
	var previous = phase
	phase = state.phase
	if previous!=phase:
		_elapsed = 0.
		_landing = 0.
	if _night!=state.get("night",false):
		_lighting(not _night)
	angle = state.angle
	wheel.rotation.y = angle
	var split = phase in CUT and not state.get("whole",false)
	var sample = phase in DISPLAY
	if _shape.is_empty() or _revision!=state.revision or _shape[1]!=sample or _shape[2]!=split:
		_cake(state,sample,split)
		_revision = state.revision
	_held = state.held
	_cursor = state.cursor
	_tool = state.tool
	_happy = state.score >= 80
	_view()
	tick(0.)

func resize(size:Vector2):
	if not is_instance_valid(viewport) or minf(size.x,size.y)<1.:
		return
	_field = size
	var budget = [465000.,1090000.,1650000.][quality]
	viewport.size = Vector2i((size*sqrt(budget/(size.x*size.y))).round())
	_view()

func _view():
	var editing = phase in ["ice","pipe"]
	var display = phase in DISPLAY or phase=="change"
	var ratio = _field.x/_field.y
	var tilt = deg_to_rad(55. if editing else (20. if display else 24.))
	var target = top*.5+.137
	_span = maxf(2.69+top*.39,4.91/ratio)
	if editing:
		target = top-.13-.29*smoothstep(.56,1.66,top)
		_span = maxf(2.89+.31*top,4.36/ratio)
	elif display:
		target += .193
		_span = maxf(3.21+.27*top,5.2/ratio)
	elif phase in CUT:
		target += .114
		_span = maxf(2.95+.32*top,5.2/ratio)
	var center = Vector3.UP*target
	camera.set_perspective(rad_to_deg(2.*atan(.5*_span/DISTANCE)),.1,24.)
	camera.position = center+Vector3(0,sin(tilt),cos(tilt))*DISTANCE
	camera.look_at(center)

# Perform both conversions against the same analytic lens. They also work
# with the dummy renderer, before its first frame and at reduced resolution.
func project(p:Vector2) -> Vector2:
	var point = Vector3(p.x,top,p.y).rotated(Vector3.UP,angle)
	var v = camera.transform.affine_inverse()*point
	var focal = _field.y*DISTANCE/_span
	return _field*.5+Vector2(v.x,-v.y)*focal/(-v.z)

func local(screen:Vector2) -> Vector2:
	var p = (screen-_field*.5)*(_span/(_field.y*DISTANCE))
	var ray = camera.basis*Vector3(p.x,-p.y,-1.)
	if absf(ray.y)<.00001:
		return Vector2.INF
	var world = camera.position+ray*((top-camera.position.y)/ray.y)
	var point = world.rotated(Vector3.UP,-angle)
	return Vector2(point.x,point.z)

func _gesture():
	customer.body.visible = phase in DISPLAY or phase in CUT or phase=="change"
	if not customer.body.visible:
		return
	var t = _clock
	var narrow = 1.-smoothstep(1.33,2.1,_field.x/_field.y)
	var scale = 1.52-.2*narrow
	customer.body.scale = Vector3.ONE*scale
	customer.body.position = Vector3(-1.41+.29*narrow,top*.47+.47-1.24*scale+.018*sin(t*2.3),-2.3)
	customer.body.rotation.y = PI+.44
	var nod = sin(_elapsed*9.)*(1.-smoothstep(.24,1.71,_elapsed))
	var yes = phase in CUT and _happy
	var rig = customer.rig
	var bone = customer.bone
	var pitch = .16+(.22*nod if yes else 0.)
	var yaw = -.22+(-.23*nod if phase in CUT and not yes else .03*cos(2.*t))
	rig.set_bone_pose_rotation(bone[Motion.HEAD],Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch))
	var wave = 1.-smoothstep(.41,1.71,_elapsed)
	rig.set_bone_pose_rotation(bone[Motion.L_ARM],Quaternion(Vector3.FORWARD,.15+.92*wave)*Quaternion(Vector3.RIGHT,.45))
	rig.set_bone_pose_rotation(bone[Motion.L_ARM+1],Quaternion(Vector3.FORWARD,(1.42+.36*sin(t*11.))*wave)*Quaternion(Vector3.RIGHT,.79))
	rig.set_bone_pose_rotation(bone[Motion.R_ARM],Quaternion(Vector3.RIGHT,.61))
	rig.set_bone_pose_rotation(bone[Motion.R_ARM+1],Quaternion(Vector3.RIGHT,1.1))

func tick(dt):
	if stopped or not is_instance_valid(viewport):
		return
	_clock += dt
	_elapsed += dt
	_gesture()
	_landing = maxf(0.,_landing-dt)
	# Drop only the new sponge. The lower cake remains seated on its plate.
	var lift = .26*pow(_landing/.24,2.)
	if _last_lift!=lift:
		_last_lift = lift
		_mat[0].set_shader_parameter("lift",lift)
		_mat[0].set_shader_parameter("seam",top-Counter.COAT-Counter.SPONGE-.002)
	piping.position.y = lift
	var work = phase in ["ice","pipe"] and _held
	var point = Vector3(_cursor.x,top+.014,_cursor.y).rotated(Vector3.UP,angle)
	spatula.visible = work and phase=="ice"
	bag.visible = work and phase=="pipe" and _tool in ["cream","pink","cocoa"]
	if spatula.visible:
		spatula.position = point
		spatula.rotation.y = -.23+.23*sin(_clock*4.)
	if bag.visible:
		bag.position = point
		bag.rotation.z = -.44+.037*sin(_clock*14.)
		bag.scale = Vector3(1.-.037*sin(_clock*13.),1.,1.)
	knife.visible = slice.visible and phase=="cut" and _elapsed<.64
	if knife.visible:
		knife.rotation.y = lerpf(-atan(.27),PI*.5-atan(.12),smoothstep(.27,.37,_elapsed))
		knife.position = Vector3(0,top+.18-(top-.01)*absf(sin(TAU*_elapsed/.64)),0.)
	var slide = smoothstep(.54,.96,_elapsed) if phase=="cut" else 1.
	slice.position = Vector3(.312,0,.222)*slide
	slice.rotation.y = .154*slide

func pause(value:bool):
	stopped = value
	if is_instance_valid(viewport):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if stopped else SubViewport.UPDATE_ALWAYS

func clear():
	if is_instance_valid(viewport):
		pause(true)
		viewport.queue_free()
	viewport = null
	room = null
	wheel = null
	body = null
	piping = null
	slice = null
	portion = null
	cut_cream = null
	bag = null
	spatula = null
	knife = null
	camera = null
	sun = null
	rim = null
	customer = null
	_texture = null
	_spread = null
	_mat.clear()
	_shape.clear()
	_frost.clear()
	_flowers.clear()
	_revision = -1
	_clock = 0.
	_elapsed = 0.
	phase = ""
	stopped = false
