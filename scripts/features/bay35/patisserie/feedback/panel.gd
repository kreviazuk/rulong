extends RefCounted

const Words = preload("words.tres")
const Garnish = preload("garnish.gd")
const INK = "492e2b"
const COFFEE = "603b33"
const TEXT = "81544a"
const BERRY = "a3334a"
const GREEN = "246658"
const PAPER = "fff9edfc"
const WHITE = "fffdf5"
const MILK = "f5e6d4"
const GOLD = "ffc86a"
const MINT = "d9ede2"
const PINK = "f8dad6"
const DARK = "412623f5"
const ALERT = {"wrong":"Check the first filling and try again.", "full":"Undo or clear this step to continue.",
	"empty":"Nothing to undo here.", "reset":"Tap again to clear this step only.", "replay":"Follow the English lines on the ticket."}
const STEPS = {"order":"Custom cakes", "confirm":"Check the order", "stack":"Stack the layers",
	"ice":"Spread the icing", "pipe":"Pipe & decorate", "change":"A small change", "cut":"Check the slice", "result":"Your score"}
const PATTERN = {"ring":"Ring", "heart":"Heart", "dots":"8 dots"}
const FILL = {"berry":"Strawberries", "mint":"Mint", "lemon":"Lemon", "cocoa":"Cocoa", "honey":"Honey"}
const NEED = {"fills":"Layer order", "ice":"More icing", "pattern":"Finish the pattern", "top":"Center topping", "ban":"Remove topping"}
const BERRY_LINE = "Strawberries on top, but none in the middle."
const FREE_LINE = "Try a swirl of pink cream!"
const CHANGE = "Can you put %s in the center?"

var h
var m
var zh = false
var w = 220.0
var left = 0.0
var right = 0.0
var center = 0.0
var y = 0.0
var bottom = 0.0
var inner = 0.0

static func entry(chinese:bool) -> String:
	return Words.get_meta("zh")["Cake counter"] if chinese else "Cake counter"

func _t(key):
	return Words.get_meta("zh").get(key,key) if zh else key

func _mix(ids, translated):
	var parts = []
	for id in ids:
		parts.append(_t(id.capitalize()) if translated else id.capitalize())
	return " → ".join(parts)

func _special(order):
	return order.top == "berry" and "berry" not in order.fills

# Keep target speech identical in both locales. The host may supply recorded
# audio, a speech adapter or a test double. No direct speech service here.
func sentence(model) -> String:
	if model.mode == "free":
		return FREE_LINE
	var order = model.book.order
	if model.phase == "change" or model.changed:
		return (CHANGE % FILL[order.change].to_lower()) + " The first topping is optional. Keep the rest as it is."
	var layers = _mix(order.fills, false).replace(" → ", ", then ").to_lower()
	var request = BERRY_LINE if _special(order) else FILL[order.top] + " in the center, please."
	var pattern = {"dots":"eight dots", "ring":"a ring", "heart":"a heart"}[order.pattern]
	return "%d layers, with %s. %s Pipe %s. No %s on top." % [order.layers, layers, request, pattern, FILL[order.ban].to_lower()]

func _text(value, x, cy, px=16, color=INK, limit=200.0, align_left=false):
	var font = h.FONT
	var size = int(px)
	var width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if width > limit:
		size = maxi(10, floori(size * limit / width))
		width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at = Vector2(x if align_left else x-width*0.5, cy+(font.get_ascent(size)-font.get_descent(size))*0.5)
	h.ui.draw_string(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, h.ink(color))

func _button(id, label, x, top, width, height=44.0, bg=MILK, px=16):
	var key = m.PREFIX + id
	m.hot[key] = Rect2(x,top,width,height)
	var ink = WHITE if bg in [GREEN, BERRY, DARK, COFFEE] else INK
	if m.controls.focus == key:
		h.box(x-3, top-3, width+6, height+6, GOLD, 15)
		h.box(x-1, top-1, width+2, height+2, COFFEE, 12)
	if m.controls.pressed == key:
		top += 2
		bg = h.ink(bg).darkened(0.09)
	else:
		h.box(x,top+2,width,height,"52291b4a",12)
	h.box(x,top,width,height,bg,12)
	if label != "":
		_text(label, x+width*0.5, top+height*0.5-1, px, ink, width-13)

