extends RefCounted

const FONT := preload("res://assets/maple.ttf")
const Words := preload("zh.tres")
const INK := Color("143245")
const PANEL := Color("112e40eb")
const PAPER := Color("fff9e9")
const GOLD := Color("ffcf59")
const MINT := Color("8decce")
const MUTED := Color("cadee4")
const WARN := Color("ffad90")
const ROUTES := ["Pine Ridge", "Bay Traverse", "Falcon Roof"]
const LIMBS := ["Left hand","Right hand","Left foot","Right foot"]
const BADGES := ["LH","RH","LF","RF"]
const LEAN := ["Lean left.", "Stay centered.", "Lean right."]
const ACTION := [
	["Reach up with your left hand.", "Reach up with your right hand.",
		"Move your left foot up one hold.", "Move your right foot up one hold."],
	["Reach left with your left hand.", "Reach left with your right hand.",
		"Step left with your left foot.", "Step left with your right foot."],
	["Reach right with your left hand.", "Reach right with your right hand.",
		"Step right with your left foot.", "Step right with your right foot."],
	["Lower your left hand.", "Lower your right hand.", "Lower your left foot.", "Lower your right foot."]
]
const REASONS := {
	"invalid":"That hold is blocked. Try the side view.",
	"same":"Already on this hold.",
	"occupied":"That hold is in use. Move the other limb first.",
	"cross":"Don't cross over. Try the other side.",
	"reach":"Too far. Raise a foot or shift your weight.",
	"balance":"Off balance. Lean back over your feet.",
	"stamina":"Out of stamina. The rope caught you.",
	"anchor":"No more moves to undo.",
	"slip":"The rope caught you. Try again.",
	"checkpoint":"Checkpoint reached. Full stamina!"
}
var hot := {}
var _zh := false
var _card := Rect2()
var _cue_box := Rect2()
var _gauge := Rect2()
var _styles := {}

static func entrance(zh:bool) -> String:
	return Words.zh["Rock Climb"] if zh else "Rock Climb"

func _t(key:String) -> String:
	return Words.zh.get(key, key) if _zh else key

func _instruction(m, chinese:bool) -> String:
	if m.hint.is_empty():
		var tip := "Undo a move and try another hold."
		if m.s.won:
			tip = "Summit reached"
		elif m.s.moves == m.s.checkpoint:
			tip = "Reach both top holds to finish."
		return Words.zh[tip] if chinese else tip
	var limb:int = m.hint[0]
	var target:Vector3 = m.s.holds[m.hint[1]]
	var delta:Vector3 = target - m.s.holds[m.s.grip[limb]]
	var row := 0
	if absf(delta.x) > absf(delta.y) * .85:
		row = 1 if delta.x < 0 else 2
	elif delta.y < 0:
		row = 3
	var weight:String = LEAN[m.hint[2] + 1]
	var step:String = ACTION[row][limb]
	return Words.zh[weight] + Words.zh[step] if chinese else weight + " " + step

func cue(m) -> String:
	return _instruction(m, false)

func _place(key:String, x:float, y:float, w:float, h:float):
	hot["climb:"+key] = Rect2(roundf(x), roundf(y), w, h)

