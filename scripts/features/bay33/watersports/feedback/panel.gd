extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

const Words = preload("labels.tres")
const Coach = preload("coach.gd")
const Badges = preload("badges.gd")
const SPORTS = ["Surfing","Windsurfing","Jet ski","Parasailing","Beach volleyball"]
const FAIL = {"timeout":"Time's up","boundary":"Over the line","fall":"Wipeout","gate":"Missed a gate","splash":"In the water","defeat":"Match lost"}
const PAPER = "fff9e9"
const INK = "123d46"
const SEA = "11766d"
const FOAM = "d3eee1"
const AQUA = "77ebc1"
const GOLD = "ffca56"
const CORAL = "ff8764"
const DARK = "0b3545eb"
const SHADOW = "09263944"
var zh = false
var left = 0.
var right = 0.
var top = 0.
var bottom = 0.

static func label(chinese:bool):
	return Words.zh["Beach sports"] if chinese else "Beach sports"

func _t(line):
	return Words.zh.get(line,line) if zh else line

# Text here has already been localized. English coaching stays on screen
# even with Chinese hints enabled and the speaker switched off.
func _text(h,line,x,y,size,col,width,center=true):
	var font = h.FONT
	var px = size
	var w = font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if w > width:
		px = maxi(11,floori(px*width/w))
		w = font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var pos = Vector2(x-w*.5 if center else x,y+(font.get_ascent(px)-font.get_descent(px))*.5)
	h.ui.draw_string(font,pos.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(col))

func _btn(h,m,id,txt,x,y,w,fill=DARK,ink=PAPER,height=44,size=17):
	m.hot[id] = Rect2(x,y,w,height)
	var dy = 2 if m.controls.pressed(id) else 0
	h.box(x,y+3,w,height,SHADOW,15)
	h.box(x,y+dy,w,height,fill,15)
	_text(h,_t(txt),x+.5*w,y+dy+.5*height,size,ink,w-15)

func _language(h,m,x,y):
	_btn(h,m,"language","EN" if zh else Learner.data.language,x,y,58)

func _hands(h,m,x,y):
	_btn(h,m,"swap","Stick on right" if m.swap else "Stick on left",x,y,139)

func _ticket(h,x,y,w,height):
	h.box(x,y+5,w,height,SHADOW,24)
	h.box(x,y,w,height,PAPER,24)

func _rental(h,m):
	var x = left
	var y = top + maxf(0.,(bottom-top-470.)*.24)
	var w = 305.
	_ticket(h,x,y,w,396)
	h.box(x,y,w,68,INK,23)
	h.box(x,y+40,w,28,INK)
	# Little horizon mark, repeated in the gold selection stripe.
	h.dot(x+37,y+31,14,GOLD)
	h.box(x+15,y+34,44,15,INK)
	for i in 2:
		h.line(x+18+i*4,y+36+i*7,x+57-i*5,y+36+i*7,AQUA,3.)
	_text(h,_t("White Beach"),x+70,y+24,23,PAPER,156,false)
	_text(h,_t("Free rentals"),x+70,y+49,15,AQUA,195,false)
	_text(h,"16",x+w-33,y+33,25,GOLD,40)
	for i in 5:
		var at = y+75+i*51
		var id = "sport%d"%i
		m.hot[id] = Rect2(x+8,at,w-16,49)
		var selected = m.sport == i
		if selected or m.controls.pressed(id):
			h.box(x+8,at,w-16,49,"ffe197" if selected else FOAM,15)
		Badges.paint(h,i,Vector2(x+37,at+24))
		_text(h,_t(SPORTS[i]),x+68,at+24,19,INK,168,false)
		if m.best[i] > 0: _text(h,str(m.best[i]),x+w-42,at+24,18,SEA,50)
		elif selected:
			h.dot(x+w-35,at+24,12.5,SEA)
			h.line(x+w-41,at+24,x+w-36,at+29,PAPER,2.6)
			h.line(x+w-36,at+29,x+w-29,at+19,PAPER,2.6)
	h.line(x+19,y+335,x+w-19,y+335,"dfd5bd",1.5)
	_text(h,Coach.goal(m.sport,zh),x+w*.5,y+362,18,SEA,w-26)
	_language(h,m,right-298,top)
	_hands(h,m,right-232,top)
	_btn(h,m,"leave","Leave",right-85,top,85)
	var bar = bottom-61
	h.box(left,bar,right-left,61,DARK,20)
	var info = right-left-440
	_text(h,Coach.controls(m.sport,zh),left+19,bar+20,17,PAPER,info,false)
	_text(h,_t("Stick  /  WASD")+"     "+_t("Action  /  Space"),left+19,bar+44,14,AQUA,info,false)
	_btn(h,m,"demo","Watch demo",right-401,bar+7,133,FOAM,INK,46)
	_btn(h,m,"practice","Practice",right-260,bar+7,116,SEA,PAPER,46)
	_btn(h,m,"challenge","Challenge",right-136,bar+7,128,GOLD,INK,46)

