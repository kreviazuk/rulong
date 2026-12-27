extends "controls.gd"

const Book = preload("../rules/book.gd")
const Words = preload("words.tres")
const Art = preload("stationery.gd")
const INK = Color("173849")
const SEA = Color("145c62")
const JADE = Color("137060")
const CREAM = Color("fff8e9")
const PAPER = Color("fffdf7")
const HONEY = Color("ffce70")
const FOAM = Color("c8ebdb")
const SAND = Color("f2e4c9")
const RUST = Color("a34834")
const MARK = Color("c94730")
const HINTS = [
	["crew = people working together", "no charge = free", "shut = closed",
	"west gate = the entrance on the west side", "past eight = after eight", "hung to dry = put up to let it dry"],
	["large-print = in big letters", "on boarding = when getting on", "for service = for repairs",
	"collected by = picked up by", "went dark = stopped giving light", "with a cane = using a walking stick"]
]
const WIDTH = 948
const HEIGHT = 470
var x = 0.
var y = 0.
var _wrapped = {}

func t(g, text):
	return Words.get_meta("zh").get(text, text) if g.language.chinese else text

func _label(g, text, a, b, size, ink, w, align = 0):
	g.raw_txt(t(g, text), x + a, y + b, size, ink, align, w)

func _box(a, b, w, h):
	return Rect2(x + a, y + b, w, h)

func _btn(g, cmd, label, a, b, w, bg = SAND, h = 46, size = 18):
	var box = _box(a, b, w, h)
	hot[PREFIX + cmd] = box
	var down = pressed == PREFIX + cmd
	if down:
		box.position.y += 2
	g.card(box, bg.darkened(.08) if down else bg, 14, 0 if down else 2)
	if label != "":
		_label(g, label, a + w * .5, b + h * .5 + (2 if down else 0), size, CREAM if bg == SEA else INK, w - 17, 1)

# Wrap measured English phrases at word boundaries and Chinese at characters.
func _wrap(g, text, box, size):
	var chinese = text != "" and text[0].unicode_at(0) > 255
	var words = text.split("" if chinese else " ", false)
	var lines = []
	while size >= 12:
		lines.clear()
		var line = ""
		for word in words:
			var next = line + ("" if line.is_empty() or chinese else " ") + word
			if line != "" and g.FONT.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > box.size.x:
				lines.append(line)
				line = word
			else:
				line = next
		lines.append(line)
		if (size + 5) * lines.size() <= box.size.y:
			break
		size -= 1
	return [lines, size]

func _paragraph(g, text, box, size, ink, centered = false):
	# The two fixed case books reuse the same passages at the same widths.
	# Keep their measured line breaks while the evidence or actors animate.
	var key = [text, box.size, size]
	if not _wrapped.has(key):
		_wrapped[key] = _wrap(g, text, box, size)
	var lines = _wrapped[key][0]
	size = _wrapped[key][1]
	for i in lines.size():
		g.raw_txt(lines[i], box.get_center().x if centered else box.position.x,
			box.get_center().y + (i - (lines.size() - 1) * .5) * (size + 5), size, ink, 1 if centered else 0, box.size.x)

func _header(g, m, title):
	g.card(_box(0, 0, WIDTH, HEIGHT), SEA, 22, 6)
	_btn(g, "back", "Back", 13, 10, 90, PAPER)
	_label(g, title, 122, 32, 24, CREAM, 460)
	if m.page in ["item", "talk", "board"] or (m.page == "solve" and m.record().review < 0):
		_btn(g, "hint", ["Tip", "Chinese", "Hide tips"][m.hint], 602, 10, 112, FOAM if m.hint else SAND)
	_btn(g, "lang", g.language.next_label(), 727, 10, 97, FOAM)
	_btn(g, "close", "Close", 836, 10, 99, PAPER)

