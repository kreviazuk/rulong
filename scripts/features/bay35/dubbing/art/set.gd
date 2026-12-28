extends "res://scripts/features/decor_room.gd"

const BAY = preload("res://assets/coast/bay35/dubbing/art/bay.gdshader")
const RAIN = preload("res://assets/coast/bay35/dubbing/art/rain.gdshader")
const INK = "1e3042"
const CREAM = "ffefce"
const RED = "df4541"
const BRASS = "eeb45c"
const DARK = "402e36"
const TEAL = "12676c"

var scenery:Node3D
var equipment:Node3D
var boat
var prop
var opening
var extra
var weather := []
var film := 0
var glow:StandardMaterial3D
var confetti:MultiMeshInstance3D
var hour_hand:Node3D

func setup():
	_primitives()
	add_child(camera)
	mat.roughness = .7
	mat.metallic_specular = .28
	glow = mat.duplicate()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.emission_enabled = true
	glow.emission = Color("ffa74c")
	glow.emission_energy_multiplier = .58
	var globe := SphereMesh.new()
	globe.radius = 1.
	globe.height = 2.
	globe.radial_segments = 24
	globe.rings = 12
	shapes.append(globe.surface_get_arrays(0))
	var ring := TorusMesh.new()
	ring.inner_radius = .91
	ring.outer_radius = 1.09
	ring.rings = 24
	ring.ring_segments = 8
	shapes.append(ring.surface_get_arrays(0))
	equipment = Node3D.new()
	equipment.name = "Soundstage"
	add_child(equipment)
	_studio()
	_confetti()

func _pack(label:String,light:bool=false,parent=null):
	var item := MeshInstance3D.new()
	item.mesh = _mesh()
	if label in ["Canopy","JammedUmbrella"]:
		var shade = mat.duplicate()
		shade.cull_mode = BaseMaterial3D.CULL_DISABLED
		item.material_override = shade
	item.name = label
	if light:
		item.material_override = glow
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent==null: parent=scenery
	parent.add_child(item)
	return item

func _globe(x,y,z,w,h,d,col,angle=0):
	stamp(4,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(0,0,angle))

func _rod(a:Vector3,end:Vector3,r:float,col:String):
	var v := end-a
	stamp(1,(a+end)*.5,Vector3(r,v.length(),r),col,
		Basis(Quaternion(Vector3.UP,v.normalized())).get_euler()*180./PI)

func _ring(x,y,z,r,col,vertical=false):
	stamp(5,Vector3(x,y,z),Vector3.ONE*r,col,Vector3(90 if vertical else 0,0,0))

func _studio():
	# Ribbon grille, shock mount, pop shield and angled glass prompter.
	for side in [-1,1]:
		var x:float = side*.872
		tube(x,.47,.41,.018,.94,INK)
		tube(x,.738,.41,.025,.08,BRASS)
		tube(x,.951,.41,.065,.25,INK)
		tube(x,.979,.41,.068,.015,BRASS)
		_globe(x,1.119,.41,.071,.104,.071,"909399")
		for i in 9:
			var y := 1.042+i*.019
			var r := .071*sqrt(1.-pow((y-1.119)/.11,2.))
			tube(x,y,.41,r+.002,.009,INK)
		for i in [-1,1]:
			_rod(Vector3(x+i*.073,.961,.41),Vector3(x+i*.119,.858,.41),.009,BRASS)
		_ring(x,.863,.41,.114,INK)
		_ring(x,.912,.41,.094,BRASS)
		_rod(Vector3(x,.759,.41),Vector3(x,.975,.55),.011,INK)
		_ring(x,1.054,.55,.104,INK,true)
		tube(x,1.054,.55,.10,.008,"424657",0,90)
	tube(0,.3,.735,.038,.62,INK)
	b(0,.646,.735,.68,.407,.063,INK,0,0,-10)
	b(0,.656,.77,.62,.347,.018,"19202e",0,0,-10)
	for i in 5:
		var y := .77-i*.055
		var x := -.247
		for j in 4:
			var w := .054+.016*((i*7+j*3)%6)
			b(x+w*.5,y,.808-(y-.65)*.16,w,.022,.009,"63e9d4" if i==2 else "fff5e0")
			x+=w+.026
	b(0,.662,.815,.608,.009,.009,BRASS)
	tube(.256,.872,.747,.029,.042,RED,0,90)
	_pack("Microphones",false,equipment)
	_rod(Vector3(-1.57,2.31,.35),Vector3(-.194,1.875,.35),.018,INK)
	_rod(Vector3(-.25,1.91,.35),Vector3(-.09,1.81,.35),.038,BRASS)
	_globe(-.058,1.796,.35,.177,.066,.063,"354052",-24)
	_pack("Boom",false,equipment)

