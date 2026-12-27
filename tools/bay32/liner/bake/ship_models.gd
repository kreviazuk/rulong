extends SceneTree
# Rebuild compressed, single-surface scenery using the project's primitive kit.
# Run from the checkout with Godot --headless -s tools/bay32/liner/bake/ship_models.gd
const Painter = preload("res://scripts/features/decor_room.gd")
const OUT = "res://assets/coast/bay32/liner/"
const HULL = "213b54"
const DEEP = "15364b"
const TEAL = "1b817d"
const FOAM = "96d5c5"
const IVORY = "fff2d4"
const SNOW = "fffdfa"
const BRASS = "cb8540"
const SUN = "ffce72"
const HONEY = "ffd8a3"
const OAK = "a05533"
const NUT = "613732"
const ROSE = "df5041"
const RUBY = "ae333d"
const GREEN = "297361"
const LIME = "87b852"
# Vertex alpha tags consumed only by finish.gdshader. Opaque surface throughout.
const LAMP = "ffe4a51a"
const TRIM = "207e7e33"
const EDGE = "9bddd04d"
const TILE = "24546966"
const FLAG = "ff795880"
const DISC = "ffda8f99"
const FLOOR = "d69b66b3"
const BULB = "ffefc8cc"
const LINEN = "2b908de6"
var p = Painter.new()

func _initialize():
	p._primitives()
	var round_cyl = CylinderMesh.new()
	round_cyl.height = 1.
	round_cyl.top_radius = 1.
	round_cyl.bottom_radius = 1.
	round_cyl.radial_segments = 40
	round_cyl.rings = 0
	p.shapes.append(round_cyl.surface_get_arrays(0))
	var tip = round_cyl.duplicate() as CylinderMesh
	tip.top_radius = .02
	tip.radial_segments = 12
	p.shapes.append(tip.surface_get_arrays(0))
	build_deck()
	save_part("deck")
	build_cabin()
	save_part("cabin")
	build_dining()
	save_part("dining")
	luggage()
	save_part("luggage")
	supper()
	seascape()
	save_part("isles")
	yacht()
	save_part("sail")
	seagulls()
	save_part("gulls")
	footprints()
	p.camera.free()
	p.free()
	quit()

func save_part(part:String):
	var mesh:ArrayMesh = p._mesh()
	mesh.surface_set_material(0,null)
	var err = ResourceSaver.save(mesh, OUT+part+".res", ResourceSaver.FLAG_COMPRESS)
	assert(err == OK)
	print(part," ",mesh.surface_get_array_index_len(0)/3, " tris")

func disk(x,y,z,r,h,c,pitch=0):
	p.stamp(4,Vector3(x,y,z),Vector3(r,h,r),c,Vector3(pitch,0,0))

func cone(x,y,z,r,h,c):
	p.stamp(5,Vector3(x,y,z),Vector3(r,h,r),c,Vector3.ZERO)

func beam(a:Vector3,b:Vector3,r,c):
	var v = b-a
	var axis = Vector3.RIGHT if absf(v.normalized().x)<.98 else Vector3.UP
	var side = axis.cross(v).normalized()
	var rot = Basis(v.normalized().cross(side), v.normalized(), side).get_euler()
	p.stamp(1,(a+b)*.5,Vector3(r,v.length(),r),c,rot*180./PI)

# An annulus, optionally taken all the way out to a square. The central hole
# is real, so the horizon moves behind the cabin wall as the camera tracks.
func rim(x,y,z,r,width,c,square=false,steps=48):
	var here = p.vertices.size()
	var color = Color(c)
	var tint = color.lerp(color.srgb_to_linear(),.54).darkened(.055)
	for i in steps:
		var a = Vector3(cos(i*TAU/steps),sin(i*TAU/steps),0)
		var outer = (width+r)/maxf(absf(a.x),absf(a.y)) if square else r+width
		for v in [a*r,a*outer]:
			p.vertices.append(Vector3(x,y,z)+v)
			p.normals.append(Vector3.BACK)
			p.colors.append(tint)
		var u = here+i*2
		var n = here+((i+1)%steps)*2
		p.indices.append_array([u,n,u+1,u+1,n,n+1])

func ring(x,y,z,r,width,c):
	var wheel = TorusMesh.new()
	wheel.rings = 32
	wheel.ring_segments = 6
	wheel.inner_radius = r-width
	wheel.outer_radius = r+width
	p.shapes.append(wheel.surface_get_arrays(0))
	p.stamp(6,Vector3(x,y,z),Vector3.ONE,c,Vector3(90,0,0))
	p.shapes.pop_back()

func pot(x,y,z,s,blossoms=true):
	p.tube(x,y+.05*s,z,.29*s,.1*s,NUT)
	p.tapered(x,y+.285*s,z,.34*s,.46*s,"ca704c")
	p.tube(x,y+.475*s,z,.34*s,.095*s,"f49b64")
	p.tube(x,y+.525*s,z,.29*s,.08*s,NUT)
	for j in 9:
		var a = j*2.4
		var h = (.76+.25*cos(3.*j))*s
		p.oval(x+cos(a)*.22*s,y+h,z+sin(a)*.22*s,.45*s,.125*s,.16*s,[GREEN,"449966",LIME][j%3],34+j%4*10,-rad_to_deg(a))
	if blossoms:
		for j in 6:
			var xx = x+.245*s*cos(j*2.4)
			var zz = z+.245*s*sin(j*2.4)
			var yy = y+s*(1.+.19*sin(j*5.1))
			p.oval(xx,yy,zz,.12*s,.112*s,.12*s,[ROSE,"ff9070",IVORY][j%3])
			p.oval(xx,yy+.085*s,zz+.055*s,.053*s,.045*s,.053*s,SUN)

