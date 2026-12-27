extends RefCounted

static func pin(g, p, color):
	g.ui.draw_circle(p + Vector2(1, 3), 8., Color("24334a52"), true, -1, true)
	g.ui.draw_circle(p, 7., color, true, -1, true)
	g.ui.draw_circle(p + Vector2(-2, -2), 2.4, Color("ffdb9a"), true, -1, true)

static func circle(g, p):
	var loop = PackedVector2Array()
	for i in 51:
		var a = .135 * i
		loop.append(p + Vector2(cos(a) * (60. + i * .10), sin(a) * (17. + i * .06)).rotated(-.072))
	g.ui.draw_polyline(loop, Color("c44a33"), 3., true)

# A miniature painted postcard sits at the top of each investigation file.
# The skyline changes with the time of the incident.
static func cover(g, box, i):
	var p = box.get_center().round()
	var daylight = not i
	var ink = Color("273b55")
	var roof = Color("ce664d")
	var sun = Color("ffeab2")
	var sky = Color("a3ded6") if daylight else Color("334769")
	g.card(box, sky, 11, 0)
	g.ui.draw_circle(p + Vector2(90, -28), 23., sun, true, -1, true)
	if i:
		g.ui.draw_circle(p + Vector2(81, -33), 19., sky, true, -1, true)
		for j in 15:
			g.ui.draw_circle(p + Vector2(-131 + (j*47)%197, -52 + (j*73)%41), 1.6, sun, true, -1, true)
	else:
		for j in 3:
			g.ui.draw_circle(p + Vector2(-110 + j * 15, -32 + (5 if j != 1 else 0)), 12., Color("fffbe3"), true, -1, true)
	for side in [-1, 1]:
		var houses = floori((box.size.x - 155.) / 69.)
		for j in houses:
			var h = 32 + ((j * 17 + side + 2) % 27)
			var a = p + Vector2((94 + j * 34) * side - 16, 43 - h)
			g.card(Rect2(a, Vector2(34, h)), Color("57a99e") if daylight else Color("1e3450"), 3, 0)
			for k in 2:
				g.card(Rect2(a + Vector2(7 + 13 * k, 8), Vector2(7, 10)), sun, 2, 0)
	g.card(Rect2(Vector2(box.position.x, p.y + 34), Vector2(box.size.x, box.end.y - p.y - 34)),
		Color("38867d") if daylight else ink, 10, 0)
	g.card(Rect2(p + Vector2(-90, 36), Vector2(180, 10)), Color("11263870"), 5, 0)
	if daylight:
		g.ui.draw_arc(p + Vector2(0, 5), 46, PI, TAU, 33, Color("934e34"), 10, true)
		g.ui.draw_arc(p + Vector2(0, 5), 46, PI, TAU, 33, Color("eda753"), 5, true)
		for j in 3:
			var q = p + Vector2((j-1) * 34, -2 if j != 1 else -11)
			g.ui.draw_circle(q, 22., Color("dc773c"), true, -1, true)
			g.ui.draw_circle(q + Vector2(0, -3), 20., Color("ffcb6c"), true, -1, true)
			for a in [-1, 1]:
				g.ui.draw_line(q + Vector2(a*6-4,-5), q + Vector2(a*6+4,-16), Color("fff1c2"), 4, true)
		g.card(Rect2(p + Vector2(-57, 5), Vector2(114, 34)), Color("9d512e"), 12, 0)
		for j in 3:
			g.card(Rect2(p + Vector2(-55+j*2, 7+j*10), Vector2(110-j*4, 7)), Color("e89b4f"), 4, 0)
		g.card(Rect2(p + Vector2(-62, 1), Vector2(124, 9)), Color("864328"), 4, 0)
		for side in [-1, 1]:
			g.ui.draw_circle(p + Vector2(41 + side * 10, 8), 10, Color("3d8cb1"), true, -1, true)
		g.ui.draw_circle(p + Vector2(41, 8), 6., Color("215575"), true, -1, true)
	else:
		g.card(Rect2(p + Vector2(-68,-29),Vector2(136, 61)), sun, 15, 0)
		g.card(Rect2(p + Vector2(-68,9),Vector2(136, 23)), roof, 9, 0)
		for j in 4:
			g.card(Rect2(p + Vector2(-61+j*32,-21),Vector2(26, 23)), Color("316377"), 5, 0)
		for side in [-1,1]:
			g.ui.draw_circle(p + Vector2(side * 43, 30), 13., Color("152b40"), true, -1, true)
			g.ui.draw_circle(p + Vector2(side * 43, 30), 6., Color("9fcec5"), true, -1, true)
		g.ui.draw_circle(p + Vector2(62, 18), 4., sun, true, -1, true)
	pin(g, Vector2(box.position.x + 18, box.position.y + 17), roof)
