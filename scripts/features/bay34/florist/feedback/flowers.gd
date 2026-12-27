extends RefCounted

# Small illustrated seed labels. Shapes differ even between flowers of one color.
const TINT = ["dc535b", "fa9cae", "fffdf3", "ffbc32", "9e78cc", "6392df", "fffcee", "ed7799"]
const DARK = ["a43753", "d8758a", "98ac99", "e68925", "8255ad", "3a649c", "849e8b", "aa4863"]

static func _petals(h, p, r, n, color, offset, pointed=false):
	for i in n:
		var d = Vector2.from_angle(TAU*i/n + offset)
		if pointed:
			var v = d.orthogonal() * r * .32
			h.poly([p,p+d*r*.54+v,p+d*r,p+d*r*.54-v], color)
		else:
			var q = p+d*r*.57
			h.dot(q.x, q.y, r*.43, color)

static func draw(h, id, x, y, r):
	var p = Vector2(x,y)
	var tint = TINT[id]
	var edge = DARK[id]
	h.poly([p, p+Vector2(.2,.8)*r, p+Vector2(1.25,1.)*r, p+Vector2(.85,.32)*r], "4e8874")
	h.poly([p, p+Vector2(-.2,.65)*r, p+Vector2(-1.25,.9)*r, p+Vector2(-.9,.27)*r], "93ae70")
	match int(id):
		0,1:
			_petals(h,p,r,6,edge,.2)
			_petals(h,p,r*.92,6,tint,.7)
			h.dot(x,y,r*.59,edge)
			_petals(h,p,r*.52,4,tint,.13)
			h.dot(x,y,r*.27,"ffcf92" if id==1 else edge)
		4:
			h.line(x,y-r,x,y+r,"4e8874",r*.2)
			for i in 3:
				for side in [-1,1]:
					h.dot(x+side*r*.29,y+r*(.48-i*.52),r*.35,edge if side>0 else tint)
			h.dot(x,y-r*.94,r*.32,tint)
		7:
			h.oval(x,y-r*.1,r*.79,r*.94,tint)
			h.poly([p+Vector2(-.91,-.93)*r,p+Vector2(.55,.33)*r,p+Vector2(.19,.8)*r,p+Vector2(-.67,.38)*r],edge)
			h.poly([p+Vector2(.91,-.93)*r,p+Vector2(.74,.31)*r,p+Vector2(.04,.8)*r,p+Vector2(-.41,.46)*r],tint)
		_:
			var n = [0,0,8,13,0,9,6,0][int(id)]
			var pointed = id!=2
			if id==2 or id==6:
				_petals(h,p,r*1.14,n,edge,0.,pointed)
			else:
				_petals(h,p+Vector2(0,1.2),r*1.06,n,edge,0.,pointed)
			_petals(h, p,r,n,tint,0.,pointed)
			h.dot(x,y,r*(.49 if id==3 else .39),"8c4e36" if id==3 else "efa736")
			h.dot(x-r*.09,y-r*.07,r*.18,"c4793a" if id==3 else "ffdc68")

static func silhouette(h, shape, x, y):
	var heights = {"dome":[12,20,24,20,12], "spire":[10,16,26,16,10], "fan":[23,18,13,18,23]}[shape]
	for i in 5:
		var dx = (i-2)*10
		var top = y-heights[i]
		h.line(x+dx*.25,y+4,x+dx,top,"7d9b78",1.7)
		h.dot(x+dx,top,4.6,"ce6373" if i%2==0 else "eba159")
	h.box(x-9,y,18,8,"80ab9c",4)
