extends RefCounted

# A miniature archipelago. The coast and its transport graph are untouched.
const Paint = preload("palette.gd")
const WATER := -12.0
const WALLS := ["ffedbe","faca80","f9d9bf","b5ddda"]
const ROOFS := ["b74c41","4d6b80","cd6743"]
var random := RandomNumberGenerator.new()
var clouds: Node3D
var tide: Node3D
var high := false
var windows := ""

func build(root: Node3D, p: Paint, quality: int, night: bool):
	random.seed = 4903
	high = quality > 0
	windows = "ffd46b" if night else "397187"
	_horizon(p)
	for i in 23:
		var a := i*TAU/23.
		var origin := Vector3(sin(a),0,cos(a))*random.randf_range(65.,105.)
		origin.y = WATER
		var height := random.randf_range(9.,23.)
		if origin.z < -28.:
			# Leave a clear channel beyond the suspension bridge.
			origin.z -= 46.
			height = 6.8 + height*.29 + absf(sin(a))*4.
		_ridge(p,origin,height,random.randf_range(9.,21.),false)
	for i in 13:
		var a := i*TAU/13.
		var origin := Vector3(sin(a),0,cos(a))*random.randf_range(26.,42.)
		origin.y = WATER
		if origin.z < -18:
			continue
		_ridge(p,origin,random.randf_range(7.,18.),random.randf_range(6.,13.),false)
	p.finish(root,"FirRidges",false)
	_harbour(p)
	p.finish(root,"CoastalVillage",false)
	_sea(p)
	tide = p.finish(root,"SeaFoam",false)
	for i in (24 if high else 16):
		var a := TAU * i / (24. if high else 16.)
		var origin := Vector3(91*sin(a),random.randf_range(12.,31.),91*cos(a))
		var width := random.randf_range(5.,18.)
		p.ball(origin,Vector3(width,1.19,4.),"fff3cf")
		for j in 3:
			p.ball(origin+Vector3((j-1.)*width*.38,1.2,0),Vector3(width*.37,random.randf_range(1.4,4.),3.2),"fff7e6")
	clouds = p.finish(root,"TradeWinds",false)

func sync(t: float):
	tide.position.x = .38*sin(t*.71)
	clouds.rotation.y = t*.0031

func _horizon(p: Paint):
	for i in 38:
		var a := i*TAU/38.
		var origin := Vector3(131*sin(a),WATER,131*cos(a))
		var height := random.randf_range(22.,43.)
		if origin.z < -45.:
			origin.z -= 29.
			height = 8. + height*.42 + absf(sin(a))*5.
		_ridge(p,origin,height,random.randf_range(24.,38.),true)
	p.box(Vector3(0,WATER-.13,0),Vector3(402.,.26,402.),"138daa")

func _ridge(p: Paint, origin: Vector3, height: float, size: float, snow: bool):
	var n := 9
	var peak := origin+Vector3(.27*size,height,-.13*size)
	var base := []
	var rim := []
	for j in n:
		var theta := j * TAU/n
		var dir := Vector3(sin(theta),0,cos(theta))
		var point := origin+dir*size*random.randf_range(.79,1.16)+Vector3.DOWN*.19
		base.append(point)
		rim.append(point.lerp(peak,random.randf_range(.53,.83)) + dir*size*.101)
	for j in n:
		var k := (j+1)%n
		var tone: String = "537799" if snow else ["327f71","498e74","337377"][j%3]
		p.quad(base[j],base[k],rim[k],rim[j],tone)
		p.face(rim[j],rim[k],peak,"e6f0ef" if snow else "75a964")
		if not snow:
			p.quad(base[j],base[k],base[k].lerp(rim[k],.081),base[j].lerp(rim[j],.081),"ead391")
			if high or j%2 == 0:
				_fir(p,base[j].lerp(rim[j],.55)-Vector3.UP*.42,random.randf_range(1.6,3.4))

