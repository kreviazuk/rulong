extends RefCounted

# Hand-printed motifs for the doorbell and the morning letter. All drawing
# stays on the existing canvas; a reply needs neither camera nor textures.
static func seal(ui, p, event, t):
	var ink = Color("20454c")
	var paper = Color("fff9ed")
	var sun = Color("ffcd62")
	var accent = Color("cf603c")
	var mark = event.story if event.phase == "offer" else "letter"
	ui.draw_circle(p, 22, sun, true, -1, true)
	if mark == "visit":
		var a = sin(t * 14.) * clampf(1. - t * .45, 0., 1.) * .28
		ui.draw_set_transform(p, a)
		ui.draw_circle(Vector2(0, -10), 3.5, ink, true, -1, true)
		ui.draw_circle(Vector2(0, 9), 4, accent, true, -1, true)
		ui.draw_circle(Vector2(0, -2), 9., ink, true, -1, true)
		ui.draw_colored_polygon(PackedVector2Array([Vector2(-9,-3),Vector2(-12,7),Vector2(12,7),Vector2(9,-3)]), ink)
		ui.draw_arc(Vector2(0,-2), 6., 3.16, 4.44, 10, paper, 2., true)
		ui.draw_set_transform(Vector2.ZERO)
	elif mark == "help":
		ui.draw_arc(p + Vector2(10,-10), 17., 1.72, 3., 24, ink, 5., true)
		ui.draw_line(p + Vector2(-8,-10), p + Vector2(-5,-5), ink, 7., true)
		ui.draw_line(p + Vector2(5,5), p + Vector2(10,8), ink, 7., true)
		for r in [5.,10.]:
			ui.draw_arc(p, r, -1.46, -.08, 10, accent, 2., true)
	else:
		ui.draw_rect(Rect2(p - Vector2(13,9), Vector2(26,18)), paper)
		ui.draw_polyline(PackedVector2Array([p - Vector2(13,8), p + Vector2(0,1), p + Vector2(13,-8)]), ink, 1.6, true)
		ui.draw_circle(p + Vector2(0,2), 4., accent, true, -1, true)

static func _gradient(ui, y1, y2, w, a, b):
	var shape = PackedVector2Array([Vector2(0,y1),Vector2(w,y1),Vector2(w,y2),Vector2(0,y2)])
	ui.draw_polygon(shape, PackedColorArray([a,a,b,b]))

static func _boat(ui, at, scale, silhouette = false):
	var white = Color("4b8181") if silhouette else Color("fff4cf")
	var hull = Color("397271") if silhouette else Color("214e5b")
	var mast = Color("438082") if silhouette else Color("4b5e5e")
	var sail = Color("366868") if silhouette else Color("f19268")
	ui.draw_set_transform(at, 0., Vector2.ONE * scale)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-39,-9),Vector2(38,-9),Vector2(25,0),Vector2(-30,0)]), hull)
	ui.draw_line(Vector2(0,-9), Vector2(0,-62), mast, 2., true)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-3,-61),Vector2(-3,-14),Vector2(-31,-14)]), white)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(3,-47),Vector2(3,-14),Vector2(26,-14)]), sail)
	ui.draw_line(Vector2(-58,2), Vector2(44,2), white, 2., true)
	ui.draw_set_transform(Vector2.ZERO)

static func morning(g):
	var ui = g.ui
	var w = g.view.x
	var h = g.view.y
	var y = h * .57
	_gradient(ui, 0, y, w, Color("83bfcc"), Color("ffe5bc"))
	_gradient(ui, y, h, w, Color("7bccc7"), Color("236073"))
	ui.draw_circle(Vector2(.1 * w, y - 103), 46., Color("ffe1aa"), true, -1, true)
	ui.draw_circle(Vector2(.1 * w, y - 103), 37., Color("fff9dc"), true, -1, true)
	for i in 2:
		var edge = PackedVector2Array([Vector2(0,y)])
		for j in 65:
			var high = 40. + 16. * sin(j * .36 + i * 3.) + 12. * cos(j * .7)
			edge.append(Vector2(w * j / 64., y - high * (1.5 - i)))
		edge.append(Vector2(w,y))
		ui.draw_colored_polygon(edge, Color("93b9b7") if i == 0 else Color("5b9999"))
	for i in 13:
		var left = w * .1 + 12 * cos(3. * i)
		var d = 45. - 2.9 * i
		var z = y + 4 + i * 7.
		ui.draw_line(Vector2(left - d,z), Vector2(left + d,z), Color("ffe6b599"), 2., true)
	_boat(ui, Vector2(w * .91, y + 65.), 1.2)
	_boat(ui, Vector2(w * .8, y + 22.), .55)
	for i in 3:
		var p = Vector2(.86 * w + i * 35, y - 126 - sin(2.3 * i) * 20.)
		ui.draw_polyline(PackedVector2Array([p - Vector2(9,5), p, p + Vector2(9,-5)]), Color("355c60"), 2., true)

# On taller tablets keep both motifs within the margins of the right column.
static func margin_scene(g, left):
	var ui = g.ui
	var width = g.view.x - left
	var gap = (g.view.y - 472.) * .5
	var scale = minf(1., gap / 128.)
	for i in 3:
		var p = Vector2(left + width * [.34, .47, .63][i], gap * [.58, .37, .50][i])
		var radius = scale * [13., 20., 15.][i]
		var wing = PackedVector2Array()
		for j in 17:
			var t = j / 8. - 1.
			wing.append(p + Vector2(t, .56 * pow(1. - absf(t), 2.) - .18 * t) * radius)
		ui.draw_polyline(wing, Color("538586"), 2.6, true)
	var horizon = g.view.y - gap * .36
	_boat(ui, Vector2(left + width * .5, horizon), scale * .83, true)
	for i in 2:
		var wave = PackedVector2Array([Vector2(left, g.view.y)])
		for j in 65:
			var t = j / 64.
			var swell = sin(TAU * (t * 1.8 + .32 * i)) + .5 * cos(TAU * t * 3.)
			wave.append(Vector2(left + width * t, horizon + scale * (i * 18. + 6. * swell + 5.)))
		wave.append(g.view)
		ui.draw_colored_polygon(wave, Color("24595e") if i == 0 else Color("2b686a"))
