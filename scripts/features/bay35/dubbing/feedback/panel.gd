extends RefCounted

const Words = preload("words.tres")
const INK := Color("162636")
const PANEL := Color("122337ed")
const FACE := Color("273f54")
const WHITE := Color("fffaf0")
const HONEY := Color("ffd383")
const MINT := Color("85e7d0")
const SOFT := Color("c2d5e2")
const PEACH := Color("ffa890")
const TOPICS := ["Change a plan", "Ask politely", "Clear up a mix-up"]
const TIMING := {"good": "Right on cue", "late": "Try coming in sooner", "early": "Wait for the pause"}
# Supply the facts of the scene, not the wording the player must produce.
# Cue order follows the eight alternating lines of each film.
const CUES := [
	[
		["Check whether the meeting is still at 5.", "确认是不是还在五点见面。"],
		["Ask to move the meeting to 6.", "提议把见面时间改到六点。"],
		["Accept 6 and check if the ferry runs.", "同意六点见，问渡船还开不开。"],
		["Tell Alex the last ferry departs at 7.", "告诉亚历克斯，末班渡船七点开。"],
		["Offer to bring a camera.", "主动提出带相机。"],
		["Agree. Ask if Alex can keep a secret.", "答应下来，问亚历克斯能不能保密。"],
		["Agree and ask what is happening.", "答应保密，问发生了什么。"],
		["Reveal the surprise party for Ben.", "说出要给本办惊喜派对的计划。"],
	],
	[
		["Politely order one large milkshake.", "礼貌地点一杯大号奶昔。"],
		["Offer strawberry or vanilla.", "请客人在草莓味和香草味中选一种。"],
		["Pick strawberry and request two straws.", "选草莓味，再要两根吸管。"],
		["Check if the order is for two shakes.", "确认一下是不是要两杯奶昔。"],
		["Correct it to one shake to share.", "纠正数量，说明两人合喝一杯。"],
		["Guess if Alex is on a date.", "猜猜亚历克斯是不是来约会。"],
		["Explain that you are with your grandpa.", "说你是和爷爷一起来的。"],
		["Offer to add two cherries.", "主动提出多加两颗樱桃。"],
	],
	[
		["Tell Mia that the umbrella is yours.", "告诉米娅那把伞是你的。"],
		["Apologize for thinking it was yours.", "道歉，解释刚才误以为是自己的伞。"],
		["Describe the red handle on yours.", "说说你那把伞的红色伞柄。"],
		["Ask whether Alex’s umbrella is broken.", "问亚历克斯的伞是不是坏了。"],
		["Explain that it will not close.", "说明你的伞收不起来。"],
		["Say this one closes and suggest the door.", "说这把能收起来，让他去门边找找。"],
		["You spotted your umbrella. Admit your error.", "看到自己的伞了，承认刚才弄错了。"],
		["Invite Alex to share your umbrella.", "邀请亚历克斯与你合撑一把伞。"],
	]
]
const NOTICES := {
	"busy": "Mic busy. Type or pick a line.",
	"missing": "Speech unavailable. Type or pick a line.",
	"empty": "Nothing heard. Type or try again.",
	"blank": "Enter a line or choose one below.",
	"denied": "No mic access. Type or pick a line.",
	"granted": "Mic allowed. Tap Speak to start.",
	"cancelled": "Mic off. Type or try again.",
	"timeout": "Timed out. Type or try again.",
	"heard": "Check the text and confirm.",
}

var _game
var _activity: WeakRef
var _hud: Control
var _items: Control
var _editor: LineEdit
var _controls := {}
var _zh := false
var _width: float
var _height: float
var _edge: float
var _seek: Panel
var _track: float
var _choices := true
var _bottom: Control
var _edit_y := 0.

static func entry(zh: bool) -> String:
	return Words.label("English dubbing studio", zh)

func _t(key: String) -> String:
	return Words.label(key, _zh)

func mount(parent: Control, g, a):
	_game = g
	_activity = weakref(a)
	_hud = Control.new()
	_hud.name = "BoothControls"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(_hud)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Retain this node through resize, language changes and late recognition.
	_editor = LineEdit.new()
	_editor.max_length = 120
	_editor.clear_button_enabled = true
	_editor.add_theme_font_override("font", g.FONT)
	_editor.add_theme_font_size_override("font_size", 17)
	_editor.add_theme_color_override("font_color", WHITE)
	_editor.add_theme_color_override("caret_color", MINT)
	_editor.add_theme_color_override("font_placeholder_color", SOFT)
	_editor.add_theme_stylebox_override("normal", _box(FACE, 9, Color("516980")))
	_editor.add_theme_stylebox_override("focus", _box(FACE, 9, MINT))
	_editor.text_submitted.connect(_enter)
	_editor.text_changed.connect(a.typing)
	_hud.add_child(_editor)
	_editor.hide()

