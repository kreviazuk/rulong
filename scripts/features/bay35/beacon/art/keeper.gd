extends RefCounted

const Tower = preload("tower.gd")
const COAT = "fcae32"
const WOOL = "246078"
const HAIR = "422e31"
const BOOT = "273242"
const BRASS = "e8993ca0"
var body: Node3D
var head: Node3D
var legs := []
var arms := []
var gloves := []
var sleeves := []

func build(b,parent):
	b.egg(Vector3(0,.67,0),Vector3(.242,.334,.194),COAT)
	b.drum(Vector3(0,.52,0),.223,.052,"ffdb76")
	b.link(Vector3(0,.51,.175),Vector3(0,.87,.175),.015,"ca672a")
	for i in 3:
		b.egg(Vector3(.033,.58+i*.102,.191),Vector3.ONE*.019,BRASS)
	b.loop(Vector3(0,.907,0),Vector3.UP,.185,.062,WOOL,16)
	body = b.finish(parent,"Keeper")
	b.egg(Vector3.ZERO,Vector3(.321,.306,.288),"ffd1a7")
	b.egg(Vector3(0,.046,-.073),Vector3(.342,.317,.291),HAIR)
	for side in [-1.,1.]:
		b.egg(Vector3(.305*side,-.044,.003),Vector3(.066,.083,.051),"ef9677")
		b.egg(Vector3(.114*side,-.019,.259),Vector3(.039,.058,.032),"301f24")
		b.egg(Vector3(.114*side+.009,.003,.284),Vector3.ONE*.013,"ffffff27")
		b.egg(Vector3(.165*side,-.09,.229),Vector3(.048,.024,.018),"f48b79")
		b.link(Vector3(.046*side,-.106,.265),Vector3(0.,-.12,.266),.009,"ae5143")
		b.egg(Vector3(.276*side,.087,.11),Vector3(.063,.148,.075),HAIR,Vector3(0,0,.16*side))
	for i in 7:
		var x := (i-3)*.073
		b.egg(Vector3(x,.182,.221-.085*absf(x)*4.),Vector3(.054,.098,.054),"684438" if i%2 else HAIR,Vector3(0.,0.,-.46))
	b.egg(Vector3(0,.225,-.018),Vector3(.354,.16,.339),WOOL)
	b.drum(Vector3(0,.215,-.008),.363,.096,BOOT,24)
	b.egg(Vector3(0,.161,.231),Vector3(.291,.025,.211),WOOL)
	b.link(Vector3(0,.218,.343),Vector3(0,.218,.371),.064,BRASS,12)
	head = b.finish(body,"Watch cap")
	head.position = Vector3(0.,1.22,.009)
	for side in [-1.,1.]:
		b.link(Vector3.ZERO,Vector3.DOWN*.335,.093,WOOL,10)
		b.drum(Vector3(0,-.303,0),.108,.19,BOOT,12)
		b.egg(Vector3(0,-.383,.043),Vector3(.113,.082,.151),BOOT)
		var leg = b.finish(body,"Boot")
		leg.position = Vector3(.122*side,.455,0.)
		legs.append(leg)
		_sleeve(b)
		var arm = b.finish(body,"Sleeve")
		arm.position = Vector3(.224*side,.82,0.)
		arms.append(arm)
		_mitt(b,side)
		var glove = b.finish(arm,"Wool glove")
		glove.position.y = -.393
		_sleeve(b)
		sleeves.append(b.finish(parent,"Oilskin"))
		_mitt(b,side)
		gloves.append(b.finish(parent,"Operator"))

func _sleeve(b):
	b.egg(Vector3(0,-.157,0),Vector3(.102,.212,.116),COAT)
	b.drum(Vector3(0,-.305,0),.108,.075,"fed86b")
	b.drum(Vector3(0,-.343,0),.102,.046,WOOL)

func _mitt(b,side):
	b.egg(Vector3.ZERO,Vector3(.097,.124,.109),WOOL)
	b.egg(Vector3(.069*side,.013,.047),Vector3(.051,.079,.061),"418098")

func move(mode,t:float,tower,clock:float):
	body.visible = mode=="stairs"
	var gait := sin(t*Tower.TREADS*PI)
	var walk := smoothstep(0.,.04,t) * (1.-smoothstep(.96,1.,t))
	body.position = Tower.stair(t,1.74) + Vector3.UP*(absf(gait)*.092+.018)
	body.rotation.y = (t-1.)*Tower.ARC+PI*.5
	head.rotation.y = .28+.12*sin(clock*1.76)
	head.rotation.x = -.081-.051*sin(clock*2.)
	for i in 2:
		var side := 2.*i-1.
		legs[i].rotation.x = gait*walk*side*.66
		arms[i].rotation = Vector3(-gait*walk*side*.63-.12,0.,side*.093)
		sleeves[i].visible = mode=="room"
		gloves[i].visible = mode=="room"
		if mode!="room":
			continue
		var grip:Vector3 = tower.wheel.transform*Vector3(.415,0.,.097) if i==1 else tower.handle.transform*Vector3.BACK*.39
		var elbow := Vector3(side*.51-.27,11.79,2.08)
		var span := elbow-grip
		var basis := Basis(Quaternion(Vector3.UP,span.normalized()))
		sleeves[i].transform = Transform3D(basis.scaled_local(Vector3(1.24,span.length()/.4,1.24)),elbow)
		gloves[i].transform = Transform3D(basis,grip)
