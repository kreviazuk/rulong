extends RefCounted

const TEAL = "13767a"
const INK = "124259"
const RED = "ed6349"
const LIGHT = "fffdef"
const SUN = "ffbb41"

static func paint(h,i,p):
	h.dot(p.x,p.y,20,["b1e6e7","b7e3dc","b9dfef","cbe8f0","f4dea8"][i])
	var x = p.x
	var y = p.y
	match i:
		0:
			h.dot(x-2,y+1,13,TEAL)
			h.dot(x+3,y+1,10,"b1e6e7")
			h.dot(x-4,y-10,4,LIGHT)
			h.dot(x,y-9,4,LIGHT)
			h.dot(x+3,y-7,3,LIGHT)
			h.line(x-4,y+12,x+12,y-3,RED,6)
			h.line(x-3,y+12,x+12,y-3,SUN,2)
		1:
			h.line(x-14,y+10,x+12,y+10,INK,3)
			h.line(x+11,y+10,x+15,y+7,INK,3)
			h.poly([p+Vector2(-7,5),p+Vector2(-3,-16),p+Vector2(11,1)],RED)
			h.poly([p+Vector2(-6,1),p+Vector2(-5,-4),p+Vector2(5,-6),p+Vector2(8,-2)],SUN)
			h.line(x-7,y+9,x-3,y-16,INK,2)
		2:
			h.line(x+1,y-10,x+5,y-10,INK,3)
			h.line(x+4,y-10,x+8,y-1,TEAL,4)
			h.line(x-12,y-4,x-1,y-4,INK,4)
			h.poly([p+Vector2(-14,-3),p+Vector2(16,-6),p+Vector2(10,4),p+Vector2(-12,6)],RED)
			h.line(x-13,y+5,x+11,y+3,INK,4)
			h.line(x-7,y,x+12,y-2,LIGHT,2)
		3:
			for side in [-1,1]:
				h.line(x+14*side,y-3,x,y+9,INK,1.3)
				h.line(x+6*side,y-3,x,y+9,INK,1.3)
			for k in 5:
				var a = PI+k*PI/5.
				var b = a+PI/5.
				h.poly([p+Vector2(0,-3),p+Vector2(0,-3)+Vector2.from_angle(a)*15.,
					p+Vector2(0,-3)+Vector2.from_angle((a+b)*.5)*15.5,
					p+Vector2(0,-3)+Vector2.from_angle(b)*15.],RED if k%2==0 else SUN)
			h.dot(x,y+8,3,INK)
			h.line(x,y+9,x-2,y+15,INK,4)
		4:
			h.dot(x,y,16,INK)
			h.dot(x,y,14.5,LIGHT)
			for k in 3:
				var dir = Vector2.from_angle(.22+k*TAU/3.)
				var side = dir.orthogonal()
				h.poly([p,p+dir*3.-side*10.,p+dir*8.-side*12.,p+dir*12.-side*8.,p+dir*8.-side*6.,p+dir*3.+side*4.],[RED,SUN,TEAL][k])
				h.ui.draw_polyline(PackedVector2Array([p,p+dir*3.-side*10.,p+dir*8.-side*12.]),Color(INK),1.3,true)
	if i < 3:
		for j in 2:
			h.line(x-11+10*j,y+12,x-4+10*j,y+12,LIGHT,2.5)