func _paper(x, top, height):
	h.box(x-2,top+3,w+4,height+2,"3a190d3f",19)
	h.box(x,top,w,height,PAPER,17)
	h.box(x+10,top+2,w-20,2,"ffffffaa",1)

func _dash(x, cy):
	var count = int(inner / 10)
	for i in count:
		h.line(x+14+i*10,cy,x+19+i*10,cy,"d4b598",1.4)

func _row(x, cy, label, value, icon="", tint=INK):
	if icon != "":
		Garnish.draw(h,icon,x+29,cy,12)
	_text(label,x+49,cy,14,TEXT,inner*0.38,true)
	_text(value,x+w*0.785,cy,16,tint,inner*0.36)

func _meter(x, top, caption, value):
	_text(caption,x+15,top,16,TEXT,inner*0.62,true)
	_text("%d%%" % floori(value*100), x+w-43,top,18,GREEN,62)
	h.box(x+14,top+16,inner,10,"e4d2bc",5)
	h.box(x+14,top+16,inner*value,10,GREEN,5)

func _ticket():
	var order = m.book.order
	var x = left
	var c = x+w*0.5
	_paper(x,y,360)
	h.box(x,y,w,42,COFFEE,16)
	h.box(x,y+22,w,20,COFFEE,0)
	for i in 5:
		var cx = c+(i-2)*29
		h.dot(cx,y+4,4,"2d1913")
		h.box(cx-2,y-4,4,12,"efbf85",2)
	var title = "Original" if m.phase == "change" else ("Order" if m.unlocked else "First order")
	_text(_t(title)+"   # %02d" % (m.ticket+1), c, y+24, 18, WHITE, inner)
	_text("%d layers" % order.layers + "   ·   " + _t("From the bottom"), c, y+(58 if zh else 66), 14, TEXT, inner)
	_text(_mix(order.fills, false), c, y+(82 if zh else 93), 16, INK, inner)
	if zh:
		_text((_t("%d layers") % order.layers)+"   "+_mix(order.fills,true), c, y+106, 13, TEXT, inner)
	if m.changed:
		_text("Can you put %s" % FILL[order.change].to_lower(), c,y+130,15,BERRY,inner)
		_text("in the center?",c,y+154,15,BERRY,inner)
	elif _special(order):
		_text("Strawberries on top,",c,y+130,15,BERRY,inner)
		_text("but none in the middle.",c,y+154,15,BERRY,inner)
	else:
		_text(FILL[order.top]+" in the center,",c,y+130,16,BERRY,inner)
		_text("please.",c,y+154,16,BERRY,inner)
	if zh and _special(order) and not m.changed:
		_text(_t(BERRY_LINE), c, y+176, 13, TEXT, inner)
	_dash(x,y+192)
	Garnish.pattern(h,order.pattern,x+29,y+214,13)
	_row(x,y+214,_t("Pattern"),_t(PATTERN[order.pattern]))
	var top = order.change if m.changed else order.top
	_row(x,y+250,_t("Center"),_t(top.capitalize()),top,GREEN)
	_row(x,y+285,_t("Leave off"),_t(order.ban.capitalize()),order.ban,BERRY)
	_button("listen",_t("Replay request" if m.phase == "change" or m.changed else "Replay order"),x+14,y+306,inner,42,MINT)

func _recipe():
	var c = left + w*0.5
	_paper(left,y,360)
	_text(_t("Your recipe"),c,y+30,20,INK,inner)
	Garnish.layers(h,c,y+86,m.book.fills)
	_text(_t("%d layers") % (1+m.book.fills.size()),c,y+146,17,COFFEE,inner)
	_text(_mix(m.book.fills,true) if m.book.fills else _t("No filling yet"),c,y+172,15,TEXT,inner)
	_dash(left,y+194)
	_meter(left,y+216,_t("Coverage"),m.book.coverage())
	_text(FREE_LINE,c,y+264,15,BERRY,inner)
	if zh:
		_text(_t(FREE_LINE),c,y+285,14,TEXT,inner)
	_button("listen",_t("Read tips"),left+14,y+306,inner,42,MINT)