func change(index:int,level:int):
	if is_instance_valid(scenery): scenery.free()
	scenery = Node3D.new()
	scenery.name = "Location"
	add_child(scenery)
	weather.clear()
	film = index
	if film==1:
		_cafe()
		_shake()
	else:
		_pier(level)
		if film==0: _camera_prop()
		else: _umbrella()

func _backdrop(material_shader,at:Vector3,area:Vector2,flat:bool=false):
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.mesh.size = area
	quad.position = at
	if flat: quad.rotation.x = -PI*.5
	var tint := ShaderMaterial.new()
	tint.shader = material_shader
	if material_shader==BAY:
		tint.set_shader_parameter("night",film==2)
		tint.set_shader_parameter("sea",flat)
	weather.append(tint)
	quad.material_override = tint
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(quad)

func _pier(level:int):
	var night := film==2
	_backdrop(BAY,Vector3(0,2,-14.),Vector2(51.,18.))
	_backdrop(BAY,Vector3(0,-.26,-7.),Vector2(50.,15.),true)
	for i in range(-20,21):
		var h := .51+absf(sin(i*.58))*.88
		var color := "234062" if night else "86627e"
		oval(i*1.03,-.19,-11.,1.44,h,1.25,color)
		b(i*.81,.03,-9.,.55,h*.87,.73,"26445b" if night else "5e6184")
	for i in range(-10,11):
		b(i*.408,-.05,0,.403,.10,4.2,["b9744b","c78c5e","ac6749"][posmod(i,3)])
	# Open waiting shelter, luggage bench and lamp housings.
	for i in range(-7,8):
		tube(i*1.01,.46,-1.92,.036,.92,INK)
		tube(i*1.01,.932,-1.92,.051,.044,BRASS)
		for y in [.39,.864]:
			b(i*1.01,y,-1.92,1.014,.041,.046,TEAL)
	for side in [-1,1]:
		var x:float = side*1.57
		b(x,1.52,-1.24,.146,3.04,.155,TEAL)
		b(x,1.22,-1.156,.023,2.44,.022,BRASS)
		b(x,2.284,-1.21,.742,.08,.118,TEAL,side*41)
		for y in [.16,1.,2.18,2.42]:
			b(x,y,-1.24,.192,.044,.204,BRASS)
		for j in 4:
			b(x-.128*side,.43,-1.21+.102*j,.985,.056,.094,WOOD)
			b(x-.128*side,.539+j*.107,-1.154,.985,.092,.05,OAK)
		for j in [-1,1]:
			b(x-.12*side+j*.378,.184,-1.031,.084,.421,.285,TEAL)
		var lx:float = side*1.2
		tube(lx,2.22,-1.02,.014,.54,INK)
		tapered(lx,2.014,-1.02,.148,.118,RED if not night else INK)
		tube(lx,1.953,-1.02,.152,.022,BRASS)
	b(0,2.49,-1.22,10.,.16,.32,TEAL)
	b(0,2.395,-1.04,10.,.047,.026,BRASS)
	# Clock with brass bezel and separate minute/hour hands.
	tube(0,2.262,-1.07,.017,.34,BRASS)
	tube(0,1.902,-1.07,.218,.085,TEAL,0,90)
	tube(0,1.902,-1.016,.201,.028,CREAM,0,90)
	_ring(0,1.902,-.997,.206,BRASS,true)
	for j in 12:
		b(.161*sin(j*PI/6.),1.902+.161*cos(j*PI/6.),-.994,.012,.033,.01,INK,-j*30.)
	b(0,1.961,-.98,.018,.127,.014,INK)
	tube(0,1.902,-.974,.018,.018,BRASS,0,90)
	for side in [-1,1]:
		_flowerpot(side*1.65,-.4)
		_flowerpot(side*1.89,-.74)
	_pack("Pier")
	b(0,.051,0,.024,.103,.015,RED)
	hour_hand = _pack("Departure")
	hour_hand.position = Vector3(0,1.902,-.98)
	for side in [-1,1]:
		_globe(side*1.2,1.908,-1.02,.083,.093,.083,"ffdf91")
	for i in range(-19,20):
		for j in 3:
			b(i*.81+(j-1)*.129,.124+.074*sin(i*7.),-8.61,.05,.099,.065,CREAM)
	_pack("Lanterns",true)
	_ferry()
	if night:
		_shelter()
		_backdrop(RAIN,Vector3(0.,1.4,-1.58),Vector2(13.,6.))
	if night and level>0:
		_backdrop(RAIN,Vector3(0.,1.58,-3.68),Vector2(14.,9.))

