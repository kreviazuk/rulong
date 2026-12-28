extends RefCounted

const Paint = preload("palette.gd")
const Granite = preload("granite.gdshader")
const TONES = ["a58271","aa8977","937872","af8d76","ab8878","927671","ba9881","95746b"]
const LIP = ["dec294","d6b492","e4c4a6"]
const FERN = ["548045","85ab36","bbc643","2c7962"]
const ROPE = "ff9534"

var material := ShaderMaterial.new()
var random := RandomNumberGenerator.new()
var anchor: Vector3
var summit: Vector3
var edge := 0.
var incline := .0
var left := .0
var right := .0
var lines := MultiMeshInstance3D.new()
var contact: MeshInstance3D
var banner: MeshInstance3D

func _rand(a: float, b: float) -> float:
	return random.randf_range(a,b)

func _front(height: float) -> float:
	return clampf((height-1.75)/.84,0.,1.)*incline

func build(root: Node3D, p: Paint, s: Dictionary):
	random.seed = 34017 + s.route
	incline = [.12,.19,.30][s.route]
	left = -.92
	right = .92
	for spot in s.holds:
		edge = maxf(edge,spot.y)
		left = minf(left,spot.x-.53)
		right = maxf(right,spot.x+.53)
	edge += .214
	var top: Vector3 = s.holds[s.finish[0]].lerp(s.holds[s.finish[1]],.5)
	summit = Vector3(top.x,edge,-.72)
	anchor = Vector3(top.x+.222,edge+.095,incline+.244)
	_rock(p)
	var cliff := p.finish(root,"Sandstone")
	material.shader = Granite
	cliff.material_override = material
	_holds(p,s)
	_deck(p)
	_foliage(p)
	p.finish(root,"BoltsAndShrubs")
	# One instance for each segment on the two branches of the belay rope.
	lines.name = "TopRope"
	lines.multimesh = MultiMesh.new()
	var tube := CylinderMesh.new()
	tube.height = 1
	tube.rings = 0
	tube.radial_segments = 8
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color(ROPE)
	tube.material = cord
	lines.multimesh.mesh = tube
	lines.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lines.multimesh.instance_count = 18
	root.add_child(lines)
	_flag(root,p)
	contact = MeshInstance3D.new()
	contact.name = "LandingShadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.12,.658)
	var wash := GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.colors = PackedColorArray([Color("241d2996"),Color("241d2900")])
	wash.fill = GradientTexture2D.FILL_RADIAL
	wash.fill_from = Vector2(.5,.5)
	wash.fill_to = Vector2(1.,.5)
	var tint := StandardMaterial3D.new()
	tint.albedo_texture = wash
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plane.material = tint
	contact.mesh = plane
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(contact)

func _rock(p: Paint):
	# Serrated beds share endpoints. Pull the front of each block away from
	# the dark backing plane, then taper a bevel around the irregular rim.
	p.box(Vector3((left+right)*.5,edge*.5-6.527,-1.36),Vector3(right-left,edge+12.,2.39),"563f46")
	var y := -.73
	while y < edge-.005:
		var upper := minf(edge,y+_rand(.27,.63))
		if edge-upper<.21:
			upper = edge
		var x := left - _rand(.08,.47)
		var last := right + _rand(.06,.47)
		while x < last-.005:
			var next := minf(last,x+_rand(.43,1.52))
			if last-next<.22:
				next = last
			var heel := Vector3.ZERO
			var rim := []
			for pt in [Vector2(x,y),Vector2(next,y),Vector2(next,upper),Vector2(x,upper)]:
				var base: float = pt.y+.054*sin(pt.x*2.64+pt.y*.55)+.045*sin(pt.x*1.27+pt.y*1.55)
				if pt.y >= edge-.001:
					base = edge-.018
				var u: float = pt.x+.129*sin(pt.x*3.08+pt.y*2.76)
				if pt.x<left or pt.x>right:
					u = pt.x
				var v := Vector3(u,base,_front(base)+_rand(-.041,.019))
				if u < left+.04 or u > right-.04:
					v.z += _rand(.015,.186)
				rim.append(v)
				heel += v*.25
			var face := []
			var hue: String = TONES[random.randi()%TONES.size()]
			var upper_tint: String = LIP[random.randi()%3]
			for v in rim:
				face.append(v.lerp(heel,_rand(.086,.25))+Vector3.BACK*_rand(.018,.047))
			for k in 4:
				var j := (k+1)%4
				var normal: Vector3 = [Vector3.DOWN,Vector3.RIGHT,Vector3.UP,Vector3.LEFT][k]
				p.quad(rim[k],rim[j],face[j],face[k],["634e4c","84675f",upper_tint,hue][k],normal+Vector3.BACK*.39)
				p.quad(rim[k],rim[j],Vector3(rim[j].x,rim[j].y,-1.53),Vector3(rim[k].x,rim[k].y,-1.53),"77574d",normal)
			p.quad(face[0],face[1],face[2],face[3],hue,Vector3.BACK)
			x = next
		y = upper
	# A level landing bounded by a chipped rim, with the sides falling
	# away steeply enough to see the channel between the two headlands.
	var lip := []
	var rim := []
	var heel := []
	for i in 21:
		var a := TAU*i/21.
		var v := Vector3(1.37*sin(a),0,.986*cos(a))*(.943+.089*sin(13.*a))
		lip.append(summit+v)
		rim.append(summit+v*1.149+Vector3.DOWN*(.093+.032*sin(6.*a)))
		heel.append(summit+v*1.27+Vector3.DOWN*(.75+.16*sin(5.*a)))
	for i in 21:
		p.face(summit,lip[i-1],lip[i],["caac86","c5a585","c5a786"][i%3])
		p.quad(lip[i-1],lip[i],rim[i],rim[i-1],LIP[i%3])
		var out: Vector3 = summit.direction_to(lip[i])
		p.quad(rim[i-1],rim[i],heel[i],heel[i-1],TONES[i%8],out)
		p.face(heel[i-1],heel[i],summit+Vector3.DOWN*2.49,TONES[(i+1)%8],out)
	# A flared, buttressed foot supports the timber landing over the inlet.
	var midpoint := (left+right)*.5
	for i in 16:
		var a := i*TAU/16.
		var foot := Vector3(midpoint+5.6*sin(a),-12.2,4.4*cos(a))
		var toe := Vector3(midpoint+1.19*sin(a),-1.09+.35*sin(a*5.),.88*cos(a))
		var radius := 1.57+.32*cos(a*7.)
		var mid := foot.lerp(toe,.5)
		p.ball(mid,Vector3(radius,6.1,radius),TONES[i%8],0,a,-.357)
		p.ball(toe+Vector3.DOWN*.42,Vector3(.826,.81,.774),TONES[(i+4)%8],0,a)

