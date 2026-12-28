extends RefCounted

const Room = preload("set.gd")
const Cast = preload("cast.gd")
const DOF = preload("res://assets/coast/terrace_lens.gdshader")

var viewport:SubViewport
var screen:TextureRect
var cast
var room
var lens:Camera3D
var focus:ShaderMaterial
var key:DirectionalLight3D
var edge:DirectionalLight3D
var stage := -1
var speaker := 0
var cue := -1
var mode := "browse"
var emotion := "smile"
var clock := 0.
var elapsed := 0.
var duration := 0.
var stopped := false
var level := 1
var framing := Vector3.ZERO
var view_height := 2.
var azimuth := 0.

func mount(parent:Control,g):
	release()
	level = clampi(g.venues.coast.quality,0,2)
	screen = TextureRect.new()
	screen.name = "StudioMonitor"
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport = SubViewport.new()
	viewport.name = "DubbingCamera"
	viewport.own_world_3d = true
	viewport.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	screen.add_child(viewport)
	screen.texture = viewport.get_texture()
	screen.resized.connect(_resize)
	room = Room.new()
	viewport.add_child(room)
	room.setup()
	lens = room.camera
	lens.current = true
	_light()
	_resize()
	cast = Cast.new()
	cast.mount(room)
	clock = 0.
	freeze(false)

func _resize():
	if not is_instance_valid(screen) or not is_instance_valid(viewport): return
	var area := screen.size
	if area.x<1. or area.y<1.: area = Vector2(1000,500)
	var factor := sqrt([468000.,1080000.,1630000.][level]/(area.x*area.y))
	viewport.size = Vector2i((area*factor).round())

func _light():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9284b3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffefe4")
	env.ambient_light_energy = .51
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	lens.environment = env
	key = DirectionalLight3D.new()
	room.add_child(key)
	key.rotation_degrees = Vector3(-39,-37,0)
	key.light_energy = .73
	key.shadow_enabled = level>0
	key.shadow_opacity = .51
	key.shadow_bias = .029
	key.shadow_normal_bias = 1.09
	key.directional_shadow_max_distance = 9.
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	edge = DirectionalLight3D.new()
	room.add_child(edge)
	edge.rotation_degrees = Vector3(-23.,142.,0.)
	edge.light_energy = .41
	if level==0: return
	focus = ShaderMaterial.new()
	focus.shader = DOF
	focus.render_priority = 126
	focus.set_shader_parameter("clip_m",Vector2(.055,32.))
	focus.set_shader_parameter("high",level==2)
	focus.set_shader_parameter("handheld",OS.has_feature("mobile"))
	var glass := MeshInstance3D.new()
	glass.mesh = QuadMesh.new()
	glass.mesh.size = Vector2(2.,2.)
	glass.extra_cull_margin = 35.
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.material_override = focus
	lens.add_child(glass)
	glass.position.z = -.25

func update_shot(film:int,actor:int,mood:String,text:String,state:String,length_s:float,line:int=-1):
	if not is_instance_valid(viewport): return
	speaker = actor
	emotion = mood
	mode = state
	duration = length_s
	cue = line
	elapsed = 0.
	if stage != film:
		stage = film
		room.change(stage,level)
		key.light_color = Color(["ffebcc","fff4e4","ffdab3"][stage])
		edge.light_color = Color(["ffb462","ffe4bb","9bd5ff"][stage])
		lens.environment.ambient_light_color = Color(["f7e6f9","ffefef","c2ccff"][stage])
		if focus: focus.set_shader_parameter("hour",[1,0,2][stage])
		for mat in cast.masks:
			mat.set_shader_parameter("bounce_colour",Vector3(1.,.71,.42) if stage<2 else Vector3(.51,.79,1.))
	cast.cue_line(text)
	# Cut to the reverse angle at the start of a new line. Only the host
	# advances the script; the lens will wait indefinitely on a player cue.
	_camera(0.)
	if clock==0.: tick(0.)

func _camera(dt:float):
	var aspect := float(viewport.size.x)/viewport.size.y
	var sign_x := 1. if speaker==0 else -1.
	var push := smoothstep(0.,maxf(1.9,duration),elapsed)
	var drift := .012*sin(clock*.68)
	var span := maxf(1.86,2.52/aspect)
	var angle := sign_x*.12
	var target := Vector3(-sign_x*.12,1.09,.075)
	if mode=="browse":
		span = maxf(2.19,3.72/aspect)
		target = Vector3(.159*span*aspect,1.05,.035)
		angle = -.025
	elif mode=="finish":
		span = maxf(2.13,2.65/aspect)
		angle = .06
		target = Vector3(0.,1.08,.07)
	elif mode=="speak" and cue%4 in [1,2]:
		span = 1.57-.082*push
		angle = sign_x*(.49+.035*push)
		target = Vector3(-sign_x*.34,1.145,.154)
	else:
		span -= .09*push
	var k := 1.-exp(-dt*8.) if dt>0. else 1.
	framing = framing.lerp(target,k)
	azimuth = lerpf(azimuth,angle,k)
	view_height = lerpf(view_height,span,k)
	var centre = framing+Vector3(drift,.006*sin(clock*.51),0.)
	var distance := 3.42
	var offset := Vector3.BACK.rotated(Vector3.LEFT,.064).rotated(Vector3.UP,azimuth+drift)
	lens.set_perspective(rad_to_deg(2.*atan(view_height/(2.*distance))),.055,32.)
	lens.position = centre+offset*distance
	lens.look_at(centre)
	if focus:
		focus.set_shader_parameter("focus_m",distance)
		focus.set_shader_parameter("portrait",.91 if absf(azimuth)>.25 else .38)

func tick(dt:float):
	if stopped or stage<0 or not is_instance_valid(viewport): return
	clock += dt
	elapsed += dt
	_camera(dt)
	cast.act(dt,clock,elapsed,mode,stage,cue,speaker,emotion,duration)
	room.animate(clock,elapsed,mode,cue,cast.hands,emotion=="surprise" and mode=="finish")

func freeze(value:bool):
	stopped = value
	if is_instance_valid(viewport):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if value else SubViewport.UPDATE_WHEN_VISIBLE

func release():
	freeze(true)
	if is_instance_valid(screen):
		screen.hide()
		screen.texture = null
		screen.queue_free()
	stage = -1
	screen = null
	viewport = null
	room = null
	cast = null
	lens = null
	focus = null
	edge = null
	key = null