func sconce(x,y,z,s):
	p.tube(x,y,z,.064*s,.64*s,BRASS)
	p.tube(x,y-.29*s,z,.23*s,.09*s,NUT)
	p.tube(x,y-.22*s,z,.15*s,.06*s,SUN)
	p.tapered(x,y+.19*s,z,.325*s,.36*s,LAMP)
	for j in [-1,1]:
		p.tube(x,y+(.19+j*.184)*s,z,(.285-.047*j)*s,.032*s,BRASS)
	p.oval(x,y+.437*s,z,.058*s,.065*s,.058*s,SUN)

func string_lights(a:Vector3,b:Vector3,drop:float,n:int,flags=false):
	var prev = a
	for i in range(1,n+1):
		var t = float(i)/n
		var dot = a.lerp(b,t)+Vector3.DOWN*(4.*drop*t*(1.-t))
		beam(prev,dot,.014,HULL)
		var m = (dot+prev)*.5
		if flags and i%2==0:
			p.stamp(5,m+Vector3.DOWN*.195,Vector3(.185,.39,.035),[FLAG,SUN,TEAL][i%3],Vector3(180,0,5))
		else:
			p.tube(m.x,m.y-.052,m.z,.042,.106,NUT)
			p.oval(m.x,m.y-.17,m.z,.082,.102,.082,BULB)
		prev=dot

func rail(x,z,w,along_z=false):
	var n = ceili(w/1.32)
	for i in n+1:
		var d = w*(float(i)/n-.5)
		var u = x if along_z else x+d
		var v = z+d if along_z else z
		p.tube(u,.53,v,.044,1.06,IVORY)
		p.tube(u,.09,v,.084,.18,BRASS)
		p.tube(u,.97,v,.061,.1,SUN)
	for i in 3:
		var a = Vector3(x,.33+i*.338,z)
		var v = (Vector3.BACK if along_z else Vector3.RIGHT)*w*.5
		beam(a-v,a+v,.079 if i==2 else .027,OAK if i==2 else SNOW)

func lifebuoy(x,y,z,r):
	ring(x,y,z,r,.085,ROSE)
	for j in 4:
		var a = (j+.5)*PI*.5
		p.tube(x+cos(a)*r,y+sin(a)*r,z,.093,.19,IVORY,rad_to_deg(a))

func anchor(x,y,z,s):
	ring(x,y+.3*s,z,.115*s,.04*s,SUN)
	p.tube(x,y-.082*s,z,.042*s,.55*s,SUN)
	p.tube(x,y+.135*s,z,.039*s,.57*s,SUN,90)
	for k in [-1,1]:
		beam(Vector3(x,y-.36*s,z),Vector3(x+k*.26*s,y-.245*s,z),.046*s,SUN)
		cone(x+k*.265*s,y-.21*s,z,.108*s,.15*s,SUN)

func parasol(x,z,r):
	p.tube(x,1.35,z,.049,2.7,OAK)
	p.tube(x,.061,z,.25,.122,BRASS)
	p.tube(x,2.75,z,.064,.195,SUN)
	for j in 12:
		var a = TAU*j/12.
		var c = IVORY if j%2 else ROSE
		var here = p.vertices.size()
		var norm = Vector3(cos(a)*.36,1,sin(a)*.36).normalized()
		for u in [-PI/12,PI/12]:
			for d in [.012,r]:
				p.vertices.append(Vector3(x+cos(a+u)*d,2.72-d*.36,z+sin(a+u)*d))
				p.normals.append(norm)
				p.colors.append(Color(c).lerp(Color(c).srgb_to_linear(),.54))
		p.indices.append_array([here,here+1,here+2,here+1,here+3,here+2])
		p.oval(x+cos(a)*.96*r,2.709-r*.36,z+sin(a)*.96*r,.06,.113,.27*r,c,0,-rad_to_deg(a))

func lounger(x,z):
	for side in [-1,1]:
		p.b(x+side*.47,.32,z,.076,.09,1.98,OAK)
		p.b(x+side*.47,.652,z-.802,.074,.098,1.31,OAK,0,0,46)
		for k in [-1,1]:
			p.b(x+side*.46,.16,z+.59*k,.08,.4,.08,NUT,0,0,k*23)
	for i in 7:
		var c = TEAL if i%2 else IVORY
		var u=x+(i-3)*.127
		p.b(u,.37,z+.37,.128,.095,1.26,c)
		p.b(u,.675,z-.57,.128,.099,.9,c,0,0,46)
	p.oval(x,.99,z-.77,.386,.116,.177,SNOW,0,0,45)