func _ferry():
	_globe(0,.113,0,1.04,.274,.451,TEAL)
	b(0,.278,0,1.77,.11,.76,RED)
	b(-.108,.471,0,1.354,.373,.6,CREAM)
	b(-.108,.693,0,1.45,.074,.672,INK)
	for j in 7:
		b(-.666+j*.187,.482,.308,.133,.185,.018,"1b4b64" if film==0 else "ffc879")
	tube(-.4,.787,0,.109,.228,RED)
	tube(-.4,.901,0,.111,.051,INK)
	tube(.38,.956,0,.021,.524,INK)
	b(.262,1.154,0,.214,.137,.019,RED)
	boat = _pack("Ferry")

func _flowerpot(x,z):
	tapered(x,.21,z,.224,.426,"b55337")
	tube(x,.394,z,.198,.072,"eb8958")
	for j in 17:
		var u := sin(j*2.4)
		var v := cos(j*2.4)
		var h := .176+.018*(j%5)
		oval(x+.09*u,.532+.044*u,z+.12*v,.081,h,.103,["27715c","608a49","89a74c"][j%3],-38*u,46*v)
		if j%4==0:
			oval(x+.13*u,.713+.048*u,z+.11*v,.068,.082,.068,"ffe8b2" if j%3 else RED)

func _cafe():
	b(0,1.5,-3.,15.,5.,.36,"e8b886")
	b(0,0.,0.,9.,.096,6.,WOOD)
	for i in range(-3,4):
		var x := i*1.96
		b(x,1.63,-2.72,1.83,2.39,.128,TEAL)
		b(x,1.642,-2.63,1.68,2.17,.112,"9fdbd3" if i%2==0 else DARK)
		b(x,1.66,-2.52,.063,2.11,.084,TEAL)
		b(x,2.18,-2.49,1.68,.063,.084,TEAL)
		for y in [.944,1.34,1.789]:
			b(x,y,-2.46,1.83,.046,.374,WOOD)
			for j in 9:
				var px := x+j*.181-.727
				if i%2:
					tube(px,y+.132,-2.435,.074,.236,[CREAM,RED,"dda75b",TEAL][j%4])
					tube(px,y+.267,-2.435,.076,.026,BRASS)
					tube(px,y+.131,-2.435,.075,.083,CREAM)
				elif y<1.:
					oval(px,y+.131,-2.42,.161,.206,.162,["378273","59883c","db8d40"][j%3])
	for x in [-1.83,0.,1.83]:
		tube(x,2.397,-1.28,.014,.97,INK)
		tapered(x,1.998,-1.28,.185,.166,TEAL)
		tube(x,1.921,-1.28,.193,.031,BRASS)
	b(0,.408,-1.74,13.,.816,.73,TEAL)
	b(0,.892,-1.74,13.,.137,.83,WOOD)
	for j in range(-7,8):
		var x := .566*j
		tube(x,.982,-1.57,.208,.043,CREAM)
		for k in 3:
			oval(x+.092*sin(k*2.09),1.053,-1.57+.096*cos(k*2.09),.108,.078,.107,"e8a049")
			oval(x+.092*sin(k*2.09),1.118,-1.57+.096*cos(k*2.09),.055,.041,.053,RED)
	for side in [-1,1]: _flowerpot(side*1.327,-.49)
	_pack("MapleCafe")
	for x in [-1.83,0.,1.83]: _globe(x,1.903,-1.28,.082,.073,.082,"ffce7d")
	_pack("PendantLights",true)