func _shelf():
	var x = right
	var c = x+w*0.5
	if m.unlocked:
		_paper(x,y,360)
		_text(_t("Choose an order"),c,y+30,20,INK,inner)
		_button("prev","‹",x+14,y+57,49,45,MILK,25)
		_text("%02d / %02d" % [m.ticket+1,m.book.ORDERS.size()],c,y+80,18,TEXT,w-133)
		_button("next_order","›",x+w-63,y+57,49,45,MILK,25)
		_button("accept",_t("Take order")+"   →",x+14,y+116,inner,52,GREEN,19)
		_dash(x,y+191)
		_button("free",_t("Free design"),x+14,y+213,inner,48,GOLD,18)
		_button("challenge",_t("Three orders"),x+14,y+272,inner,48,BERRY,18)
		_text(_t("Studio best")+"   %d / 300" % m.best,c,y+339,14,TEXT,inner)
	else:
		var top = y + 57
		_paper(x,top,245)
		Garnish.draw(h,"honey",c,top+38,22)
		_text(_t("Make your first cake"),c,top+86,19,INK,inner)
		_text(_t("Finish this order to unlock"),c,top+120,15,TEXT,inner)
		_text(_t("free design and challenges."),c,top+142,15,TEXT,inner)
		_button("accept",_t("Take order")+"   →",x+14,top+174,inner,53,GREEN,19)

func _layers():
	var x = right
	var c = x+w*0.5
	var confirm = m.phase == "confirm"
	_paper(x,y,360)
	if confirm:
		_text("Which filling goes first?",c,y+38,18,INK,inner)
		_text(_t("Which filling goes first?") if zh else "I’ll start with…",c,y+69,17,TEXT,inner)
	else:
		_text(_t("Add a filling"),c,y+27,19,INK,inner)
		_text(_t("Each filling adds a layer."),c,y+53,14,TEXT,inner)
		_text(_t("%d layers") % (m.book.fills.size()+1),c,y+80,16,GREEN,inner)
	for i in m.book.FILLINGS.size():
		var id = m.book.FILLINGS[i]
		var top = y+102+i*56
		_button(("answer:" if confirm else "fill:")+id,"",x+14,top,inner,48,MILK)
		Garnish.draw(h,id,x+43,top+24,16)
		var label = id.capitalize()
		if zh:
			label += "   " + _t(label)
		_text(label,x+72,top+23,17,INK,inner-68,true)
	if not confirm and m.book.fills:
		_text(_mix(m.book.fills, true),c,y+338,14,GREEN,inner)

func _ice():
	var c = right+w*0.5
	_paper(right,y,360)
	Garnish.draw(h,"cream",c,y+44,23)
	_text(_t("Drag across the cake."),c,y+91,18,INK,inner)
	_text(_t("Slide a second finger"),c,y+129,16,TEXT,inner)
	_text(_t("to turn the stand."),c,y+151,16,TEXT,inner)
	_dash(right,y+178)
	_meter(right,y+207,_t("Coverage"),m.book.coverage())
	if m.mode != "free":
		_text(_t("Cover at least 78%."),c,y+263,16,GREEN,inner)
	_button("assist",_t("Spread one strip"),right+14,y+295,inner,50,MINT)