func build_deck():
	# Laminate stripe, waterline, paired bronze-edged guardrails.
	p.b(0,-1.56,0,15.95,2.88,16.,DEEP)
	p.b(0,-.52,0,16.,.69,16.05,IVORY)
	p.b(0,-.995,0,16.02,.107,16.06,SUN)
	p.b(0,-.107,0,16.,.201,16.,NUT)
	p.b(0,-.045,0,15.91,.09,15.9,FLOOR)
	rail(0,-7.86,15.72)
	for k in [-1,1]:
		rail(k*7.86,0,15.72,true)
		rail(k*4.62,7.86,6.48)
		lifebuoy(k*4.05,.64,7.98,.355)
		lifebuoy(k*2.24,.61,-7.76,.33)
		for x in [1.58,1.72,7.64]:
			p.b(k*x,.004,.01,.052,.007,15.81,BRASS if x==1.58 else IVORY)
		for x in [2.47,4.92,6.98]:
			disk(k*x,-.47,8.042,.266,.062,BRASS,90)
			disk(k*x,-.47,8.086,.205,.067,HULL,90)
		# Landing and handrails along gangway.
		p.b(k*1.32,-.31,9.946,.128,.158,4.66,IVORY,0,0,7.407)
		for j in 5:
			var z = 7.702+j*1.105
			var y = (7.7-z)*.13
			p.tube(k*1.329,y+.434,z,.045,.942,IVORY)
			p.oval(k*1.329,y+.993,z,.078,.074,.078,BULB)
			p.tube(k*1.329,y+.9,z,.065,.08,BRASS)
		for j in 2:
			p.b(k*1.329,.146+j*.469,9.946,.102,.107,4.56,OAK if j else IVORY,0,0,7.407)
		# Check-in desks and welcome lamps.
		var xx = k*2.38
		p.b(xx,.487,6.863,1.097,.964,.839,TEAL)
		for y in [.095,.821]:
			p.b(xx,y,6.863,1.141,.074,.87,SUN)
		p.b(xx,.979,6.863,1.23,.126,.954,OAK)
		anchor(xx,.491,7.306,.735)
		sconce(xx,1.396,6.863,.971)
		pot(k*3.38,0,6.71,.82)
		# Chairs, striped umbrellas, small lemonade service.
		lounger(k*4.56,4.48)
		lounger(k*6.62,4.48)
		parasol(k*5.58,3.91,1.49)
		p.tube(k*5.59,.274,4.94,.059,.55,BRASS)
		disk(k*5.59,.56,4.94,.395,.095,OAK)
		p.tube(k*5.55,.708,4.94,.096,.236,"ffaf43")
		p.tube(k*5.56,.863,4.94,.012,.235,"ec584b",24)
		pot(k*7.29,0,6.94,1.01)
		pot(k*7.29,0,2.26,1.16,false)
		pot(k*2.99,0,1.014,.713)
		# Twin raised stairhouses frame an uninterrupted sightline to sea.
		var u = k*4.7
		p.b(u,1.835,-4.87,3.8,3.67,5.007,IVORY)
		var side = k*2.778
		for y in [.18,.93,3.29]:
			p.b(side,y,-4.87,.117,.072,4.985,BRASS)
		p.b(side,.553,-4.87,.107,.651,4.989,TEAL if k==-1 else RUBY)
		for j in 3:
			var jj = -3.214-j*1.581
			p.tube(side,2.066,jj,.572,.133,NUT,90)
			p.tube(side-k*.062,2.066,jj,.527,.125,SUN,90)
			p.tube(side-k*.114,2.066,jj,.443,.119,DEEP,90)
			p.tube(side-k*.163,2.066,jj,.359,.109,LAMP,90)
			p.b(side-k*.249,2.066,jj,.043,.796,.054,BRASS)
			p.b(side-k*.249,2.066,jj,.043,.054,.796,BRASS)
		for j in 8:
			var h = (j+1)*.14
			p.b(u,h*.5,.86-j*.28,2.48,h,.28,OAK)
			p.b(u,h-.047,.86-j*.28,2.47,.074,.294,IVORY)
			p.b(u,h-.021,.987-j*.28,2.51,.067,.061,BRASS)
		p.b(u,.56,-1.849,2.49,1.12,1.22,OAK)
		for s in [-1,1]:
			var v = u+s*1.224
			for j in 5:
				var y = j*.28
				p.tube(v,y+.57,.97-j*.56,.049,1.015,IVORY)
				p.tube(v,y+.16,.97-j*.56,.073,.19,BRASS)
			for j in 2:
				p.b(v,.981+j*.62,-.12,.114,.083,2.65,IVORY if !j else NUT,0,0,26.565)
				p.b(v,1.51+j*.62,-1.849,.114,.096,1.226,IVORY if !j else NUT)
			p.tube(v,1.586,-2.31,.064,1.077,BRASS)
			p.oval(v,1.153,.97,.116,.127,.116,LAMP)
		for x in [-1.631,1.631]:
			p.b(u+x,1.826,-2.355,.223,3.543,.148,HULL)
			sconce(u+x,2.354,-2.191,.736)
		for j in 2:
			var v = u+(j-.5)*1.051
			p.b(v,2.28,-2.31,1.043,2.32,.13,TEAL if k==-1 else RUBY)
			disk(v,2.752,-2.238,.325,.069,BRASS,90)
			disk(v,2.752,-2.192,.272,.049,HULL,90)
			p.tube(v+(.421 if !j else -.421),2.077,-2.192,.037,.408,SUN)
		for j in 3:
			p.b(u,3.569+.152*j,-4.756,4.052+j*.16,.163,5.296+j*.138,[HULL,BRASS,IVORY][j])
		p.b(u,4.24,-4.902,3.147,.714,3.549,TEAL)
		p.b(u,4.653,-4.902,3.373,.141,3.74,IVORY)
		p.b(u,3.563,-2.049,3.946,.047,.071,BULB)
		for j in 5:
			p.b(u+(j-2)*.592,4.254,-3.125,.527,.434,.046,DEEP)
			p.b(u+(j-2)*.592,4.296,-3.092,.413,.035,.023,"46919e",24)
			p.b(u+(j-2)*.592,4.089,-3.089,.398,.044,.02,BULB)
		disk(u,3.747,-1.963,.544,.099,SUN,90)
		disk(u,3.747,-1.904,.469,.075,HULL,90)
		anchor(u,3.727,-1.859,.873)
		p.tube(u,5.205,-5.72,.82,1.014,IVORY)
		p.tube(u,5.697,-5.72,.834,.525,ROSE)
		p.tube(u,6.048,-5.72,.864,.183,HULL)
		p.tube(u,6.17,-5.72,.627,.172,DEEP)
		p.tube(k*7.67,2.021,4.713,.052,4.05,HULL)
		p.oval(k*7.67,4.065,4.713,.12,.123,.12,SUN)
		string_lights(Vector3(k*7.67,3.91,4.713),Vector3(k*6.48,3.73,-2.044),.57,11,true)
		p.tube(k*2.58,1.559,-7.01,.041,3.131,IVORY)
		p.oval(k*2.58,3.126,-7.01,.151,.163,.151,LAMP)
		pot(k*2.58,0,-7.11,.84)
	p.b(0,-.363,9.936,2.691,.144,4.665,FLOOR,0,0,7.407)
	p.b(0,-.286,9.935,1.64,.021,4.586,RUBY,0,0,7.407)
	for k in [-1,1]:p.b(k*.709,-.274,9.935,.04,.01,4.576,SUN,0,0,7.407)
	# Marquetry compass.
	for i in 4:
		disk(0,.004+i*.003,3.519,[1.436,1.376,1.283,1.237][i],.004,[BRASS,HULL,IVORY,TEAL][i])
	for j in 8:
		var a = j*TAU/8.
		var r = .59 if j%2==0 else .423
		p.stamp(5,Vector3(sin(a)*r,.023,3.519-cos(a)*r),Vector3(.207,2*r,.009),IVORY if j%2==0 else SUN,Vector3(-90,-rad_to_deg(a),0))
	disk(0,.035,3.519,.21,.016,BRASS)
	disk(0,.048,3.519,.126,.016,IVORY)
	for k in [-1,1]:
		p.b(k*1.311,.013,7.121,.257,.025,.554,IVORY)
	# Telescope at the bow, just off the central sightline.
	p.tube(1.135,.102,-7.231,.348,.204,BRASS)
	p.tube(1.135,.638,-7.231,.083,1.114,TEAL)
	p.tube(1.135,1.274,-7.231,.157,.758,SUN,0,100)
	p.tube(1.135,1.179,-6.795,.092,.234,HULL,0,100)
	p.tube(1.135,1.345,-7.621,.173,.081,NUT,0,100)


