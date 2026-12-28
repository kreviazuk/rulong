extends RefCounted

const Words = preload("labels.tres")
const SHIFTS := ["Clear night", "Drifting fog", "Crossing paths"]
const CAMERAS := ["room", "gallery", "sea"]
const LAMPS := {"blue":"61baff", "amber":"ffbd56", "red":"ff7468"}
const ALERTS := {
	"reef": "Reef in the way. Turn the wheel.",
	"wrong": "Check the lights. Try the other boat.",
	"off": "Off target. Aim back at the boat.",
	"lost": "Lost contact. Find the boat again.",
	"retry": "Wrong rhythm. Start from the first beat.",
	"next": "Next boat"
}
const NIGHT := "0b1c2af0"
const TINT := "19384bed"
const SHADOW := "04101a7a"
const CREAM := "fff4d8"
const MIST := "bcd4dc"
const GOLD := "ffcb7b"
const MINT := "87ebcb"
const CORAL := "ffac89"
const INK := "102436"
var zh := false


static func label(chinese: bool) -> String:
	return Words.zh["Lantern room watch"] if chinese else "Lantern room watch"


static func message(s: Dictionary) -> String:
	var line = Words.calls.get(s.phase, "")
	if line is Array:
		return line[3 if s.shift == 2 and s.target == 1 else s.shift]
	return line


func _t(text: String) -> String:
	return Words.zh.get(text, text) if zh else text


# Draw the radio in its original English even under the Chinese game UI.
func _text(h, text: String, x, y, size: int, color, width, left := false):
	var font: Font = h.FONT
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if w > width:
		size = maxi(11, floori(size * width / w))
		w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(x if left else x - w * 0.5, y + (font.get_ascent(size) - font.get_descent(size)) * 0.5)
	h.ui.draw_string(font, p.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, h.ink(color))


func _glass(h, x, y, w, ht, fill = NIGHT, radius := 14):
	h.box(x, y + 3, w, ht, SHADOW, radius)
	h.box(x, y, w, ht, fill, radius)


func _key(h, m, id: String, title: String, x, y, w, fill = NIGHT, ink = CREAM, ht := 42, size := 16):
	m.hot[id] = Rect2(x, y, w, ht)
	var off := 2 if m.controls.pressed(id) else 0
	_glass(h, x, y + off, w, ht, fill, 12)
	_text(h, _t(title), x + w * 0.5, y + off + ht * 0.5, size, ink, w - 13)


func _ring(h, x, y, radius, color, weight := 2.0, fraction := 1.0):
	h.ui.draw_arc(Vector2(x, y), radius, -PI * 0.5, -PI * 0.5 + TAU * fraction, 44, h.ink(color), weight, true)


func _bar(h, x, y, w, value, color = MINT):
	h.box(x, y, w, 4, "385569", 2)
	h.box(x, y, w * clampf(value, 0.0, 1.0), 4, color, 2)


func _settings(h, m, x, y, end_key: String):
	_key(h, m, "steady", "Steady light", x - 366, y, 116, MINT if m.steady else NIGHT, INK if m.steady else CREAM)
	_key(h, m, "mute", "Muted" if m.muted else "Sound", x - 243, y, 78, NIGHT, GOLD if m.muted else CREAM)
	_key(h, m, "language", "English" if zh else Words.zh["Chinese"], x - 158, y, 76)
	_key(h, m, end_key, end_key.capitalize(), x - 75, y, 75)


func _emblem(h, x, y):
	_ring(h, x, y, 18, GOLD, 1.5)
	h.poly([Vector2(x - 7,y + 11), Vector2(x - 4,y - 4), Vector2(x + 4,y - 4), Vector2(x + 7,y + 11)], CREAM)
	h.line(x - 5, y + 4, x + 5, y + 1, "ba5749", 4)
	h.box(x - 4, y - 10, 8, 6, GOLD, 1)
	h.line(x - 6, y - 10, x + 6, y - 10, CREAM, 2)
	for sign in [-1, 1]:
		h.line(x + sign * 6, y - 6, x + sign * 13, y - 4, GOLD, 2)


