extends "res://scripts/features/decor_room.gd"

const DECK = .18
const SPONGE = .27
const FILLING = .12
const COAT = .036
const CREAM = "fff4e6"
const JAM = {"berry":"d61c42", "honey":"f99422", "cocoa":"693220", "lemon":"ffdc28"}
const FROST = {"cream":"fff4ed", "pink":"ff8bac", "cocoa":"995337"}
const SHADE = {"cream":"e5b491", "pink":"cc345e", "cocoa":"582017"}
const STEEL = "bad5db"
const BRASS = "f7be5f"
const TEAL = "287975"

var quality = 1
var mask:Image

func _contact(p: Vector2):
	var edge = mask.get_width()-1
	var spot = Vector2i((p+Vector2.ONE)*(.5*edge))
	return 0. if mask.get_pixel(clampi(spot.x,0,edge),clampi(spot.y,0,edge)).r>.5 else -COAT

func init(level):
	quality = level
	_primitives()
	mat.roughness = .64
	mat.metallic_specular = .22
	add_child(camera)
	camera.current = true

func group(parent, title):
	var node = Node3D.new()
	node.name = title
	parent.add_child(node)
	return node

func packed(parent, title, mesh = null):
	var node = MeshInstance3D.new()
	node.name = title
	node.mesh = _mesh() if mesh == null else mesh
	parent.add_child(node)
	return node

func paint(hex, tag = 1.0):
	var c0 = Color(hex)
	var dye = c0.lerp(c0.srgb_to_linear(), .51).darkened(.042)
	dye.a = tag
	return dye

func _row(start: int, count: int, looped = false):
	for i in count if looped else count-1:
		var a = start+i
		var k = start+(i+1)%count
		indices.append_array(PackedInt32Array([a,k,a+count,k,k+count,a+count]))

func _stitch(start: int, count: int, rows: int):
	for row in rows:
		var idx = start + row*count
		for j in count:
			var p = idx+j
			var u = vertices[idx+(j+1)%count] - vertices[idx+(j+count-1)%count]
			var v = vertices[p+count if row+1<rows else p] - vertices[p-count if row else p]
			normals.append(v.cross(u).normalized())
		if row+1<rows:
			_row(idx,count,true)

func turn(pos, profile, ink, n = 48, scallops = 0):
	var start = vertices.size()
	for row in profile:
		var colour = paint(row[2] if row.size()>2 else ink)
		for j in n:
			var a = TAU*j/n
			var r = row[0]*(1.+.021*cos(a*scallops) if scallops else 1.)
			vertices.append(pos+Vector3(cos(a)*r,row[1],sin(a)*r))
			colors.append(colour)
	_stitch(start,n,profile.size())

func bead(pos, r, w, ink, n = 56):
	turn(pos, [[r-w,-w*.15],[r,-w],[r+w,0],[r,w],[r-w,w*.15]],ink,n)

# Two solid sectors, each with its own cut walls and a closed bottom. All
# strata use the same radial planes so the lifted slice matches the remainder.
func _surface(y, profile, start_angle, arc, sides, tag, cut):
	var start = vertices.size()
	var count = sides+1
	for i in profile.size():
		var p = profile[i]
		var lo = profile[maxi(0,i-1)]
		var hi = profile[mini(profile.size()-1,i+1)]
		var axis = Vector2(hi[1]-lo[1],lo[0]-hi[0]).normalized()
		var tint = paint(p[2],tag)
		for j in count:
			var a = start_angle + arc*j/sides
			var wave = sin(7.*a+9.*y)*.0027+cos(13.*a)*.0017
			var r = p[0]*(1.+wave)
			var lip = 0.
			if tag == .5 and i < 3:
				lip = -.074*pow(.5+.5*cos(15.*a+.39*sin(3.*a)),3.)
			vertices.append(Vector3(cos(a)*r,y+p[1]+lip,sin(a)*r))
			normals.append(Vector3(cos(a)*axis.x,axis.y,sin(a)*axis.x))
			colors.append(tint)
		if i+1<profile.size():
			_row(start+i*count,count)
	if not cut:
		return
	for side in 2:
		var a = start_angle+side*arc
		var normal = Vector3(sin(a),0,-cos(a))*(1 if side==0 else -1)
		var pivot = vertices.size()
		var tone = paint(profile[profile.size()/2][2],tag)
		if tag == .1:
			tone = paint("ffd889",tag)
		vertices.append(Vector3(0,y+profile[-1][1]*.5,0))
		normals.append(normal)
		colors.append(tone)
		for i in profile.size():
			var v = start+i*count+side*sides
			vertices.append(vertices[v])
			normals.append(normal)
			colors.append(tone.darkened(.085 if i<=1 or i>=profile.size()-2 else .015))
		for i in profile.size()-1:
			var u = pivot+i+1
			indices.append_array(PackedInt32Array([pivot,u+side,u+1-side]))