func _pipe():
	var c = right+w*0.5
	var fruit = m.tool in m.book.TOPPINGS
	_paper(right,y,360)
	_text(_t("Tap to add a topping" if fruit else "Drag to pipe · tap to dab"),c,y+23,16,INK,inner)
	var cell = (inner-12)/3.0
	for i in m.TOOLS.size():
		var id = m.TOOLS[i]
		var x = right+14+(cell+6)*(i%3)
		var top = y+43+79*floori(i/3.0)
		var active = id == m.tool
		_button("tool:"+id,"",x,top,cell,71,GREEN if active else MILK)
		Garnish.draw(h,id,x+cell*0.5,top+23,16)
		_text(_t(id.capitalize()),x+cell*0.5,top+53,14,WHITE if active else INK,cell-6)
	if m.mode == "free":
		var tip = m.nozzle
		_button("size","",right+14,y+202,inner,43,MILK)
		for i in 3:
			var cx = right+32+i*23
			if i == tip:
				h.dot(cx,y+224,10,BERRY)
			h.dot(cx,y+224,3.0+2*i,WHITE if i==tip else TEXT)
		_text(_t("Tip")+"  "+_t(["Fine","Medium","Wide"][tip]),c+35,y+223,15,INK,inner-80)
	else:
		_meter(right,y+217,_t("Pattern"),m.book.pattern_progress())
	var label = _t("Hide guide" if m.guide else "Show guide")
	if m.mode == "free":
		label += " · " + _t(PATTERN[m.book.order.pattern])
	_button("guide",label,right+14,y+253,inner,41,MILK)
	_button("assist",_t("Place one" if fruit else "Pipe one"),right+14,y+304,inner,44,MINT)
	if not m.guide:
		return
	var dots = m.book.remaining_targets()
	for p in dots:
		var at = m.project(p)
		h.dot(at.x,at.y,4.0,"ffffffad")
		h.dot(at.x,at.y,2.5,"a3334ac0")
	if fruit and m.mode != "free":
		var at = m.project(Vector2.ZERO)
		h.ui.draw_arc(at,16,0,TAU,32,h.ink("fff9edc0"),4,true)
		h.ui.draw_arc(at,16,0,TAU,32,h.ink("246658c0"),2,true)

func _change():
	var c = right+w*0.5
	var order = m.book.order
	var name = FILL[order.change].to_lower()
	_paper(right,y,360)
	_text(_t("New request"),c,y+28,19,BERRY,inner)
	Garnish.draw(h,order.top,c-54,y+79,18)
	_text("→",c,y+79,24,TEXT,40)
	Garnish.draw(h,order.change,c+54,y+79,24)
	_text("Can you put "+name,c,y+135,17,INK,inner)
	_text("in the center?",c,y+158,17,INK,inner)
	if zh:
		_text(_t(CHANGE) % _t(order.change.capitalize()),c,y+184,14,TEXT,inner)
	_dash(right,y+208)
	_text(_t("The first topping is optional."),c,y+237,15,TEXT,inner)
	_text(_t("Keep the rest as it is."),c,y+260,15,TEXT,inner)
	_button("agree",_t("Got it")+"   →",right+14,y+294,inner,50,GREEN,18)

func _review():
	var x = right
	var c = x+w*0.5
	var free = m.mode == "free"
	_paper(right,y,360)
	if m.phase == "cut":
		var missing = m.result.missing
		if missing.is_empty():
			_text(_t("Your creation" if free else "All checks passed"),c,y+36,19,GREEN,inner)
			Garnish.layers(h,c,y+114,m.book.fills)
			_text(_t("%d layers") % (m.book.fills.size()+1),c,y+177,17,TEXT,inner)
			_text(_mix(m.book.fills, true) if m.book.fills else _t("No filling yet"),c,y+208,16,INK,inner)
			_meter(x,y+248,_t("Coverage"),m.book.coverage())
		else:
			_text(_t("Tap a line to fix it"),c,y+26,18,BERRY,inner)
			for i in missing.size():
				var issue = missing[i]
				_button("fix:"+issue,_t(NEED[issue])+"   ›",x+14,y+49+48*i,inner,41,PINK,16)
		_button("submit",_t("Finish" if free else "Serve cake")+"   ✓",x+14,y+296,inner,50,GREEN,18)
	else:
		var points = m.result.score
		_text(_t("Your cake is ready!" if free else ("Perfect, thank you!" if points==100 else ("Almost there!" if points>=75 else "Try a different design."))),c,y+34,18,INK,inner)
		if free:
			Garnish.layers(h,c,y+111,m.book.fills)
		else:
			_text("%d / 100" % points,c,y+91,33,GREEN,inner)
			_text("★".repeat(ceili(points*0.03))+"☆".repeat(3-ceili(points*0.03)),c,y+138,26,"c17a1b",inner)
		if m.mode == "challenge":
			_text(_t("Three-order total")+"   %d / 300" % m.scores.reduce(func(a,b):return a+b,0),c,y+177,16,BERRY,inner)
			if m.scores.size() < m.ROUND_SIZE:
				_button("continue",_t("Next order")+"   →",x+14,y+199,inner,45,GREEN)
		_button("redo",_t("Start over"),x+14,y+253,inner,42,MILK)
		_button("home",_t("Orders"),x+14,y+304,inner,43,GOLD)
	_button("whole",_t("Slice" if m.whole else "Whole cake"),left,bottom,w,46,MILK)
	_button("spin",_t("Stop" if m.spin > 0 else "Full turn"),right,bottom,w,46,GOLD)

