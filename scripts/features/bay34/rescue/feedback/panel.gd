extends RefCounted
const HolidayText=preload("res://scripts/features/bay34/language.tres")

const Words = preload("labels.tres")
const Weather = ["Daylight", "Mist", "Night"]
const Calls = [
	["Mayday! Northeast of port.", "Red boat, two lights."],
	["We need a tow northwest of port.", "Blue boat, three lights."],
	["We're adrift due north of port.", "Yellow boat, one light."]
]
const INK = "10354a"
const GLASS = "082f45eb"
const SEA = "087674"
const FOAM = "98efce"
const RED = "ff8764"
const GOLD = "ffcd5f"
const MILK = "fff9ea"
const DIM = "dceee8"
const SHADOW = "06233344"
const ALERTS = {
	"wrong": "Wrong boat. Check color and lights.",
	"fast": "Slow to 3.5 m/s or less",
	"angle": "Point your bow at the boat",
	"ready": "In range. Attach the towline.",
	"broken": "Line snapped! Turn back and reattach.",
	"released": "Line released. Return to reattach.",
	"linked": "Line secure. Turn for home.",
	"slack": "Line slack. Pull ahead gently.",
	"tow": "Tow at 60% power",
	"strain": "High tension! Ease off now."
}
const GUIDE = [
	"Steer with A / D. Use W / S for power.",
	"Face the boat within 10 m at 3.5 m/s or less.",
	"Space to attach. X to release. C to look back.",
	"Tow at 60% with Shift + W. Keep both boats inside."
]
var zh = false

static func label(chinese: bool) -> String:
	return Words.zh["Bay Rescue"] if chinese else "Bay Rescue"

static func call_line(mission: int) -> String:
	return " ".join(Calls[mission])

func _t(line):
	return Words.zh.get(line, line) if zh else line

# Render pretranslated UI directly. The two radio lines always remain in English.
func _text(h, line: String, x, y, px, color, width, centered = false):
	var font = h.FONT
	var w = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > width:
		px = maxi(11, floori(px * width / w))
		w = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at = Vector2(x - (w * .5 if centered else 0.), y + .5 * (font.get_ascent(px) - font.get_descent(px)))
	h.ui.draw_string(font, at.round(), line, HORIZONTAL_ALIGNMENT_LEFT, -1, px, h.ink(color))

func _button(h, m, id, title, x, y, width, fill = GLASS, ink = MILK, height = 44, size = 17):
	m.buttons[id] = Rect2(x, y, width, height)
	var dy = 2 if m.controls.pressed(id) else 0
	var r = mini(16, int(height * .35))
	h.box(x, y + 3, width, height, SHADOW, r)
	h.box(x, y + dy, width, height, fill, r)
	_text(h, _t(title), x + width * .5, y + dy + height * .5, size, ink, width - 15, true)

func _ring(h, p, r, color, width, arc = TAU, start = 0.):
	h.ui.draw_arc(p, r, start, start + arc, 48, h.ink(color), width, true)

func _lifering(h, x, y):
	var p = Vector2(x, y)
	_ring(h, p, 15., MILK, 9.)
	for i in 4:
		_ring(h, p, 15., RED, 9., .73, i * PI * .5 - .37)
	_ring(h, p, 21., MILK, 1.4)

func _weather(h, i, x, y, ink):
	if i == 0:
		h.dot(x, y, 7.5, "ff953f")
		for j in 8:
			var d = Vector2.from_angle(j * PI / 4.)
			h.line(x + d.x * 11., y + d.y * 11., x + d.x * 14., y + d.y * 14., "e07e30", 2.6)
	elif i == 1:
		for j in 3:
			var x0 = x + (3 if j == 1 else -3)
			h.box(x0 - 12, y - 9 + j * 7, 24, 4, "50959e", 2)
	else:
		h.dot(x, y, 12, "4b629d")
		h.dot(x + 5, y - 4, 10, ink)
		h.dot(x + 9, y - 6, 2.6, "4b629d")