func _camera_prop():
	b(0,0,0,.267,.173,.104,INK)
	b(0,.081,0,.268,.035,.105,"ccc1ac")
	b(0,.109,0,.084,.043,.096,INK)
	tube(-.091,.112,0,.021,.024,RED)
	tube(0,0,.084,.079,.082,"283948",0,90)
	tube(0,0,.124,.068,.028,"171e27",0,90)
	tube(0,0,.142,.046,.012,"317784",0,90)
	_ring(0,0,.148,.058,BRASS,true)
	_globe(.015,.013,.154,.014,.014,.006,"b7f2f3")
	prop = _pack("Camera")

func _shake():
	tube(0,-.091,0,.067,.025,CREAM)
	tube(0,-.054,0,.027,.102,"e5f1ea")
	tapered(0,.069,0,.091,.213,"ff82a4")
	tube(0,.167,0,.071,.023,CREAM)
	_globe(0,.173,0,.08,.048,.08,"ffddd5")
	_globe(0,.205,0,.059,.039,.059,"fff9e5")
	prop = _pack("Milkshake")
	for side in [-1,1]:
		_rod(Vector3(side*.021,.16,0),Vector3(side*.083,.339,0),.009,RED if side==1 else TEAL)
		_rod(Vector3(side*.083,.339,0),Vector3(side*.123,.36,0),.009,RED if side==1 else TEAL)
	opening = _pack("Straws",false,prop)
	for side in [-1,1]:
		_globe(side*.028,.235,.022,.028,.027,.029,"d42037")
		_rod(Vector3(side*.028,.248,.022),Vector3(side*.009,.303,.012),.003,LEAF)
	extra = _pack("Cherries",false,prop)

func _umbrella():
	tube(0,.012,0,.028,.24,RED)
	_ring(.041,-.105,0,.046,RED,true)
	tube(0,.478,0,.013,.802,INK)
	tube(0,.141,0,.029,.036,BRASS)
	prop = _pack("RedHandle")
	_globe(0,.548,0,.09,.355,.09,TEAL,-2.)
	tube(0,.491,0,.091,.043,BRASS)
	extra = _pack("Folded",false,prop)
	# The fabric spans an actual hollow rib cage. No solid sphere intrudes
	# through either head, even on a raised-hand reaction.
	tube(0,.985,0,.014,.31,INK)
	_canopy("16918f","23aca2")
	opening = _pack("Canopy",false,prop)

func _canopy(tint:String,accent:String):
	var start := vertices.size()
	for i in 12:
		var a := i*TAU/12.
		var b_angle := (i+1)*TAU/12.
		var color := Color(tint if i%2==0 else accent)
		for j in 5:
			var u := float(j)/4.
			var theta := lerpf(a,b_angle,u)
			for k in 6:
				var t := float(k)/5.
				var r := sin(t*1.39)+.015
				var h := .991+.268*cos(t*1.39)+.047*sin(u*PI)*t*t
				vertices.append(Vector3(1.126*r*sin(theta),h,.908*r*cos(theta)))
				normals.append(Vector3(r*sin(theta)*.36,cos(t*1.39),r*cos(theta)*.42).normalized())
				colors.append(color.lerp(color.srgb_to_linear(),.44))
				if j>0 and k>0:
					var n := start+i*30+j*6+k
					indices.append_array(PackedInt32Array([n-7,n-6,n,n-7,n,n-1]))
	for i in 12:
		var theta := i*TAU/12.
		_rod(Vector3(0,.976,0),Vector3(.772*sin(theta),1.17,.624*cos(theta)),.007,BRASS)
		_globe(1.126*sin(theta),1.038,.908*cos(theta),.018,.018,.018,BRASS)
	tube(0,1.233,0,.033,.154,BRASS)

