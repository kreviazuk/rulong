extends RefCounted

# All movement, including the light passing over the reef, is driven from the
# frame saved by the shutter. No TIME, particles, timers or transparent layers.
const WATER = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float frame;
uniform float night;
varying vec2 sea;
void vertex() { sea = VERTEX.xy; }
void fragment() {
	vec2 p = sea;
	float t = .32 * frame;
	float h = smoothstep(-6.5, 7.8, p.y);
	vec3 low = mix(vec3(.045,.18,.32),vec3(.058,.066,.205),night);
	vec3 mid = mix(vec3(.065,.57,.72),vec3(.124,.255,.536),night);
	vec3 high = mix(vec3(.52,.96,.90),vec3(.21,.52,.77),night);
	vec3 water = mix(mix(low, mid, smoothstep(.0,.67,h)), high, h*h*h);
	float x = (p.x - p.y*.39) / (1.28 - h*.36);
	float a = sin(x*1.82+t) + .52*cos(x*4.1 - .6*t);
	float b = sin(8.3*x + .54*t) + .48*sin(17.*x - t);
	float light = smoothstep(-1.4,1.8,a) + .21*smoothstep(-.5,1.45,b);
	water += vec3(.62,.97,.88) * (.055+light*.19) * h;
	float ripple = sin(p.x*1.9+t+sin(p.y*9.-t)) + cos(p.y*9.+t+cos(p.x*2.8)) + .4*sin(p.x*3.8+p.y*4.);
	water += (.044*ripple+.132*smoothstep(1.25,2.,ripple))*smoothstep(2.8,6.,p.y)*(1.-.64*night);
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(max(water,vec3(.0)),vec3(2.2));
}
"""
# Opaque vertex paint with a warm key, cool fill, waterline rim and distance
# haze. Seaweed uses the spare vertex alpha as its flexibility at each point.
const PAINT = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float frame;
uniform float night;
uniform vec3 glow_points[5];
uniform vec2 rock_centers[2];
uniform bool sand;
varying vec3 world;
varying float glow;
varying float shadow;
void vertex() {
	float flex = 1.-COLOR.a;
	VERTEX.x += flex*flex*(.18*sin(1.6*frame+2.9*VERTEX.y+VERTEX.x)+.035*cos(3.*frame+VERTEX.z));
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	glow = 0.;
	shadow = 1.;
	if (night>.5 && world.y<.5) {
		for(int i=0; i<5; i++) {
			vec3 delta = world - glow_points[i];
			glow += 1. / (1. + 3.8*dot(delta,delta));
		}
	}
	if (sand) {
		for(int j=0; j<2; j++) {
			vec2 d = (world.xz-rock_centers[j]-vec2(.21,-.23))*vec2(.73,1.);
			shadow *= .43 + .57*smoothstep(.12,1.59,dot(d,d));
		}
		shadow *= smoothstep(-5.4,-1.5,world.z)*.6 + .4;
	}
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float light = max(0., dot(n,vec3(-.37,.79,.48)));
	float rim = pow(1.-clamp(dot(n,VIEW),.0,1.),3.);
	vec3 tint = mix(vec3(.62,.72,.83),vec3(.59,.59,.85),night);
	vec3 col = COLOR.rgb * (tint + vec3(.55,.47,.35) * light);
	col += vec3(.54,.89,1.) * (.20+.18*n.y) * rim;
	float spec = max(.0,dot(n,normalize(VIEW+vec3(-.34,.85,.4))));
	col += vec3(1.,.94,.75) * (.065*pow(spec,9.)+.115*pow(spec,52.));
	vec2 p = (world.xz+world.y*vec2(.31,-.63))*3.7;
	float t = .58*frame;
	p += .97*sin(p.yx + vec2(t,-t));
	float caustic = abs(sin(p.x+t)+cos(p.y-t)+.52*cos(.92*p.x+1.24*p.y+t));
	if (sand) {
		float grain = sin(world.x*49.+world.z*31.)*cos(world.z*58.-world.x*28.);
		col = mix(vec3(.06,.19,.31),col*mix(.84,.54,night),shadow)+grain*.014;
	}
	col += vec3(.65,1.,.95)*(1.-smoothstep(.015,.32,caustic))*.16*light*light*shadow;
	col += vec3(1.,.49,.14)*glow*glow*(.81+.09*sin(1.9*frame+world.x));
	vec3 fog = mix(vec3(.045,.46,.66),vec3(.15,.26,.53),night);
	col = mix(col, fog, .86*smoothstep(2.4,10.5,-world.z));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col,vec3(.0)),vec3(2.2));
}
"""

