extends RefCounted

const Zh = preload("evening_zh.tres")
const FONT = preload("res://assets/maple.ttf")
const INK = "163b4c"
const SEA = "196862"
const DARK = "113849ee"
const PAPER = "fffaeb"
const GOLD = "ffcd6c"
const MINT = "cff1e2"
const BERRY = "913e3c"
const DISH = ["Grilled salmon", "Tomato soup", "Mushroom penne", "Sparkling water", "Orange juice", "Green tea"]
const REQUEST = [
	"May I have some fish with lemon?", "I'd love a bowl of warm soup.",
	"Could I have pasta with mushrooms?", "Some fizzy water, please.",
	"I'd like a cold fruit drink.", "A cup of hot tea would be lovely."
]
const CLUE = [
	"Salmon is a fish.", "Soup comes in a bowl.", "Penne is a type of pasta.",
	"Fizzy water has bubbles.", "Oranges are fruit.", "Tea is served hot here."
]
const VERB = ["Lift", "Turn", "Bow"]
const CUE = ["Arms up!", "Spin around!", "Take a bow!"]

static func _local(value: String, zh: bool) -> String:
	return Zh.get_meta("labels")[value] if zh else value

# Draw the English exercise verbatim in either locale. Desk.text may translate it.
static func _text(h, value: String, x, y, px: int, color: String, width: int) -> void:
	var w := FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > width:
		px = floori(px * width / w)
		w = FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := Vector2(x - w * .5, y + (FONT.get_ascent(px) - FONT.get_descent(px)) * .5)
	h.ui.draw_string(FONT, p.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, h.ink(color))

static func _button(h, hot, id, label, x, y, w, bg = MINT, fg = INK) -> void:
	hot[id] = Rect2(x, y, w, 46)
	h.box(x, y + 3, w, 46, "102e415e", 15)
	h.box(x, y, w, 46, bg, 15)
	_text(h, label, x + w * .5, y + 22, 18, fg, w - 16)

static func _dish(h, i: int, x: float, y: float) -> void:
	h.oval(x, y + 4, 23, 14, "b6cfcb")
	h.oval(x, y + 1, 23, 14, "fffefa")
	match i:
		0:
			h.oval(x, y, 16, 8, "dc7749")
			h.oval(x, y - 2, 16, 7, "ffac75")
			for dx in [-9, -3, 3, 9]:
				h.line(x + dx - 2, y - 5, x + dx + 2, y + 2, "c86543", 2)
			h.dot(x + 11, y - 6, 5, "ffdf45")
		1:
			h.oval(x, y + 1, 17, 11, "bc6946")
			h.oval(x, y - 2, 17, 10, "e75338")
			h.oval(x - 3, y - 2, 7, 4, "ffdfa5")
			h.oval(x + 1, y - 2, 7, 4, "e75338")
			h.oval(x + 6, y - 5, 4, 3, "62953e")
		2:
			for j in 9:
				var dx := (j % 3 - 1) * 9
				var dy := (j / 3 - 1) * 5
				h.line(x + dx - 3, y + dy + 2, x + dx + 3, y + dy - 2, "e8ac4b", 4)
			for dx in [-7, 8]:
				h.oval(x + dx, y - 2, 6, 4, "975a37")
				h.oval(x + dx, y, 2, 4, "ffddae")
		3, 4:
			h.box(x - 10, y - 16, 20, 25, "c2e1e2", 4)
			h.box(x - 8, y - 10, 16, 17, "69b3d5" if i == 3 else "fa9538", 3)
			for k in 3:
				h.dot(x + 4 * (k % 2) - 2, y + 3 - 5 * k, 1.7, "fffcc4")
			h.dot(x + 8, y - 13, 5, "ffd55d")
		5:
			h.dot(x + 11, y - 3, 7, "96c6b0")
			h.dot(x + 11, y - 3, 4, PAPER)
			h.oval(x, y - 3, 13, 12, "b2d9c4")
			h.oval(x, y - 8, 14, 7, PAPER)
			h.oval(x, y - 8, 11, 5, "799a39")