func draw(g, m):
	hot.clear()
	x = roundf((g.view.x - WIDTH) * .5)
	y = roundf((g.view.y - HEIGHT) * .5)
	var file = Book.CASES[m.case_id]
	var r = m.record()
	if m.page != "site":
		g.ui.draw_rect(Rect2(Vector2.ZERO, g.view), Color("0a213376"))
		var title = {"desk":"Street cases", "file":file.name, "board":"Evidence board",
			"item":"Inspect clues", "talk":"Field notes", "solve":"What happened?",
			"send":"How would you reply?", "mail":file.name}
		_header(g, m, title[m.page])
	match m.page:
		"desk": _desk(g, m)
		"file": _file(g, m, file, r)
		"site": _site(g, m, file, r)
		"item", "talk": _detail(g, m, file, r)
		"board": _board(g, m, file, r)
		"solve", "send", "mail": _letter(g, m, file, r)
	if focus != "" and hot.has(focus):
		g.card(hot[focus].grow(3), Color.TRANSPARENT, 15, 0, HONEY, 3)
	if m.note != "":
		var a = -340 if m.page == "site" else 110
		var w = 322 if m.page == "site" else 485
		g.card(_box(a, 5, w, 55), SEA, 0, 0)
		g.card(_box(a + 4, 9, w - 8, 47), RUST, 14, 1)
		_label(g, m.note, a + w * .5, 33, 17, PAPER, w - 20, 1)

func _desk(g, m):
	for i in 2:
		var a = 14 + i * 466
		var row = Book.CASES[i]
		var r = Book.record(m.data, i)
		g.card(_box(a, 67, 454, 389), CREAM, 16, 3)
		Art.cover(g, _box(a + 10, 77, 434, 155), i)
		_label(g, row.name, a + 227, 260, 26, INK, 407, 1)
		_paragraph(g, t(g, row.question), _box(a + 25, 279, 404, 70), 19, SEA, true)
		var status = "Open file"
		if r.ending:
			status = "See keepsake" if r.read else ("Read letter" if g.s.day > r.day else "Letter due tomorrow")
		elif m.data.has(str(i)):
			status = "Continue" if r.active else "On hold"
		for j in 6:
			var p = Vector2(x + a + 162 + j * 26, y + 366)
			g.ui.draw_circle(p, 6., JADE if r.bits & (1 << j) else Color("deceb3"), true, -1, true)
		_btn(g, "case:" + str(i), status, a + 30, 387, 394, FOAM if r.ending else HONEY, 53, 20)

func _station(g, id):
	return t(g, g.venues.coast.guide.NAMES[id])

func _file(g, m, file, r):
	g.card(_box(14, 67, 377, 389), CREAM, 16, 3)
	Art.cover(g, _box(24, 77, 357, 133), m.case_id)
	_paragraph(g, t(g, file.question), _box(36, 222, 333, 105), 20, INK)
	if r.review >= 0:
		_paragraph(g, t(g, "Something is missing. Check the circled clue at the door."), _box(36, 323, 333, 59), 17, RUST)
	else:
		_paragraph(g, t(g, "Choose a door to start walking. You can stop on the way."), _box(36, 323, 333, 59), 17, SEA)
	if r.active:
		_btn(g, "pause", "Pause case", 32, 391, 341, SAND, 49)
	else:
		_btn(g, "accept", "Resume" if m.data.has(str(m.case_id)) else "New case", 32, 391, 341, HONEY, 49)
	_label(g, "Three stops, in any order", 424, 94, 21, CREAM, 466)
	for i in 3:
		var id = file.sites[i]
		var b = 123 + 87 * i
		var seen = 0
		var total = 0
		for j in 6:
			if (file.items + file.witnesses)[j].site == id:
				total += 1
				if r.bits & (1 << j):
					seen += 1
		var again = r.review >= 0 and file.items[r.review].site == id
		g.card(_box(411, b, 522, 75), PAPER, 15, 2)
		g.card(_box(425, b + 14, 49, 47), FOAM if seen == total else SAND, 15, 0)
		_label(g, "%02d" % id, 449, b + 37, 21, INK, 42, 1)
		_label(g, _station(g, id), 490, b + 37, 21, INK, 188)
		_label(g, "%d / %d" % [seen, total], 718, b + 37, 18, JADE, 58, 1)
		if r.active:
			_btn(g, "go:" + str(id), "Revisit" if again else "Walk to", 767, b + 13, 152, HONEY if again or seen != total else FOAM, 49)
	if r.active:
		_btn(g, "board", "Evidence board", 411, 390, 315 if r.solved else 522, HONEY if r.bits == Book.ALL_CLUES else FOAM, 58, 20)
		if r.solved:
			_btn(g, "next", "Send", 740, 390, 193, HONEY, 58)
	else:
		_label(g, "Visit any of the three doors.", 672, 414, 19, FOAM, 496, 1)