func _fir(p: Paint, at: Vector3, height: float):
	for row in 2:
		var bottom := at+Vector3.UP*row*height*.292
		var vertex := bottom+Vector3.UP*height*.734
		var w := (.31-row*.06)*height
		for j in 5:
			var a := j*TAU/5.
			var b := (j+1)*TAU/5.
			p.face(bottom+Vector3(w*sin(a),0,w*cos(a)),bottom+Vector3(w*sin(b),0,w*cos(b)),vertex,"12565c" if row==0 else "247061")

# Low, terraced headlands. The sand extends a little farther on the
# waterline than the grassy rim, so the houses meet solid ground.
func _headland(p: Paint, at: Vector3, width: float, depth: float):
	var outline := []
	var rings := [
		[1.15,-.19,"79cace"],[1.08,.085,"f3d9a1"],
		[1.,.521,"b8a078"],[.932,1.85,"8aaa56"],[.885,2.31,"79ae62"]
	]
	for i in 17:
		var a := TAU*i/17.
		outline.append(Vector3(width*sin(a),0,depth*cos(a))*random.randf_range(.947,1.067))
	for i in outline.size():
		var prev: Vector3 = outline[i-1]
		var next: Vector3 = outline[i]
		for k in range(1,rings.size()):
			var lower: Array = rings[k-1]
			var upper: Array = rings[k]
			var a := at + Vector3.UP*float(lower[1])
			var b := at + Vector3.UP*float(upper[1])
			p.quad(a+prev*lower[0],a+next*lower[0],b+next*upper[0],b+prev*upper[0],lower[2],prev.normalized()+Vector3.UP)
		var center := at + Vector3.UP*2.31
		p.face(center,center+prev*.885,center+next*.885,"79ae62")

func _cottage(p: Paint, at: Vector3, h: float, i: int):
	var top := at+Vector3.UP*h
	var roof: String = ROOFS[i%3]
	p.box(at+Vector3.UP*(h*.5),Vector3(2.73,h+.08,2.63),WALLS[i%4])
	for side in [-1.,1.]:
		p.box(top+Vector3(side*.752,.28,0),Vector3(1.742,.184,3.),roof,-.471*side)
		p.face(top+Vector3(-1.36,0,1.29*side),top+Vector3(1.36,0,1.29*side),top+Vector3(0,.669,1.29*side),
				WALLS[i%4],Vector3.BACK*side)
		p.box(top+Vector3(side*.681,-1.,1.349),Vector3(.691,.773,.11),windows)
		if h > 4.:
			p.box(top+Vector3(side*.681,-2.473,1.349),Vector3(.691,.727,.11),windows)
	p.box(at+Vector3(0,.625,1.335),Vector3(.683,1.32,.09),"614c49")
	if i%3 == 0:
		p.box(top+Vector3(.825,.522,-.608),Vector3(.401,1.18,.476),"975044")

