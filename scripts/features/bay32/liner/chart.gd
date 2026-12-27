extends RefCounted

const WORDS = preload("words.tres")
const INK = "163b4c"
const GLASS = "102f42dc"
const TEAL = "196862"
const GOLD = "ffcd6c"
const PAPER = "fffaeb"
const MINT = "cff1e2"
const NAMES = {"board":"Reception","cabin":"Your cabin","view":"Sea view","bag":"Bag rack",
	"exit":"Sun deck","dining":"Dining room","meal":"Dinner","dance":"Evening ball","return":"Pier"}
const ACTIONS = {"board":"Check in","cabin":"Enter cabin","view":"Look out to sea","bag":"Put bag away",
	"exit":"Back to deck","dining":"Enter restaurant","meal":"Order dinner","dance":"Join the dance","return":"Return to port"}
var _zh := false
var _words: Dictionary = WORDS.get_meta("labels")

func label(key,zh):
	return _words[key] if zh else key

func _t(key):
	return label(key,_zh)

func _button(h,m,id,txt,x,y,w,bg=GOLD,fg=INK):
	m.hot[id] = Rect2(x,y,w,48)
	h.btn(x,y,w,48,_t(txt),bg,fg,19)

func _compass(h,x,y):
	h.dot(x,y,18,GOLD)
	h.dot(x,y,15,INK)
	h.poly([Vector2(x+7,y-12),Vector2(x+4,y+3),Vector2(x-4,y-3)],GOLD)
	h.poly([Vector2(x-7,y+12),Vector2(x+4,y+3),Vector2(x-4,y-3)],PAPER)

func _boat(h,x,y,tint):
	h.poly([Vector2(x-23,y+5),Vector2(x+23,y+5),Vector2(x+15,y+14),Vector2(x-15,y+14)],tint)
	h.poly([Vector2(x-1,y-22),Vector2(x-1,y+1),Vector2(x-17,y+1)],tint)
	h.poly([Vector2(x+3,y-15),Vector2(x+3,y+1),Vector2(x+16,y+1)],tint)

func _destination(m,id):
	if id == "cabin": return _t("Cabin")+" "+str(m.voyage.cabin)
	if id == "dining" and m.voyage.served: return _t("Evening ball")
	return _t(NAMES[id])

