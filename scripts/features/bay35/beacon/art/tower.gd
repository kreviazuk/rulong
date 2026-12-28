extends RefCounted

const BRASS = "c17b3da0"
const GOLD = "ffbd68a0"
const IRON = "264959"
const OAK = "783b2b"
const TREADS = 40
const ARC = TAU * 1.3
const FLOOR = 11.4
const LAMP = Vector3(0.,13.55,0.)
const CRANK = Vector3(-0.22,12.54,1.14)
var inside: Node3D
var housing: Node3D
var deck: Node3D
var lens: Node3D
var wheel: Node3D
var dial: Node3D
var handle: Node3D
var scope: Node3D

static func polar(a:float, y:float, radius:float) -> Vector3:
	return Vector3(radius*sin(a),y,radius*cos(a))

static func stair(t:float, r:float) -> Vector3:
	return polar((t-1.)*ARC,2.2+9.2*t,r)

func _staircase(b):
	b.drum(Vector3(0,2.13,0),3.7,.14,OAK,48)
	b.drum(Vector3(0,6.76,0),.51,9.2,IRON,32)
	for i in 12:
		b.drum(Vector3(0,2.24+.82*i,0),.555,.094,BRASS,24)
	# Solid wedge treads with brass nosings, turned balusters and twin spiral rails.
	for i in TREADS:
		var t := float(i)/TREADS
		var u := float(i+1)/TREADS
		var a := stair(t,.47)
		var c := stair(t,2.72)
		var d := stair(u,2.72) - Vector3.UP*.23
		var e := stair(u,.47) - Vector3.UP*.23
		b.face(a,c,d,e,["c58048","d49352","a76840"][i%3])
		b.face(a-Vector3.UP*.23,c-Vector3.UP*.23,d-Vector3.UP*.23,e-Vector3.UP*.23,"734638")
		b.face(a,c,c-Vector3.UP*.231,a-Vector3.UP*.231,OAK)
		b.face(c,d,d-Vector3.UP*.231,c-Vector3.UP*.231,"523a32")
		b.link(a,c,.029,GOLD)
		for r in [.88,2.70]:
			var p := stair(t,r)
			var top := p + Vector3.UP*.9
			b.link(p,top,.033,IRON)
			b.drum(p+Vector3.UP*.081,.066,.156,BRASS,8)
			b.link(top,stair(u,r)+Vector3.UP*.9,.061,BRASS)
			b.egg(top,Vector3.ONE*.08,GOLD,Vector3.ZERO,true)
	for k in 20:
		var a := TAU*k/20
		b.frame = Transform3D(Basis(Vector3.UP,a), Vector3.ZERO)
		b.box(Vector3(0,6.75,3.68),Vector3(1.19,9.4,.16),"acbcba" if k%2 else "bfc5bb")
		b.box(Vector3(.55,6.75,3.54),Vector3(.08,9.45,.14),IRON)
		for y in [2.4,5.45,8.51,11.12]:
			b.box(Vector3(0,y,3.55),Vector3(1.17,.15,.19),"2d5c67")
		for y in [3.94,6.96,9.94]:
			if k%4 == 0:
				b.link(Vector3(0,y,3.58),Vector3(0,y,3.40),.471,BRASS,24)
				b.link(Vector3(0,y,3.38),Vector3(0,y,3.39),.392,"184567",24)
				b.link(Vector3(-.39,y,3.36),Vector3(.39,y,3.36),.022,BRASS)
				b.link(Vector3(0,y-.39,3.36),Vector3(0,y+.39,3.36),.022,BRASS)
				for q in 10:
					b.egg(Vector3(.437*cos(q*TAU/10),y+.437*sin(q*TAU/10),3.387),Vector3.ONE*.023,GOLD,Vector3.ZERO,true)
			elif k%4 == 2:
				b.box(Vector3(0,y,3.48),Vector3(.39,.73,.18),IRON)
				b.drum(Vector3(0,y,3.30),.135,.47,"ffd37d33")
				for h in [y-.24,y+.24]:
					b.drum(Vector3(0,h,3.30),.186,.08,BRASS)
				b.drum(Vector3(0,y+.36,3.30),.221,.21,BRASS,-12)
				for x in [-.104,.104]:
					b.link(Vector3(x,y-.23,3.19),Vector3(x,y+.23,3.19),.012,IRON)
			else:
				b.box(Vector3(0,y-1.23,3.519),Vector3(1.1,.28,.087),"356471")

