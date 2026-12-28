extends RefCounted

# Tiny piped rosettes, fruit and a honey jar drawn at HUD resolution.
const TONES = {"cream":"fffdf2", "pink":"f48da3", "cocoa":"8d4b38",
	"lemon":"ffce45", "berry":"dc424c", "honey":"f6aa2c", "mint":"459566"}

static func draw(h, kind, x, y, r):
	var c = h.ink(TONES[kind])
	var center = Vector2(x,y)
	h.oval(x, y+r*0.79, r*0.93, r*0.27, "662c202b")
	match kind:
		"honey":
			h.box(x-r*0.81,y-r*0.65,1.62*r,1.55*r,"c77c28",r*0.45)
			h.box(x-r*0.70,y-r*0.56,1.4*r,1.30*r,c,r*0.4)
			h.box(x-r*0.76,y-r*0.28,1.52*r,r*0.67,"fff4c5",1)
			h.dot(x, y+r*0.04, r*0.24, "f39832")
			h.box(x-r*0.71,y-r*0.94,1.42*r,r*0.42,"523832",r*0.17)
			h.box(x-r*0.61,y-r*0.93,1.01*r,r*0.10,"a9765b",1)
		"berry":
			h.dot(x,y-r*0.09,r*0.83,"a72939")
			h.dot(x,y+r*0.37,r*0.59,"a72939")
			h.dot(x-r*0.06,y-r*0.07,r*0.76,c)
			h.dot(x-r*0.04,y+r*0.31,r*0.56,c)
			for i in 5:
				var p = center + Vector2.from_angle(i*TAU/5.0+0.3)*r*0.46
				h.oval(p.x,p.y+r*0.11,r*0.06,r*0.1,"ffe59e")
			h.oval(x-r*0.29,y-r*0.15,r*0.14,r*0.18,"ff9a8b")
			h.oval(x,y-r*0.72,r*0.77,r*0.21,"307958")
			h.oval(x+r*0.08,y-r*0.78,r*0.22,r*0.37,"5b9d4e")
		"lemon":
			h.dot(x,y,r,"dd8d28")
			h.dot(x,y-r*0.05,r*0.94,c)
			h.dot(x,y-r*0.05,r*0.82,"fffbed")
			for i in 7:
				var a = i*TAU/7.0
				var points = [center]
				for j in 5:
					points.append(center + Vector2.from_angle(a+0.06+j*0.19)*r*0.71)
				h.poly(points,c)
			h.dot(x,y,r*0.15,"fff8d8")
		"mint":
			for sign_x in [-1, 1]:
				var tip = center + Vector2(0.93*sign_x,-0.81 if sign_x < 0 else -0.51)*r
				var stem = center + Vector2(-0.20*sign_x,0.61)*r
				var points = []
				for i in 16:
					var t = i*TAU/16.0
					points.append((stem+tip)*0.5+(tip-stem)*(cos(t)*0.5)+(tip-stem).orthogonal()*(sin(t)*0.24))
				h.poly(points, c.darkened(0.17) if sign_x > 0 else c)
				h.line(stem.x,stem.y,tip.x,tip.y,"b6e0a1",r*0.075)
		_:
			h.dot(x,y,r*0.94,"cb9774" if kind == "cream" else c.darkened(0.28))
			for i in 7:
				var d = Vector2.from_angle(i*TAU/7.0)
				var p = center + r*0.53*d
				h.dot(p.x,p.y,r*0.43,c.darkened(0.16))
				h.dot(p.x-r*0.02,p.y-r*0.1,r*0.37,c)
			h.dot(x,y,r*0.59,c.darkened(0.12))
			h.dot(x,y-r*0.19,r*0.48,c.lightened(0.21))
			h.dot(x-r*0.12,y-r*0.36,r*0.20,c.lightened(0.57))

static func layers(h, x, y, fills):
	var height = 9
	var top = y - height * fills.size()
	for i in fills.size()+1:
		var cy = top + 2*height*(fills.size()-i)
		h.box(x-49,cy-5,98,11,"ba6836",4)
		h.box(x-48,cy-5,96,9,"f2b66c",4)
		for j in 8:
			h.dot(x-40+11*j, cy-1+(j%2)*2, 1.2, "ce843e")
		if i < fills.size():
			h.box(x-52,cy-13,104,8,TONES[fills[i]],4)
			h.box(x-44,cy-12,80,2,"ffffff51",1)
	h.box(x-51,top-10,102,6,"fff9e8",3)
	h.box(x-60,top+2*height*fills.size()+6,120,5,"98b7b0",3)

static func pattern(h, kind, x, y, radius):
	h.dot(x,y,radius+3,"edc192")
	h.dot(x,y,radius,"fff9e5")
	var n = 8 if kind == "dots" else 36
	for i in n:
		var t = i * TAU / n
		var p = Vector2.from_angle(t)*radius*0.76
		if kind == "heart":
			p = Vector2(16 * pow(absf(sin(t)),3) * signf(sin(t)), -13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t)-2.5)*radius*0.046
		h.dot(x+p.x,y+p.y,radius*(0.16 if kind=="dots" else 0.09),"c84a59")
