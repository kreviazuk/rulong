extends RefCounted

const LIGHTS = {"blue":"22c7ff", "amber":"ffab2c", "red":"ff3840"}
const CABIN = "ffe39932"
const TAR = "163048"
const COPPER = "9e7048a0"

func _village(b,rng:RandomNumberGenerator):
	for i in 72:
		var angle := i*TAU/72.
		var radius := rng.randf_range(119.,156.)
		var h := rng.randf_range(3.,11.8) * (0.42 if cos(angle)<-.66 else 1.)
		var p := Vector3(radius*sin(angle),-.9,radius*cos(angle))
		b.egg(p,Vector3(32.,h,25.),"2a4764" if i%2 else "506582",Vector3.ZERO,true)
		if (i%12)<4:
			continue
		for k in rng.randi_range(1,3):
			var at := p*.86+Vector3(7.*k,rng.randf_range(1.28,3.),0.)
			b.box(at,Vector3(4.9,4.4,5.6),"6b7783")
			b.drum(at+Vector3.UP*3.,4.3,2.9,"463f5c",-4)
			if i%4 != 1:
				b.box(at+Vector3.UP*.47,Vector3(4.98,.36,5.67),CABIN)

func _shore(b):
	var rng := RandomNumberGenerator.new()
	rng.seed = 3604
	_village(b,rng)
	for i in 21:
		var p := Vector3(rng.randf_range(-7.,6.),-.3,rng.randf_range(-4.,6.))
		b.egg(p,Vector3(4.,rng.randf_range(1.1,2.6),4.),"506074",Vector3.ZERO,true)
	for i in 7:
		var p := Vector3(rng.randf_range(-1.8,1.8),-.4,-32.+rng.randf_range(-1.,1.))
		b.egg(p,Vector3(1.41,2.+.46*i,1.97),"37485e" if i%2 else "52637b",Vector3(0,0,.17*i-.5),true)
	b.drum(Vector3(0,2.,-32.),1.73,6.9,"38455d",-7)
	# Timber wharf leaves a clear slip for both vessels.
	b.box(Vector3(14.,.47,-16.7),Vector3(15.,.52,3.),"5a3840")
	for j in 51:
		b.box(Vector3(6.5+.298*j,.776,-16.7),Vector3(.285,.12,3.12),"ab7149" if j%2 else "995e3c")
	for j in 7:
		for side in [-1,1]:
			var p := Vector3(7.+j*2.33,.4,-16.7+1.51*side)
			b.drum(p,.144,1.72,TAR,10)
			b.drum(p+Vector3.UP*.75,.16,.11,COPPER,10)
			if j%3 == 0 and side == -1:
				b.drum(p+Vector3.UP*1.54,.078,1.8,TAR,8)
				b.drum(p+Vector3.UP*2.47,.156,.54,"ffda7910",8)
				b.drum(p+Vector3.UP*2.88,.36,.33,COPPER,-8)
	var ramp := Vector3(5.4,0.,-11.2)
	var pivot := Vector3(2.3,.76,-4.3)
	var yaw := atan2(ramp.x,ramp.z)
	b.frame = Transform3D(Basis(Vector3.UP,yaw),pivot)
	b.box(Vector3(0.,-.22,6.3),Vector3(1.7,.34,12.6),"764336")
	for i in 8:
		for x in [-.78,.78]:
			b.drum(Vector3(x,0.,1.75*i),.083,1.8,TAR,7)
	for x in [-.78,.78]:
		b.link(Vector3(x,.86,0),Vector3(x,.86,12.25),.066,COPPER)

func shore(b,parent):
	b.fixed(parent,"Breakwater and harbour","shore",_shore)

