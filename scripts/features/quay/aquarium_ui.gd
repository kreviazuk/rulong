extends RefCounted

const Rules = preload("res://scripts/features/quay/aquarium_rules.gd")
const FRAME = Rules.FRAME
const FIELD = Rect2(0, 0, 1000, 450)
const START = Rect2(754, 367, 210, 58)
const TANK = Rect2(18, 378, 222, 56)
const MINUS = Rect2(777, 378, 60, 56)
const PLUS = Rect2(922, 378, 60, 56)
const SNAP = Rect2(830, 212, 120, 120)
const NEXT = Rect2(681, 337, 260, 58)
const ZONES = ["Coral Cove", "Moon Lagoon"]
# Keep the name as the discovery. Read color, shape and markings first.
const CARDS = [
	["Clownfish", "Orange oval body", "Three white bands", "ff742c"],
	["Blue tang", "Slim blue body", "Dark stripe, yellow tail", "348aff"],
	["Angelfish", "Tall golden body", "Black stripes, long fins", "ffc733"],
	["Sea turtle", "Mint green flippers", "Honeycomb shell", "42bc88"],
	["Pufferfish", "Round pink body", "Raised white spots", "f376a4"],
	["Jellyfish", "Purple bell", "White dots, long tentacles", "b883ed"]
]
const CREAM = "fff7df"
const INK = "103649"
const DEEP = "082b40ea"
const SUN = "ffcf57"
const MINT = "96ffce"

var _held := ""
var _start := Vector2.ZERO
var _origin := Vector2.ZERO
var _feedback := ""
var _life := 0.
var _success := false

func reset():
	_held = ""
	_life = 0.
	_feedback = ""

func tick(dt):
	_life = maxf(0., _life - dt)

func flash(ok: bool, message: String):
	_success = ok
	_feedback = message
	_life = 1.8

func _hit(game, p: Vector2) -> String:
	if not FIELD.has_point(p):
		return ""
	match game.phase:
		"ready":
			return "start" if START.has_point(p) else ""
		"photo", "best":
			if NEXT.has_point(p):
				return "next" if game.phase == "photo" else "finish"
		"play":
			if SNAP.get_center().distance_to(p) <= SNAP.size.x * .5: return "snap"
			if TANK.has_point(p): return "tank"
			if MINUS.has_point(p): return "minus"
			if PLUS.has_point(p): return "plus"
			return "drag"
	return ""

func input(game, kind, p: Vector2) -> String:
	if kind == "cancel":
		_held = ""
		return ""
	if kind == "down":
		_held = _hit(game, p)
		_start = p
		_origin = Vector2(game.pan, game.tilt)
		return ""
	if _held.is_empty():
		return ""
	if _held == "drag":
		if kind == "up":
			_held = ""
		# The view follows the finger on the midplane of the tank.
		var units: float = 2. * game.camera.position.z * tan(deg_to_rad(game.camera.fov * .5)) / FIELD.size.y
		var shift := (p - _start) * units
		game.pan = clampf(_origin.x - shift.x, -4.6, 4.6)
		game.tilt = clampf(_origin.y + shift.y, -1.25, 1.25)
		_life = 0.
		return "lens"
	# A button only commits on release. Sliding out disarms it even if the
	# same finger crosses the button again on its way back.
	if _hit(game, p) != _held or p.distance_to(_start) > 26.:
		_held = ""
	if kind != "up":
		return ""
	var action := _held
	_held = ""
	if action == "plus" or action == "minus":
		game.zoom = clampf(game.zoom + (.25 if action == "plus" else -.25), 1., 2.)
		_life = 0.
		return "lens"
	return action

func draw(h, game):
	if game.phase == "photo" or game.phase == "best":
		_print(h, game)
	else:
		_zone(h, game.tank)
		_clue(h, game)
		if game.phase == "ready":
			_tutorial(h)
		else:
			_viewfinder(h, game)
	if _life > 1.64:
		var color := Color("ffffea" if _success else "ff9474")
		color.a = (_life - 1.64) * (3. if _success else 1.45)
		h.ui.draw_rect(FIELD, color)

func _zone(h, tank):
	h.box(396, 16, 208, 40, DEEP, 20)
	if tank == 0:
		for i in 8:
			var v := Vector2.from_angle(TAU * i / 8.)
			h.line(423 + v.x * 9, 36 + v.y * 9, 423 + v.x * 12, 36 + v.y * 12, SUN, 2)
		h.dot(423, 36, 6, SUN)
	else:
		h.dot(423, 36, 10, CREAM)
		h.dot(427, 32, 8, INK)
		h.dot(432, 39, 2, SUN)
	h.text(ZONES[tank], 517, 36, 19, CREAM, 149)