func _holds(p: Paint, s: Dictionary):
	var palette := [["119c99","58edcd"],["db4c25","ffae37"],["5954ce","c4a1fe"]]
	for i in s.holds.size():
		var at: Vector3 = s.holds[i]
		var pair: Array = palette[s.route]
		if i in s.finish:
			pair = ["dd832b","ffec47"]
		elif i in s.belay:
			pair = ["9d3457","ff6e81"]
		var angle := _rand(-.19,.19)
		p.ball(at+Vector3(0,-.024,-.082),Vector3(.124,.083,.135),"4e3f44",angle)
		p.ball(at+Vector3(0,-.008,-.053),Vector3(.117,.078,.117),pair[0],angle,0,0,1)
		p.ball(at+Vector3(0,.024,-.032),Vector3(.116,.051,.107),pair[1],angle,0,0,1)
		p.ball(at+Vector3(0,-.006,.061),Vector3(.02,.02,.008),"212c37")
		p.ball(at+Vector3(0,-.003,.068),Vector3(.011,.011,.005),"ced7d1")
		if i in s.belay or i in s.finish:
			for dir in [-1.,1.]:
				p.rod(at+Vector3(dir*.041,.092,.026),at+Vector3(0,.13,.026),.012,"fff1bc")
	# Two bolted anchors, a pulley and its return line.
	for sign_x in [-1.,1.]:
		var bolt := anchor + Vector3(.156*sign_x,-.014,-.43)
		p.rod(bolt,bolt+Vector3.DOWN*.147,.049,"274352")
		p.rod(bolt,anchor,.021,"91b4b7")
	p.rod(anchor+Vector3.LEFT*.061,anchor+Vector3.RIGHT*.061,.083,"24404b")
	p.rod(anchor+Vector3.LEFT*.068,anchor+Vector3.RIGHT*.068,.052,ROPE)
	p.rod(anchor,Vector3(left+.167,edge-.156,incline+.216),.013,"e97836")
	p.rod(Vector3(left+.167,edge-.156,incline+.216),Vector3(left+.167,-.025,.227),.013,"e97836")

func _deck(p: Paint):
	var center := Vector3((left+right)*.5,-.082,1.04)
	var width := right-left+.85
	for i in 13:
		p.box(center+Vector3(0,0,(i-6.)*.184),Vector3(width,.126,.176),["be8d61","cba175","a7795c"][i%3])
	for x in [left-.309,right+.309]:
		p.box(Vector3(x,-.182,1.04),Vector3(.092,.106,2.38),"744942")
		p.rod(Vector3(x,-.186,2.1),Vector3(x,-1.96,-.319),.075,"785141")
		for i in 3:
			var at := Vector3(x,-.02,.298+.849*i)
			p.rod(at,at+Vector3.UP*.764,.048,"70463c")
			p.rod(at+Vector3.UP*.599,at+Vector3.UP*.715,.052,"f9ba50")
			if i < 2:
				p.rod(at+Vector3.UP*.659,at+Vector3(0,.659,.849),.019,"ffdd91")
	for i in 2:
		var at := Vector3(.0,.021,.642+i*.443)
		p.box(at,Vector3(1.48,.066,.433),"154152")
		p.box(at+Vector3.UP*.036,Vector3(1.456,.019,.404),"379996")
		p.box(at+Vector3(.57,.047,0),Vector3(.059,.008,.41),"ffe097")