func _harbour(p: Paint):
	for sign_x in [-1.,1.]:
		var at := Vector3(sign_x*38.,WATER,-78.)
		_headland(p,at,17.,10.6)
		for row in 2:
			for col in 6:
				var x := col*3.83-9.61
				var plot := at+Vector3(x,2.31,4.03-6.08*row)
				var h := random.randf_range(2.86,4.16)+row*random.randf_range(2.1,5.)
				_cottage(p,plot,h,row*7+col)
		for j in range(13):
			var x: float = (j-6.)*2.04
			_fir(p,at+Vector3(x,2.27,-5.61+.016*x*x),random.randf_range(4.2,8.7))
			if j%3 == 0:
				_fir(p,at+Vector3(x,2.3,6.31-.017*x*x),random.randf_range(2.,4.18))
		for j in range(18):
			var x: float = j*1.54-13.
			var foot := at+Vector3(x,random.randf_range(.057,.428),9.43*sqrt(maxf(.0,1.-x*x/289.)))
			p.ball(foot,Vector3(1.42,1.021,1.16),"75878a" if j%2==0 else "897f76")
	# Suspension bridge with two gently curved main cables and truss piers.
	p.box(Vector3(0,-9.,-78.),Vector3(57.,.58,2.64),"ae463c")
	p.box(Vector3(0,-8.67,-78.),Vector3(57.,.175,2.64),"ffd8a5")
	for sign_x in [-1.,1.]:
		var x: float = sign_x*14.
		p.box(Vector3(x,WATER+.4,-78.),Vector3(2.3,1.25,4.55),"81999e")
		for z in [-79.2,-76.8]:
			p.box(Vector3(x,-4.93,z),Vector3(.766,14.14,.773),"ef5138")
			p.box(Vector3(x,2.271,z),Vector3(.836,.46,.828),"ffe8a6")
			p.rod(Vector3(x,1.92,z),Vector3(sign_x*27.,-8.59,z),.102,"ffa45b")
		for j in 3:
			p.box(Vector3(x,-6.44+3.83*j,-78.),Vector3(.74,.519,3.02),"d54634")
	for i in range(-14,14):
		var a := Vector3(i,-6.41+.0425*i*i,-76.7)
		var b := Vector3(i+1,-6.41+.0425*(i+1)*(i+1),-76.7)
		p.rod(a,b,.115,"f77549")
		p.rod(a,Vector3(i,-8.63,-76.7),.059,"f6af6d")
	# A striped lighthouse watches over the fleet.
	var foot := Vector3(-17.,WATER,-45.)
	_headland(p,foot,5.42,3.917)
	for i in 5:
		_fir(p,foot+Vector3(-3.925+i*.605,2.23,.65),random.randf_range(1.67,3.26))
	for i in 5:
		p.rod(foot+Vector3.UP*(2.+i*1.72),foot+Vector3.UP*(3.72+i*1.72),1.1-i*.102,"fff9db" if i%2==0 else "e84f3b")
	p.rod(foot+Vector3.UP*10.5,foot+Vector3.UP*10.89,1.11,"274460")
	p.rod(foot+Vector3.UP*10.89,foot+Vector3.UP*11.79,.642,"ffe581")
	p.ball(foot+Vector3.UP*11.81,Vector3(.861,.47,.861),"de4733")
	p.box(foot+Vector3(3.6,.65,2.28),Vector3(5.4,.26,1.11),"bf7954")
	for i in 4:
		p.rod(foot+Vector3(3.23+i,.015,2.28),foot+Vector3(3.23+i,.96,2.28),.08,"6a493a")
	var fleet := [
		Vector3(-26.,WATER,-57.),Vector3(-12.,WATER,-63.),Vector3(-4.,WATER,-55.),
		Vector3(6.,WATER,-64.),Vector3(11.,WATER,-57.),Vector3(17.,WATER,-43.),
		Vector3(24.,WATER,-53.),Vector3(25.,WATER,-39.),Vector3(-20.,WATER,-33.)
	]
	for i in fleet.size():
		var at: Vector3 = fleet[i]+Vector3.UP*.14
		var h := 2.8 if i%2 == 0 else 3.57
		p.ball(at,Vector3(1.335,.389,.479),"184c69")
		p.ball(at+Vector3.UP*.196,Vector3(1.282,.255,.462),"fff8d3")
		p.rod(at,at+Vector3.UP*h,.043,"4a5462")
		p.face(at+Vector3.UP*.6,at+Vector3.UP*h,at+Vector3(.966,.6,.01),"fff6d5",Vector3.BACK)
		p.face(at+Vector3.UP*.6,at+Vector3.UP*(h*.89),at+Vector3(-.922,.6,.01),"ec653b" if i%2 else "efad37",Vector3.BACK)
		p.face(at+Vector3.UP*h,at+Vector3.UP*(h-.297),at+Vector3(-.651,h-.163,0),"e64b26",Vector3.BACK)
		p.face(at+Vector3(0,-.089,.567),at+Vector3(0,-.089,-.567),at+Vector3(-3.77,-.069,0),"9bded7")

func _sea(p: Paint):
	var foam := ["a3edeb","56cdd5","36bdc1","78dacf","3cbacd"]
	for i in (460 if high else 162):
		var at := Vector3(random.randf_range(-65.,65.),WATER+.041,random.randf_range(-72.,44.))
		var reach := Vector3(random.randf_range(.18,1.1),0,random.randf_range(-.135,.135))
		var depth := Vector3.BACK*random.randf_range(.04,.13)
		p.quad(at-reach,at-depth,at+reach,at+depth,foam[i%5])