func _clue(h, game):
	var card: Array = CARDS[game.target]
	h.box(18, 18, 247, 92, "09213044", 17)
	h.box(18, 14, 247, 92, CREAM, 17)
	h.box(32, 26, 95, 21, "176466", 10)
	h.text("FIND   %d / 3" % (game.index + 1), 79, 36, 13, "ffffff", 87)
	for i in 3:
		h.box(141 + i * 22, 34, 17, 5, "1c947f" if i < game.index else ("ffac32" if i == game.index else "d9dbcd"), 2)
	h.text(card[1], 139, 61, 19, INK, 219)
	h.text(card[2], 139, 85, 17, "285865", 218)
	# A circular pattern sample also makes similar colors distinguishable.
	h.dot(233, 35, 16, "eadfc1")
	h.dot(233, 35, 14, card[3])
	match game.target:
		0, 2:
			for i in [-1, 0, 1]:
				h.box(231 + 8*i, 23 + 3*abs(i), 4, 24 - 6*abs(i), CREAM if game.target == 0 else INK, 2)
		1:
			h.line(222, 34, 235, 34, INK, 4)
			h.poly([Vector2(234, 35), Vector2(244, 28), Vector2(244, 42)], SUN)
		3:
			for i in 6:
				var a := Vector2.from_angle(i * PI / 3.) * 9.
				var b := Vector2.from_angle((i + 1) * PI / 3.) * 9.
				h.line(233+a.x, 35+a.y, 233+b.x, 35+b.y, "d2fa98", 2)
		_:
			for v in [Vector2(-6,-4), Vector2(6,-4), Vector2(0,6)]:
				h.dot(233+v.x, 35+v.y, 3, CREAM)

func _tutorial(h):
	h.box(18, 355, 964, 82, DEEP, 22)
	_camera_icon(h, 64, 398, SUN, INK)
	h.text("Three clues, two tanks", 246, 384, 23, CREAM, 292)
	h.text("Drag to follow. Fit the whole animal in the frame and tap Snap.", 405, 413, 18, "b9e7e5", 616)
	_button(h, START, "Start photo hunt", "start")

func _button(h, rect, label, key):
	var p: Vector2 = rect.position
	var d: Vector2 = rect.size
	var pressed: bool = _held == key
	h.box(p.x, p.y+4, d.x, d.y, "1028376d", 18)
	h.box(p.x, p.y+(3 if pressed else 0), d.x, d.y, "fab44a" if pressed else SUN, 18)
	h.text(label, p.x+d.x*.5, p.y+d.y*.5+(3 if pressed else 0), 21, INK, d.x-30)

func _corners(h, col):
	for x in [-1, 1]:
		for y in [-1, 1]:
			var v := FRAME.get_center() + FRAME.size * .5 * Vector2(x,y)
			for i in [6, 3]:
				var ink = "0b364c85" if i == 6 else col
				h.line(v.x, v.y, v.x-x*30, v.y, ink, i)
				h.line(v.x, v.y, v.x, v.y-y*30, ink, i)
				h.dot(v.x, v.y, i*.5, ink)
			# Small thirds marks stay out of the photograph.
			var f := FRAME.get_center() + FRAME.size * Vector2(x/6., y/6.)
			h.line(v.x, f.y, v.x-x*9, f.y, "ffffffad", 2)
			h.line(f.x, v.y, f.x, v.y-y*9, "ffffffad", 2)

func _guidance(result: Dictionary, zoom: float) -> String:
	if result.ok:
		return "In focus    +%d" % result.points
	if result.reason == "cropped" and zoom > 1.:
		return "Zoom out or center the animal."
	if result.reason != "outside":
		return result.message
	# Point back into the tank when the subject disappears under the
	# controls or out of view. Leave the actual identification to the player.
	var p: Vector2 = result.box.get_center()
	if p.x < 130. or (p.x < 266. and p.y < 110.): return "Drag right to look left."
	if p.x > 850.: return "Drag left to look right."
	if p.y < 65.: return "Drag down to look up."
	if p.y > 380.: return "Drag up to look down."
	return "Drag to follow the animal."