func curtain(x,z,h,s):
	p.tube(x,h,z,.067,1.308,BRASS,90)
	for j in 6:
		var v = (j-2.5)*.174
		var xx = x+v
		var c = LINEN if j%2 else TRIM
		p.oval(xx,h-.104,z,.172,.224,.156,c)
		p.tube(xx+s*.103,h*.691,z,.149,h*.675,c,s*5.5)
		p.tube(xx+s*.096,h*.186,z,.164,h*.381,c,-s*9.)
		p.tube(xx+s*.198,h*.365,z,.167,.147,SUN)
	p.oval(x-s*.384,h*.351,z+.126,.076,.077,.076,BRASS)
	p.tapered(x-s*.384,h*.323,z+.126,.084,.182,SUN)

func build_cabin():
	p.b(0,-.191,3.6,10.66,.35,14.96,NUT)
	p.b(0,-.08,3.574,10.59,.16,14.59,FLOOR)
	# Full-height circular opening with rolled brass lining, rivets and mahogany trim.
	rim(0,2.356,-3.52,1.733,.677,IVORY,true)
	p.b(0,6.05,-3.613,10.62,2.601,.18,TRIM)
	p.b(0,4.796,-3.458,10.62,.078,.078,SUN)
	ring(0,2.356,-3.513,1.751,.179,NUT)
	ring(0,2.356,-3.425,1.735,.148,BRASS)
	ring(0,2.356,-3.385,1.586,.043,SUN)
	for j in 20:
		var a = j*TAU/20.
		p.oval(1.778*cos(a),2.356+1.778*sin(a),-3.277,.045,.045,.04,SUN)
	for k in [-1,1]:
		p.b(k*3.846,2.384,-3.601,2.906,4.789,.162,IVORY)
		p.b(k*5.282,3.668,3.617,.162,7.35,14.49,"f3dfc4")
		p.b(k*5.174,.594,3.6,.081,1.188,14.48,TRIM)
		p.b(k*5.097,1.194,3.6,.133,.094,14.48,OAK)
		p.b(k*5.152,4.498,0,.167,.094,7.28,BRASS)
		p.b(k*5.159,1.127,0,.1,.036,7.28,LAMP)
		for j in range(-1,2):
			var w = .1+1.71*j
			p.b(k*5.153,2.638,w,.113,1.95,1.306,NUT)
			p.b(k*5.091,2.638,w,.066,1.841,1.216,SUN)
			p.b(k*5.036,2.638,w,.053,1.756,1.123,TRIM)
			p.tube(k*4.997,2.638,w,.396,.115,BRASS,90)
			p.tube(k*4.95,2.638,w,.342,.119,HULL,90)
			for a in range(4):
				var v = Vector3(0.,cos(a*PI/4),sin(a*PI/4))
				var origin = Vector3(k*4.889,2.638,w)
				beam(origin-v*.457,origin+v*.457,.022,SUN)
			p.tube(k*4.842,2.638,w,.067,.073,SUN,90)
		for j in 8:
			p.b(k*5.109,.59,j*.929-3.129,.058,1.121,.072,EDGE)
		curtain(k*2.391,-3.198,4.419,k)
		sconce(k*4.643,2.921,-3.23,.911)
		pot(k*4.347,0,2.508,1.27,false)
		pot(k*3.97,0,3.057,.822)
		p.b(k*2.97,.024,3.588,3.362,.061,.082,BRASS)
	for i in 3:
		p.b(0,.006+i*.006,.142,6.422-i*.26,.01,5.281-i*.26,[NUT,HONEY,TRIM][i])
	for j in range(-8,9):
		p.b(j*.316,.023,2.309,.097,.006,.097,IVORY,0,45)
	# Upholstery, turned feet, cream piping, folded duvet and rolled towels.
	var x = -3.126
	p.b(x,.935,-2.802,2.916,1.869,.235,NUT)
	for j in 7:
		p.oval(x+(j-3)*.391,1.234,-2.674,.277,.659,.125,LINEN)
		p.oval(x+(j-3)*.391,1.483,-2.562,.039,.04,.039,SUN)
	for k in [-1,1]:
		for v in [-2.566,-.066]:
			p.tube(x+k*1.19,.153,v,.091,.3,NUT)
	p.b(x,.333,-1.271,2.794,.247,2.978,OAK)
	p.b(x,.519,-1.271,2.681,.333,2.904,SNOW)
	p.b(x,.737,-.865,2.811,.256,2.302,IVORY)
	p.oval(x,.82,-1.815,1.422,.143,.311,SNOW)
	for k in [-1,1]:
		p.oval(x+k*.64,.944,-2.282,.707,.221,.438,SNOW,0,k*4,23)
		p.oval(x+k*.44,1.064,-2.079,.413,.344,.21,EDGE,0,k*12,14)
	p.b(x,.854,-.255,2.851,.058,.711,LINEN)
	for k in [-1,1]:
		p.b(x,.888,-.255+k*.301,2.849,.02,.034,SUN)
		p.b(x+k*1.405,.658,-.255,.065,.447,.714,LINEN)
		p.tube(x,.993,-.344+k*.135,.144,.63,SNOW,90)
	p.tube(x,1.169,-.344,.133,.62,IVORY,90)
	p.tube(-1.431,.317,-2.361,.338,.639,OAK)
	p.tube(-1.431,.669,-2.361,.37,.076,NUT)
	sconce(-1.431,.973,-2.361,.832)
	# Luggage rack and writing nook.
	p.b(2.693,.189,-1.466,2.073,.303,.878,NUT)
	p.b(2.693,.385,-1.466,2.136,.099,.931,BRASS)
	for j in 9:
		p.b(2.693+(j-4)*.226,.459,-1.466,.199,.075,.854,OAK)
	p.b(4.569,.494,-.773,.939,.977,3.485,OAK)
	p.b(4.569,1.001,-.773,1.076,.121,3.573,NUT)
	for j in 3:
		p.b(4.084,.564,.351-j*1.107,.083,.763,1.011,"d38953")
		p.tube(4.031,.618,.351-j*1.107,.065,.357,SUN,0,90)
		p.b(4.618,1.106+j*.093,-.281,.513,.098,.443,[ROSE,TRIM,HONEY][j],0,j*12-10)
	sconce(4.542,1.448,.681,1.149)
	pot(4.558,1.061,-1.866,.687)
	p.b(3.793,2.567,-3.485,1.837,1.467,.104,OAK)
	p.b(3.793,2.567,-3.414,1.678,1.323,.073,SUN)
	p.b(3.793,2.567,-3.36,1.563,1.221,.056,DEEP)
	anchor(3.793,2.567,-3.308,1.013)
	for k in [-1,1]:
		p.b(0,.025,2.131+k*.089,5.552,.02,.044,EDGE)
		for j in 5:
			p.b(k*(2.423-j*.846),.03,1.044,.218,.009,.218,LINEN,0,45)
	p.b(0,.022,3.318,2.361,.032,.604,TRIM)
	p.b(0,.044,3.466,2.359,.032,.045,SUN)