func _foliage(p: Paint):
	for i in range(24):
		var x := (left-_rand(.0,.18)) if i % 2 == 0 else (right+_rand(.0,.18))
		var y := _rand(.05,edge-.06)
		var at := Vector3(x,y,_front(y)+.075)
		p.ball(at,Vector3(.147,.089,.133),"616d3d")
		for k in 6:
			var a := _rand(-1.27,1.27)
			var side := Vector3(-sin(a),cos(a),0)
			p.ball(at+side*.105,Vector3(.041,_rand(.112,.215),.036),FERN[(i+k)%4],a,_rand(-.4,.4))
		if i%3 == 0:
			p.ball(at+Vector3(.041,.14,.061),Vector3.ONE*.038,"ffd656")
	for i in 17:
		var a := TAU*i/17.
		var at := summit+Vector3(1.11*sin(a),-.033,.747*cos(a)) * _rand(.87,1.008)
		if absf(at.x-summit.x)<.681 or (at.z > summit.z+.395 and absf(at.x-summit.x)<.925):
			continue
		p.ball(at,Vector3(.232,.084,.152),"7c9544")
		for j in 5:
			var base := at+Vector3(.045*(j-2.),.052,.021*sin(j))
			p.ball(base,Vector3(.046,_rand(.083,.165),.042),FERN[(i+j)%4],_rand(-1.,1.))
			if j == 1 or j == 3:
				p.ball(base+Vector3.UP*.125,Vector3.ONE*.042,"ffc234" if i%2 else "fff5bc")
	for i in 11:
		var at := summit+Vector3(_rand(-.857,.879),.001,_rand(-.493,.584))
		p.ball(at,Vector3(.054,.019,.036),LIP[i%3],0,_rand(-.14,.38))

func _flag(root: Node3D, p: Paint):
	var base := summit + Vector3(1.011,0,-.139)
	p.rod(base,base+Vector3.UP*2.03,.027,"4b3334")
	p.rod(base,base+Vector3.UP*.34,.047,"ce7743")
	p.ball(base+Vector3.UP*2.034,Vector3.ONE*.063,"fdb236")
	p.finish(root,"TrailMarker")
	for i in 12:
		var x := i*.068
		for j in 3:
			var y := j*.148
			var tint := "ef4326"
			if j == 1 and i >= 3 and i <= 8:
				tint = "ffcf3a"
			if i == 1:
				tint = "fff2be"
			var a := Vector3(x,y,0)
			var b := Vector3(x+.068,y,0)
			p.quad(a,b,b+Vector3.UP*.148,a+Vector3.UP*.148,tint,Vector3.BACK)
	banner = p.finish(root,"WindFlag")
	banner.position = base+Vector3.UP*1.484
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("flag.gdshader")
	banner.material_override = fabric

func sync(m: Dictionary, climber):
	var t: float = .0 if m.calm else m.clock
	material.set_shader_parameter("wind",t)
	var body: Vector3 = climber.rig.transform * climber.hip
	material.set_shader_parameter("pelvis",body)
	banner.material_override.set_shader_parameter("clock",t)
	contact.visible = m.phase == "summit" and m.crest > .542
	contact.position = Vector3(body.x,edge+.009,body.z)
	lines.visible = m.phase != "summit" or m.crest < .746
	if not lines.visible:
		return
	var start: Vector3 = climber.rig.transform * climber.buckle
	if m.phase == "summit":
		start = start.lerp(anchor+Vector3.DOWN*.024,smoothstep(.602,.746,m.crest))
	var a := start
	var sway: float = .037*sin(t*2.58)
	var arc: float = .324+.079*sin(t*2.12)
	if m.falling:
		arc *= .32
	var tension := minf(1.,start.distance_to(anchor)*1.48)
	for i in 18:
		var u := (i+1.)/18.
		var b := start.lerp(anchor,u) + Vector3(.343+sway,-.064,arc)*sin(PI*u)*tension
		var delta := b-a
		var axis := Basis(Quaternion(Vector3.UP,delta.normalized()))
		lines.multimesh.set_instance_transform(i,Transform3D(axis.scaled_local(Vector3(.027,delta.length()+.003,.027)),(a+b)*.5))
		a = b
