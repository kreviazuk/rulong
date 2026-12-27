extends RefCounted
const HolidayText=preload("res://scripts/features/bay34/language.tres")

const Words = preload("res://scripts/features/bay34/florist/feedback/words.tres")
const Art = preload("res://scripts/features/bay34/florist/feedback/flowers.gd")
const BOOK = preload("res://scripts/features/bay34/florist/rules/book.gd")
const INK = "203f3b"
const DARK = "123d38f2"
const GREEN = "206857"
const FERN = "567164"
const PAPER = "fff8eafc"
const WHITE = "fffdf6"
const BLUSH = "f5d4cb"
const MINT = "dbead9"
const GOLD = "ffd079"
const BERRY = "a43c51"
const BLOOMS = ["Rose","Peony","Daisy","Sunflower","Lavender","Cornflower","Lily","Tulip"]
const CLIENT = [1,2,5,7,11,17]
const JOB = ["Birthday","Graduation","Wedding","Anniversary","New home","Thank you"]
const WISH = [
	["Pink for my sister's","birthday, please."], ["Some sunny yellow","for graduation!"],
	["I'd like white blooms","for our wedding."], ["Red for our first","anniversary!"],
	["Blue would suit","my new home."], ["Violet flowers to","thank my teacher."]
]
const THANKS = [
	["She'll love these!"], ["Just right for graduation!"], ["These will look lovely","by the aisle."],
	["A perfect anniversary gift!"], ["They'll brighten","my new place."], ["My teacher will","be so happy!"]
]
const SHAPE = {"dome":"Center 8 cm above rim", "fan":"Spread two stems wide", "spire":"Center 12 cm above all"}
const ERROR = {
	"invalid":"Check the arrangement.", "save":"Couldn't save. Try again.",
	"occupied":"Choose a different spot.", "full":"Nine stems fit in this vase.",
	"empty":"Add a flower first.", "budget":"Over budget. Try a cheaper flower.",
	"avoid":"Remove the unwanted color.", "ban":"Remove the unwanted flower.",
	"color":"Add the requested color.", "count":"Add more stems.",
	"short":"Replace stems under 45 cm.", "long":"Trim stems over 95 cm.",
	"layers":"Leave 8 cm between high and low.", "fan":"Spread two stems to opposite sides.",
	"dome":"Lift the center 8 cm above the rim stems.", "spire":"Keep the center 12 cm taller than the rest."
}

# h and m are borrowed only during draw. Neither the desk nor the viewport
# should be retained once the host closes the workbench.
var h
var m
var zh = false
var view = Vector2.ZERO
var width = 230.
var left = 16.
var right = 0.
var top = 0.
var inner = 0.
var center = 0.
var w
var order = -1
var brief = {}

static func entry(chinese:bool):
	return Words.get_meta("zh")["Flower studio"] if chinese else "Flower studio"

func _t(key):
	return Words.get_meta("zh").get(key,key) if zh else key