func luggage():
	p.b(2.701,.87,-1.47,1.168,.756,.534,"ad542f")
	for k in [-1,1]:
		p.b(2.701+k*.371,.87,-1.47,.114,.771,.543,NUT)
		p.b(2.701+k*.371,.837,-1.192,.13,.182,.028,SUN)
		p.b(2.701+k*.169,1.299,-1.47,.069,.158,.075,BRASS)
		for v in [-1,1]:
			p.b(2.701+k*.534,.87+v*.321,-1.186,.098,.095,.049,BRASS)
	p.b(2.701,1.37,-1.47,.396,.068,.088,NUT)
	p.b(2.701,.887,-1.189,.272,.211,.029,FOAM,16)
	p.b(2.701,.886,-1.159,.172,.072,.038,HULL,16)


func dining_set(x,z,service=false):
	disk(x,.047,z,.453,.092,NUT)
	p.tube(x,.454,z,.115,.811,BRASS)
	disk(x,.803,z,.938,.176,IVORY)
	disk(x,.647,z,.931,.245,RUBY if !service else TEAL)
	disk(x,.589,z,.939,.057,SUN)
	for k in [-1,1]:
		if service and k<0:continue
		var u = x+k*1.135
		for j in [-1,1]:
			for s in [-1,1]:
				p.tube(u+j*.251,.227,z+s*.266,.044,.458,NUT)
			p.tube(u+k*.306,.772,z+j*.311,.044,.731,OAK)
			p.oval(u+k*.306,1.162,z+j*.311,.059,.062,.059,BRASS)
		p.b(u,.442,z,.666,.089,.704,BRASS)
		p.oval(u,.523,z,.384,.106,.395,RUBY)
		p.oval(u+k*.357,.924,z,.078,.299,.369,RUBY)
		p.tube(u+k*.357,1.16,z,.064,.669,OAK,0,90)
		p.tube(x+k*.588,.903,z,.232,.029,BRASS)
		p.tube(x+k*.588,.929,z,.205,.03,SNOW)
		p.b(x+k*.603,.964,z,.14,.049,.291,RUBY,0,24)
		for s in [-1,1]:
			p.b(x+k*.54,.927,z+s*.281,.337,.019,.033,BRASS)
			p.oval(x+k*.389,.937,z+s*.281,.051,.018,.034,IVORY)
	p.tube(x,.913,z-.326,.14,.046,BRASS)
	p.tube(x,1.072,z-.326,.081,.281,SNOW)
	p.oval(x,1.261,z-.326,.04,.082,.042,LAMP)