func _ticker(h, m, x, y):
	var amplitude = [3., 6., 4., 9., 5., 7., 3.]
	for j in amplitude.size():
		var value = amplitude[j]
		if m.radio_time > 0.:
			value *= 1. + .4 * sin(m.radio_time * 18. + j)
		h.box(x + j * 4., y - value, 2.6, value * 2., GOLD if m.radio_time > 0. else FOAM, 1)

func _message(h, m, x, y, width, size):
	var lines = Calls[m.s.mission]
	if m.radio_time > 0.:
		# Keep the type stationary. Highlight the current phrase, with the
		# playback marker entirely in the left margin, clear of descenders.
		var remaining = minf(m.radio_time, 4.6)
		var row = 0 if remaining > 2. else 1
		var progress = (4.6 - remaining) / 2.6 if row == 0 else (2. - remaining) / 2.
		var top = y + row * 21 - 9
		var span = minf(width, h.FONT.get_string_size(lines[row], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		h.box(x - 5, top - 1, span + 11, 20, "34667d", 5)
		h.box(x - 10, top, 3, 18, "507886", 1)
		h.box(x - 10, top, 3, 3 + 15 * progress, FOAM if row == 0 else GOLD, 1)
	_text(h, lines[0], x, y, size, MILK, width)
	_text(h, lines[1], x, y + 21, size, GOLD, width)
	if m.hint:
		_text(h, Words.zh[lines[0]] + Words.zh[lines[1]], x, y + 45, 15, FOAM, width)

func _desk(h, m, x, y, w):
	var s = m.s
	for i in 3:
		var id = "mission%d" % i
		var start = x + 16 + i * 121
		var chosen = i == s.mission
		var fill = "ffdf93" if chosen else DIM
		m.buttons[id] = Rect2(start, y + 91, 112, 73)
		if chosen or m.controls.pressed(id):
			h.box(start - 2, y + 89, 116, 77, "e99a3c", 17)
		h.box(start, y + 91, 112, 73, fill, 15)
		_weather(h, i, start + 56, y + 115, fill)
		_text(h, _t(Weather[i]), start + 56, y + 145, 17, INK, 99, true)
		if m.completed[i] > 0:
			h.dot(start + 94, y + 106, 9, SEA)
			h.line(start + 90, y + 106, start + 93, y + 109, MILK, 2.)
			h.line(start + 93, y + 109, start + 99, y + 103, MILK, 2.)
	h.box(x + 16, y + 178, w - 32, 162, INK, 17)
	_ticker(h, m, x + 32, y + 199)
	_text(h, _t("Radio") + "   /   0%d" % (s.mission + 1), x + 72, y + 199, 15, FOAM, 217)
	_message(h, m, x + 32, y + 226, w - 64, 18)
	_button(h, m, "radio", "Replay", x + 29, y + 287, 159, FOAM, INK, 42)
	_button(h, m, "hint", "Hide hint" if m.hint else "Hint", x + 198, y + 287, 159, "28546a", MILK, 42)
	_text(h, _t("Match the color and lights. Tow the boat home."), x + w * .5, y + 364, 16, INK, w - 30, true)
	_button(h, m, "launch", "Set out", x + 16, y + 388, w - 32, GOLD, INK, 52, 21)

func _review(h, m, x, y, w):
	var s = m.s
	var names = ["Time at sea", "Missed hooks", "Broken lines", "Calls completed"]
	var values = ["%.1f s" % s.time, str(s.misses), str(s.breaks), str(m.completed[0] + m.completed[1] + m.completed[2])]
	h.box(x + 16, y + 92, w - 32, 153, DIM, 18)
	for i in 4:
		var row = y + 114 + i * 36
		_text(h, _t(names[i]), x + 33, row, 17, INK, 225)
		_text(h, values[i], x + w - 76, row, 20, SEA, 92, true)
	h.box(x + 16, y + 257, w - 32, 69, INK, 16)
	_message(h, m, x + 32, y + 273 if m.hint else y + 281, w - 64, 16)
	_button(h, m, "desk", "Call list", x + 16, y + 338, 172, DIM, INK)
	_button(h, m, "retry", "Try again", x + 198, y + 338, 172, DIM, INK)
	_button(h, m, "next", "Next call", x + 16, y + 390, w - 32, GOLD, INK, 51, 20)

func _paper(h, m):
	var w = 386
	var x = m.field.end.x - w - 21
	var y = m.field.get_center().y - 229
	var left = m.field.position.x + 21
	var top = m.field.position.y + 20
	_button(h, m, "exit", "Back to pier", left, top, 145)
	_button(h, m, "language", "EN" if zh else str(HolidayText.get_message("Chinese")), left + 154, top, 66)
	h.box(x, y + 6, w, 458, SHADOW, 26)
	h.box(x, y, w, 458, MILK, 26)
	h.box(x, y, w, 75, INK, 26)
	h.box(x, y + 43, w, 32, INK)
	_lifering(h, x + 41, y + 37)
	var desk = m.mode == "desk"
	_text(h, _t("Rescue launch" if desk else "Both boats home"), x + 80, y + 26, 24, MILK, 245)
	_text(h, _t("Choose a call" if desk else Weather[m.s.mission]), x + 80, y + 54, 15, FOAM, 205)
	_text(h, "27", x + w - 39, y + 37, 29, GOLD, 52, true)
	if desk:
		_desk(h, m, x, y, w)
	else:
		_review(h, m, x, y, w)

func _pause(h, m):
	h.box(m.field.position.x, m.field.position.y, m.field.size.x, m.field.size.y, "071e3099")
	var x = 234
	h.box(x, 66, 532, 369, MILK, 24)
	_text(h, _t("On hold"), 500, 101, 25, INK, 482, true)
	for i in GUIDE.size():
		_text(h, _t(GUIDE[i]), 500, 145 + i * 31, 17, INK, 493, true)
	_button(h, m, "resume", "Resume", x + 24, 271, 484, GOLD, INK, 51, 20)
	_button(h, m, "retry", "Try again", x + 24, 333, 155, DIM, INK)
	_button(h, m, "desk", "Call list", x + 189, 333, 154, DIM, INK)
	_button(h, m, "exit", "Back to pier", x + 353, 333, 155, INK, MILK)
	_text(h, "C  ·  " + _t("Look back") + "      R  ·  " + _t("Replay") + "      H  ·  " + _t("Hint"), 500, 406, 14, SEA, 496, true)

func _wheel(h, m, x, y):
	m.buttons.steer = Rect2(x - 84, y - 64, 168, 128)
	h.box(x - 82, y - 43, 164, 86, GLASS, 36)
	var p = Vector2(x, y)
	h.dot(x, y, 57, INK)
	_ring(h, p, 53., "597d86", 2.)
	_ring(h, p, 39., MILK, 6.)
	for j in 6:
		var d = Vector2.from_angle(j * TAU / 6. - PI * .5 + m.steer * 1.45)
		var end = p + d * 46.
		h.line(x, y, end.x, end.y, GOLD if j == 0 else MILK, 4.)
		h.dot(end.x, end.y, 4., GOLD if j == 0 else MILK)
	h.dot(x, y, 23, SEA)
	_text(h, _t("Steer"), x, y, 14, MILK, 38, true)
	for side in [-1, 1]:
		for v in [-1, 1]:
			h.line(x + side * 63, y + v * 9, x + side * 72, y, GOLD if side * m.steer > 0 else FOAM, 3.)

func _lever(h, m, x, y):
	m.buttons.throttle = Rect2(x - 48, y - 73, 96, 146)
	h.box(x - 45, y - 74, 90, 148, GLASS, 26)
	h.box(x - 5, y - 54, 10, 108, "061d30", 5)
	for i in range(-5, 6):
		var level = y + i * 10.4
		var mark = GOLD if i == -3 else "66909d"
		for side in [-1, 1]:
			h.line(x + side * 12., level, x + side * (28 if i in [-3, 0] else 19), level, mark, 2.)
	for side in [-1, 1]:
		for dx in [-1, 1]:
			h.line(x + dx * 7, y + side * 59, x, y + side * 65, FOAM, 2.)
	var grip = y - m.throttle * 52.
	h.line(x, y, x, grip, FOAM, 5.)
	h.box(x - 34, grip - 13, 68, 28, GOLD, 10)
	_text(h, "%d%%" % roundi(m.throttle * 100.), x, grip + 1, 16, INK, 62, true)

# North-up plot. The three contacts only become distinguishable by looking
# at their hulls and lights in the world. Fit the field even after an overshoot.
func _plot(h, s, x, y):
	h.box(x, y, 154, 166, GLASS, 20)
	var area = Rect2(s.port, Vector2.ZERO).expand(s.pos)
	for boat in s.boats:
		area = area.expand(boat.pos)
	var scale = minf(1., minf(102. / maxf(1., area.size.x), 100. / maxf(1., area.size.y)))
	var center = Vector2(x + 84, y + 64)
	for i in range(-2, 3):
		var step = i * 24
		h.line(center.x + step, y + 11, center.x + step, y + 117, "42718399", 1.)
		h.line(center.x - 54, center.y + step, center.x + 54, center.y + step, "42718399", 1.)
	_text(h, "N", x + 16, y + 18, 13, FOAM, 15, true)
	h.poly([Vector2(x + 16, y + 26), Vector2(x + 12, y + 38), Vector2(x + 20, y + 38)], FOAM)
	var zero = center - area.get_center() * scale
	var port = zero + s.port * scale
	_ring(h, port, s.radius * scale, FOAM, 2.3)
	for boat in s.boats:
		var spot = zero + boat.pos * scale
		h.dot(spot.x, spot.y, 5., INK)
		h.dot(spot.x, spot.y, 3.6, GOLD)
	var point = zero + s.pos * scale
	var d = Vector2.UP.rotated(s.yaw)
	var b = d.orthogonal()
	h.poly([point + d * 10., point - d * 6. + b * 6., point - d * 3., point - d * 6. - b * 6.], MILK)
	h.line(x + 13, y + 131, x + 141, y + 131, "427183", 1.)
	var wind = Vector2(x + 21, y + 148)
	var tip = wind + s.wind.normalized() * 9.
	var tail = wind - s.wind.normalized() * 9.
	h.line(tail.x, tail.y, tip.x, tip.y, FOAM, 2.)
	for side in [-1., 1.]:
		var v = tip - s.wind.normalized().rotated(.6 * side) * 8.
		h.line(v.x, v.y, tip.x, tip.y, FOAM, 2.)
	_text(h, _t("Drift") + "  %.2f m/s" % s.wind.length(), x + 39, y + 148, 14, FOAM, 109)

func _direction(h, m, x, y):
	var s = m.s
	var title = "Harbor" if s.towing else "Search area"
	var aim: Vector2 = s.port - s.pos
	# Before contact, point at the common area, leaving the identification
	# to the crew. After a line breaks, guide back to its drifting end.
	if not s.towing:
		var boat = s.boats[s.target]
		aim = boat.pos - s.pos
		if m.located or s.near == s.target:
			title = "Boat"
		else:
			# Leave room to coast while lining up the bow at the edge of the 10 m zone.
			for other in s.boats:
				if other.color == boat.color and other.lamp != boat.lamp:
					aim = boat.pos.lerp(other.pos, .25) - s.pos
					break
	var error = wrapf(Vector2.UP.angle_to(aim) - s.yaw, -PI, PI)
	var degrees = roundi(absf(rad_to_deg(error)))
	var caption = _t("On course") if degrees < 5 else _t("Port" if error < 0 else "Starboard") + " %d°" % degrees
	h.box(x, y, 224, 67, GLASS, 20)
	var center = Vector2(x + 36, y + 33.5)
	_ring(h, center, 24., "729aa1", 1.5)
	for i in 8:
		var marker = center + Vector2.from_angle(TAU * i / 8.) * 21.
		h.dot(marker.x, marker.y, 1.5, MILK)
	var d = Vector2.UP.rotated(error)
	var b = d.orthogonal()
	h.poly([center + d * 17., center - d * 12. + b * 10., center - d * 6., center - d * 12. - b * 10.], GOLD)
	_text(h, _t(title) + "  %d m" % ceili(aim.length()), x + 71, y + 21, 16, MILK, 141)
	_text(h, caption, x + 71, y + 45, 18, FOAM, 141)

func _status(h, m, y):
	var s = m.s
	var visible = s.towing or s.near >= 0
	var code = m.notice if m.notice != "" else s.reason
	if s.reason in ["strain", "ready"]:
		code = s.reason
	var warning = code in ["wrong", "fast", "strain", "broken", "angle"]
	var message = ALERTS.get(code, "Look for the right color and lights")
	if s.towing and s.pos.distance_to(s.port) < 24. and not warning:
		message = "Bring both boats into the harbor"
	elif code == "far" and absf(s.speed) > 9.:
		message = "Ease off early to slow down"
	var x = 500 - (250 if visible else 203)
	var w = 369 if visible else 406
	h.box(x, y, w, 58, GLASS, 18)
	if s.towing:
		var ink = RED if s.tension >= .8 else FOAM
		_text(h, _t("Tension"), x + 14, y + 17, 14, ink, 68)
		h.box(x + 85, y + 14, 213, 7, "557889", 3)
		h.box(x + 85, y + 14, 213 * s.tension, 7, ink, 3)
		h.line(x + 255, y + 11, x + 255, y + 24, RED, 2.)
		_text(h, "%d%%" % roundi(s.tension * 100.), x + 332, y + 17, 15, ink, 54, true)
		_text(h, _t(message), x + w * .5, y + 40, 17, RED if warning else MILK, w - 26, true)
		_button(h, m, "detach", "Release", x + w + 9, y, 122, INK, MILK, 58, 18)
	else:
		_text(h, _t(message), x + w * .5, y + 29, 18, RED if warning else MILK, w - 25, true)
		if visible:
			_button(h, m, "hook", "Attach", x + w + 9, y, 122, GOLD if s.can_hook else DIM, INK, 58, 19)

func _sail(h, m):
	var x = m.field.position.x + 21
	var r = m.field.end.x - 21
	var y = m.field.position.y + 16
	var bottom = m.field.end.y - 16
	h.box(x, y, 344, 89 if m.hint else 67, GLASS, 20)
	_message(h, m, x + 16, y + 21, 309, 17)
	var row = y + (96 if m.hint else 74)
	_button(h, m, "radio", "", x, row, 130)
	_ticker(h, m, x + 14, row + 22)
	_text(h, _t("Replay"), x + 49, row + 22, 16, MILK, 70)
	_button(h, m, "hint", "Hide hint" if m.hint else "Hint", x + 138, row, 107)
	_direction(h, m, 392, y)
	_plot(h, m.s, r - 154, y + 54)
	_button(h, m, "language", "EN" if zh else str(HolidayText.get_message("Chinese")), r - 281, y, 64)
	_button(h, m, "rear", "Look ahead" if m.rear else "Look back", r - 210, y, 120, FOAM if m.rear else GLASS, INK if m.rear else MILK)
	_button(h, m, "pause", "Pause", r - 83, y, 83)
	_wheel(h, m, x + 85, bottom - 71)
	_lever(h, m, r - 51, bottom - 76)
	h.box(r - 103, bottom - 205, 103, 45, GLASS, 15)
	_text(h, "%.1f m/s" % m.s.speed, r - 51, bottom - 183, 18, MILK, 92, true)
	_status(h, m, bottom - 58)

func draw(h, m):
	zh = m.zh
	match m.mode:
		"desk", "review": _paper(h, m)
		"pause": _pause(h, m)
		"sail": _sail(h, m)