func _shelter():
	# The second umbrella stays stuck open beside the waiting-room door.
	b(-1.978,1.181,-1.533,1.65,2.414,.19,"2a4351")
	b(-1.892,1.146,-1.412,1.158,2.264,.094,"84514a")
	b(-1.892,1.614,-1.346,1.048,1.052,.058,"feb474")
	for side in [-1,0,1]:
		b(-1.892+side*.35,1.614,-1.3,.038,1.049,.05,DARK)
		b(-1.892,1.614+side*.35,-1.3,1.06,.038,.05,DARK)
	tube(-1.47,1.018,-1.287,.064,.078,BRASS,0,90)
	_pack("WaitingRoom")
	tube(0,.54,0,.018,.965,INK)
	tube(0,.135,0,.038,.274,RED)
	_ring(.053,.025,0,.063,RED,true)
	_canopy("db6040","f28743")
	var other = _pack("JammedUmbrella")
	other.scale = Vector3(.63,.86,.67)
	other.position = Vector3(-1.494,.112,-.545)
	other.rotation.z = -.316

func animate(clock:float,elapsed:float,mode:String,cue:int,hands:Array,celebrate:bool):
	confetti.visible = celebrate and elapsed<3.2
	if confetti.visible: _flutter(elapsed)
	var preview := mode in ["browse","finish"]
	equipment.visible = mode=="browse"
	for effect in weather: effect.set_shader_parameter("clock",clock)
	if film!=1:
		var hour := 6. if mode=="finish" or cue>=2 else 5.
		if cue==1 and mode=="speak": hour += smoothstep(.42,1.38,elapsed)
		hour_hand.rotation.z = -(8. if film==2 else hour)*PI/6.
		boat.position = Vector3(4.8*sin(clock*.112),-.18+.025*sin(clock*2.67),-4.91)
		boat.rotation.z = .029*sin(clock*2.4)
	if film==0:
		prop.position = hands[0]+Vector3(.098,.019,.054)
		prop.rotation = Vector3(-.031+.036*sin(clock*2.),.19,.059*sin(clock*1.8))
	elif film==1:
		prop.position = hands[1]+Vector3(-.074,.018,.048)
		opening.visible = preview or cue>=2
		extra.visible = preview or cue>=7
		if cue==7 and mode=="speak": extra.position.y = .19*(1.-smoothstep(.06,.53,elapsed))
		else: extra.position.y = 0.
	else:
		prop.position = hands[1]+Vector3(-.03,.024,.031)
		var amount := 1. if preview else (smoothstep(.03,.64,elapsed) if cue>=7 and mode=="speak" else 0.)
		prop.rotation.z = amount*.094
		extra.visible = amount<.41
		opening.visible = amount>.01
		opening.scale = Vector3(maxf(.02,amount),1.,maxf(.02,amount))

# One instanced draw, deterministic and frozen by the stage clock.
func _confetti():
	var paper := BoxMesh.new()
	paper.size = Vector3(.042,.088,.003)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.material = paint
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = paper
	batch.instance_count = 84
	for i in batch.instance_count:
		batch.set_instance_color(i,Color(["ff8452","ffcf36","2ad1bb","ff6581","fff4cb"][i%5]))
	confetti = MultiMeshInstance3D.new()
	confetti.name = "CurtainCall"
	confetti.multimesh = batch
	confetti.visible = false
	confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(confetti)

func _flutter(elapsed:float):
	var batch = confetti.multimesh
	for i in batch.instance_count:
		var t:float = elapsed - .84*fposmod(i*.816,1.)
		var x := 2.3*sin(i*6.11)+.195*cos(t*4.33+i)
		var y := 2.318-t*(1.19+.19*cos(i))
		var z := -.28+.87*cos(i*1.69)
		if absf(x)<1.08: z = minf(z,-.44)
		var rot:Basis = Basis.from_euler(Vector3(i+t*5.,i*.5+t,t*3.+i))
		batch.set_instance_transform(i,Transform3D(rot,Vector3(x,y,z)))