func _outside(b):
	b.drum(Vector3(0,6.1,0),3.76,10.6,"fff4d9",40)
	for h in [2.7,7.54,10.72]:
		b.drum(Vector3(0,h,0),3.785,1.66 if h<10. else .61,"cd4842",40)
	for k in 8:
		b.frame = Transform3D(Basis(Vector3.UP,k*PI/4.), Vector3.ZERO)
		for y in [4.98,9.14]:
			b.box(Vector3(0,y,3.76),Vector3(.89,1.43,.17),IRON)
			b.box(Vector3(0,y,3.86),Vector3(.68,1.22,.09),"ffbd6130")
			b.box(Vector3(0,y,3.93),Vector3(.059,1.26,.06),IRON)
			b.box(Vector3(0,y,3.93),Vector3(.68,.068,.06),IRON)
		b.link(Vector3(0,9.9,3.71),Vector3(0,11.34,4.85),.118,IRON)

func _lantern_room(b):
	b.drum(Vector3(0,11.27,0),5.16,.24,IRON,48)
	b.drum(Vector3(0,11.38,0),5.13,.052,BRASS,48)
	b.drum(Vector3(0,11.41,0),4.99,.028,"946049",48)
	b.drum(Vector3(0,11.44,0),1.47,.055,"452e32",40)
	b.drum(Vector3(0,11.47,0),1.36,.075,BRASS,40)
	b.drum(Vector3(0,11.98,0),.92,.98,IRON,32)
	for y in [11.54,12.34,12.49]:
		b.drum(Vector3(0,y,0),1.01,.094,BRASS,36)
	for i in 36:
		var a := TAU*(i+.5)/36.
		b.frame = Transform3D(Basis(Vector3.UP,a), Vector3.ZERO)
		b.box(Vector3(0,11.462,1.222),Vector3(.03,.015,.14),"ffd68b35")
		if i%3 == 0:
			b.drum(Vector3(0,11.94,.956),.06,.78,BRASS,10)
		b.drum(Vector3(0,11.99,4.95),.037,1.18,IRON,8)
		b.drum(Vector3(0,11.52,4.95),.074,.21,BRASS,8)
		if i%3 == 1:
			b.drum(Vector3(0,13.49,3.41),.063,4.27,IRON,10)
			b.drum(Vector3(0,11.8,3.41),.15,.81,BRASS,10)
			b.link(Vector3(0,15.51,3.44),Vector3(0,17.36,.14),.086,BRASS)
	b.frame = Transform3D.IDENTITY
	for h in [11.86,12.51]:
		b.loop(Vector3(0,h,0),Vector3.UP,4.95,.044 if h<12. else .068,BRASS,48)
	for h in [11.62,15.52,15.75]:
		b.loop(Vector3(0,h,0),Vector3.UP,3.42,.138,IRON,36)
	b.drum(Vector3(0,17.43,0),.57,.26,IRON)
	b.drum(Vector3(0,18.25,0),.049,1.82,BRASS)
	b.egg(Vector3(0,19.15,0),Vector3.ONE*.171,GOLD)
	b.box(Vector3(.463,18.62,0),Vector3(.92,.49,.055),"d44c3b")

func _glass(b):
	for k in 12:
		var a := TAU*(k+.5)/12.
		var u := a+PI/6.
		b.face(polar(a,11.59,3.415),polar(u,11.59,3.415),polar(u,15.55,3.415),polar(a,15.55,3.415),"668898")
		b.face(polar(a,15.55,3.415),polar(u,15.55,3.415),polar(u,17.38,.16),polar(a,17.38,.16),"95baae")