# The host centres its unscaled, frozen street on the visible part of the
# screen. Use this same edge for the full-height notebook binding.
func site_left(g) -> float:
	return roundf(g.view.x - g.margin - 383. - 14.)

func _site(g, m, file, r):
	var left = site_left(g)
	x = left + 14.
	g.ui.draw_rect(Rect2(left, 0, g.view.x - left, g.view.y), INK)
	g.ui.draw_rect(Rect2(left, 0, 3, g.view.y), HONEY)
	if y >= 117.:
		# Taller displays have room for the same postcard and evidence
		# progress dots seen at the detective desk, outside the controls.
		y += 40.
		Art.cover(g, Rect2(x, 14, 383, y - 28.), m.case_id)
		var rail = y + HEIGHT + (g.view.y - y - HEIGHT) * .5
		_label(g, "Field notes", 14, rail - y, 18, CREAM, 155)
		for i in 6:
			var p = Vector2(x + 193 + i * 32, rail)
			g.ui.draw_circle(p, 7., HONEY if r.bits & (1 << i) else Color("547282"), true, -1, true)
	g.card(_box(0, 0, 383, 470), SEA, 24, 5)
	_btn(g, "back", "Back", 14, 12, 96, PAPER)
	_btn(g, "lang", g.language.next_label(), 261, 12, 108, FOAM)
	g.card(_box(12, 69, 359, 319), CREAM, 15, 0)
	_label(g, file.name, 31, 96, 17, JADE, 314)
	_label(g, _station(g, m.site), 31, 132, 27, INK, 200)
	_btn(g, "door", "Enter", 246, 108, 110)
	var b = 168
	for i in 6:
		var entry = (file.items + file.witnesses)[i]
		if entry.site != m.site:
			continue
		var done = (r.bits & (1 << i)) and r.review != i
		var cmd = ("item:" + str(i)) if i < 4 else ("talk:" + str(i - 4))
		var action = "Filed" if done else ("Inspect" if i < 4 else "Ask")
		if r.review == i:
			action = "Revisit"
		_btn(g, cmd, t(g, action) + "   ·   " + t(g, entry.name), 26, b, 331, FOAM if done else HONEY, 59, 19)
		b += 72
	_btn(g, "file", "Map", 14, 400, 114, PAPER, 54)
	_btn(g, "board", "Evidence board", 140, 400, 229, HONEY if r.bits == Book.ALL_CLUES else FOAM, 54)