const INK = "172038"
const CREAM = "fff8df"
const SIDES = [-1, 1]
const BODY = ["ff6e23","258dfa","ffcb27","","ff82aa"]
const FIN = ["ff5119","294fca","ff8a18","","f5488d"]

var _root: Node3D
var _night: bool
var _water: ShaderMaterial
var _paint: ShaderMaterial
var _floor_paint: ShaderMaterial
var _models := {}
var _hinges := []
var _shoals := []
var _pearls := []
var _bell: Node3D
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _balls := []

func build(room: Node3D, tank: int, fish: Array, rocks: Array):
	clear()
	_night = tank == 1
	_root = Node3D.new()
	_root.name = "MoonLagoon" if _night else "CoralCove"
	room.add_child(_root)
	_water = _shader(WATER)
	_paint = _shader(PAINT)
	var wall := QuadMesh.new()
	wall.size = Vector2(50, 20)
	_part(_root, wall, _water).position.z = -14
	if _balls.is_empty():
		for segments in [8, 14, 24]:
			var shape := SphereMesh.new()
			shape.radius = 1.
			shape.height = 2.
			shape.rings = segments / 2 - 1
			shape.radial_segments = segments
			_balls.append(shape.surface_get_arrays(0))
	_reef(rocks)
	_currents()
	for animal in fish:
		var model := Node3D.new()
		_root.add_child(model)
		_models[animal.id] = model
		match animal.id:
			3: _turtle(model)
			5: _jelly(model)
			_: _fish(model, animal.id)
	sync(fish, 0.)

func clear():
	if is_instance_valid(_root):
		_root.free()
	_root = null
	_water = null
	_paint = null
	_floor_paint = null
	_bell = null
	_models.clear()
	_hinges.clear()
	_shoals.clear()
	_pearls.clear()

func sync(fish: Array, elapsed: float):
	if not is_instance_valid(_root):
		return
	_water.set_shader_parameter("frame", elapsed)
	_paint.set_shader_parameter("frame", elapsed)
	_floor_paint.set_shader_parameter("frame", elapsed)
	for animal in fish:
		var model: Node3D = _models[animal.id]
		model.position = animal.pos
		var yaw: float = animal.yaw if animal.id != 5 else .20*sin(elapsed*1.4)
		model.rotation = Vector3(0, yaw, .047*sin(2.21*elapsed+animal.id))
		model.scale = Vector3.ONE*animal.get("scale", 1.)
	for h in _hinges:
		h[0].rotation = h[1]*sin(elapsed*h[2]+h[3])
	if _bell:
		var pulse := .055*sin(3.*elapsed)
		_bell.scale = Vector3(1.-pulse, 1.+pulse, 1.-pulse)
	for i in _shoals.size():
		var school: Node3D = _shoals[i]
		var s := 1 if i%2 else -1
		school.position.x = s*(fposmod(elapsed*(.56+i*.07)+9.3*i+7., 34.)-17.)
		school.position.y = .58+cos(i*4.8)*1.7+.28*sin(elapsed*1.4+i*3.)
	for i in _pearls.size():
		var beads: Node3D = _pearls[i]
		beads.position.y = fposmod(elapsed*(.32+.057*(i%3))+i*1.74, 9.)-4.65
		beads.position.x = -9.+i*2.04+.14*sin(i*6.79+elapsed*1.8)