func _toolbar():
	var half = (w-8)*0.5
	var top = y-50
	_button("exit",_t("Bakery"),left,top,half,40,DARK)
	if m.phase != "order":
		_button("back",_t("Back"),left+half+8,top,half,40,DARK)
	_button("mute",_t("Sound on" if m.muted else "Mute"),right,top,half,40,DARK)
	_button("language","English" if zh else "\u4e2d\u6587",right+half+8,top,half,40,DARK)
	var title = _t(STEPS[m.phase])
	if m.phase == "order":
		title = _t("Honey Bakery")+"   ·   "+title
	elif m.mode == "challenge":
		title = "%d / 3   ·   " % mini(3,m.scores.size()+(0 if m.phase=="result" else 1)) + title
	elif m.mode == "free":
		title = _t("Free design") + "   ·   " + (_t("Your creation") if m.phase == "result" else title)
	if m.notice > 0 and m.message in ALERT:
		title = _t(ALERT[m.message])
	var width = clampf(h.FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+52,186,center*2-2*(left+w+10))
	# On a 4:3 tablet the camera fills nearly the entire center column.
	# Keep the full top surface and rim available for input.
	var banner_y = 12
	h.box(center-width*0.5,banner_y,width,40,BERRY if m.message in ALERT else DARK,19)
	_text(title,center,banner_y+19,18,WHITE,width-30)
	if m.phase in ["stack","ice","pipe","cut","result"]:
		var turn_y = m.field.size.y - 64
		h.box(center-122,turn_y,244,46,DARK,18)
		_button("turn_l","‹",center-122,turn_y,58,46,GOLD,25)
		_button("turn_r","›",center+64,turn_y,58,46,GOLD,25)
		_text(_t("Turn")+"  %d°" % posmod(roundi(rad_to_deg(m.angle)),360),center,turn_y+22,17,WHITE,118)
	if m.phase in ["stack","ice","pipe"]:
		_button("undo",_t("Undo layer" if m.phase=="stack" else "Undo"),left,bottom,half,46,MILK)
		_button("reset",_t("Clear now" if m.message=="reset" else "Clear step"),left+half+8,bottom,half,46,PINK)
		var next = "Next"
		if m.phase == "pipe":
			next = "Update order" if m.mode != "free" and not m.changed and m.book.order.change != "" else "Cut cake"
		_button("next",_t(next)+"   →",right,bottom,w,46,GREEN,18)

func draw(host, model):
	h = host
	m = model
	zh = m.zh
	center = m.field.size.x*0.5
	left = 17.0
	w = clampf(center*0.48-left,220,238)
	inner = w-28
	right = center*2-left-w
	y = floorf((m.field.size.y-500)*0.5)+62
	bottom = y+374
	if m.mode == "free":
		_recipe()
	else:
		_ticket()
	match m.phase:
		"order": _shelf()
		"confirm", "stack": _layers()
		"ice": _ice()
		"pipe": _pipe()
		"change": _change()
		"cut", "result": _review()
	_toolbar()
	h = null
	m = null