func _prisms(b):
	for j in 13:
		var y := (j-6)*.144
		var r := 1.065-y*y*.236
		b.drum(Vector3(0,y,0),r,.113,"ffd97935" if j%2 else "fff1a235",48)
		b.drum(Vector3(0,y-.066,0),r+.014,.022,"dd8c4298",48)
	for h in [-1.,1.]:
		b.drum(Vector3(0,h,0),.99,.123,BRASS,48)
	for i in 12:
		b.link(polar(i*PI/6.,-.99,1.085),polar(i*PI/6.,.99,1.085),.038,BRASS)
		b.egg(polar(i*PI/6.,.97,1.085),Vector3.ONE*.072,GOLD,Vector3.ZERO,true)
	b.link(Vector3(0,0,-.89),Vector3(0,0,-1.19),.68,BRASS,32)
	b.link(Vector3(0,0,-1.2),Vector3(0,0,-1.22),.558,"ffffd831",32)
	b.loop(Vector3(0,0,-1.235),Vector3.FORWARD,.516,.021,"fff2a527")

func _console(b):
	b.loop(Vector3.ZERO,Vector3.BACK,.42,.046,BRASS,40)
	b.loop(Vector3.ZERO,Vector3.BACK,.36,.013,GOLD,36)
	for k in 6:
		var a := TAU*k/6.
		var p := Vector3(.416*cos(a),.416*sin(a),0.)
		b.link(Vector3.ZERO,p,.024,GOLD)
		b.egg(p,Vector3.ONE*.06,BRASS)
		b.link(p,p+Vector3.BACK*.124,.035,OAK)
	b.link(Vector3.FORWARD*.33,Vector3.BACK*.08,.097,BRASS,16)
	b.link(Vector3.BACK*.08,Vector3.BACK*.092,.062,GOLD,12)

func build(b,parent):
	inside = b.fixed(parent,"Spiral stair","stairs",_staircase)
	_outside(b)
	housing = b.finish(parent,"Whitewashed masonry")
	deck = b.fixed(parent,"Gallery","gallery",_lantern_room)
	_glass(b)
	var glass = b.finish(deck,"Glazed cupola")
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("92ccc51f")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = mat
	_prisms(b)
	lens = b.finish(deck,"Fresnel")
	lens.position = LAMP
	_console(b)
	wheel = b.finish(deck,"Traverse")
	wheel.position = CRANK
	b.link(Vector3.FORWARD*.29,Vector3.BACK*.077,.18,BRASS,24)
	b.link(Vector3.BACK*.077,Vector3.BACK*.091,.145,"fcde9832",24)
	b.link(Vector3.BACK*.101,Vector3(0,.129,.101),.015,"862b2c")
	dial = b.finish(deck,"Range")
	dial.position = CRANK + Vector3(.78,-.15,-.21)
	b.link(Vector3.ZERO,Vector3.BACK*.39,.044,BRASS)
	b.egg(Vector3.BACK*.4,Vector3.ONE*.078,"be4034")
	handle = b.finish(deck,"Signal")
	handle.position = CRANK + Vector3(-.74,-.17,-.31)
	b.drum(Vector3(0,-.59,0),.062,1.42,BRASS)
	b.link(Vector3.BACK*.38,Vector3.FORWARD*.54,.123,BRASS,18)
	b.link(Vector3.FORWARD*.32,Vector3.FORWARD*.63,.165,IRON,18)
	b.link(Vector3.FORWARD*.62,Vector3.FORWARD*.69,.172,GOLD,18)
	b.link(Vector3.BACK*.33,Vector3.BACK*.59,.079,IRON,14)
	b.loop(Vector3.BACK*.59,Vector3.BACK,.072,.011,BRASS)
	scope = b.finish(deck,"Telescope")
	scope.position = Vector3(-1.78,12.76,-4.31)
	scope.rotation = Vector3(-.21,-.36,0.)
