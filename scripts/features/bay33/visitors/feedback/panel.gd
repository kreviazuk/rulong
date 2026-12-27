extends "controls.gd"

const Learner=preload("res://data/zh/bay33.json")

const Lines = preload("dialogue.gd")
const Stationery = preload("stationery.gd")
const Book = preload("../rules/book.gd")
const Calls = preload("res://scripts/features/lights/call_book.gd")
const Faces = preload("res://assets/coast/friend_portraits.png")
const PAPER = Color("fff9ed")
const INK = Color("1d4148")
const TEAL = Color("20565d")
const JADE = Color("186c63")
const RUST = Color("95462d")
const HONEY = Color("ffcd62")
const MINT = Color("c6efdb")
const SAND = Color("f2e6cd")
const SOFT = Color("d6efe8")
const COLORS = [HONEY, MINT, SAND]
const INKS = [INK, JADE, RUST]
const OPS = ["accept", "defer", "decline"]

static func label(g, text):
	return Lines.WORDS.get_meta("zh").get(text, text) if g.language.chinese else text

func _face(g, id, p, size):
	var index = Lines.Visit.IDS.find(int(id))
	var tile = Faces.get_width() / 5
	g.ui.draw_circle(p, size * .5, MINT, true, -1, true)
	g.ui.draw_texture_rect_region(Faces, Rect2(p - Vector2.ONE * size * .5, Vector2.ONE * size),
		Rect2(index % 5 * tile, index / 5 * tile, tile, tile))

func _button(g, m, op, box, text, bg = SAND, ink = INK, size = 17):
	m.targets[op] = box
	if pressed == op:
		box.position.y += 2
		bg = bg.darkened(.08)
	g.card(box, bg, 14, 0 if pressed == op else 2)
	var p = box.get_center()
	g.raw_txt(text, p.x, p.y, size, ink, 1, box.size.x - 12)

func _speech(g, m, text, box, size, ink, gloss):
	var p = box.get_center()
	var w = box.size.x - 16
	g.raw_txt(text, p.x, p.y - (12 if m.hint else 0), size, ink, 1, w)
	if m.hint:
		var zh = Lines.WORDS.get_meta("zh")[text]
		g.raw_txt(zh, p.x, p.y + 13, 17, gloss, 1, w)

func _notice(g, m):
	# These pages use all 450 content pixels, including the old phone tabs
	# and the controls for accepting an invitation from another resident.
	var lights = g.venues.lights
	if lights.opened and g.page == lights.PAGE:
		var home = lights.desk.key == "hearth"
		var box = Rect2(lights.origin(g) + Vector2(660 if home else 342, 2), Vector2(134 if home else 166, 44))
		_button(g, m, "open", box, label(g, Lines.title(m.event)), HONEY, INK, 16)
		return
	var x = roundf((g.view.x - 334.) * .5)
	var y = 72.
	var box = Rect2(x, y, 334, 58)
	g.card(box, TEAL if pressed != "open" else INK, 27, 4, Color("fffde970"))
	Stationery.seal(g.ui, Vector2(x + 31, y + 29), m.event, m.elapsed if not g.venues.coast.reduced_motion else 0.)
	g.raw_txt(g.sim.PEOPLE[m.event.id], x + 64, y + 18, 18, PAPER, 0, 120)
	g.raw_txt(label(g, Lines.title(m.event)), x + 64, y + 40, 15, HONEY, 0, 128)
	m.targets.open = Rect2(x, y, 248, 58)
	g.raw_txt(label(g, "Open"), x + 218, y + 28, 16, PAPER, 1, 54)
	_button(g, m, "later", Rect2(x + 252, y + 7, 73, 44), label(g, "Later"), MINT, INK, 16)

func _header(g, m, x, y, w):
	_face(g, m.event.id, Vector2(x + 27, y + 27), 54)
	var name = g.sim.PEOPLE[m.event.id]
	g.raw_txt(name, x + 66, y + 13, 23, INK, 0, w - 218)
	var story = Lines.title(m.event)
	if m.event.story == "help" and m.panel == "offer": story = "On the phone"
	if m.panel == "result" and m.choice == "accept" and m.event.story == "visit": story = "Time for tea"
	if m.panel == "result" and m.event.story == "help": story = "Help out by phone"
	g.raw_txt(label(g, story), x + 66, y + 40, 16, JADE, 0, w - 218)
	_button(g, m, "hint", Rect2(x + w - 147, y + 5, 62, 44), Learner.data.translate, MINT if m.hint else SAND, INK, 16)
	_button(g, m, "language", Rect2(x + w - 77, y + 5, 77, 44), g.language.next_label(), SAND, INK, 16)

func _quote(g, m, x, y, w, h):
	var box = Rect2(x, y, w, h)
	g.card(box, TEAL, 17, 0)
	g.ui.draw_colored_polygon(PackedVector2Array([Vector2(x + 18, y - 7), Vector2(x + 18, y + 3),
		Vector2(x + 35, y + 3)]), TEAL)
	_speech(g, m, Lines.line(g, m), box, 21, PAPER, SOFT)

func _minutes(event):
	return Lines.Visit.TIMES[Lines.Visit.OPS.find(Book.ACTIONS[event.story])]

func _until(g, end):
	return label(g, "Guest until %s") % ("%02d:%02d" % [end / 60, end % 60])