func stratify(fills, piece):
	var a = atan(.12)
	var b_end = PI*.5+atan(.27)
	var start = a if piece>0 else b_end
	var arc = b_end-a if piece>0 else TAU-(b_end-a)
	if piece==0:
		arc = TAU
	var n = ceili(arc/TAU*(72 if quality==0 else 112))
	var y = DECK
	for layer in fills.size()+1:
		var h = SPONGE
		_surface(y,[
			[0.,0.,"974c20"],[.96,0.,"b96630"],[.99,.015,"ce7732"],
			[1.,.038,"eea74f"],[.999,.077,"ffcb72"],[1.,h-.068,"ffce75"],
			[.998,h-.035,"ef9f47"],[.982,h-.009,"cd702c"],[.95,h,"e89438"],
			[.69,h,"f9b45e"],[0.,h,"ffbe59"]
		],start,arc,n,.1,piece!=0)
		y += h
		if layer < fills.size():
			var fruit = JAM[fills[layer]]
			_surface(y,[
				[0.,0.,CREAM],[.965,0.,"d79d74"],[1.004,.011,"ffdab1"],
				[1.015,.029,CREAM],[1.01,.041,CREAM],[.99,.044,fruit],
				[1.015,.049,fruit],[1.019,.068,fruit],[1.014,.086,fruit],
				[.991,.09,fruit],[1.015,.094,CREAM],[1.009,.113,"ffdbb0"],
				[.975,FILLING,"dd9c6c"],[0.,FILLING,CREAM]
			],start,arc,n,.3,piece!=0)
			y += FILLING
	_surface(y,[
		[.991,-.017,"ddb395"],[1.004,-.026,"ffedd6"],[1.016,-.013,"fff2db"],
		[1.017,.007,CREAM],[1.006,.027,CREAM],[.982,COAT,CREAM],[.82,COAT,CREAM],
		[0.,COAT,CREAM]
	],start,arc,n,.5,piece!=0)
	return _mesh()

# Lobed cross sections along an arc-length sampled centreline. Each squeeze
# has a rounded join, a narrowing finish and the grooves of a star tip.
func _ribbon(points, tool, w, y):
	var n = 14 if quality==0 else 21
	var ink = paint(FROST[tool])
	var shadow = paint(SHADE[tool])
	var start = vertices.size()
	var distance = 0.
	var dir = Vector2.RIGHT
	for i in range(-1,points.size()+1):
		var k = clampi(i,0,points.size()-1)
		var p = points[k]
		var tangent = points[mini(k+1,points.size()-1)]-points[maxi(k-1,0)]
		if tangent.length_squared()>.000001:
			dir = tangent.normalized()
		if k>0 and k==i:
			distance += p.distance_to(points[k-1])
		var crest = sin(distance*32.)
		var width = w*(1.+.12*crest)
		var lift = w*(.58+.12*crest)
		if i!=k:
			p += dir*(i-k)*w*.78
			width *= .04
		var origin = Vector3(p.x,y+lift+_contact(p),p.y)
		var lateral = Vector3(-dir.y,0,dir.x)
		for j in n:
			var a = TAU*j/n
			var flute = .5+.5*cos(a*7.+.6*sin(distance*10.))
			var r = width*(.84+.32*flute)
			vertices.append(origin + r*(lateral*cos(a)+Vector3.UP*sin(a)))
			colors.append(ink.lerp(shadow,.27*(1.-flute)+.39*maxf(0.,-sin(a))))
	_stitch(start,n,points.size()+2)