func _enter(_value: String):
	_press("dubbing:submit")

func _press(action: String):
	if _activity != null:
		var a = _activity.get_ref()
		if a == null or a.paused or a.leaving: return
		if action == "dubbing:options":
			_choices = not _choices
			sync(a)
		else:
			a.act(action)

func button(action: String) -> Control:
	return _controls.get(action)

func editor() -> LineEdit:
	return _editor

func release():
	_controls.clear()
	_activity = null
	_game = null
	if is_instance_valid(_editor): _editor.clear()
	if is_instance_valid(_hud): _hud.queue_free()
	_hud = null
	_editor = null
	_items = null
	_seek = null
	_bottom = null

func _box(color: Color, radius: int, outline := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(0)
	if outline.a > 0.:
		style.set_border_width_all(1)
		style.border_color = outline
		style.content_margin_left = 11
		style.content_margin_right = 11
	return style

func _plate(box: Rect2, color: Color, radius := 10) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _box(color, radius))
	p.position = box.position
	p.size = box.size
	(_bottom if _bottom != null else _items).add_child(p)
	return p

func _label(value: String, box: Rect2, px: int, color := WHITE, center := false, wrap := false):
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = value
	l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _game.FONT)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", 0)
		while px > 11 and _game.FONT.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 1, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y > box.size.y:
			px -= 1
	else:
		while px > 11 and _game.FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.size.x:
			px -= 1
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.position = box.position
	l.size = box.size
	(_bottom if _bottom != null else _items).add_child(l)

func _button(op: String, value: String, box: Rect2, bg := FACE):
	var action := "dubbing:" + op
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", _box(bg, 10))
	b.add_theme_stylebox_override("hover", _box(bg.lightened(.09), 10))
	b.add_theme_stylebox_override("pressed", _box(bg.darkened(.15), 10))
	b.position = box.position
	b.size = box.size
	b.pressed.connect(_press.bind(action))
	(_bottom if _bottom != null else _items).add_child(b)
	_controls[action] = b
	if not value.is_empty():
		_label(value, box.grow_individual(-7, 0, -7, 0), 16, WHITE if bg == FACE else INK, true, op.begins_with("choice:"))

func sync(a):
	if not is_instance_valid(_hud): return
	_width = _hud.size.x
	_height = _hud.size.y
	_edge = maxf(18., _game.margin)
	_zh = _game.language.chinese
	_controls.clear()
	_seek = null
	_bottom = null
	if is_instance_valid(_items):
		_items.hide()
		_items.queue_free()
	_items = Control.new()
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_items)
	_items.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_editor.visible = a.phase == "cue" and not a.paused
	if _editor.visible: _hud.move_child(_editor, -1)
	_header(a)
	match a.phase:
		"films", "cast": _menu(a)
		"result": _result(a)
		_:
			_bottom = Control.new()
			_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_items.add_child(_bottom)
			_dialogue(a)
	if a.paused: _plate(Rect2(0, 0, _width, _height), Color("101c2f99"), 0)
	pulse(a)

func pulse(a):
	if _bottom != null and _editor.visible and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		# Match Android keyboard pixels to the stretch-expanded game canvas.
		var kb := maxi(0, DisplayServer.virtual_keyboard_get_height()) if _editor.has_focus() else 0
		var lift := minf(_height - 230., kb * _height / maxi(1, DisplayServer.window_get_size().y))
		_bottom.position.y = -lift
		_editor.position.y = _edit_y - lift
	if _seek != null and a.duration > 0.:
		_seek.size.x = _track * clampf(a.elapsed / a.duration, 0., 1.)

func _header(a):
	var browse: bool = a.phase in ["films", "cast", "result"]
	var x := _width - _edge
	_plate(Rect2(0, 0, _width, 52), PANEL, 0)
	_button("back", "‹  " + _t("Back"), Rect2(_edge, 7, 78, 38))
	_button("exit", _t("Exit"), Rect2(x - 66, 7, 66, 38))
	_button("language", "English" if _zh else Words.label("Chinese", true), Rect2(x - 152, 7, 79, 38))
	_button("mute", _t("Unmute" if a.muted else "Mute"), Rect2(x - 239, 7, 80, 38))
	var title := entry(_zh)
	x -= 258
	if not browse:
		_button("captions", _t("Hide lines" if a.captions else "Show lines"), Rect2(x - 111, 7, 111, 38))
		_button("slow", _t("Normal" if a.slow else "Slow"), Rect2(x - 198, 7, 80, 38), MINT if a.slow else FACE)
		x -= 205
		if a.phase != "replay":
			_button("swap", _t("Swap roles"), Rect2(x - 108, 7, 108, 38))
			x -= 115
		title = "%s   /   %02d · %02d" % [_t(a.films[a.film_index].title), a.index + 1, a.films[a.film_index].lines.size()]
	_label(title, Rect2(_edge + 94, 7, x - _edge - 102, 38), 19, HONEY)