func _status(h,m):
	var r = m.race
	var mode = "Demo" if m.phase=="demo" else ("Practice" if m.practice else "Challenge")
	h.box(left,top,221,68,DARK,18)
	_text(h,_t(SPORTS[m.sport]),left+15,top+20,18,PAPER,131,false)
	_text(h,_t(mode),left+177,top+20,14,AQUA,72)
	var state = ""
	if m.sport == 4: state = "%d  -  %d"%( [r.points,r.against] )
	elif m.sport == 0: state = _t("To shore")+"  %d m"%ceili(r.pos.z-r.SHORE)
	else: state = "%d / %d"%[r.progress,r.gates.size()]
	_text(h,state,left+15,top+47,18,GOLD,116,false)
	var timer = maxf(0.,r.limit-r.time) if r.limit>0. else r.time
	_text(h,"%02d:%02d"%[int(timer)/60,int(timer)%60],left+177,top+47,18,
		CORAL if r.limit>0. and timer<5. else PAPER,68)
	_language(h,m,right-172,top)
	_btn(h,m,"view","",right-106,top,49)
	_btn(h,m,"pause","",right-49,top,49)
	var c = Vector2(right-82,top+22)
	h.box(c.x-13,c.y-8,26,17,PAPER,4)
	h.box(c.x-6,c.y-11,12,6,PAPER,2)
	h.dot(c.x,c.y,6,SEA)
	h.dot(c.x,c.y,3.5,GOLD if m.view else PAPER)
	for i in 2: h.box(right-32+i*10,top+13,5,18,PAPER,2)
	if m.phase == "demo": _btn(h,m,"skip","Skip to practice",right-172,top+53,172,GOLD,INK)

func _gauge(h,m):
	var r = m.race
	var key = ["Balance" if r.riding else "Wave","Wind","Speed","Height","Jump"][m.sport]
	var value = r.trim
	var target = r.target
	var margin = .09
	var extra = str(r.score)
	if m.sport == 0:
		if r.riding:
			margin = (.57 if m.practice else .41)*.5
			extra = "%d%%"%roundi((1.-r.danger)*100.)
		else:
			margin = .13 if m.practice else .08
			target = 1.-margin
			extra = "%d%%"%roundi(r.wave*100.)
	elif m.sport == 1:
		extra = "%+d°"%roundi(r.wind*90.)
		margin = .17
	elif m.sport == 2:
		extra = "%.1f m/s"%r.speed
		margin = .12
	elif m.sport == 3:
		extra = "%.1f m  /  %.1f m"%[r.pos.y,r.target*10.]
		margin = .08 if target == 0. else .16
	else:
		key = "Serve" if r.serving else "Jump"
		extra = _t("Rally")+"  %d"%r.rally
		target = .59
		margin = .21
	if m.sport == 1 or (m.sport==0 and r.riding):
		value = .5+.5*value
		target = .5+.5*target
	var y = top+42
	h.box(361,top,278,59,DARK,17)
	var warning = m.sport==0 and r.danger>.38
	_text(h,_t(key),381,top+17,16,PAPER,102,false)
	_text(h,extra,553,top+17,16,CORAL if warning else AQUA,138)
	h.box(378,y-4,244,8,"3d6875",4)
	var low = maxf(0.,target-margin)
	var high = minf(1.,target+margin)
	h.box(378+244*low,y-5,244*(high-low),10,AQUA,5)
	for i in 5: h.line(378+61*i,y-5,378+61*i,y+5,"0c384855",1.)
	var x = 378+244*value
	h.dot(x,y,9,INK)
	h.dot(x,y,7,CORAL if warning else GOLD)