func _shift_icon(h, index, x, y):
	h.dot(x, y, 24, TINT)
	match index:
		0:
			h.dot(x - 1, y, 13, GOLD)
			h.dot(x + 5, y - 5, 11, TINT)
			h.dot(x + 10, y + 4, 2.2, CREAM)
			h.dot(x + 1, y - 10, 1.6, CREAM)
		1:
			for n in 3:
				var u = x - 14 + [0, 7, 2][n]
				h.box(u, y - 9 + n * 8, 22, 3, MINT, 2)
		2:
			for k in [-1, 1]:
				var color := GOLD if k < 0 else CREAM
				h.line(x - 12 * k, y + 10, x + 12 * k, y - 10, color, 2)
				h.line(x + k * 12, y - 10, x + k * 4, y - 10, color, 2)
				h.line(x + k * 12, y - 10, x + k * 12, y - 2, color, 2)


func _desk(h, m, left, top, right, bottom):
	_glass(h, left, top, 294, 62)
	_emblem(h, left + 32, top + 31)
	_text(h, _t("Lighthouse keeper"), left + 63, top + 20, 21, CREAM, 222, true)
	var practice := "Night practice" if m.simulated else "Night watch"
	_text(h, _t("Lighthouse Island") + "  ·  " + _t(practice), left + 63, top + 44, 14, GOLD, 218, true)
	_settings(h, m, right, top, "exit")
	_glass(h, 321, bottom - 130, 358, 36, NIGHT, 18)
	_text(h, _t("Choose a watch to climb the tower"), 500, bottom - 112, 17, CREAM, 336)
	for i in 3:
		var id := "shift%d" % i
		var x := 50 + i * 304
		var y = bottom - 82 + (2 if m.controls.pressed(id) else 0)
		m.hot[id] = Rect2(x, bottom - 82, 292, 82)
		_glass(h, x, y, 292, 82)
		_shift_icon(h, i, x + 40, y + 41)
		_text(h, _t(SHIFTS[i]), x + 77, y + 29, 21, CREAM, 178, true)
		var sub := _t("Two boats" if i == 2 else "One boat")
		if m.completed[i]:
			sub += "   ✓ %d" % m.completed[i]
		_text(h, "%02d   /   " % (i + 1) + sub, x + 77, y + 56, 15, MINT if m.completed[i] else GOLD, 172, true)
		_chevron(h, x + 265, y + 41, 1, GOLD)


func _chevron(h, x, y, sign, color):
	h.line(x - sign * 4, y - 7, x + sign * 3, y, color, 2.7)
	h.line(x + sign * 3, y, x - sign * 4, y + 7, color, 2.7)


func _tabs(h, m, x, y):
	_glass(h, x, y, 293, 46)
	for i in 3:
		var key: String = CAMERAS[i]
		var active: bool = m.camera_mode == key
		var u = x + 3 + 96 * i
		m.hot[key] = Rect2(u, y, 95, 46)
		if active or m.controls.pressed(key):
			h.box(u, y + 3, 95, 40, GOLD if active else TINT, 11)
		_text(h, _t(key.capitalize()), u + 47, y + 23, 16, INK if active else CREAM, 86)


func _marker(h, m, i: int):
	var b: Dictionary = m.s.boats[i]
	if b.docked or m.camera_mode == "room":
		return
	var uv: Vector2 = m.scene.project(i)
	var p: Vector2 = m.field.position + m.field.size * uv
	if not p.is_finite() or not m.field.grow_individual(-27, -104, -27, -137).has_point(p):
		return
	var selected: bool = m.s.selected == i
	var tint = MINT if selected else CREAM
	var side := -1.0 if i == 0 else 1.0
	var x := clampf(roundf(p.x) + side * 40.0, m.field.position.x + 22.0, m.field.end.x - 22.0)
	var y := roundf(p.y) - 33.0
	if i > 0 and m.hot.has("mark0") and m.hot.mark0.intersects(Rect2(x - 21, y - 21, 42, 42)):
		x = clampf(m.hot.mark0.end.x + 23, m.field.position.x + 22.0, m.field.end.x - 22.0)
	h.line(x - side * 7.0, y + 10, p.x + side * 12.0, p.y - 5, tint, 1.6)
	h.dot(x, y, 13, NIGHT)
	_ring(h, x, y, 13, tint, 1.5)
	_text(h, str(i + 1), x, y, 15, tint, 20)
	m.hot["mark%d" % i] = Rect2(x - 21, y - 21, 42, 42)