func _marks(h,m,near):
	var goal = m.goal()
	# Keep labels attached to the landing in world space. Suppress labels
	# behind the camera, where the action bar is, or too near another pin.
	var occupied := []
	for id in [goal,"view","cabin","dining","exit","return"]:
		if id == near or id not in m.stops() or m.hot.has("to_"+id): continue
		if id == "return" and not m.voyage.danced: continue
		if id == "dining" and not m.voyage.packed: continue
		var point: Vector2 = m.Layout.POINTS[m.floor_id][id]
		var at = m.camera.pixel(m.floor_id,point,1.42)
		if not Rect2(72,86,856,256).has_point(at): continue
		var text = _destination(m,id)
		var w := clampi(int(h.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+26,80,144)
		var box = Rect2(round(at.x-w*.5),round(at.y-21),w,42)
		var clear = true
		for used in occupied:
			if used.intersects(box.grow(6.)): clear = false
		if not clear: continue
		occupied.append(box)
		var tint = GOLD if id == goal else GLASS
		h.box(box.position.x,box.position.y+4,w,33,tint,16)
		h.text(text,at.x,at.y-1,16,INK if id == goal else PAPER,w-10)
		h.poly([at+Vector2(-6,14),at+Vector2(6,14),at+Vector2(0,23)],tint)
		m.hot["to_"+id] = box
	if not m.route.is_empty():
		var p = m.camera.pixel(m.floor_id,m.route.back(),.06)
		if Rect2(15,75,970,289).has_point(p):
			h.oval(p.x,p.y,13,6,INK+"8c")
			h.oval(p.x,p.y,10,4,GOLD)

func _walk(h,m):
	var near = m.nearest()
	_marks(h,m,near)
	var p = m.STICK
	h.dot(p.x,p.y,57,"132c403c")
	h.ui.draw_arc(p,56,0,TAU,64,Color("ffffff87"),2.5,true)
	p += m.move_axis*37.
	h.dot(p.x,p.y,22,"fff9dfa3")
	m.hot.goal = Rect2(16,14,229,50)
	h.box(16,14,229,50,GLASS,25)
	_compass(h,43,39)
	h.text(_t("Walk to")+"  "+_destination(m,m.goal()),147,38,17,PAPER,162)
	_button(h,m,"leave","Leave",886,14,98,GLASS,PAPER)
	if near != "":
		var key = ACTIONS[near]
		if near == "return" and not m.voyage.danced: key = "Leave"
		_button(h,m,"action",key,780,376,202)
	if m.note_time > 0. or (not m.voyage.boarded and m.clock < 10.):
		var txt = _t(m.note if m.note_time > 0. else "Tap the compass to walk, or use the stick.")
		var w := clampi(int(h.FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)+44,196,500)
		h.box(500-w*.5,386,w,39,GLASS,19)
		h.text(txt,500,405,17,PAPER,w-24)

func _ticket(h,m):
	h.box(540,32,433,390,"102f426e",24)
	h.box(540,28,433,390,PAPER,24)
	h.box(545,33,423,101,INK,19)
	_boat(h,588,84,GOLD)
	h.text(_t("Board for free"),784,62,18,GOLD,320)
	h.text(_t("Choose your ocean view"),784,99,24,PAPER,320)
	for i in 2:
		var y = 147+74*i
		var tint = TEAL if i == 0 else "b34c41"
		var key = str(601+i)
		m.hot[key] = Rect2(560,y,393,64)
		h.box(560,y,393,64,MINT if i == 0 else "ffe2d4",15)
		h.box(571,y+9,82,46,tint,10)
		h.line(578,y+20,645,y+20,GOLD,3)
		h.text(key,612,y+37,19,PAPER)
		h.text(_t("Turquoise Suite" if i == 0 else "Coral Suite"),790,y+31,22,INK,255)
		h.line(920,y+24,928,y+32,tint,3)
		h.line(928,y+32,920,y+40,tint,3)
	h.text(_t("Both rooms include dinner and the evening ball."),756,315,16,TEAL,406)
	_button(h,m,"cancel","Not yet",621,347,270,GOLD)

func _print(h,photo,area: Rect2):
	var crop_width = 342.*area.size.x/area.size.y
	h.ui.draw_texture_rect_region(photo,area,Rect2((760.-crop_width)*.5,0,crop_width,342))

func _postcard(h,m):
	h.box(522,19,450,415,GLASS,20)
	h.box(522,15,450,415,PAPER,20)
	var pictures = m.prints.duplicate()
	if m.photograph != null: pictures.push_front(m.photograph)
	if pictures.size() == 3:
		_print(h,pictures[0],Rect2(540,33,275,186))
		_print(h,pictures[1],Rect2(820,33,134,91))
		_print(h,pictures[2],Rect2(820,129,134,90))
	elif pictures.size() == 2:
		for i in 2: _print(h,pictures[i],Rect2(540+210*i,33,204,186))
	elif pictures.size() == 1:
		h.ui.draw_texture_rect(pictures[0],Rect2(540,33,414,186),false)
	else:
		h.box(540,33,414,186,INK,8)
		_boat(h,747,124,GOLD)
	h.dot(911,241,33,PAPER)
	h.dot(911,241,30,TEAL)
	h.dot(911,241,27,PAPER)
	_boat(h,911,241,TEAL)
	h.text(_t("A night at sea"),702,249,26,INK,304)
	h.line(545,273,950,273,"e4ccb2",2)
	h.text(_t("Cabin")+" "+str(m.voyage.cabin)+"   /   "+_t("Dinner")+"   /   "+_t("Dance"),747,295,17,TEAL,404)
	var collected = m.voyage.snapshot().get("day",0) == h.s.day
	var stamp = "Today's stamp collected" if collected else "New stamp on arrival"
	h.text(_t(m.note if m.note_time > 0. else stamp),747,329,19,INK,410)
	_button(h,m,"cancel","Keep exploring",540,360,197,MINT)
	_button(h,m,"confirm","Back to port",752,360,202)

func _overlay(h,m):
	h.box(0,0,1000,450,"102f427a")
	h.box(282,123,436,204,PAPER,24)
	if m.paused:
		h.text(_t("Paused"),500,183,27,INK)
		_button(h,m,"resume","Resume",368,240,264)
	else:
		h.text(_t("Leave now?"),500,166,25,INK)
		var message = "Your trip will end without a stamp." if m.voyage.boarded else "Go back to Lantern Hall?"
		h.text(_t(message),500,211,17,TEAL,401)
		_button(h,m,"cancel","Not yet",305,250,185,MINT)
		_button(h,m,"confirm","Leave",510,250,185)

func _scope(h,m):
	var locked = m.in_frame()
	var tint = MINT if locked else GOLD
	var prompt = "Find the lighthouse." if m.sightings == 0 else "Follow the sailboat."
	h.box(254,13,492,67,GLASS,22)
	h.text(str(m.sightings+1)+" / 2    "+prompt,500,34,21,tint,470)
	h.text(_t(prompt) if _zh else "Drag to frame it, then take a photo.",500,61,16,PAPER,466)
	for x in [-1,1]:
		for y in [-1,1]:
			var p = Vector2(500+72*x,225+68*y)
			for dir in [Vector2(x,0),Vector2(0,y)]:
				h.ui.draw_line(p,p-dir*23,Color(INK),6.,true)
				h.ui.draw_line(p,p-dir*23,Color(tint),3.,true)
	h.dot(500,225,3,tint)
	var hint = "In focus!" if locked else "Drag to adjust the view."
	if not locked and m.missed:
		hint = "Look farther left." if m.focus_offset().x < 0 else "Look farther right."
		if absf(m.focus_offset().x) <= 72: hint = "Aim higher." if m.focus_offset().y < 0 else "Aim lower."
	h.box(322,380,356,42,GLASS,21)
	h.text(_t(hint),500,400,18,tint,335)
	_button(h,m,"cancel","Zoom out",16,14,143,GLASS,PAPER)
	_button(h,m,"capture","Take photo",785,376,196,tint)

func draw(h,m,zh):
	_zh = zh
	match m.mode:
		"walk": _walk(h,m)
		"ticket": _ticket(h,m)
		"postcard": _postcard(h,m)
		"paused","leave": _overlay(h,m)
		"scope": _scope(h,m)
		"view":
			_button(h,m,"cancel","Close camera",16,14,161,GLASS,PAPER)
			if m.floor_id == "deck" and m.sightings < 2:
				_button(h,m,"scope","Telescope",816,14,165,GLASS,PAPER)
			_button(h,m,"photo","Take photo",785,376,196)
			var text = "Look at the horizon." if m.floor_id == "deck" else "That's a lovely view!"
			h.box(269,376,462,55,GLASS,21)
			h.text(text,500,392,18,GOLD,435)
			h.text(_t(text if zh else "Drag the scene to look around."),500,415,16,PAPER,435)