func _pad(h,m):
	var r = m.race
	var x = right-78 if m.swap else left+78
	var y = bottom-68
	var ax = left+78 if m.swap else right-78
	var title = ["Lean","Steer / trim","Steer","Steer","Move"][m.sport]
	h.dot(x,y,64,"0b354580")
	h.ui.draw_arc(Vector2(x,y),61,0,TAU,60,h.ink("fff9e9be"),2.,true)
	for i in (4 if m.sport in [1,4] else 2):
		var direction = Vector2.from_angle(i*PI*.5 if m.sport in [1,4] else i*PI)
		var edge = Vector2(x,y)+direction*54.
		for side in [-1,1]:
			var p = edge-direction*7.+direction.orthogonal()*side*6.
			h.line(edge.x,edge.y,p.x,p.y,PAPER,3.)
	var grip = Vector2(x,y)+m.stick*46.
	h.dot(grip.x,grip.y+3,24,SHADOW)
	h.dot(grip.x,grip.y,23,PAPER)
	h.dot(grip.x,grip.y,17,GOLD if m.stick.length()>.09 else "fbdfa4")
	h.box(x-63,y-107,126,31,DARK,14)
	_text(h,_t(title),x,y-92,16,PAPER,116)
	var cue = ["Stand","Assist","Throttle","Lift","Serve" if r.serving else "Jump"][m.sport]
	var pulse = r.hint in ["jump","stand","serve"]
	var down = m.flash>0. or m.action
	if pulse:
		h.ui.draw_arc(Vector2(ax,y),58.+4.*sin(10.*r.time),0,TAU,48,h.ink(GOLD),3.,true)
	h.dot(ax,y+3,53,SHADOW)
	h.dot(ax,y,53,DARK)
	h.dot(ax,y,43 if down else 47,CORAL if down else (GOLD if pulse else PAPER))
	_text(h,_t(cue),ax,y-8,18,INK,82)
	_text(h,_t("Tap" if m.sport in [0,4] else "Hold"),ax,y+14,14,INK,75)
	if m.phase=="play":
		m.hot.stick = Rect2(x-74,y-74,148,148)
		m.hot.action = Rect2(ax-66,y-66,132,132)

func _coach(h,m):
	var r = m.race
	var y = bottom- (59 if zh else 43)
	var en = Coach.say(r,false)
	var w = clampf(h.FONT.get_string_size(en,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+56,310.,494.)
	h.box(500-w*.5,y,w,bottom-y,DARK,18)
	_text(h,en,500,y+21,18,PAPER,w-26)
	if zh: _text(h,Coach.say(r,true),500,y+44,15,AQUA,w-22)
	if r.recovery>0.:
		h.box(404,y-47,192,38,GOLD,15)
		_text(h,_t("Rescued"),500,y-28,18,INK,176)

func _overlay(h,m):
	h.ui.draw_rect(m.field,Color("03263564"))
	var pause = m.phase == "pause"
	var r = m.race
	var demo = m.previous == "demo"
	_ticket(h,261,78,478,344)
	Badges.paint(h,m.sport,Vector2(302,116))
	_text(h,_t(SPORTS[m.sport]),334,116,21,SEA,218,false)
	_language(h,m,664,94)
	h.line(285,151,715,151,"dfd5bd",1.5)
	if pause:
		_text(h,_t("Paused"),500,180,26,INK,385)
		_text(h,Coach.controls(m.sport,zh),500,215,17,INK,433)
		_text(h,_t("Drag to look around"),500,241,16,SEA,433)
		_hands(h,m,279,276)
		_btn(h,m,"retry","Replay" if demo else "Try again",426,276,143,FOAM,INK)
		_btn(h,m,"resume","Resume",577,276,144,GOLD,INK)
	else:
		var title = "Demo complete" if demo else ("Practice complete" if m.practice else "Challenge complete")
		if not r.won:
			title = FAIL.get(r.reason,"Back to shore")
			if r.reason=="gate" and m.sport==3:
				title = "Missed a ring" if r.progress<r.gates.size() else "Too high to land"
		_text(h,_t(title),500,179,26,SEA if r.won else INK,440)
		var stat = "%s  %d    /    %.1f s"%[_t("Score"),r.score,r.time]
		if m.sport == 4: stat += "    /    %d - %d"%[r.points,r.against]
		elif not demo and not m.practice:
			stat += "    /    "+(_t("New best") if m.record else _t("Best this visit")+"  "+str(m.best[m.sport]))
		_text(h,stat,500,214,18,INK,440)
		_text(h,Coach.result(r,zh),500,247,17,SEA,430)
		var alt = "challenge" if m.practice else "practice"
		_btn(h,m,alt,"Challenge" if m.practice else "Practice",279,276,217,FOAM,INK)
		_btn(h,m,"retry","Replay" if demo else "Try again",504,276,217,GOLD,INK)
	_btn(h,m,"leave","Leave",279,346,149)
	_btn(h,m,"shore","Switch sport",436,346,285,SEA)

func draw(h,m):
	zh = h.ui.get_meta("maple_language").chinese
	left = m.field.position.x+26
	right = m.field.end.x-26
	top = m.field.position.y+15
	bottom = m.field.end.y-15
	match m.phase:
		"rental": _rental(h,m)
		"pause","result": _overlay(h,m)
		_:
			_status(h,m)
			_gauge(h,m)
			_pad(h,m)
			_coach(h,m)