func _ship(h, b: Dictionary, x, y, color):
	var dir := 1 if b.direction > 0 else -1
	h.poly([Vector2(x - 16 * dir, y + 3), Vector2(x + 17 * dir, y + 3), Vector2(x + 11 * dir, y + 10), Vector2(x - 13 * dir, y + 10)], color)
	if b.kind == "sail":
		h.poly([Vector2(x - 1, y - 13), Vector2(x - 1, y + 1), Vector2(x - 13, y + 1)], color)
		h.poly([Vector2(x + 1, y - 10), Vector2(x + 1, y + 1), Vector2(x + 10, y + 1)], color)
	else:
		h.box(x - 11, y - 4, 22 if b.kind == "ferry" else 15, 6, color, 1)
		h.box(x - 6, y - 10, 12 if b.kind == "ferry" else 6, 6, color, 1)
		if b.kind == "ferry":
			for j in 3:
				h.box(x - 8 + 6 * j, y - 2, 4, 3, INK)
	for j in b.count:
		var u = x + (j - (b.count - 1) * 0.5) * 11
		h.dot(u, y + 19, 4.2, LAMPS[b.lights])


func _boat_key(h, m, i, x, y):
	var b: Dictionary = m.s.boats[i]
	var selected: bool = m.s.selected == i
	var id := "boat%d" % i
	if not b.docked:
		m.hot[id] = Rect2(x, y, 118, 60)
	if selected:
		h.box(x, y, 118, 60, MINT, 12)
	_glass(h, x + 2, y + 2, 114, 56, TINT if selected or m.controls.pressed(id) else NIGHT, 10)
	_ship(h, b, x + 25, y + 25, MINT if selected else CREAM)
	var name := "Sailboat" if b.kind == "sail" else str(b.kind).capitalize()
	var title: String = _t(b.kind) if zh else name
	_text(h, "%d  " % (i + 1) + title, x + 79, y + 20, 15, CREAM, 68)
	var detail := "✓" if b.docked else "%03d°  %s" % [posmod(roundi(b.bearing), 360), "→" if b.direction > 0 else "←"]
	_text(h, detail, x + 79, y + 41, 15, MINT if selected else MIST, 67)


func _dial(h, m, x, y, focus: bool):
	var s = m.s
	_glass(h, x, y, 190, 60)
	var value := "%d m" % roundi(s.focus) if focus else "%03d°" % posmod(roundi(s.bearing), 360)
	_text(h, _t("Focus" if focus else "Bearing"), x + 95, y + 17, 14, MIST, 92)
	_text(h, value, x + 95, y + 40, 21, MINT if s.aligned else GOLD, 92)
	for side in [-1, 1]:
		var key: String = ("near" if side < 0 else "far") if focus else ("left" if side < 0 else "right")
		var u = x + 95 + side * 70
		m.hot[key] = Rect2(u - 24, y, 48, 60)
		h.box(u - 20, y + 6, 40, 48, GOLD if m.controls.pressed(key) else TINT, 9)
		var ink := INK if m.controls.pressed(key) else CREAM
		if focus:
			h.line(u - 7, y + 30, u + 7, y + 30, ink, 2.6)
			if side > 0:
				h.line(u, y + 23, u, y + 37, ink, 2.6)
		else:
			_chevron(h, u, y + 30, side, ink)