func build_dining():
	p.b(0,-.114,3.643,13.018,.192,15.996,NUT)
	p.b(0,-.021,3.63,12.978,.042,15.941,FLOOR)
	p.b(0,.01,2.943,12.937,.014,2.406,RUBY)
	for k in [-1,1]:
		for j in 2:p.b(0,.02,2.943+k*(.902+j*.162),12.94,.011,.055,SUN)
		p.b(k*6.437,3.625,3.646,.184,7.31,15.963,HULL)
		p.b(k*6.26,.618,0,.182,1.236,8.71,OAK)
		p.b(k*6.191,1.251,0,.18,.086,8.71,SUN)
		for j in range(5):
			p.b(k*6.251,2.291,-4.+j*2.,.222,4.633,.164,BRASS)
		for z in [-2.347,2.816]:
			pot(k*5.922,0,z,1.146,false)
		dining_set(k*5.012,2.592)
	# Panorama windows, fluted columns and a scalloped festoon of glass bulbs.
	p.b(0,.346,-4.285,12.88,.739,.19,TEAL)
	p.b(0,.732,-4.235,12.88,.139,.308,OAK)
	p.b(0,.835,-4.236,12.88,.076,.329,SUN)
	p.b(0,.696,-4.028,12.882,.031,.075,BULB)
	for k in [-1,1]:
		for j in 4:
			var xx = k*(1.437+j*1.159)
			p.b(xx,.354,-4.126,.794,.412,.171,OAK)
			p.b(xx,.354,-4.022,.72,.351,.107,NUT)
			p.b(xx,.354,-3.947,.157,.157,.078,SUN,0,0,0)
			p.oval(xx,.354,-3.906,.048,.052,.044,LAMP)
	p.b(0,5.742,-4.182,12.88,3.075,.383,DEEP)
	for j in [-1,1]:
		p.b(0,4.423+j*.208,-3.981,12.88,.072,.076,SUN)
	for i in range(-1,2):
		var x = i*5.352
		p.tube(x,2.148,-3.994,.211,4.273,IVORY)
		for y in [.343,.56,3.972,4.247]:
			p.tube(x,y,-3.994,.279,.106,BRASS)
		curtain(x,-3.875,4.339,1 if i>=0 else -1)
	for k in [-1,1]:
		string_lights(Vector3(0,4.183,-3.772),Vector3(k*5.442,4.183,-3.772),.629,11)
		pot(k*.713,0,-3.572,.927)
		sconce(k*4.608,1.359,-3.853,1.414)
	for j in range(4):
		p.b(-5.639,.533+j*.383,-1.889,1.113,.157,3.426,NUT)
		p.b(-5.064,.576+j*.383,-1.889,.042,.032,3.398,SUN)
		for i in range(8):
			var z = -3.336+i*.369
			p.tube(-5.566,.727+j*.383,z,.104,.221,[TEAL,ROSE,BRASS][(i+j)%3])
			p.tube(-5.566,.708+j*.383,z,.107,.089,IVORY)
			p.tube(-5.566,.846+j*.383,z,.061,.087,SUN)
	dining_set(-2.39,-1.959,true)
	# Brass-trimmed dance inlay shares a single animated material with the lamps.
	for j in 3:
		p.b(2.552,.016+j*.009,-1.017,4.663-j*.153,.01,4.663-j*.153,[HULL,SUN,NUT][j])
	for i in 8:
		for j in 8:
			p.b(.672+i*.537,.042,-2.901+j*.537,.529,.012,.529,TILE)
	var x = 2.55
	var z = -1.847
	p.tube(x,4.217,z,.04,.922,SUN)
	p.tube(x,3.785,z,.188,.126,BRASS)
	p.oval(x,3.383,z,.418,.42,.418,DISC)
	for j in 8:
		var a = j*TAU/8.
		var u = x+cos(a)*.922
		var v = z+sin(a)*.922
		beam(Vector3(x,3.871,z),Vector3(u,3.622,v),.032,BRASS)
		p.tube(u,3.644,v,.092,.059,SUN)
		p.oval(u,3.476,v,.087,.198,.091,LAMP)