func layout(m):
	hot.clear()
	m.covered = []
	_zh = m.chinese
	var l:float = m.margin
	var r:float = m.size.x - l
	var b:float = m.size.y - 14.0
	var cx:float = m.size.x * .5
	var cy:float = m.size.y * .5
	if m.menu:
		_card = Rect2(cx-177, cy-151, 354, 302)
		for i in 3:
			_place(["resume","routes","exit"][i], cx-149, cy-60+i*64, 298, 53)
		return
	if m.phase in ["lesson","select","climb"]:
		_place("back", l, 14, 86, 44)
		_place("calm", l+94, 14, 97, 44)
		_place("language", r-82, 14, 82, 44)
	match m.phase:
		"lesson","select":
			var top := maxf(72., cy-175.)
			_card = Rect2(r-372, top, 372, 366)
			if m.phase == "lesson":
				_place("lesson", r-348, top+294, 324, 52)
			else:
				for i in 3:
					_place("route%d"%i, r-348, top+79+i*67, 324, 58)
				_place("practice", r-348, top+288, 324, 58)
		"climb":
			_cue_box = Rect2(cx-222,10,444,57)
			_gauge = Rect2(l,66,191,74)
			m.covered = [_cue_box, _gauge]
			_place("side", r-191, 14, 101, 44)
			_place("hint", r-191, 66, 91, 42)
			_place("repeat", r-92, 66, 92, 42)
			for i in 4:
				_place("limb%d"%i, l if i%2==0 else r-149, b-(191 if i<2 else 123), 149, 59)
			_place("undo", l, b-52, 149, 52)
			_place("retry", r-149, b-52, 149, 52)
			for i in 3:
				_place(["left","center","right"][i], cx-151+i*103, b-48, 96, 48)
		"summit":
			_place("prev", l, cy-27, 56, 54)
			_place("next", r-56, cy-27, 56, 54)
			_place("replay", cx-240, b-54, 144, 54)
			_place("routes", cx-86, b-54, 144, 54)
			_place("exit", cx+68, b-54, 172, 54)
		"replay":
			_place("skip", r-106, b-54, 106, 54)

func _panel(ui:Control, r:Rect2, color := PANEL, rad := 15):
	var key := [color,rad]
	if not _styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(rad)
		style.corner_detail = 8
		style.shadow_color = Color("0d1b3044")
		style.shadow_offset = Vector2(0,3)
		style.shadow_size = 3
		_styles[key] = style
	ui.draw_style_box(_styles[key],r)