func _detail(g, m, file, r):
	var item = m.page == "item"
	var obj = file.items[m.which] if item else file.witnesses[m.which]
	var face = _box(14, 67, 389, 389)
	var tex = m.art.texture()
	if tex:
		g.ui.draw_texture_rect(tex, face, false)
	if item:
		hot[TURN] = face
	g.card(_box(415, 67, 519, 389), CREAM, 15, 0)
	_label(g, _station(g, m.site), 441, 96, 17, JADE, 430)
	_label(g, obj.name, 441, 137, 28, INK, 460)
	g.ui.draw_line(Vector2(x+441, y+164), Vector2(x+907, y+164), SAND, 2.)
	if item and not m.turned():
		_paragraph(g, t(g, "Drag sideways to turn it over."), _box(441, 181, 462, 72), 22, INK)
		_label(g, "Find the mark on the back.", 441, 276, 18, JADE, 455)
		if m.hint == 1:
			_label(g, "←    180°    →", 671, 326, 23, SEA, 432, 1)
		elif m.hint == 2:
			g.raw_txt(Words.get_meta("zh")["Turn it halfway or tap Flip."], x + 441, y + 327, 18, SEA, 0, 458)
	else:
		var quote = obj.fact if item else obj.words
		_paragraph(g, quote, _box(441, 173, 460, 102), 21, INK)
		var gloss = "Which detail would you check first?" if item else "Compare times and locations at the other doors."
		gloss = t(g, gloss)
		if m.hint == 1:
			gloss = t(g, HINTS[m.case_id][m.which + (0 if item else 4)])
		elif m.hint == 2:
			gloss = Words.get_meta("zh")[quote]
		g.card(_box(436, 287, 476, 78), FOAM, 13, 0)
		_paragraph(g, gloss, _box(449, 290, 450, 71), 18, SEA)
	if item:
		var line = _box(441, 377, 462, 4)
		g.card(line, SAND, 2, 0)
		g.ui.draw_circle(line.get_center() + Vector2(m.angle * 225. / PI, 0), 6., JADE, true, -1, true)
		_btn(g, "flip", "Flip", 438, 391, 155, SAND, 50)
		if m.turned():
			var action = "Verify again" if r.review == m.which else "Record clue"
			if r.review != m.which and r.bits & (1 << m.which):
				action = "Filed"
			_btn(g, "take", action, 610, 391, 300, HONEY, 50)
	else:
		_label(g, "Statement recorded", 441, 412, 18, JADE, 445)

func _board(g, m, file, r):
	var all = r.bits == Book.ALL_CLUES
	var instruction = "Find the remaining clues at the marked doors."
	if m.hint == 1:
		instruction = "Compare times and locations at the other doors."
	if all:
		instruction = "Drag two cards to swap them. Earliest goes first."
		if m.hint == 1:
			instruction = "Compare the hour first, then the minutes."
		if r.sorted:
			instruction = "Circle or tap the clue that contradicts a witness."
			if m.hint == 1:
				instruction = "Compare the first statement with the records."
		if r.circled:
			instruction = "Check what was seen and what was assumed." if m.hint == 1 else "Both accounts are in. Link the details."
	if r.review >= 0:
		instruction = "Something is missing. Check the circled clue at the door."
	_label(g, instruction, 21, 92, 18, HONEY, 680)
	if r.review >= 0:
		_btn(g, "review", "Read the clues again", 721, 67, 211, HONEY)
	elif r.circled:
		_btn(g, "next", "Send" if r.solved else "Explain", 721, 67, 211, HONEY)
	elif all and not r.sorted:
		_btn(g, "sort", "Check order", 721, 67, 211, HONEY)
	else:
		_btn(g, "file", "Map", 721, 67, 211, FOAM)
	var moving = pressed.begins_with(CARD) and not r.sorted and dragged
	for j in 4:
		var i = m.order[j]
		var item = file.items[i]
		var a = 15 + 233 * j
		var area = _box(a, 131, 220, 173)
		var id = CARD + str(i)
		var seen = r.bits & (1 << i)
		if all and not r.circled:
			hot[id] = area
		var highlighted = selected == id or pressed == id or (moving and area.has_point(cursor))
		g.card(area, HONEY if highlighted else (PAPER if seen else Color("c8dbd6")), 11, 3)
		Art.pin(g, Vector2(x + a + 110, y + 135), RUST if seen else SEA)
		_label(g, "%02d" % (j + 1), a + 12, 152, 15, JADE, 28)
		_label(g, _station(g, item.site), a + 206, 152, 15, JADE, 133, 2)
		if seen:
			_label(g, item.stamp.left(5), a + 110, 182, 24, INK, 181, 1)
			_label(g, item.name, a + 110, 212, 17, JADE, 196, 1)
			if m.hint == 2:
				_paragraph(g, item.fact.substr(8), _box(a + 9, 224, 202, 43), 15, INK, true)
				_paragraph(g, Words.get_meta("zh")[item.fact].substr(8), _box(a + 9, 265, 202, 38), 14, JADE, true)
			else:
				_paragraph(g, item.fact.substr(8), _box(a + 10, 224, 200, 74), 16, INK, true)
			if r.circled and i == file.conflict:
				Art.circle(g, Vector2(x + a + 110, y + 183))
		else:
			_label(g, "?", a + 110, 217, 34, SEA, 120, 1)
	for i in 2:
		var who = file.witnesses[i]
		var a = 14 + 465 * i
		g.card(_box(a, 319, 454, 137), FOAM, 14, 1)
		_label(g, who.name + "   ·   " + _station(g, who.site), a + 15, 340, 17, SEA, 420)
		if r.bits & (16 << i):
			_paragraph(g, who.words, _box(a+15, 352, 424, 61 if m.hint == 2 else 91), 18, INK)
			if m.hint == 2:
				_paragraph(g, Words.get_meta("zh")[who.words], _box(a+15, 412, 424, 40), 15, JADE)
		else:
			_label(g, "?", a + 227, 398, 27, SEA, 200, 1)
	if moving:
		g.card(Rect2(cursor - Vector2(95, 24), Vector2(190, 48)), HONEY, 9, 5)
		g.raw_txt(t(g, file.items[int(pressed.get_slice(":", 2))].name), cursor.x, cursor.y, 17, INK, 1, 177)
	elif loop.size() >= 2:
		g.ui.draw_polyline(loop, MARK, 3.5, true)