func _viewfinder(h, game):
	var result: Dictionary = game.rules.evaluate(game.camera, game.target)
	var col := MINT if result.ok else CREAM
	_corners(h, col)
	h.box(850, 16, 131, 40, DEEP, 20)
	h.text("%d pts" % game.score, 915, 36, 20, SUN, 110)
	var hint := _guidance(result, game.zoom)
	if _life > 0. and not result.ok:
		hint = _feedback
		col = "ffbc91"
	h.box(306, 384, 388, 46, DEEP, 23)
	h.text(hint, 500, 407, 19, col, 364)
	var cx := SNAP.get_center().x
	var cy := SNAP.get_center().y
	h.dot(cx, cy+3, 57, "0b304f88")
	h.dot(cx, cy, 56, MINT if result.ok else CREAM)
	h.dot(cx, cy, 51, INK)
	h.dot(cx, cy, 42 if _held == "snap" else 46, SUN)
	_camera_icon(h, cx, cy-8, INK, SUN)
	h.text("Snap", cx, cy+20, 17, INK, 78)
	_controls(h, game)

func _camera_icon(h, x, y, fg, bg):
	h.box(x-19, y-12, 38, 25, fg, 6)
	h.box(x-9, y-16, 18, 8, fg, 3)
	h.dot(x, y, 9, bg)
	h.dot(x, y, 6, fg)
	h.dot(x+2, y-2, 2, bg)
	h.dot(x+13, y-7, 2, bg)

func _controls(h, game):
	h.box(18, 381, 222, 56, "0b304f80", 18)
	h.box(18, 378, 222, 56, "ffdd8c" if _held == "tank" else CREAM, 18)
	for signum in [-1, 1]:
		var end: int = 48 + signum*11
		var y: int = 406 - signum*5
		h.line(48-signum*11, y, end, y, INK, 2.5)
		h.line(end, y, end-signum*6, y-signum*6, INK, 2.5)
	h.text("To " + ZONES[1 - game.tank], 148, 406, 18, INK, 163)
	h.box(777, 378, 205, 56, DEEP, 19)
	var value := "%.2f" % game.zoom
	h.text((value.trim_suffix("0") if value.ends_with("0") else value) + "x", 879, 406, 18, CREAM, 75)
	for rect in [MINUS, PLUS]:
		var plus: bool = rect == PLUS
		var enabled: bool = game.zoom < 2. if plus else game.zoom > 1.
		var c: Vector2 = rect.get_center()
		h.box(rect.position.x, rect.position.y, 60, 56, SUN if _held == ("plus" if plus else "minus") else CREAM, 18)
		var ink := INK if enabled else "9eaea9"
		h.line(c.x-10, c.y, c.x+10, c.y, ink, 3)
		if plus:
			h.line(c.x, c.y-10, c.x, c.y+10, ink, 3)

# The souvenir print shows the same crop the rules evaluated. The 3D world
# behind it is frozen at shutter time, so no camera roll or disk is involved.
func _print(h, game):
	var review: bool = game.phase == "best"
	var shot: Dictionary = game.best if review else game.last
	h.box(0, 0, 1000, 450, "062a41d1")
	h.box(54, 32, 556, 397, "031e348c", 12)
	h.box(50, 25, 556, 397, CREAM, 12)
	var src := Rect2(FRAME.position * Vector2(game.view.size) / FIELD.size,
		FRAME.size * Vector2(game.view.size) / FIELD.size)
	h.ui.draw_texture_rect_region(game.view.get_texture(), Rect2(64, 39, 528, 344), src)
	h.text(CARDS[shot.id][0] + "   /   " + ZONES[shot.tank], 328, 402, 19, INK, 494)
	for x in [120, 536]:
		h.poly([Vector2(x-41, 21), Vector2(x+40, 12), Vector2(x+43, 32), Vector2(x-38, 42)], "ffdc8cdb")
	h.box(648, 52, 326, 362, DEEP, 25)
	if review:
		h.text("Best shot", 811, 96, 28, SUN, 200)
		for side in [-1, 1]:
			var x := 811. + 93. * float(side)
			h.poly([Vector2(x, 81), Vector2(x+3, 93), Vector2(x+12, 96), Vector2(x+3, 99),
				Vector2(x, 111), Vector2(x-3, 99), Vector2(x-12, 96), Vector2(x-3, 93)], SUN)
			h.dot(x + side*15, 86, 2.5, CREAM)
			h.dot(x + side*19, 103, 1.5, MINT)
	else:
		h.text("Photo %d of 3" % (game.index+1), 811, 96, 28, CREAM, 295)
	h.text("%d pts" % shot.points, 811, 166, 50, SUN, 269)
	h.text(shot.tip, 811, 214, 20, MINT, 286)
	h.line(686, 248, 936, 248, "81cccc65", 2)
	h.text("Total    %d / 300" % game.score, 811, 289, 22, CREAM, 285)
	var label := "Finish" if review else ("Best shot" if game.index == 2 else "Next card")
	_button(h, NEXT, label, "finish" if review else "next")