func _menu(a):
	var w := clampf(_width * .33, 328., 405.)
	var x := _width - _edge - w
	var y := roundf((_height + 52 - 382) * .5)
	var films: bool = a.phase == "films"
	var current: Dictionary = a.films[a.film_index]
	_plate(Rect2(x, y, w, 382), PANEL, 22)
	_label(_t("Maple Bay  /  Studio 13") if films else _t(current.title), Rect2(x + 22, y + 17, w - 44, 23), 15, HONEY)
	_label(_t("Choose a film" if films else "Choose your part"), Rect2(x + 22, y + 42, w - 44, 36), 25)
	var rows: int = a.films.size() if films else current.roles.size()
	for i in rows:
		var top := y + 93. + i * 80.
		var label: String = _t(a.films[i].title) if films else current.roles[i]
		var topic := _t(TOPICS[i] if films else ["Open the scene", "Listen and respond"][i])
		var mask: int = a.completed.get(i if films else a.film_index, 0)
		if films and mask: topic += "  ·  %d/2" % (2 if mask == 3 else 1)
		if not films and mask & (1 << i): topic += "  ✓"
		_button(("film:" if films else "role:") + str(i), "", Rect2(x + 16, top, w - 32, 71))
		var color: Color = [HONEY, MINT, PEACH][i]
		_plate(Rect2(x + 28, top + 14, 43, 43), color, 13)
		_label("%02d" % (i + 1) if films else label.left(1), Rect2(x + 28, top + 14, 43, 43), 19, INK, true)
		_label(label, Rect2(x + 85, top + 9, w - 134, 28), 18)
		_label(topic, Rect2(x + 85, top + 36, w - 120, 24), 15, SOFT)
		_label("›", Rect2(x + w - 46, top + 12, 24, 44), 26, color, true)
	if not films:
		var cell := (w - 40) * .5
		_button("practice", _t("Rehearsal"), Rect2(x + 16, y + 255, cell, 40), FACE if a.challenge else MINT)
		_button("challenge", _t("Final take"), Rect2(x + 24 + cell, y + 255, cell, 40), HONEY if a.challenge else FACE)
		var guidance := _t("Speak or type for the daily bonus." if a.challenge else "Model lines and choices · no bonus")
		_label(guidance, Rect2(x + 16, y + 302, w - 32, 28), 16, HONEY)
		_label(_t("Mic starts on tap. No audio is kept."), Rect2(x + 16, y + 333, w - 32, 26), 15, SOFT)
	else:
		_label(_t("Type, speak or choose a line."), Rect2(x + 22, y + 334, w - 44, 32), 15, MINT)

func _result(a):
	var y := _height - 155.
	var w := _width - _edge * 2.
	var film: Dictionary = a.films[a.film_index]
	_plate(Rect2(_edge, y, w, 140), PANEL, 20)
	var count := 0
	for wrong in a.misses.values(): count += wrong
	var stats := [_t("%d lines matched") % a.takes.size(), _t("%d on cue") % a.timing.values().count("good"), _t("%d retries") % count]
	var outcome := _t("One-take wonders!" if a.premiere() else ("Scene complete" if a.challenge else "Rehearsal complete"))
	_label(outcome + "   /   " + film.roles[a.role], Rect2(_edge + 24, y + 10, w * .38, 36), 22, MINT)
	_label("     ·     ".join(stats), Rect2(_edge + w * .41, y + 10, w * .57, 36), 17, HONEY)
	_label(_t("Meaning and timing only. No pronunciation score." if a.challenge else "Try the final take without model lines for the daily bonus."), Rect2(_edge + 24, y + 45, w - 48, 25), 15, SOFT)
	var step := (w - 30) * .25
	for i in 4:
		var op: String = ["replay", "again", "swap", "films"][i]
		var title := _t(["Replay scene", "Rehearse again", "Swap roles", "Films"][i])
		if i == 1 and not a.challenge:
			op = "try_challenge"
			title = _t("Final take")
		_button(op, title, Rect2(_edge + 20 + step * i, y + 78, step - 10, 46), HONEY if i == 0 else FACE)