func _options(g, m, x, y, w):
	var tags = [label(g, "%d min") % _minutes(m.event), label(g, "Tomorrow"), label(g, "Decline")]
	for i in 3:
		var op = OPS[i]
		var box = Rect2(x, y + i * 78, w, 69)
		m.targets[op] = box
		var down = pressed == op
		if down: box.position.y += 2
		g.card(box, COLORS[i].darkened(.08) if down else COLORS[i], 15, 0 if down else 3)
		var tag = Rect2(box.end.x - 97, box.position.y + 18, 89, 33)
		g.card(tag, Color("fffef184"), 12, 0)
		var p = tag.get_center()
		g.raw_txt(tags[i], p.x, p.y, 16, INKS[i], 1, tag.size.x - 9)
		box.size.x -= 100
		_speech(g, m, Lines.ANSWERS[m.event.story][i], box, 19, INK, JADE)
	var note = g.sim.time_label() + "   ·   " + label(g, "Reply by 21:00")
	var detail = label(g, "Practice a skill together")
	if m.event.story == "wedding": detail = label(g, "Share a wedding toast")
	if m.event.story == "visit":
		var end = mini(1439, ceili(g.s.time) + _minutes(m.event) + 180)
		detail = _until(g, end)
	if m.error != "": detail = label(g, m.error)
	g.raw_txt(note, x + 3, y + 253, 16, INK, 0, w - 116)
	g.raw_txt(detail, x + 3, y + 275, 16, RUST if m.error != "" else JADE, 0, w - 116)
	_button(g, m, "later", Rect2(x + w - 105, y + 241, 105, 46), label(g, "Later"))

func _ending(g, m, x, y, w):
	var title = Lines.ENDINGS[m.event.story]
	var detail = label(g, Lines.detail(g, m))
	var time = label(g, "No time or money spent")
	if m.choice == "accept":
		time = g.sim.time_label() + "    ·    +" + (label(g, "%d min") % _minutes(m.event))
		if m.event.story == "visit":
			detail = _until(g, int(Calls.read(g.s).get("until", 0)))
	else:
		title = "See you tomorrow" if m.choice == "defer" else "Another time"
		if m.choice == "defer": detail += "    08:00 - 21:00"
	if m.error != "": detail = label(g, m.error)
	var mid = x + w * .5
	g.card(Rect2(x, y + 4, w, 199), MINT if m.choice == "accept" else SAND, 19, 0)
	g.raw_txt(label(g, title), mid, y + 53, 26, INK, 1, w - 34)
	g.raw_txt(detail, mid, y + 103, 19, TEAL, 1, w - 24)
	g.card(Rect2(mid - 130, y + 135, 260, 41), Color("fffef198"), 16, 0)
	g.raw_txt(time, mid, y + 155, 17, JADE, 1, 244)
	if m.choice == "accept" and m.event.story == "visit" and m.error == "":
		_button(g, m, "inside", Rect2(x, y + 226, w - 140, 56), label(g, "Come inside"), HONEY, INK, 20)
		_button(g, m, "close", Rect2(x + w - 128, y + 226, 128, 56), label(g, "Return"))
	else:
		_button(g, m, "close", Rect2(x, y + 226, w, 56), label(g, "Return"), HONEY, INK, 20)

func _view(g, m):
	# Match the camera vertically. Crop the outer columns on tablets;
	# hands, faces and the door remain together in the safe centre.
	var width = roundf(g.view.x * .56)
	g.ui.draw_rect(Rect2(Vector2.ZERO, g.view), Color("18444c"))
	if g.view.y > 600.:
		Stationery.margin_scene(g, width)
	var tex = m.door.texture()
	if tex:
		var size = Vector2(width, g.view.y)
		var region = size / maxf(size.x / tex.get_width(), size.y / tex.get_height())
		g.ui.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2((tex.get_size() - region) * .5, region))
	var x = width + 12
	var w = g.view.x - x - maxf(26., g.margin)
	var y = roundf((g.view.y - 472.) * .5)
	g.card(Rect2(x - 20, y, w + 38, 472), PAPER, 26, 6, g.WHITE, 2)
	_header(g, m, x, y + 14, w)
	_quote(g, m, x, y + 81, w, 74)
	if m.panel == "offer":
		_options(g, m, x, y + 168, w)
	else:
		_ending(g, m, x, y + 168, w)

func _postcard(g, m):
	var mid = (g.view * .5).round()
	Stationery.morning(g)
	var x = mid.x - 266
	var y = mid.y - 192
	var w = 532.
	g.card(Rect2(x - 22, y, w + 44, 384), PAPER, 26, 8, g.WHITE, 2)
	_header(g, m, x, y + 20, w)
	_quote(g, m, x, y + 91, w, 92)
	var op = "read"
	var title = "Review plans" if m.event.choice == "defer" else "Mark as read"
	var note = (label(g, "Day %d") % m.event.day) + "   ·   " + g.sim.time_label()
	var hint = label(g, Lines.HEADERS[m.event.story])
	if m.panel == "expired":
		op = "cancel"
		title = "Cancel plans"
		var missed = m.event.day > m.data.day + 1
		note = label(g, "This invitation has expired." if missed else "Change of plans")
		hint = label(g, "Cancel to clear it from your plans." if missed else "Try again today or cancel for free.")
	if m.error != "": hint = label(g, m.error)
	g.raw_txt(note, mid.x, y + 218, 20, INK, 1, w)
	g.raw_txt(hint, mid.x, y + 254, 18, JADE if m.error == "" else RUST, 1, w)
	_button(g, m, op, Rect2(x, y + 300, 348, 58), label(g, title), HONEY, INK, 19)
	_button(g, m, "later", Rect2(x + 362, y + 300, 170, 58), label(g, "Later"))

func draw(g, m):
	match m.panel:
		"notice": _notice(g, m)
		"offer", "result": _view(g, m)
		"reply", "expired": _postcard(g, m)