func _letter(g, m, file, r):
	g.card(_box(14, 67, 920, 389), CREAM, 15, 2)
	Art.cover(g, _box(26, 80, 307, 196), m.case_id)
	_paragraph(g, t(g, file.question), _box(42, 282, 277, 152), 19, SEA)
	if m.page == "mail":
		var arrived = g.s.day > r.day
		var label = "From the client" if r.read else ("A letter arrived" if arrived else "Letter sent")
		_label(g, label, 369, 127, 28, INK, 500)
		_label(g, file.action[r.ending - 1], 369, 174, 19, JADE, 526)
		if r.read:
			_paragraph(g, t(g, file.mail[r.ending - 1]), _box(369, 205, 520, 119), 22, INK)
			g.card(_box(368, 359, 539, 60), HONEY, 16, 1)
			_label(g, t(g, "Your keepsake") + "   ·   " + t(g, file.gift), 637, 389, 20, INK, 502, 1)
		elif arrived:
			_btn(g, "read", "Read letter", 369, 327, 521, HONEY, 64, 21)
		else:
			_paragraph(g, t(g, "Visit Case Files again tomorrow."), _box(369, 224, 526, 104), 22, INK)
	elif m.page == "send":
		_paragraph(g, t(g, file.truth), _box(362, 95, 536, 123), 22, INK)
		for i in 2:
			_btn(g, "send:" + str(i), t(g, "Send") + "   ·   " + t(g, file.action[i]), 360, 253 + 90 * i, 545, HONEY if not i else FOAM, 72, 20)
	elif r.review >= 0:
		_paragraph(g, t(g, "Something is missing. Check the circled clue at the door."), _box(360, 140, 539, 100), 24, RUST)
		_btn(g, "review", "Read the clues again", 360, 307, 545, HONEY, 63, 20)
	else:
		var tip = "Check what was seen and what was assumed."
		if m.hint == 1:
			tip = ["Follow the ribbon from one door to another.", "Look for the last event before boarding."][m.case_id]
		_label(g, tip, 361, 115, 19, INK, 544)
		for i in 3:
			var cmd = "solve:" + str(i)
			var b = 160 + i * 92
			_btn(g, cmd, "", 360, b, 546, FOAM, 78)
			_label(g, char(65 + i), 391, b + 39, 21, JADE, 31, 1)
			g.raw_txt(file.options[i], x + 416, y + b + (24 if m.hint == 2 else 39), 19, INK, 0, 477)
			if m.hint == 2:
				g.raw_txt(Words.get_meta("zh")[file.options[i]], x + 416, y + b + 53, 17, SEA, 0, 477)