func supper():
	var x = -2.511
	var z = -1.592
	for i in 3:
		disk(x,.912,z,.369,.047,SUN)
		disk(x,.94,z,.338,.037,SNOW)
		match i:
			0:
				p.oval(x,.998,z,.226,.067,.144,"f48659")
				for j in 4:p.b(x+j*.074-.096,1.051,z,.026,.016,.179,HONEY,0,-19)
				p.oval(x+.139,1.048,z-.033,.073,.038,.053,LIME)
			1:
				p.tube(x,1.016,z,.213,.154,IVORY)
				p.tube(x,1.095,z,.195,.027,ROSE)
				p.oval(x,1.11,z,.09,.01,.053,SNOW)
			2:
				for j in 6:
					var a = j*1.047
					p.oval(x+cos(a)*.095,1.004,z+sin(a)*.095,.121,.059,.092,SUN)
				for j in 3:
					p.oval(x+j*.103-.105,1.061,z,.063,.038,.069,"995531")
		save_part("plate"+str(i))
	x-=.432
	z-=.26
	for i in 3:
		p.tube(x,.908,z,.131,.032,FOAM)
		p.tube(x,1.057,z,.105,.281,["90cdde","ffae35","9db75e"][i])
		p.tube(x,1.196,z,.111,.031,SNOW)
		p.tube(x,1.207,z,.089,.022,["83b7cd","ffbf45","7a963d"][i])
		p.tube(x+.03,1.212,z,.018,.243,ROSE,-17)
		save_part("drink"+str(i))


func seascape():
	for k in [-1,1]:
		var x = k*24.
		var z = -55. if k==1 else -65.
		for j in 8:
			var span = j*4.62
			var h = 4.+sin(j*1.65)*2.4+j*.76
			p.oval(x+k*span,-3.,z-j*2.,8.,h,7.,"78a8ad" if k==1 else "719ea9")
		for j in 9:
			var u = x+k*j*3.22
			var v = z+7.+sin(j*1.949)*1.35
			p.oval(u,-2.613,v,5.22,1.411,4.012,"e2bd8e")
			p.oval(u,-1.973,v,4.669,1.56,3.602,"679583")
			for i in 6:
				cone(u+1.765*sin(i*2.731),.285,v+1.612*cos(i*2.531),.784,2.867+sin(i*2.67),"467d77")
	# Overlapping silhouettes and a beacon on a low spit.
	for j in 5:
		p.oval(-13.-j*2.58,-2.38,-42.+sin(j*2.),3.851,1.81+j*.42,2.741,"5e8784")
	p.tapered(-15.1,2.04,-42.,1.127,5.,IVORY)
	p.tapered(-15.1,2.836,-42.,1.08,1.085,ROSE)
	p.tube(-15.1,4.614,-42.,1.196,.307,DEEP)
	p.tube(-15.1,5.391,-42.,.689,1.359,LAMP)
	cone(-15.1,6.422,-42.,1.094,.844,ROSE)
	p.tube(-15.1,7.039,-42.,.055,.792,BRASS)
	p.tube(-15.1,6.042,-42.,.889,.135,HULL)
	for j in 8:
		var a = TAU*j/8.
		var b = TAU*(j+1)/8.
		var post = Vector3(-15.1+cos(a)*1.116,5.162,-42.+sin(a)*1.116)
		p.tube(post.x,4.974,post.z,.031,.464,HULL)
		beam(post,Vector3(-15.1+cos(b)*1.116,5.162,-42.+sin(b)*1.116),.038,HULL)
		p.tube(-15.1+cos(a)*.701,5.372,-42.+sin(a)*.701,.033,1.256,HULL)
	for j in 3:
		var h = .265+1.705*j
		var z = -40.907-.105*j
		p.b(-15.1,h,z,.427,.661,.161,HULL)
		p.b(-15.1,h,z+.095,.244,.439,.051,LAMP)
	for j in 4:
		cone(-16.79-j*1.32,.77+sin(j)*.54,-41.543+cos(j*2.),.685,2.35+.616*sin(j*1.534),GREEN)
	# Fishers' cottages keep their gable silhouette when viewed through the scope.
	for j in range(6):
		var u = 27.+j*3.291
		var z = -42.57+sin(2.491*j)
		var h = 1.55+sin(j)*.45
		var plaster = [IVORY,"e6b88a","bad0c3"][j%3]
		var roof = [ROSE,"ac4b38","36606c"][j%3]
		p.b(u,h*.5-.36,z,2.114,h+.72,2.327,plaster)
		p.b(u,h-.04,z,1.486,1.486,2.297,plaster,45)
		for k in [-1,1]:
			p.b(u+k*.647,h+.389,z,1.883,.165,2.727,roof,-k*45)
			p.b(u+k*.61,h+.33,z+1.371,1.711,.071,.06,IVORY,-k*45)
			p.b(u+k*.657,h-.637,z+1.195,.488,.695,.096,HULL)
			p.b(u+k*.657,h-.637,z+1.257,.348,.563,.057,LAMP)
			p.b(u-1.107,h-.637,z+.551*k,.122,.678,.496,HULL)
			p.b(u-1.18,h-.637,z+.551*k,.043,.546,.339,LAMP)
		p.b(u,h-.944,z+1.227,.389,1.068,.17,TEAL)
		p.b(u+.731,h+.624,z-.49,.349,.998,.406,NUT)
		p.b(u+.731,h+1.116,z-.49,.461,.136,.506,roof)
		cone(u-1.379,.524,z+.641,.617,2.417+.467*cos(j),GREEN)