func _rosette(p, tool, w):
	var n = 21 if quality==0 else 35
	var start = vertices.size()
	var tint = paint(FROST[tool])
	var shade = paint(SHADE[tool])
	var profile = [[.3,-.28],[1.,-.22],[1.31,.2],[1.37,.77],[1.1,1.27],[.81,1.89],[.45,2.27],[.16,2.6],[.015,2.86]]
	for row in profile:
		var t = row[1]/2.86
		for j in n:
			var a = TAU*j/n
			var ridge = .5+.5*cos(a*7.)
			var r = w*row[0]*(.74+.43*ridge)
			var spin = a+t*1.86
			vertices.append(p + Vector3(cos(spin)*r-.52*w*t*t*t,w*row[1],sin(spin)*r))
			colors.append(tint.lerp(shade,clampf(.5*(1.-ridge)+.27-.5*t,0.,.73)))
	_stitch(start,n,profile.size())

func _leaf(p, dir, size_factor):
	var start = vertices.size()
	var across = Vector3(-dir.z,0,dir.x)
	for i in 8:
		var t = float(i)/7.
		var f = maxf(.006,sin(PI*t))
		var center = p+size_factor*(dir*t+Vector3.UP*(.14*f+.09*t))
		for j in 8:
			var a = TAU*j/8.
			vertices.append(center+size_factor*f*(across*cos(a)*.34+Vector3.UP*(.09*absf(cos(a))+.067*sin(a))))
			colors.append(paint("b2d64a" if j==2 else ("79b03a" if j<4 else "3b8733")))
	_stitch(start,8,8)

func _strawberry(p, w):
	var profile = [[.08,0.,"980f27"],[.72,.02,"bd132e"],[.99,.48,"d8172b"],
		[.95,1.08,"f22a27"],[.67,1.68,"ff4d33"],[.34,2.12,"ff604c"],[.02,2.26,"ff9375"]]
	for row in profile:
		row[0] *= w
		row[1] *= w
	turn(p,profile,"db1531",14 if quality==0 else 24)
	for i in (10 if quality==0 else 18):
		var a = i*2.4
		var h = .43+1.42*i/(10. if quality==0 else 18.)
		var r = .996-.054*maxf(0.,h-.48)-.385*maxf(0.,h-1.08)-.21*maxf(0.,h-1.68)
		oval(p.x+w*cos(a)*r,p.y+h*w,p.z+w*sin(a)*r,.071*w,.117*w,.071*w,"ffcd76")
	for i in 5:
		var a = i*TAU/5.
		_leaf(p+Vector3.UP*w*.16,Vector3(cos(a),.03,sin(a)),w*1.41)

func _lemon(p,w):
	turn(p,[[.001,0],[1.31*w,0],[1.34*w,.36*w],[1.27*w,.45*w,"fff5b2"],
		[1.11*w,.46*w,"ffe993"],[.001,.46*w,"fff6b8"]],"ffb612",30)
	for i in 9:
		var a = i*TAU/9.
		var center = p+Vector3(cos(a)*.66,.475,sin(a)*.66)*w
		oval(center.x,center.y,center.z,w*.495,w*.085,w*.238,"ffcf26",0,-rad_to_deg(a))

func stroke_mesh(stroke, y):
	var points = stroke.points
	var w = stroke.width
	var tool = stroke.tool
	var p = Vector3(points[0].x,y-.002+_contact(points[0]),points[0].y)
	match tool:
		"berry": _strawberry(p,w)
		"lemon": _lemon(p,w)
		"mint":
			for i in 3:
				var a = 2.1*i+.35
				_leaf(p,Vector3(cos(a),.31,sin(a)),w*1.55)
		_:
			if points.size() < 3:
				_rosette(p,tool,w)
			else:
				_ribbon(points,tool,w,y)
	return _mesh()