func _text(s,x,y,size=16,color=INK,limit=200.,align_left=false):
	# Keep English questions intact, even when the rest of the game translates.
	var font = h.FONT
	var px = int(size)
	var span = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if span>limit:
		px = maxi(10,floori(px*limit/span))
		span = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var p = Vector2(x if align_left else x-span*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5)
	h.ui.draw_string(font,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _card(x,y,a,b):
	h.box(x,y+4,a,b,"261d1938",20)
	h.box(x,y,a,b,PAPER,20)
	h.box(x+10,y+1,a-20,2,"ffffffbd",1)

func _button(id,label,x,y,a,b=44.,bg=MINT,size=17):
	var ink = WHITE if bg in [GREEN,DARK,BERRY] else INK
	var radius = mini(15,int(b*.35))
	m.hot[id] = Rect2(x,y,a,b)
	if m.controls.pressed==id:
		y += 2.
		bg = h.ink(bg).darkened(.1)
	else:
		h.box(x,y+2,a,b,"18392f25",radius)
	h.box(x,y,a,b,bg,radius)
	if label!="":
		_text(label,x+a*.5,y+b*.5-1,size,ink,a-12.)

func _icon_face(index,x,y,s):
	h.dot(x,y,s*.52,"efc48e")
	h.face(CLIENT[index],x,y,s)

func _heading(x,y):
	if order<0:
		Art.draw(h,1,x+31,y,15)
	else:
		_icon_face(order,x+31,y,42)
	_text(_t(JOB[order] if order>=0 else "Free design"),x+60,y,20,INK,width-73,true)

func _excluded():
	# Use idiomatic plurals when a customer rules out an entire species.
	return _t(BLOOMS[brief.ban]) if zh else ["roses","peonies","daisies","sunflowers","lavender","cornflowers","lilies","tulips"][brief.ban]

func _ruler(x,y):
	h.line(x+14,y,x+width-14,y,"e4d7be",1.4)

func _banner(line,bg=DARK):
	var limit = view.x-2.*(left+width+8.)
	var a = minf(limit,h.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+36.)
	h.box(center-a*.5,16,a,36,bg,18)
	_text(line,center,33,16,WHITE,a-26.)

func _turntable():
	var y = view.y-56.
	h.box(center-97,y,194,44,DARK,20)
	_button("left","‹",center-97,y,54,44,MINT,30)
	_button("right","›",center+43,y,54,44,MINT,30)
	_text("%d°" % posmod(roundi(m.angle),360),center,y+21,18,WHITE,80)

func _home():
	var y = top
	_card(left,y,width,412)
	_text(_t("Orders"),left+18,y+25,22,INK,inner,true)
	for i in JOB.size():
		var cy = y+78.+59.*i
		var x = left+10.
		_button("order"+str(i),"",x,cy-26.,width-20.,52,WHITE)
		_icon_face(i,x+27,cy,41)
		_text(_t(JOB[i]),x+56,cy-10,17,INK,width-104,true)
		var req = BOOK.ORDERS[i]
		_text(_t(req.color.capitalize())+"  ·  "+_t("%d stems")%req.count,x+56,cy+11,13,FERN,width-103,true)
		_text("›",left+width-25,cy-2,24,GREEN,18)
	var n = m.data.album.size()
	var bottom = view.y-66.
	if n>0:
		_button("album",_t("Portfolio")+"   ·   "+str(n),right,bottom,width,49,DARK)
		bottom -= 57.
	_button("free",_t("Free design"),right,bottom,width,49,GOLD,19)
	if not m.data.draft.is_empty():
		_button("continue",_t("Continue"),right,bottom-57,width,49,GREEN,19)

func _line_pair(lines,x,y,span):
	for i in lines.size():
		_text(lines[i],x,y+22*i,17,INK,span)
	if zh:
		_text(_t(" ".join(lines)),x,y+22*lines.size()+3,14,FERN,span)

func _question(key,y,question,response,hint,asked):
	var x = right+12
	_button(key,"",x,y,inner,69,MINT if asked else GREEN)
	var color = INK if asked else WHITE
	_text(question,x+inner*.5,y+(22 if zh else 34),17,color,inner-14)
	if zh:
		_text(_t(question),x+inner*.5,y+46,14,color,inner-12)
	var label = response if asked else _t("Tap a question")
	_text(label,x+inner*.5,y+91,17,BERRY if asked else FERN,inner-10)
	if zh and asked:
		_text(hint,x+inner*.5,y+112,14,FERN,inner-10)

func _brief():
	var y = top+34.
	var x = left+width*.5
	_card(left,y,width,338)
	_heading(left,y+33)
	_line_pair(WISH[order],x,y+84,inner-6)
	_ruler(left,y+155)
	_text(_t("At least %d stems")%brief.count,x,y+185,18,INK,inner)
	_text(_t("No %s")%_excluded(),x,y+212,16,BERRY,inner)
	Art.silhouette(h,brief.shape,x,y+262)
	_text(_t(brief.shape.capitalize()),x,y+288,17,INK,inner)
	_text(_t(SHAPE[brief.shape]),x,y+312,14,FERN,inner)
	y = top+12.
	_card(right,y,width,382)
	_text(_t("Ask the customer"),right+width*.5,y+29,19,INK,inner)
	_question("budget",y+54,"What's your budget?","Up to $%d."%brief.budget,_t("Up to $%d.")%brief.budget,int(w.asked)&1)
	_question("avoid",y+184,"Any colors to avoid?","No %s, please."%brief.avoid,_t("No %s, please.")%_t(brief.avoid.capitalize()),int(w.asked)&2)
	_button("begin",_t("Start arranging" if w.stems.is_empty() else "Back to work"),right+12,y+321,inner,48,GOLD,18)

func _catalogue():
	_card(left,top,width,412)
	_text(_t("Pick a flower"),left+width*.5,top+24,20,INK,inner)
	var a = (width-28.)*.5
	for i in 8:
		var x = left+11+(i%2)*(a+6)
		var y = top+48+89*(i/2)
		var flower = BOOK.FLOWERS[i]
		_button("flower"+str(i),"",x,y,a,82,WHITE)
		Art.draw(h,i,x+a*.34,y+22,15)
		_text("$"+str(flower.price),x+a*.75,y+22,16,GREEN,a*.4)
		_text(_t(BLOOMS[i]),x+a*.5,y+47,16,INK,a-8)
		_text(_t(flower.color.capitalize()),x+a*.5,y+67,13,FERN,a-8)

func _price():
	var total = "$"+str(BOOK.cost(w))
	if order>=0:
		total += " / $"+(str(brief.budget) if int(w.asked)&1 or w.wrap==3 else "?")
	return total

func _summary(x,y):
	var mid = x+width*.5
	var trouble = order>=0 and int(w.asked)&1 and BOOK.cost(w)>brief.budget
	_text(_t("%d stems")%w.stems.size()+"    ·    "+_price(),mid,y,17,BERRY if trouble else GREEN,inner)
	var vase = _t("Glass" if w.vase==0 else "Ceramic")
	_text(vase,mid,y+25,16,FERN,inner)

func _bench():
	_catalogue()
	var x = right+12.
	var mid = right+width*.5
	var y = top
	_card(right,y,width,412)
	_heading(right,y+30)
	if order>=0:
		_button("review",_t("Review order"),x,y+61,inner,41,MINT,16)
		var color = _t(brief.color.capitalize()) if zh else brief.color
		_text(_t("Include %s")%color+"  ·  "+_t("%d+ stems")%brief.count,mid,y+122,16,INK,inner)
		var no = _excluded()
		if int(w.asked)&2:
			no += " / "+_t(brief.avoid.capitalize())
		_text(_t("No %s")%no,mid,y+147,15,BERRY,inner)
		_text(_t(SHAPE[brief.shape]),mid,y+172,15,FERN,inner)
	else:
		Art.silhouette(h,"dome",mid,y+99)
		_text(_t("Any color or shape"),mid,y+131,17,GREEN,inner)
		_text(_t("Choose up to 9 stems."),mid,y+159,16,FERN,inner)
	_ruler(right,y+192)
	var a = (inner-6.)*.5
	if m.selected>=0:
		var chosen = w.stems[m.selected]
		Art.draw(h,chosen.id,x+17,y+219,14.)
		_text(_t(BLOOMS[int(chosen.id)])+" · %d cm"%chosen.length,mid+17,y+219,16,INK,inner-38)
		_button("recut",_t("Trim again"),x,y+245,a,44)
		_button("move",_t("Move"),x+a+6,y+245,a,44)
		_button("remove",_t("Remove"),x,y+298,inner,42,BLUSH)
		_button("vase",_t("Switch vase"),x,y+351,a,48)
		_button("pack",_t("Wrap"),x+a+6,y+351,a,48,GOLD)
	else:
		var label = _t("Glass" if w.vase==0 else "Ceramic")+" $"+str(BOOK.VASE_PRICES[int(w.vase)])
		var total = _price()
		var status = BOOK.judge(w)
		_text(_t("%d stems")%w.stems.size()+"    ·    "+total,mid,y+219,18,BERRY if "budget" in status.issues else GREEN,inner)
		_button("vase",label+"   ·   "+_t("Switch vase"),x,y+245,inner,44)
		if status.ok:
			_text("✓   "+_t("Ready to wrap"),mid,y+319,16,GREEN,inner)
		else:
			var issue = status.issues[0]
			_text(_t(ERROR[issue]),mid,y+319,15,BERRY if w.stems else FERN,inner)
		_button("pack",_t("Wrap"),x,y+351,inner,48,GOLD,18)
	_turntable()

func _stem_info(x,y):
	Art.draw(h,m.loose.id,x+34,y+35,19.)
	_text(_t(BLOOMS[int(m.loose.id)]),x+69,y+23,19,INK,width-80,true)
	var info = BOOK.FLOWERS[int(m.loose.id)]
	_text(_t(info.color.capitalize())+"   ·   $"+str(info.price),x+69,y+47,16,FERN,width-80,true)

func _trim():
	var y = top+55.
	var mid = right+width*.5
	_card(right,y,width,299)
	_stem_info(right,y)
	_ruler(right,y+74)
	_text(_t("Trim the stem"),mid,y+99,18,INK,inner)
	_button("shorter","−",right+11,y+126,49,48,MINT,24)
	_button("longer","+",right+width-60,y+126,49,48,MINT,24)
	var ok = order<0 or (m.preview>=45 and m.preview<=95)
	_text("%d cm"%m.preview,mid,y+149,22,GREEN if ok else BERRY,width-126)
	_text(_t("Once cut, it stays short."),mid,y+211,15,FERN,inner)
	_button("cut",_t("Cut"),right+12,y+239,inner,48,GOLD,19)
	if order>=0:
		_card(left,y+61,width,171)
		mid = left+width*.5
		_text(_t("Order range"),mid,y+89,18,INK,inner)
		_text("45–95 cm",mid,y+122,23,GREEN,inner)
		_text(_t("Vary heights by 8 cm"),mid,y+156,15,INK,inner)
		_ruler(left,y+175)
		_text(_t(SHAPE[brief.shape]),mid,y+201,15,FERN,inner)

func _opening():
	var r = (width-64.)*.5
	var x = left+width*.5
	var y = top+201.
	_card(left,y-r-58,width,2*r+100)
	_text(_t("Vase opening"),x,y-r-32,18,INK,inner)
	h.dot(x,y,r+5,"c9d9c9")
	h.dot(x,y,r,DARK)
	for scale in [.45,.85]:
		h.ui.draw_arc(Vector2(x,y),r*scale,0,TAU,48,Color("fffaed54"),1.5,true)
	m.plan = Rect2(x-r,y-r,2*r,2*r)
	for stem in w.stems:
		var p = m.plan.get_center()+m.rotate_point(stem)*r
		h.dot(p.x,p.y,7,Art.TINT[stem.id])
	var aim = m.plan.get_center()+m.rotate_point(m.loose)*r
	h.dot(aim.x,aim.y,12,WHITE)
	h.dot(aim.x,aim.y,9,INK)
	h.dot(aim.x,aim.y,7,Art.TINT[m.loose.id])
	_text(_t("Front"),x,y+r+22,14,FERN,inner)

func _place():
	_opening()
	var y = top+76.
	var mid = right+width*.5
	_card(right,y,width,260)
	_stem_info(right,y)
	_ruler(right,y+74)
	_text(_t("Place the stem"),mid,y+102,19,INK,inner)
	_text("%d cm"%m.loose.length,mid,y+128,17,GREEN,inner)
	_button("recut",_t("Trim again"),right+12,y+150,inner,42)
	_button("insert",_t("Insert"),right+12,y+198,inner,49,GOLD,19)
	_turntable()

func _wrap():
	var y = top+58.
	var mid = right+width*.5
	var step = int(w.wrap)
	_card(right,y,width,299)
	_text(_t("Wrap your flowers"),mid,y+28,19,INK,inner)
	_ruler(right,y+54)
	for i in 3:
		var cy = y+84+i*52
		var fg = GREEN if i<step else INK
		h.dot(right+33,cy,15,GOLD if i==step else MINT)
		_text("✓" if i<step else str(i+1),right+33,cy,16,fg,26)
		_text(_t(["Fold the left side","Fold the right side","Tie the ribbon"][i]),right+58,cy,16,fg,width-70,true)
	if step<3:
		_button(["fold1","fold2","tie"][step],_t(["Fold the left side","Fold the right side","Tie the ribbon"][step]),right+12,y+237,inner,48,GOLD)
	else:
		_button("deliver",_t("Deliver" if order>=0 else "Save design"),right+12,y+237,inner,48,GOLD,18)
	y += 76.
	_card(left,y,width,142)
	_heading(left,y+32)
	_ruler(left,y+64)
	_summary(left,y+87)

func _finished():
	var y = top+83.
	var mid = right+width*.5
	if m.phase=="album":
		_card(right,y,width,246)
		_heading(right,y+32)
		_summary(right,y+84)
		_ruler(right,y+136)
		_text(_t("Portfolio")+"   %d / %d"%[m.page+1,m.data.album.size()],mid,y+161,17,INK,inner)
		var a = (inner-6.)*.5
		_button("prev",_t("Previous"),right+12,y+188,a,45)
		_button("next",_t("Next"),right+18+a,y+188,a,45,GOLD)
	else:
		_card(right,y,width,246)
		_heading(right,y+32)
		if order>=0:
			_line_pair(THANKS[order],mid,y+85,inner)
		else:
			_summary(right,y+85)
		_ruler(right,y+157)
		_text("✓   "+_t("Saved to portfolio"),mid,y+200,17,GREEN,inner)
	_turntable()

func _guard():
	var cy = view.y*.5
	var blocked = m.phase=="blocked"
	h.box(0,62,view.x,view.y-62,"252b2633")
	_card(center-186,cy-91,372,182)
	_text(_t("Unreadable portfolio" if blocked else "Replace your draft?"),center,cy-52,21,INK,344)
	_text(_t("Your saved work has been left untouched." if blocked else "Your current arrangement will be lost."),center,cy-9,16,FERN,344)
	if not blocked:
		_button("cancel",_t("Keep draft"),center-170,cy+26,164,48,GREEN)
		_button("confirm",_t("Replace"),center+6,cy+26,164,48,BLUSH)

func _nav():
	_button("language","English" if zh else str(HolidayText.get_message("Chinese")),right,12,width*.5-4,44,DARK,16)
	_button("exit",_t("Back to shop"),right+width*.5+4,12,width*.5-4,44,DARK,16)
	if m.phase in ["home","confirm","blocked"]:
		h.box(left,12,width,44,DARK,16)
		Art.draw(h,1,left+25,34,13)
		_text(entry(zh),left+width*.5+12,33,20,WHITE,width-58)
	elif m.phase in ["trim","place"]:
		_button("return","‹   "+_t("Return"),left,12,width*.7,44,DARK)
	elif m.phase=="wrap":
		_button("edit","‹   "+_t("Edit"),left,12,width*.7,44,DARK)
	else:
		_button("home","‹   "+_t("Back to orders"),left,12,width,44,DARK)
	if m.notice>0 and m.message!="":
		_banner(_t(ERROR.get(m.message,ERROR.invalid)),BERRY)
	elif m.phase=="bench" and w.stems:
		_banner(_t("Tap a bloom to edit" if m.selected<0 else "Drag to turn the vase"))
	elif m.phase=="trim":
		_banner(_t("Drag the scissors up or down"))
	elif m.phase=="place":
		_banner(_t("Tap the circle or drag the flower"))
	elif m.phase=="wrap":
		_banner(_t(["Swipe right to fold","Swipe left to fold","Pull up to tie the bow","Ready to give"][int(w.wrap)]))
	elif m.phase=="done" and order>=0:
		_banner(_t("Delivered"),GREEN)

func draw(host,game):
	h = host
	m = game
	zh = h.ui.has_meta("maple_language") and h.ui.get_meta("maple_language").chinese
	w = m.w
	order = int(w.order)
	brief = BOOK.ORDERS[order] if order>=0 else {}
	view = m.field.size
	center = view.x*.5
	width = clampf(view.x*.223,220.,242.)
	left = 16.
	right = view.x-width-left
	inner = width-24.
	top = 66.+(view.y-500.)*.5
	_nav()
	match m.phase:
		"home": _home()
		"brief": _brief()
		"bench": _bench()
		"trim": _trim()
		"place": _place()
		"wrap": _wrap()
		"done","album": _finished()
		"confirm","blocked": _guard()
	h = null
	m = null
	w = null