static func menu(h, hot: Dictionary, zh: bool, e) -> void:
	var index: int = e.food if e.step == 0 else e.drink + 3
	var retry: bool = e.rejected != -1
	var hints: bool = e.help
	h.box(530, 16, 452, 424, "15273c5f", 22)
	h.box(530, 12, 452, 424, PAPER, 22)
	h.box(535, 17, 442, 108, INK, 18)
	_text(h, _local("Order for your guest", zh), 677, 40, 17, GOLD, 258)
	h.box(812, 26, 152, 28, "315965", 13)
	_text(h, "%d / 2   " % (e.step + 1) + _local("Main course" if e.step == 0 else "Drinks", zh),
		888, 40, 16, PAPER, 139)
	_text(h, REQUEST[index], 756, 75 if hints or zh else 86, 23, PAPER, 412)
	if hints or zh:
		_text(h, _local(REQUEST[index], true), 756, 104, 17, MINT, 414)
	for i in 3:
		var dish: int = e.step * 3 + i
		var y := 136 + i * 66
		var selected: bool = e.rejected == i
		hot[e.DISHES[i]] = Rect2(548, y, 416, 58)
		h.box(548, y + 2, 416, 59, "cad9cb", 15)
		h.box(548, y, 416, 58, "f9dbcf" if selected else "e3f2eb", 15)
		_dish(h, dish, 589., y + 29.)
		_text(h, DISH[dish], 728 if hints else 768, y + 29, 21, BERRY if selected else INK, 215)
		if hints:
			_text(h, _local(DISH[dish], true), 890, y + 29, 17, SEA, 106)
	if retry:
		var clue := _local("Try again", zh) + "   ·   " + _local(CLUE[index], zh)
		_text(h, clue, 756, 351, 18, BERRY, 418)
	elif e.help:
		_text(h, _local(CLUE[index], zh), 756, 351, 18, SEA, 418)
	elif e.step == 1:
		_text(h, _local("Main course", zh) + "   ·   " + DISH[e.food], 756, 351, 17, SEA, 418)
	else:
		h.line(561, 351, 738, 351, "eacda2", 2)
		h.line(774, 351, 951, 351, "eacda2", 2)
		h.dot(756, 351, 6, GOLD)
	_button(h, hot, "cancel", _local("Order later", zh), 548, 372, 160)
	_button(h, hot, "help", _local("Hide hints" if e.help else "Help", zh), 718, 372, 246, GOLD)

# The top ribbon and lower controls leave the dancers' bodies unobstructed.
static func ball(h, hot: Dictionary, zh: bool, e) -> void:
	var move_id: int = e.sequence[e.step]
	var waiting: bool = e.state in ["ready", "miss", "finish"]
	var title: String = {
		"ready": "Follow the beat", "watch": "Watch first", "echo": "Your turn",
		"together": "Together!", "miss": "Time's up" if e.rejected == -1 else "Match the move",
		"finish": "Four steps in time!", "done": "Four steps in time!"
	}[e.state]
	var count: int = e.step + int(e.state in ["together", "finish"])
	h.box(264, 10, 472, 97, DARK, 20)
	_text(h, _local(title, zh), 446, 34, 20, GOLD, 303)
	for i in e.ROUNDS:
		var x: int = 612 + 28 * i
		h.dot(x, 34, 9, GOLD if i < count else "6b8a95")
		if i == count:
			h.dot(x, 34, 5 + 1.5 * sin(7. * e.clock), PAPER)
	var cue: String = CUE[move_id]
	if e.state == "ready":
		cue = _local("Watch your partner, then copy the move.", zh)
	elif e.state == "finish":
		cue = "Bravo!"
	elif zh or e.help:
		cue += "    " + _local(CUE[move_id], true)
	_text(h, cue, 500, 69, 21 if waiting else 24, PAPER, 444)
	if e.state == "echo" or e.state == "watch":
		var reply: bool = e.state == "echo"
		var f: float = 1. - e.elapsed / float(e.limit) if reply else e.elapsed / float(e.DEMO)
		h.box(294, 91, 412, 6, "6b8a95", 3)
		h.box(294, 91, 412 * clampf(f, .0, 1.), 6, GOLD if reply else MINT, 3)
	_button(h, hot, "cancel", _local("Sit out", zh), 18, 14, 106, PAPER)
	if e.state != "finish":
		_button(h, hot, "help", _local("Hide hints" if e.help else "Help", zh), 834, 14, 148, MINT)
	if waiting:
		if e.state == "miss":
			h.box(306, 336, 388, 36, DARK, 16)
			_text(h, _local("One more try, with extra time.", zh), 500, 354, 18, PAPER, 370)
		var action: Array = {
			"ready": ["begin", "Start dancing"], "miss": ["retry", "Try this step again"],
			"finish": ["finish", "Finish"]
		}[e.state]
		_button(h, hot, action[0], _local(action[1], zh), 368, 382, 264, GOLD)
		return
	for i in 3:
		var x := 189 + i * 211
		var active: bool = e.state == "echo"
		var marked: bool = move_id == i and (e.help or e.state == "together")
		if active:
			hot[e.MOVES[i]] = Rect2(x, 366, 200, 64)
		h.box(x, 370, 200, 64, "15273c5f", 17)
		h.box(x, 366, 200, 64, GOLD if marked else PAPER if active else DARK, 17)
		var verb: String = VERB[i]
		if zh or e.help:
			verb += "   " + _local(VERB[i], true)
		_text(h, verb, x + 100, 398, 22, INK if active or marked else MINT, 184)