func _shader(source: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = source
	mat.set_shader_parameter("night", 1. if _night else 0.)
	return mat

func _part(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# Bake many little shapes into one draw per independently moving piece.
func _bake(parent: Node3D, pivot := Vector3.ZERO) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_vertices.clear()
	_normals.clear()
	_colors.clear()
	_indices.clear()
	var piece := _part(parent, mesh, _paint)
	piece.position = pivot
	return piece

func _ball(p: Vector3, radii: Vector3, tint: String, detail := 0, tilt := 0., yaw := 0., pitch := 0.):
	var shape: Array = _balls[detail]
	var turn := Basis.from_euler(Vector3(pitch, yaw, tilt))
	var base := _vertices.size()
	var colors := Color(tint)
	_vertices.append_array(Transform3D(turn.scaled_local(radii),p)*shape[Mesh.ARRAY_VERTEX])
	for n in shape[Mesh.ARRAY_NORMAL]:
		_normals.append((turn*(n/radii)).normalized())
		_colors.append(colors)
	for index in shape[Mesh.ARRAY_INDEX]:
		_indices.append(base+index)

func _join(steps: int):
	var base := _vertices.size() - steps
	for j in steps:
		var a := base + j
		var b := base + (j+1)%steps
		_indices.append_array(PackedInt32Array([a-steps, a, b-steps, b-steps, a, b]))

# Tapered ribbons, tentacles and branches. Curve samples are (x,y,radius)
# in a local plane, with an optional rotating or bending attachment point.
func _strand(origin: Vector3, path: Array, paint, thickness := 1., turn := 0., kelp := false, sides := 8):
	var rot := Basis(Vector3.UP, turn)
	for i in path.size():
		var v: Vector3 = path[i]
		var dir: Vector3 = path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]
		var tangent := Vector3(dir.x,dir.y,0.).normalized()
		var across := Vector3(-tangent.y,tangent.x,0.)
		var color := Color(paint[i] if paint is Array else paint)
		if kelp:
			color.a = 1.-float(i)/(path.size()-1)
		for k in sides:
			var theta := k*TAU/sides
			var normal := across*cos(theta) + Vector3.BACK*sin(theta)/thickness
			var offset := (across*cos(theta)+Vector3.BACK*sin(theta)*thickness)*v.z
			_vertices.append(origin+rot*(Vector3(v.x,v.y,0)+offset))
			_normals.append(rot*(normal-tangent*dir.z/maxf(.01,dir.length())).normalized())
			_colors.append(color)
		if i:
			_join(sides)

# The body profile is plumper at the nose. Stripe boundaries are pairs of
# close rings, sharing the same normal field as the rest of the skin.
func _skin(id: int, u: float, v: float) -> Color:
	var tint := Color(BODY[id])
	match id:
		0:
			var band := minf(absf(u+.71)-.074,minf(absf(u+.15)-.105,absf(u-.38)-.079))
			if band < .047:
				tint = Color(CREAM if band < 0. else INK)
		1:
			var streak := 1.-smoothstep(.53,.97,Vector2((u+.45)*1.53,(v-.28+u*.36)*3.68).length())
			var back := smoothstep(.44,.78,v+.17*u)
			tint = Color("53c7ff").lerp(tint,smoothstep(-.86,-.41,v))
			tint = tint.lerp(Color("17336e"),maxf(streak,back))
		2:
			if absf(u+.54)<.105 or absf(u-.07)<.113 or absf(u-.64)<.07:
				tint = Color(INK)
		4:
			tint = Color("ffdec3").lerp(tint,smoothstep(-.51,-.074,v))
	return tint

func _fish(model: Node3D, id: int):
	var angel := id == 2
	var width := .57 if angel else .735
	var height := [.408, .39, .552, 0., .55][id] as float
	var depth := [.313,.293,.222,0.,.502][id] as float
	var center := .194 if angel else .224
	var root_x := center-width+.057
	var color: String = BODY[id]
	var trim: String = FIN[id]
	for i in 66:
		var u := -cos(i*PI/65.)
		var r := sqrt(maxf(.00001,1.-u*u))
		var profile := r*(1.+.22*u)
		var slope := .22*r-u*(1.+.22*u)/r
		for k in 24:
			var a := k*TAU/24.
			var y := profile*cos(a)
			_vertices.append(Vector3(center+u*width, y*height, profile*sin(a)*depth))
			_normals.append(Vector3(-slope/width,cos(a)/height,sin(a)/depth).normalized())
			_colors.append(_skin(id,u,y))
		if i:
			_join(24)
	_ball(Vector3(root_x-.048,0,0),Vector3(.14,.115,.096),color,1)
	# Dorsal and anal fins form the two high streamers on the angelfish.
	for s in SIDES:
		if angel:
			_strand(Vector3(.055,0,0), [Vector3(.24,s*.38,.12),Vector3(.05,s*.5,.172),
				Vector3(-.14,s*.671,.1),Vector3(-.38,s*.815,.018),Vector3(-.52,s*.84,.002)],
				[color,color,trim,CREAM,CREAM],.42)
		elif id != 4:
			_ball(Vector3(.029,s*.34,0),Vector3(.384,.173,.064), INK,1,s*.07)
			_ball(Vector3(.058,s*.336,0),Vector3(.347,.146,.087), trim,1,s*.07)

		_eye(Vector3(center+width*.691, height*.126, s*depth*.793),.115 if angel else .127,s)
		_ball(Vector3(center+width*.615,-height*.283,s*depth*.84),Vector3(.081,.04,.031),"ff8878",1)
		# Wrap a smile around each cheek, continuing to the tip of the snout.
		var previous := Vector3.ZERO
		for k in 9:
			var u := .804+.182*k/8.
			var y := (-.12-.089*sin(k*PI/8.))*height
			var r := sqrt(1.-u*u)*(1.+.22*u)
			var z := depth*sqrt(maxf(0.,r*r-pow(y/height,2.)))
			var p := Vector3(center+width*u,y,s*z)
			if k:
				var diff := p-previous
				_ball((previous+p)*.5,Vector3(.012+.58*diff.length(),.013,.014),INK,0,
					asin(diff.y/diff.length()),atan2(-diff.z,diff.x))
			previous = p
		if id == 4:
			for j in 9:
				var u := -.83+.248*(j%5)+.077*(j/5)
				var a := .93+.45*(j/5)+.14*sin(4.*j)
				var r := sqrt(1.-u*u)*(1.+.22*u)
				var p := Vector3(center+width*u,r*cos(a)*height,s*r*sin(a)*depth)
				_ball(p,Vector3.ONE*(.043+.02*absf(sin(j*2.))),CREAM,1)
		if id == 1:
			_ball(Vector3(-.027,.073,s*.27),Vector3(.14,.06,.025),"4bd9f8",1,.18)
	_bake(model)
	# Forked caudal fan with a dark seam and raised fin rays.
	var length := root_x + (.802 if angel else .995)
	var tail := "ffd92a" if id == 1 else trim
	for s in SIDES:
		_ball(Vector3(-.55*length,s*.117,0),Vector3(length*.536,.149,.068),INK if id!=4 else trim,1,-s*.414)
		_ball(Vector3(-.55*length,s*.116,0),Vector3(length*.485,.12,.086),tail,1,-s*.414)
		for j in 2:
			_ball(Vector3(-length*.594,s*(.089+.072*j),0),Vector3(length*.25,.012,.084),
				"ffb341" if id!=4 else "ffb4cf",0,-s*(.202+.32*j))
	_hinges.append([_bake(model,Vector3(root_x,0,0)), Vector3(0,.57,.04), 6.6, id*.79])
	for s in SIDES:
		_ball(Vector3(-.135,-.042,0),Vector3(.21,.115,.063), INK if id!=4 else trim,1,.37)
		_ball(Vector3(-.118,-.033,s*.022),Vector3(.184,.097,.067), "ffe863" if id==1 else trim,1,.37)
		_ball(Vector3(-.132,-.024,s*.081),Vector3(.114,.017,.017), "ffcc75" if id!=4 else "ffafc1",1,.32)
		_hinges.append([_bake(model,Vector3(center+.024,-.065,s*(depth+.023))),
			Vector3(.12,s*.33,.28),4.85,id*.69])

func _eye(at: Vector3, r: float, side: int):
	_ball(at,Vector3(1.,1.075,.63)*r,CREAM,1)
	_ball(at+Vector3(.08,.035,side*.2)*r,Vector3(.876,.95,.578)*r,INK,1)
	_ball(at+Vector3(.09,-.50,side*.634)*r,Vector3(.46,.202,.07)*r,"497199",1)
	_ball(at+Vector3(-.228,.348,side*.732)*r,Vector3.ONE*r*.247,"ffffff",1)
	_ball(at+Vector3(.48,-.07,side*.715)*r,Vector3.ONE*r*.111,"b4f8ff")

func _turtle(model: Node3D):
	var mint := "66e3ac"
	_ball(Vector3(-.205,-.043,0),Vector3(.7,.316,.47),"f9dda1",2)
	_ball(Vector3(-.215,.084,0),Vector3(.696,.383,.475),"144e4a",2)
	_ball(Vector3(-.207,-.04,0),Vector3(.719,.081,.496),"ffdd91",2)
	_ball(Vector3(-.831,-.104,0),Vector3(.153,.069,.095),mint,1,.22)
	_ball(Vector3(.598,.061,0),Vector3(.39,.34,.36),mint,2)
	_ball(Vector3(.687,-.09,0),Vector3(.303,.193,.307),"dbffc8",2)
	for s in SIDES:
		# Rows of hexagonal scutes conform to the curved shell.
		for row in 2:
			for j in 4-row:
				var x := (j-(3-row)*.5)*.284
				var y := .059+.181*row
				for i in 6:
					for point in [Vector2.ZERO,Vector2.from_angle((i+.5)*TAU/6.),Vector2.from_angle((i+1.5)*TAU/6.)]:
						var u : float = x+point.x*.151
						var v : float = y+point.y*.135
						var w : float = s*.49*sqrt(maxf(.0,1.-pow(u/.7,2)-pow(v/.406,2)))
						_indices.append(_vertices.size())
						_vertices.append(Vector3(-.215+u,.084+v,w))
						_normals.append(Vector3(u/.49,v/.164,w/.24).normalized())
						_colors.append(Color("a8dc57" if point==Vector2.ZERO else "3caa65"))
		_eye(Vector3(.724,.12,s*.32),.113,s)
		_ball(Vector3(.634,.004,s*.351),Vector3(.069,.035,.021),"ffb395",1)
		_strand(Vector3(.897,.021,s*.238),[Vector3(-.053,.038,.008),Vector3(-.021,-.006,.013),
			Vector3(.019,-.026,.014),Vector3(.066,-.029,.015),Vector3(.094,-.011,.01)],INK,1.,s*.838)
		for i in 4:
			_ball(Vector3(.424+(i%2)*.115,.119+.09*(i/2),s*(.268+.046*(i%2)-.038*(i/2))),
				Vector3.ONE*.04,"3ca77a",1)
	_bake(model)
	for s in SIDES:
		for i in 2:
			var front := i==1
			var size := .36 if front else .248
			_ball(Vector3(-size*.34,-size*.49,s*.107),Vector3(.152,size,.085),mint,1,-.611,0,-s*.391)
			for j in 3:
				_ball(Vector3(-size*(.18+.214*j),-size*(.38+j*.23),s*(.16+.03*j)),Vector3.ONE*(.048-.005*j),"39bb88",1)
			_hinges.append([_bake(model,Vector3(.237 if front else -.563,-.068,s*.31)),Vector3(s*.36,0,.45),3.09,1.73*i])

func _jelly(model: Node3D):
	var lilac := "c391ff"
	_ball(Vector3(0,.312,0),Vector3(.684,.518,.684),lilac,2)
	_ball(Vector3(0,.124,0),Vector3(.702,.216,.702),"9a73e8",2)
	for j in 16:
		var d := TAU*j/16.
		var p := Vector3(sin(d),0,cos(d))
		_ball(p*.573+Vector3.UP*.069,Vector3(.155,.148,.155),"f0c6ff",1)
		var a := .656+.18*(j%2)
		_ball(p*cos(a)*.685+Vector3.UP*(.312+.514*sin(a)),Vector3.ONE*(.073-.029*(j%2)),CREAM,1)
	for s in SIDES:
		_eye(Vector3(.25*s,.326,.619),.116,1)
		_ball(Vector3(.334*s,.205,.584),Vector3(.071,.035,.035),"ff9eba",1)
	_strand(Vector3(0,.28,.692),[Vector3(-.088,0,.01),Vector3(-.051,-.04,.015),
		Vector3(0,-.056,.017),Vector3(.051,-.04,.015),Vector3(.088,0,.01)],INK)
	_bell = _bake(model)
	for j in 7:
		var path := []
		var shades := []
		var size := .69+.148*(j%2)
		for k in 13:
			var u := k/12.
			path.append(Vector3(sin(u*TAU+j*.81)*.071,-u*size,lerpf(.085,.021,u)))
			shades.append("ad82ec" if k<4 else ("e5b3ff" if k<10 else "95ecff"))
		_strand(Vector3.ZERO,path,shades)
		_ball(Vector3(path[-1].x,-size,0),Vector3.ONE*.036,"eeffff",1)
		_hinges.append([_bake(model,Vector3((j-3)*.151,.021,.24*(1-j%3))),Vector3(.035,0,.16),3.,j*.54])

func _reef(rocks: Array):
	var rng := RandomNumberGenerator.new()
	rng.seed = 7207 if _night else 7031
	var stone := "303965" if _night else "23657a"
	var moss := "455d95" if _night else "478886"
	var sand := "7883b4" if _night else "eac089"
	var lights := PackedVector3Array([
		Vector3(2.07,-1.74,-2.78), Vector3(-5.9,-1.32,-3.7), Vector3(6.49,-1.24,-4.5),
		Vector3(-2.54,-1.64,-4.3), Vector3(-1.23,-.03,-6.82)])
	_paint.set_shader_parameter("glow_points",lights)
	_floor_paint = _paint.duplicate()
	_floor_paint.set_shader_parameter("sand",true)
	_floor_paint.set_shader_parameter("rock_centers",PackedVector2Array([
		Vector2(rocks[0].pos.x,rocks[0].pos.z), Vector2(rocks[1].pos.x,rocks[1].pos.z)]))
	# A gently rippled bed, with contact shadows from the two occluders.
	for j in 38:
		for i in 73:
			var x := (i-36)*.41
			var z := (j-22)*.41
			var y := -2.44+.057*sin(x*1.61+z*.93)+.031*cos(z*3.1)
			_vertices.append(Vector3(x,y,z))
			var slope := .057*cos(x*1.61+z*.93)
			_normals.append(Vector3(-1.61*slope,1.,.0961*sin(z*3.1)-.93*slope).normalized())
			_colors.append(Color(sand))
			if i and j:
				var k := _vertices.size()-1
				# Clockwise from above so the two-sided shader keeps the upward normals.
				_indices.append_array(PackedInt32Array([k-74,k-73,k-1,k-73,k,k-1]))
	_bake(_root).material_override = _floor_paint
	# Out-of-focus headlands. Vary both profile and depth as the camera pans.
	for i in 22:
		var x := i*1.41-14.92
		var top := .87*cos(x*.76)+.54*sin(x*1.11)-.73
		var p := Vector3(x,top-1.83,-10.17+rng.randf_range(-.91,.91))
		_ball(p,Vector3(rng.randf_range(1.48,2.32),1.89,1.18),stone,1,rng.randf_range(-.54,.54))
		if i%3 and not _night:
			_grass(p+Vector3(0,1.61,0),.52+.37*absf(sin(x*4.8)))
	if _night:
		_arch()
		_shell(lights[0],1.)
		for j in range(1,5):
			_glow(lights[j], [0.,1.1,.93,.7,.68][j])
		for i in 31:
			var p := Vector3(rng.randf_range(-10.,10.),rng.randf_range(-1.8,3.8),rng.randf_range(-6.6,-2.95))
			_ball(p,Vector3.ONE*rng.randf_range(.012,.029),"ffde95" if i%3 else "80f8ff")
	else:
		_fan(Vector3(2.46,-2.16,-4.48),1.41)
		_fan(Vector3(-6.19,-2.27,-3.64),1.78)
		_fan(Vector3(8.81,-2.31,-4.86),2.02)
	# Irregular gardens leave channels of sand and open water behind the fish.
	var beds := [-10.9,-8.8,-6.7,-5.51,-3.16,-.57,.12,2.44,3.67,4.29,6.88,8.9,10.3]
	if _night:
		beds = [-10.8,-9.5,-7.2,-5.81,-4.94,-2.41,-.33,.39,3.81,4.43,6.69,7.15,8.28,10.3]
	for i in beds.size():
		var x: float = beds[i]
		var h := rng.randf_range(.36,1.21)
		var p := Vector3(x,-2.54,rng.randf_range(-5.9,-4.66))
		_ball(p,Vector3(rng.randf_range(1.1,1.9),h,1.21),stone,1)
		_ball(p+Vector3(.17,h*.66,.21),Vector3(.95,h*.51,.88),moss,1,.193*cos(x))
		if i%3 == 1:
			_coral(p+Vector3(.03,h*.98,0),rng.randf_range(.74,1.17),i)
		else:
			_grass(p+Vector3(-.48,h*.6,.21),rng.randf_range(.62,1.68))
		if i%2:
			_grass(p+Vector3(.4,h*.38,1.02),rng.randf_range(.77,1.08))
		if not _night and i in [1,6,8,10]:
			_sponges(p+Vector3(.16,h*.42,.95),rng.randf_range(.55,1.16))
	for i in 94:
		var p := Vector3(rng.randf_range(-10.,10.),-2.441,rng.randf_range(-3.78,3.56))
		var r := rng.randf_range(.028,.14)
		_ball(p,Vector3(1.66,.827,1.)*r,[stone,moss,sand,CREAM][i%4],0,.17*sin(p.x))
	# A few low tufts and tide pools along the front of the garden.
	var clumps := [-7.6,-5.09,-4.79,-1.83,.56,1.08,3.68,5.97,7.34]
	if _night:
		clumps = [-7.36,-6.38,-4.89,-3.16,-.95,-.38,3.16,4.94,7.1]
	for i in clumps.size():
		var p := Vector3(clumps[i],-2.45,rng.randf_range(-3.47,-2.83))
		_ball(p,Vector3(rng.randf_range(.42,.87),rng.randf_range(.187,.45),.51),stone,1)
		_grass(p+Vector3(-.128,.072,0),rng.randf_range(.449,1.17))
		if i%4==1:
			_coral(p+Vector3(.289,.177,.12),.53,i)
		if i==6:
			_star(p+Vector3(.131,.214,.343))
	# Match the occluders to the actual projections used for scoring.
	for i in rocks.size():
		var p: Vector3 = rocks[i].pos
		var r: Vector3 = rocks[i].size*.5
		_ball(p,r,stone,2)
		if i==1:
			_star(p+Vector3(-r.x*.213,r.y*.61,r.z*.758))
		for j in 7:
			var x := .067*j+.138
			var y := .53+.12*sin(j*4.4)
			var dot_pos := p+Vector3(r.x*x,r.y*y,r.z*sqrt(1.-x*x-y*y))
			_ball(dot_pos,Vector3(.039,.043,.044)*rng.randf_range(.57,1.76),moss,1)
		_grass(p+Vector3(-r.x*.54,-.097,r.z*.88),.79 if i==1 else .93)
		_grass(p+Vector3(r.x*.34,-.146,r.z*.94),.53)
		if i==0:
			_sponges(p+Vector3(.068,-.11,r.z*.9),.72)
	_bake(_root)

func _arch():
	# A double crown of worn basalt over a dark channel.
	for i in 16:
		var a := PI*i/15.
		var p := Vector3(-3.74+3.28*cos(a),-2.57+3.38*sin(a),-7.38+.37*sin(3.9*a))
		var r := .78-.231*sin(a)+.129*cos(13.*a)
		_ball(p,Vector3(r,.849,.944),"252e58",1,a)
		_ball(p+Vector3(.03,.27,.488),Vector3(.579,.378,.654),"465583",1,a-PI*.5)
		if i in [4,9,10]:
			_grass(p+Vector3(0.,.377,0.),.61)
		if i in [6,11]:
			_coral(p+Vector3(0.,.367,0.),.65,i)

func _shell(p: Vector3, scale: float):
	# Back valve, fluted lip, luminous pearl and a second lower valve.
	_ball(p+Vector3(0,-.61,-.08)*scale,Vector3(.936,.34,.615)*scale,"42335a",1)
	for i in 11:
		var a := (i-5)*.236
		var axis := Vector3(sin(a),cos(a),0.)
		var q := p+(Vector3(0,-.361,-.199)+axis*.506)*scale
		_ball(q,Vector3(.186,.561,.135)*scale,"f9b5d9",1,-a)
		_ball(q+Vector3(0,0,.085)*scale,Vector3(.128,.51,.1)*scale,"ab619a",1,-a)
		_ball(p+Vector3(sin(a)*.659,-.297,.38*cos(a))*scale,Vector3(.154,.114,.32)*scale,"fdafce",1,0,a)
	_ball(p,Vector3.ONE*.273*scale,"fff1af",2)
	_ball(p+Vector3(-.075,.142,.21)*scale,Vector3.ONE*.054*scale,"ffffff",1)

func _fan(p: Vector3, size: float):
	# Fire coral fans have a knotted base, angular forks and bright new tips.
	for i in 11:
		var a := (i-5)*.212
		var x := sin(a)*size
		var y := (cos(a)*.816+.21+.049*cos(i*7.19))*size
		var root := p+Vector3(0.,0.,.072*sin(i*2.))
		_strand(root,[Vector3(0,0,.074),Vector3(x*.393,y*.36,.061),
			Vector3(x*.65,y*.648,.041),Vector3(x*.76,y*.77,.034),
			Vector3(x,y,.019)],["ab3953","e44b4e","ff7550","ff9760","ffdd74"],.93,0.,false,6)
		_ball(root+Vector3(x,y,0),Vector3.ONE*.034,"ffe794")
		for j in 2:
			var at := root+Vector3(x*.39,y*.36,0)+Vector3(x*.265,y*.281,0)*j
			var sign_x := 1 if j%2 else -1
			_strand(at,[Vector3(.0,0,.031),Vector3(x*.18+.052*sign_x,y*.104,.021),
				Vector3(x*.18+.074*sign_x,y*.193,.008)],["fc724d","ff9160","ffe587"],1.,0.,false,5)

func _grass(p: Vector3, h: float):
	var gradient := ["144d55","16815f","20b783","82e26a","cdf484"]
	if _night:
		gradient = ["222652","364697","496bb5","69acd3","9af3ef"]
	for j in range(0,5,2 if p.z < -5. else 1):
		var x := .23*(j-2)
		var lean := h*(x+.131*sin(p.x*.89+j*.754))
		var length := h*(1.-absf(x)*.84)*(.97+.2*sin(j*1.42+p.x))
		_strand(p+Vector3(.13*x,0,.073*cos(j*4.)), [Vector3(0,-.049,.031),
			Vector3(.33*lean,length*.23,.074*h),Vector3(.53*lean+.075,length*.522,.064*h),
			Vector3(.91*lean,length*.814,.049*h),Vector3(lean+.053,length,.001)], gradient,.36,.3*sin(j*2.4),true,4)

func _coral(p: Vector3, size: float, seed_index: int):
	var stem: String = ["fa5961","ffa338","fc716d"][seed_index%3]
	var tip := "ffed96"
	if _night:
		stem = "bc5eb7" if seed_index%2 else "7766e2"
		tip = "ffc1f6"
	_strand(p,[Vector3(0,0,.093)*size,Vector3(.03,.37,.071)*size,
		Vector3(-.062,.709,.052)*size,Vector3(-.027,.891,.014)*size],[stem,stem,stem,tip])
	for s in SIDES:
		for j in 2:
			var start := p+Vector3(.016-j*.071,.204+j*.276+s*.059,.0)*size
			var x : float = s*(.406-.128*j)
			var d := Vector3(x,.429-.077*j,.049)
			_strand(start,[Vector3(0,0,.073)*size,Vector3(x*.82,.136,.059)*size,
				Vector3(x,.258,.052)*size,d*size],[stem,stem,stem,tip])
			_ball(start+Vector3(d.x,d.y,0)*size,Vector3.ONE*.051*size,tip)
			_strand(start,[Vector3(x*.74,.129,.042)*size,Vector3(x*.45,.249,.04)*size,
				Vector3(x*.43,.36,.003)*size],[stem,stem,tip])

func _sponges(p: Vector3, size: float):
	for i in 3:
		var lean := (1-i)*.297
		var axis := Vector3(-sin(lean),cos(lean),0.)
		var stem := p+Vector3((i-1)*.136,0,0)*size
		var end := stem+axis*(.77-.174*absf(i-1))*size
		_ball((stem+end)*.5,Vector3(.157,.437,.157)*size,"a24796",0,lean)
		_ball(end,Vector3(.17,.075,.17)*size,"fa9aba",0,lean,0,.381)
		_ball(end+Vector3(0,.037,.046)*size,Vector3(.113,.053,.129)*size,"722769",0,lean,0,.381)

func _glow(p: Vector3, size: float):
	for j in 3:
		var y := .81+.31*cos((j-1)*1.68)-.13*j
		var q := p+Vector3((j-1)*.24,-.98,.13*sin(j*4.))*size
		_ball(q+Vector3.UP*y*.45*size,Vector3(.064,y*.617,.064)*size,"ed7751",1)
		_ball(q+Vector3.UP*y*size,Vector3(.151,.196,.151)*size,"ffbe43",1)
		_ball(q+Vector3.UP*(y+.047)*size,Vector3(.156,.142,.158)*size,"fff597",1)
		_ball(q+Vector3.UP*(y+.198)*size,Vector3(.061,.054,.061)*size,"ffbe63",0)

func _star(p: Vector3):
	var tint := "ff9d49" if _night else "ff6963"
	_ball(p,Vector3(.118,.09,.092),tint,1)
	for i in 5:
		var a := TAU*i/5.+.369
		var v := Vector3(cos(a),sin(a),-.6*sin(a))
		_ball(p+v*.118,Vector3(.123,.057,.071),tint,1,a)
		_ball(p+v*.108+Vector3.BACK*.059,Vector3.ONE*.023,CREAM)

func _currents():
	# Small blue-green silhouettes swim in schools behind the six subjects.
	for i in 4:
		var tint := "4373a2" if _night else "3096ad"
		for j in 7:
			var p := Vector3((j-3)*.49,.34*sin(2.13*j+i)+.048*j,.183*cos(j*2.4))
			_ball(p,Vector3(.235,.094,.064),tint)
			for s in SIDES:
				_ball(p+Vector3(-.235,s*.047,0),Vector3(.081,.043,.035),tint,0,-s*.659)
		var group := _bake(_root,Vector3(0,0,-6.-.53*i))
		if i%2==0:
			group.rotation.y = PI
		_shoals.append(group)
	# Pearl-like crescents and a small glint suggest bubbles without drawing
	# blended quads over the whole viewport.
	for i in 10:
		for j in 7:
			var pos := Vector3(.25*sin(i*2.44+j*7.9),j*.218,.075*cos(j))
			var r := .021+.048*absf(sin(2.17*j+i))
			var arc := []
			for k in 8:
				var a := k*.675+1.49
				arc.append(Vector3(cos(a),sin(a),.066)*r)
			_strand(pos,arc,"91ecfc",1.,0.,false,4)
			_ball(pos+Vector3(-.42,.49,0)*r,Vector3.ONE*r*.22,"f7fbff")
		_pearls.append(_bake(_root,Vector3(0,0,-2.28-i%3)))