func _status(s: Dictionary) -> String:
	if ALERTS.has(s.notice):
		return _t(ALERTS[s.notice])
	match s.phase:
		"find": return _t("Match the light count, color and course.")
		"aim":
			if s.aligned:
				return _t("Hold steady") + "   %d%%" % roundi(s.hold * 100.0)
			return _t("Follow the bearing and focus on the hull.")
		"signal": return _t("Short 0.6 s    Long 1.5 s")
		"return": return _t("Approaching the pier")
		"docked": return _t("Safe in port")
	return ""


func _radio(h, m, x, y, w, sailing):
	var s = m.s
	_glass(h, x, y, w, 55)
	var line := message(s)
	var lit: bool = m.radio_time > 0.0
	m.hot.repeat = Rect2(x, y, 113, 55)
	h.box(x + 5, y + 5, 108, 45, TINT if not m.controls.pressed("repeat") else "326580", 10)
	for i in 5:
		var height: float = [4., 9., 6., 11., 4.][i]
		if lit and not m.steady:
			height *= 0.92 + 0.24 * sin(m.radio_time * 6.0 + i)
		h.box(x + 16 + i * 4, y + 27 - height, 2.5, 2 * height, GOLD if lit else MIST, 1)
	_text(h, _t("Repeat"), x + 73, y + 27, 15, CREAM, 64)
	var width = w - (144 if sailing else 456)
	_text(h, line, x + 128, y + (17 if zh else 27), 17, CREAM, width, true)
	if zh:
		_text(h, _t(line), x + 128, y + 38, 15, MIST, width, true)
	if not sailing:
		h.box(x + w - 316, y + 11, 1, 33, "3c5765")
		var warn: bool = s.notice not in ["", "next"]
		_text(h, _status(s), x + w - 158, y + 27, 15, CORAL if warn else MINT, 290)


func _beats(h, pattern, sent, x, y, width):
	var span: float = width / pattern.size()
	for i in pattern.size():
		var color := MINT if i < sent else (GOLD if i == sent else MIST)
		var u = x + (i + 0.5) * span
		var short: bool = pattern[i] == "short"
		var len_px := 11 if short else 31
		h.box(u - len_px * 0.5, y - 13, len_px, 6, color, 3)
		_text(h, _t("Short" if short else "Long"), u, y + 8, 13, color, span - 1)


func _signal(h, m, x, y):
	var s = m.s
	_glass(h, x, y, 294, 60)
	if s.phase != "signal":
		var text := _t("Pick a boat") if s.phase == "find" else _t("Drag to aim or use the controls")
		_text(h, text, x + 147, y + 23, 16, CREAM, 268)
		_bar(h, x + 16, y + 43, 262, s.hold)
		return
	_beats(h, s.pattern, s.sent, x + 5, y + 31, 150)
	if s.aligned:
		m.hot.signal = Rect2(x + 157, y, 137, 60)
	var color := MINT if s.pressed else (GOLD if s.aligned else MIST)
	var text := _t("Hold to send")
	if s.pressed:
		var beat := "Short" if s.duration <= 1.0 else ("Long" if s.duration <= 2.5 else "Too long")
		text = _t(beat) + "  %.1f s" % s.duration
		if s.duration > 2.5:
			color = CORAL
	h.box(x + 157, y + 4, 133, 52, color, 10)
	_text(h, text, x + 223, y + 25, 16, INK, 121)
	# The notch marks the short/long boundary. The indicated window stays
	# visible even with pulsing disabled and no spoken guidance.
	h.box(x + 169, y + 40, 109, 5, "00000038", 2)
	var short: bool = s.pattern[s.sent] == "short"
	h.box(x + (180 if short else 213), y + 40, 32 if short else 65, 5, TINT, 2)
	h.dot(x + 169 + 109 * clampf(s.duration / 2.5, 0.0, 1.0), y + 42, 4, CREAM)