func yacht():
	p.oval(0,.019,0,3.11,.516,1.23,IVORY)
	p.oval(0,.304,0,2.882,.281,1.201,ROSE)
	p.tube(0,3.598,0,.077,6.674,NUT)
	p.oval(0,.516,0,3.005,.189,1.162,NUT)
	p.oval(0,.597,0,2.834,.144,1.03,IVORY)
	p.b(-.607,.854,0,1.456,.427,1.061,TEAL)
	p.b(-.607,1.085,0,1.583,.106,1.182,IVORY)
	for j in 3:p.b(-1.082+.46*j,.904,.535,.336,.204,.037,DEEP)
	for k in [-1,1]:
		beam(Vector3(.017*k,6.794,0),Vector3(2.903*k,.57,0),.018,OAK)
		beam(Vector3(.01*k,1.302,.018),Vector3(2.676*k,.929,.018),.043,BRASS)
		for j in 3:
			p.tube(k*(.441+j*.583),.212,1.21-.13*j,.083,.066,DEEP,0,90)
	for j in range(3):
		p.b(-.166-.321*j,6.705+.053*sin(4.*j),.049,.347,.444-j*.081,.054,ROSE if j!=1 else IVORY)
	for k in [-1,1]:
		var offset = p.vertices.size()
		var shade = Color(IVORY if k<0 else SUN)
		for xyz in [Vector3(.099*k,6.51-k*.436,0),Vector3(2.671*k,.943,0),Vector3(.099*k,1.276,0)]:
			p.vertices.append(xyz)
			p.normals.append(Vector3.BACK)
			p.colors.append(shade)
		p.indices.append_array([offset,offset+1,offset+2])
		# A narrow accent parallel to the foot of each sail.
		for j in 2:
			var stripe = p.vertices.size()
			for tip in [.087+j*.042,.114+j*.042]:
				for edge in [.099,2.671]:
					var v = Vector3(edge*k,1.276 if edge<1. else .943,.021)
					p.vertices.append(v.lerp(Vector3(.099*k,6.51-k*.436,.021),tip))
					p.normals.append(Vector3.BACK)
					p.colors.append(Color(ROSE if j==0 else TEAL))
			p.indices.append_array([stripe,stripe+1,stripe+2,stripe+1,stripe+3,stripe+2])

func seagulls():
	for j in 5:
		var x = j*1.518
		var y = sin(j*3.826)*.739
		var z = cos(j*4.975)*2.203
		p.oval(x,y,z,.267,.107,.108,SNOW)
		p.oval(x+.247,y+.059,z,.122,.099,.088,IVORY)
		p.oval(x+.349,y+.06,z,.073,.043,.037,SUN)
		for k in [-1,1]:
			p.oval(x,y+.139,z+k*.262,.119,.044,.355,SNOW,0,k*8,-k*32)
			p.oval(x,y+.28,z+k*.689,.101,.026,.273,HULL,0,k*8,k*8)


# Three packed floor masks, one channel per room. Bake the footprints rather
# than tracing furniture in the fragment shader on small devices.
func footprints():
	var mask = Image.create(384,384,false,Image.FORMAT_RGB8)
	mask.fill(Color.BLACK)
	for k in [-1,1]:
		soot(mask,0,4.7*k,-3.,2.21,4.62,.64,true)
		soot(mask,0,4.7*k,-.56,1.67,1.92,.62,true)
		for j in [-1,1]:soot(mask,0,5.59*k+j,4.48,.98,1.65,.76,true)
		soot(mask,0,5.61*k,4.42,2.34,1.54,.33)
		soot(mask,0,2.38*k,6.86,1.04,.817,.96,true)
		for v in [Vector2(3.38,6.71),Vector2(7.29,6.94),Vector2(7.29,2.26),Vector2(2.99,1.014),Vector2(2.58,-7.11)]:
			soot(mask,0,v.x*k,v.y,.581,.555,.92)
		soot(mask,0,k*7.91,0,.48,12.,.68,true)
		for z in [-7.83,7.83]:soot(mask,0,k*4.58,z,4.24,.36,.6,true)
		soot(mask,1,k*4.35,2.64,1.06,1.05,.84)
		soot(mask,1,k*5.24,.04,.525,4.86,.74,true)
		soot(mask,2,k*5.,2.59,1.71,1.24,.73)
		soot(mask,2,k*6.31,.1,.617,5.66,.69,true)
		soot(mask,2,k*.713,-3.572,.757,.7,.74)
	soot(mask,0,1.135,-7.231,.75,.67,.94)
	soot(mask,1,-3.12,-1.29,1.95,2.11,.93,true)
	soot(mask,1,-1.43,-2.36,.707,.707,.87)
	soot(mask,1,2.693,-1.466,1.43,.827,.84,true)
	soot(mask,1,4.59,-.773,.946,2.228,.9,true)
	soot(mask,1,0,-3.54,6.54,.626,.77,true)
	soot(mask,2,-2.39,-1.959,1.354,1.201,.77)
	soot(mask,2,-2.39,-1.959,.693,.71,.97)
	soot(mask,2,-1.27,-1.959,.724,.741,.68)
	soot(mask,2,-5.66,-1.89,.925,2.,.89,true)
	soot(mask,2,0,-4.27,7.66,.676,.69,true)
	mask.generate_mipmaps()
	var texture = ImageTexture.create_from_image(mask)
	var err = ResourceSaver.save(texture,OUT+"shadows.res",ResourceSaver.FLAG_COMPRESS)
	assert(err==OK)

func soot(mask,channel,x,z,w,d,power,box=false):
	var left = maxi(0,floori((x-w)*24+192))
	var right = mini(384,ceili((x+w)*24+192))
	var top = maxi(0,floori((z-d)*24+192))
	var bottom = mini(384,ceili((z+d)*24+192))
	for i in range(left,right):
		for j in range(top,bottom):
			var offset = Vector2(((i-191.5)/24.-x)/w,((j-191.5)/24.-z)/d)
			var dist = maxf(absf(offset.x),absf(offset.y)) if box else offset.length()
			var strength = power*(1.-smoothstep(.31 if !box else .45,1.,dist))
			var value = mask.get_pixel(i,j)
			value[channel] = maxf(value[channel],strength)
			mask.set_pixel(i,j,value)