func _dialogue(a):
	var cue: bool = a.phase == "cue"
	var line: Dictionary = a.line()
	var speaker: String = a.films[a.film_index].roles[line.actor]
	var mode: String = {"cue": "Your line", "partner": "Partner", "take": "Line accepted", "replay": "Playback"}[a.phase]
	if a.demo: mode = "Model line"
	var w := _width - _edge * 2.
	var independent: bool = cue and a.challenge
	var show_options: bool = not independent and (a.captions or _choices)
	var y := _height - (172. if cue and show_options else 132.)
	var extra := 125. if cue and not a.captions and not independent else 0.
	_plate(Rect2(_edge, y, w, _height - y - 9), PANEL, 16)
	var x := _edge + 15.
	var right := _width - _edge - 15.
	_label(speaker + "   /   " + _t(mode), Rect2(x, y + 7, 202, 24), 16, MINT)
	_button("prev", _t("Previous"), Rect2(right - 193, y + 12, 92, 42))
	if extra:
		_button("options", _t("Hide choices" if show_options else "Choices"), Rect2(right - 318, y + 12, 118, 42))
	if independent:
		_label(_t("Final take"), Rect2(right - 94, y + 12, 94, 42), 16, HONEY, true)
	else:
		_button("listen", _t("Stop" if a.demo else ("Listen" if cue else "Again")), Rect2(right - 94, y + 12, 94, 42))
	var subtitles: String = CUES[a.film_index][a.index][int(_zh)] if independent else (a.text() if a.captions else _t("Lines hidden"))
	# Leave space for a second line when replaying a player's own wording.
	var caption_width := w - 235 - extra
	var wrap: bool = not cue and _game.FONT.get_string_size(subtitles, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > caption_width
	_label(subtitles, Rect2(x, y + 28, caption_width, 51 if wrap else 32), 22, WHITE if a.captions else SOFT, false, wrap)
	var info := ""
	var tone := SOFT
	if cue and a.captions and not independent: info = _t(line.hint)
	if a.phase == "partner": info = _t("Watch your partner for the cue.")
	if a.listening:
		info = _t("Listening… Tap Finish when ready.")
		tone = PEACH
	elif a.notice != "":
		info = _t(NOTICES.get(a.notice, "Speech unavailable. Type or pick a line."))
		if independent and a.notice in ["busy","missing","denied","blank"]:
			info = _t("Use your own words. Type or speak." if a.notice == "blank" else "Mic unavailable. Type your line.")
		tone = MINT if a.notice == "heard" else HONEY
	elif not a.verdict.is_empty():
		tone = MINT if a.verdict.ok else PEACH
		var key: String = a.verdict.key
		var coach := _t(TIMING[a.verdict.timing])
		var bilingual := key
		if _zh:
			var translated := PackedStringArray()
			for word in key.split(" + "): translated.append(_t(word))
			var gloss := " + ".join(translated)
			if gloss != key: bilingual += " (" + gloss + ")"
		var prefix := _t("Key idea" if a.verdict.ok else "Check") + "  "
		var suffix := "   ·   " + coach
		info = prefix + bilingual + suffix
		if _game.FONT.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > w - 441 - extra:
			info = prefix + key + suffix
	elif a.demo:
		info = _t("Synthetic speech" if a.spoken else "Silent")
	_label(info, Rect2(x + 207, y + 7, w - 441 - extra, 24), 15, tone)
	if cue:
		_edit_y = y + 62
		_editor.position = Vector2(x, _edit_y)
		_editor.size = Vector2(w - 258, 40)
		_editor.placeholder_text = _t("Type your line in English…")
		_button("mic", _t("Finish" if a.listening else "Speak"), Rect2(right - 220, y + 62, 104, 40), PEACH if a.listening else FACE)
		_button("submit", _t("Confirm"), Rect2(right - 108, y + 62, 108, 40), HONEY)
		if show_options:
			var step := (w - 22.) / 3.
			for i in 3:
				_button("choice:" + str(i), line.choices[i], Rect2(x + i * step, y + 109, step - 8., 44))
	else:
		var note := _t("Synthetic speech" if a.spoken else "Silent")
		if a.phase == "replay":
			note = _t("Confirmed lines · synthetic speech only" if a.spoken else "Confirmed lines · speech synthesis muted")
			_button("replay", _t("Back"), Rect2(right - 193, y + 64, 193, 43))
		if a.phase == "partner" and a.index + 1 < a.films[a.film_index].lines.size():
			_button("cut", _t("Come in now"), Rect2(right - 193, y + 64, 193, 43))
		_label(note, Rect2(x, y + (81 if wrap else 63), w - 235, 24), 15, SOFT)
	if a.phase != "cue" or a.demo:
		_track = w - 40.
		_plate(Rect2(x + 5, _height - 14, _track, 3), FACE, 1)
		_seek = _plate(Rect2(x + 5, _height - 14, 0, 3), MINT, 1)