func _watch(h, m, left, top, right, bottom):
	_tabs(h, m, left, top)
	_settings(h, m, right, top, "pause")
	var y = bottom - 60
	if m.s.phase in ["return", "docked"]:
		_radio(h, m, 91, y + 5, 649, true)
		if m.s.phase == "docked":
			_key(h, m, "confirm", "Log arrival", 748, y + 5, 161, GOLD, INK, 55)
		else:
			_glass(h, 748, y + 5, 161, 55)
			_text(h, _t("Approaching the pier"), 828, y + 32, 16, MINT, 149)
		return
	_radio(h, m, 26, y - 62, 948, false)
	for i in 2:
		_boat_key(h, m, i, 26 + i * 124, y)
		_marker(h, m, i)
	_dial(h, m, 275, y, false)
	_dial(h, m, 473, y, true)
	_signal(h, m, 680, y)


func _pause(h, m):
	_glass(h, 226, 126, 548, 248)
	_text(h, _t("On hold"), 500, 165, 26, CREAM, 490)
	_text(h, _t("Drag or use arrows to aim. Hold Space to signal."), 500, 208, 17, MIST, 490)
	_text(h, _t("Shift for fine control. R to repeat. Tab to change view."), 500, 236, 17, MIST, 490)
	_text(h, _t("Short 0.6 s    Long 1.5 s"), 500, 270, 17, GOLD, 490)
	_key(h, m, "exit", "Exit", 252, 301, 120, TINT)
	_key(h, m, "desk", "Other shifts", 382, 301, 168, TINT)
	_key(h, m, "resume", "Resume", 560, 301, 188, GOLD, INK)


func _log(h, m):
	var s = m.s
	var top: int = 132 if s.proof.size() == 1 else 100
	var y: int = top + 83
	_glass(h, 187, top, 626, 500 - top * 2)
	_emblem(h, 235, top + 39)
	_text(h, _t("Watch log"), 271, top + 30, 23, CREAM, 310, true)
	_text(h, _t(SHIFTS[s.shift]), 271, top + 56, 16, GOLD, 310, true)
	_text(h, "✓   " + _t("Safe in port"), 695, top + 39, 18, MINT, 183)
	for row in s.proof:
		h.box(211, y, 578, 57, TINT, 10)
		_ship(h, s.boats[row.index], 242, y + 25, CREAM)
		var name := "Sailboat" if row.kind == "sail" else str(row.kind).capitalize()
		_text(h, _t(row.kind) if zh else name, 311, y + 28, 18, CREAM, 84)
		_beats(h, row.pattern, row.pattern.size(), 358, y + 29, 147)
		_text(h, "%.1f s" % row.time, 550, y + 28, 16, CREAM, 76)
		_text(h, "%s %d   ·   %s %d" % [_t("Retries"), row.errors, _t("Lost"), row.lost], 690, y + 28, 16, MIST, 183)
		y += 64
	_key(h, m, "exit", "Back to island", 211, y + 19, 189, TINT)
	_key(h, m, "replay", "Replay arrival", 410, y + 19, 180, TINT)
	_key(h, m, "desk", "Other shifts", 600, y + 19, 189, GOLD, INK)


func draw(h, m):
	zh = m.zh
	var left = m.field.position.x + 22
	var top = m.field.position.y + 14
	var right = m.field.end.x - 22
	var bottom = m.field.end.y - 14
	match m.mode:
		"desk": _desk(h, m, left, top, right, bottom)
		"climb":
			_key(h, m, "pause", "Pause", right - 86, top, 86)
			_glass(h, 318, bottom - 57, 262, 57)
			_text(h, _t("Climbing the tower"), 449, bottom - 35, 17, CREAM, 248)
			_bar(h, 337, bottom - 16, 224, m.climb, GOLD)
			_key(h, m, "skip", "Skip", 590, bottom - 57, 92, NIGHT, CREAM, 57)
		"watch": _watch(h, m, left, top, right, bottom)
		"pause": _pause(h, m)
		"log": _log(h, m)
		"replay":
			_glass(h, 246, bottom - 53, 345, 53)
			_text(h, _t("Replay arrival"), 418, bottom - 33, 17, CREAM, 317)
			_bar(h, 264, bottom - 13, 309, m.review.elapsed / maxf(0.001, m.review.duration))
			_key(h, m, "log", "Return to log", 601, bottom - 53, 153, GOLD, INK, 53)