func _text(ui:Control, t:String, pos:Vector2, px:int, col:Color, width:float, center := true):
	var span := FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if span > width:
		px = maxi(11, floori(px * width/span))
		span = FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if center:
		pos.x -= span * .5
	pos.y += (FONT.get_ascent(px)-FONT.get_descent(px))*.5
	ui.draw_string(FONT, pos.round(), t, HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _button(ui:Control, id:String, key:String, color := PANEL, size := 17):
	var rect:Rect2 = hot["climb:"+id]
	_panel(ui,rect,color)
	_text(ui,_t(key),rect.get_center(),size,PAPER if color==PANEL else INK,rect.size.x-14)

func _mountains(ui:Control, p:Vector2):
	ui.draw_circle(p+Vector2(9,-7),6,GOLD,true,-1,true)
	ui.draw_colored_polygon([p+Vector2(-20,10),p+Vector2(-6,-13),p+Vector2(9,10)],MINT)
	ui.draw_colored_polygon([p+Vector2(-6,10),p+Vector2(7,-6),p+Vector2(19,10)],PAPER)

func draw(ui:Control,m):
	if m.menu:
		ui.draw_rect(Rect2(Vector2.ZERO,m.size),Color("0c233776"))
		_panel(ui,_card,PANEL,23)
		_text(ui,_t("Climb paused"),_card.get_center()+Vector2(0,-105),28,PAPER,308)
		_button(ui,"resume","Resume",GOLD,20)
		_button(ui,"routes","Try another route",MINT,18)
		_button(ui,"exit","Back to Cloud Peak",PAPER,18)
		return
	if hot.has("climb:back"):
		_button(ui,"back","Pause")
		_button(ui,"calm","Steady",MINT if m.calm else PANEL)
		_button(ui,"language","English" if _zh else "\u4e2d\u6587")
	match m.phase:
		"lesson", "select":
			_intro(ui,m)
		"climb":
			_wall(ui,m)
		"summit":
			_summit(ui,m)
		"replay":
			var rect := Rect2(m.margin,14,235,48)
			_panel(ui,rect)
			_text(ui,"%s   %d / %d" % [_t("Highlights"),m.clip,m.clips],rect.get_center(),19,PAPER,210)
			_button(ui,"skip","Skip",GOLD)

func _intro(ui:Control,m):
	var at := _card.position
	_panel(ui,_card,PANEL,22)
	_mountains(ui,at+Vector2(43,36))
	_text(ui,_t("Rock Climb" if m.phase=="lesson" else "Choose a route"),at+Vector2(78,36),27,PAPER,266,false)
	ui.draw_line(at+Vector2(24,64),at+Vector2(348,64),Color("c2edf042"),1.5)
	if m.phase == "lesson":
		var tips := [["Tap a hand or foot, then a hold.","Or drag straight to a new hold."],
			["Lean to reach farther.","Lift a foot if the next hold is out of reach."],
			["Match the English cues.","Reach both top holds to finish."]]
		for i in tips.size():
			var p := at + Vector2(40,104+i*68)
			ui.draw_circle(p,14,MINT,true,-1,true)
			_text(ui,str(i+1),p,16,INK,21)
			_text(ui,_t(tips[i][0]),p+Vector2(26,-10),17,PAPER,281,false)
			_text(ui,_t(tips[i][1]),p+Vector2(26,13),14,MUTED,281,false)
		_button(ui,"lesson","Choose a route",GOLD,20)
	else:
		for i in 3:
			var rect:Rect2 = hot["climb:route%d"%i]
			var p := rect.position + Vector2(26,29)
			_panel(ui,rect,PAPER)
			ui.draw_circle(p,15,[MINT,GOLD,WARN][i],true,-1,true)
			_text(ui,str(i+1),p,17,INK,25)
			_text(ui,_t(ROUTES[i]),p+Vector2(27,0),18,INK,157,false)
			var detail := _t(["Easy","Medium","Hard"][i])
			if m.best.has(i):
				detail = _t("Best %d") % m.best[i]
			_text(ui,detail,p+Vector2(245,0),15,INK,90)
		var mode:Rect2 = hot["climb:practice"]
		_panel(ui,mode,MINT if m.practice else GOLD)
		_text(ui,_t("Practice" if m.practice else "Challenge"),mode.position+Vector2(16,18),18,INK,159,false)
		_text(ui,_t("Tap to switch"),mode.position+Vector2(244,18),14,INK,126)
		_text(ui,_t("No timer or stamina limit" if m.practice else "The checkpoint restores your stamina."),mode.position+Vector2(16,41),14,INK,294,false)

func _markers(ui:Control, m):
	var area := Rect2(Vector2.ZERO,m.size).grow(-12)
	for i in m.points.size():
		var p:Vector2 = m.points[i]
		if not area.has_point(p):
			continue
		if i in m.reachable:
			ui.draw_circle(p,15,INK,false,5,true)
			ui.draw_circle(p,15,MINT,false,3,true)
		if m.guided and not m.hint.is_empty() and m.hint[1] == i:
			var d := 23.0 if m.calm else 23.0 + sin(m.clock*4.) * 2.
			var triangle := PackedVector2Array([p+Vector2(-9,-d-9),p+Vector2(9,-d-9),p+Vector2(0,-d)])
			ui.draw_colored_polygon(triangle,GOLD)
			ui.draw_circle(p,20,GOLD,false,2,true)
		if i == m.miss:
			for sign_x in [-1,1]:
				var v := Vector2(9*sign_x,9)
				ui.draw_line(p-v,p+v,INK,6,true)
				ui.draw_line(p-v,p+v,WARN,3,true)
	if m.selected < 0:
		return
	var source:Vector2 = m.points[m.s.grip[m.selected]]
	ui.draw_circle(source,16,GOLD,false,3,true)
	if m.drag.x >= 0:
		ui.draw_line(source,m.drag,GOLD,2,true)
		ui.draw_circle(m.drag,18,PANEL,true,-1,true)
		_text(ui,BADGES[m.selected],m.drag,15,GOLD,28)

func _wall(ui:Control,m):
	_markers(ui,m)
	var r := _cue_box
	_panel(ui,r)
	var line := cue(m)
	var sub := _instruction(m,true) if _zh else ""
	var ink := MINT
	if REASONS.has(m.reason):
		sub = _t(REASONS[m.reason])
		ink = MINT if m.reason=="checkpoint" else WARN
	_text(ui,line,r.get_center()-Vector2(0,10 if sub!="" else 0),18,GOLD if m.repeat>0 else PAPER,416)
	if not sub.is_empty():
		_text(ui,sub,r.get_center()+Vector2(0,12),15,ink,420)
	var panel := _gauge
	_panel(ui,panel)
	var at := panel.position + Vector2(14,20)
	_text(ui,_t(ROUTES[m.s.route]),at,16,PAPER,99,false)
	_text(ui,_t("%d moves") % m.s.moves,at+Vector2(132,0),14,MUTED,66)
	_text(ui,_t("Practice" if m.practice else "Stamina"),at+Vector2(0,23),14,MINT,98,false)
	_text(ui,"%d%%"%ceili(m.s.stamina),at+Vector2(142,23),14,PAPER,46)
	var line_at := at+Vector2(0,38)
	ui.draw_line(line_at,line_at+Vector2(163,0),Color("566d75"),6)
	ui.draw_line(line_at,line_at+Vector2(1.63*m.s.stamina,0),WARN if m.s.stamina<20 else MINT,6)
	_button(ui,"side","Front view" if m.side else "Side view",MINT if m.side else PANEL)
	_button(ui,"hint","Hint",GOLD if m.guided else PANEL)
	_button(ui,"repeat","Repeat",MINT if m.repeat>0 else PANEL)
	_button(ui,"retry","Let go")
	_button(ui,"undo","Undo")
	for i in 4:
		var rect:Rect2 = hot["climb:limb%d"%i]
		var chosen:bool = i == m.selected
		_panel(ui,rect,GOLD if chosen else PANEL)
		var badge := rect.position + Vector2(26,29)
		var tint := MINT if i%2==0 else PAPER
		if i < 2:
			ui.draw_circle(badge,17,tint,true,-1,true)
		else:
			_panel(ui,Rect2(badge-Vector2(16,16),Vector2(32,32)),tint,7)
		_text(ui,BADGES[i],badge,15,INK,27)
		_text(ui,_t(LIMBS[i]),badge+Vector2(69,0),17,INK if chosen else PAPER,93)
	for i in 3:
		_button(ui,["left","center","right"][i],["Lean left","Center","Lean right"][i], GOLD if i==m.s.lean+1 else PANEL)

func _summit(ui:Control,m):
	var score := Rect2(m.margin,14,358,76)
	_panel(ui,score)
	var p := score.position+Vector2(20,25)
	_mountains(ui,p+Vector2(17,0))
	_text(ui,_t("Summit reached"),p+Vector2(49,0),22,GOLD,254,false)
	var result := "   ·   ".join([_t("%d moves")%m.s.moves,_t("%d slips")%m.s.falls,_t("%d cues matched")%m.matched])
	_text(ui,result,p+Vector2(0,29),16,PAPER,318,false)
	var turn := Rect2(m.size.x-m.margin-227,14,227,44)
	_panel(ui,turn)
	_text(ui,_t("Drag to look around"),turn.get_center(),17,PAPER,207)
	for id in ["next","prev"]:
		var rect:Rect2 = hot["climb:"+id]
		_panel(ui,rect)
		var sign_x := 1 if id=="next" else -1
		for dy in [-10,10]:
			ui.draw_line(rect.get_center()+Vector2(5*sign_x,0),rect.get_center()+Vector2(-5*sign_x,dy),PAPER,4,true)
	_button(ui,"replay","Replay",MINT)
	_button(ui,"routes","Routes",GOLD)
	_button(ui,"exit","Back to Cloud Peak",PAPER)