func _keel(b,color):
	var shape := [Vector2(0.,-3.54),Vector2(1.39,-1.71),Vector2(1.46,1.62),Vector2(1.22,2.71),
		Vector2(-1.22,2.71),Vector2(-1.46,1.62),Vector2(-1.39,-1.71)]
	for i in shape.size():
		var a := Vector3(shape[i].x,0.,shape[i].y)
		var c := Vector3(shape[i-1].x,0.,shape[i-1].y)
		var top := Vector3.UP*(1.33 if i==0 else 1.04)
		var far := Vector3.UP*(1.33 if i==1 else 1.04)
		b.face(a*.74-Vector3.UP*.42,c*.74-Vector3.UP*.42,c+far,a+top,color)
		b.face(a+top,c+far,Vector3.UP,Vector3.UP*1.01,"ca996e")
		b.link(a+top,c+far,.113,"ffeecc")
		b.link(a+top*.7,c+far*.7,.063,TAR)
		b.link(a+top,a+top+Vector3.UP*.45,.04,TAR)
		b.link(a+top+Vector3.UP*.45,c+far+Vector3.UP*.45,.029,"cfcfc4")

func boat(b,parent,spec):
	var kind = spec.kind
	_keel(b,{"sail":"3db5bc","tug":"d84b38","ferry":"f5bc54"}[kind])
	if kind == "sail":
		b.drum(Vector3(0,4.13,0),.071,6.72,COPPER)
		b.face(Vector3(0,7.32,0),Vector3(0,1.8,-2.79),Vector3(.5,1.8,-1.34),Vector3(.33,5.3,-.7),"fff5db")
		b.face(Vector3(0,7.32,0),Vector3(.33,5.3,-.7),Vector3(.5,1.8,-1.34),Vector3(0,1.8,0),"f8c87a")
		b.face(Vector3(0,6.75,.17),Vector3(0,2.1,.17),Vector3(-.37,2.1,2.52),Vector3(-.37,2.25,2.52),"fff7de")
		b.box(Vector3(0,7.36,.62),Vector3(.06,.43,1.14),"ce4d48")
	else:
		var length := 4.09 if kind=="ferry" else 2.28
		b.box(Vector3(0,1.83,.08),Vector3(2.39,1.66,length),"eee4cf")
		b.box(Vector3(0,2.08,.08),Vector3(2.43,.67,length+.057),TAR)
		b.box(Vector3(0,2.68,.08),Vector3(2.67,.23,length+.17),"44718b")
		for side in [-1,1]:
			for i in (5 if kind=="ferry" else 3):
				b.box(Vector3(side*1.23,2.08,.46*length-.34-i*.76),Vector3(.04,.42,.51),CABIN)
			b.box(Vector3(side*.56,2.08,.08+.5*length),Vector3(.77,.43,.16),CABIN)
			if kind=="tug":
				for i in 3:
					b.loop(Vector3(side*1.47,.89,-1.07+i*1.16),Vector3.RIGHT,.29,.093,TAR,10)
		if kind=="tug":
			b.drum(Vector3(0,2.68,1.67),.43,2.59,"df5135")
			b.drum(Vector3(0,3.98,1.67),.48,.35,TAR)
		else:
			b.box(Vector3(0,3.18,.15),Vector3(1.88,.94,2.54),"e1e9ea")
			b.box(Vector3(0,3.24,.15),Vector3(1.92,.34,2.58),CABIN)
	b.drum(Vector3(0,2.87,-.47),.048,3.56,TAR,8)
	var hull = b.finish(parent,"Boat_"+str(kind))
	var marker := Node3D.new()
	marker.name = "Identification"
	hull.add_child(marker)
	marker.position.y = 5.13 if kind!="sail" else 7.98
	b.link(Vector3.LEFT*.98,Vector3.RIGHT*.98,.063,TAR)
	b.link(Vector3.DOWN*.72,Vector3.ZERO,.067,TAR)
	for i in spec.count:
		var offset: Vector3 = Vector3((i-(spec.count-1.)*.5)*1.72,0.,0.)
		b.egg(offset,Vector3.ONE*.533,TAR)
		b.egg(offset+Vector3.BACK*.19,Vector3.ONE*.462,LIGHTS[spec.lights]+"0a")
		b.egg(offset+Vector3.BACK*.499,Vector3.ONE*.196,"fff9db0b")
	b.finish(marker,"Lanterns")
	return {"body":hull,"marker":marker,"color":Color(LIGHTS[spec.lights])}
