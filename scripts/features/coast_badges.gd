extends RefCounted
static func draw(canvas:Control, who:int, center:Vector2, radius:float) -> void:
 if canvas == null or radius <= 0.0:
  return
 canvas.draw_set_transform(center-Vector2.ONE*radius,0.,Vector2.ONE*(radius*.02))
 if who == 0:
  _florist(canvas)
 elif who == 1:
  _courier(canvas)
 elif who == 2:
  _artist(canvas)
 canvas.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
static func _pts(a:Array) -> PackedVector2Array:
 var p = PackedVector2Array()
 for i in range(0, a.size() - 1, 2):
  p.append(Vector2(float(a[i]), float(a[i + 1])))
 return p
static func _poly(c:Control, a:Array, fill:Color, ink:Color, w:float = 2.0) -> void:
 var p = _pts(a)
 if p.size() < 3:
  return
 c.draw_colored_polygon(p, fill)
 if w > 0.0:
  p.append(p[0])
  c.draw_polyline(p, ink, w, true)
static func _stamp(c:Control, bg:Color, ring:Color, ink:Color) -> void:
 var m = Vector2(50.0, 50.0)
 c.draw_circle(m, 46.5, bg, true, -1.0, true)
 c.draw_circle(m, 43.2, Color(1.0, 1.0, 1.0, 0.45), false, 1.6, true)
 for i in range(24):
  var ang:float = TAU * float(i) / 24.0
  c.draw_circle(m + Vector2(cos(ang), sin(ang)) * 40.8, 1.15, ring, true, -1.0, true)
 c.draw_circle(m, 37.2, ring, false, 1.3, true)
 c.draw_circle(m, 46.5, ink, false, 3.0, true)
static func _leaf(c:Control, a:Vector2, b:Vector2, wid:float, fill:Color, ink:Color) -> void:
 var d = b - a
 var n = Vector2(-d.y, d.x).normalized() * wid
 var m1 = a.lerp(b, 0.36)
 var m2 = a.lerp(b, 0.72)
 _poly(c, [a.x, a.y, m1.x + n.x, m1.y + n.y, m2.x + n.x * 0.65, m2.y + n.y * 0.65, b.x, b.y, m2.x - n.x * 0.65, m2.y - n.y * 0.65, m1.x - n.x, m1.y - n.y], fill, ink, 1.8)
 c.draw_line(a.lerp(b, 0.14), a.lerp(b, 0.78), ink, 1.2, true)
static func _bloom(c:Control, p:Vector2, r:float, col:Color, ctr:Color, ink:Color) -> void:
 for pass_i in range(2):
  var pr:float = r * (0.58 if pass_i == 0 else 0.45)
  for i in range(5):
   var ang:float = TAU * float(i) / 5.0 - 0.3
   c.draw_circle(p + Vector2(cos(ang), sin(ang)) * (r * 0.54), pr, ink if pass_i == 0 else col, true, -1.0, true)
 c.draw_circle(p, r * 0.32, ctr, true, -1.0, true)
 c.draw_circle(p, r * 0.32, ink, false, 1.3, true)
static func _florist(c:Control) -> void:
 var ink = Color(0.42, 0.16, 0.15)
 var sage = Color(0.47, 0.68, 0.49)
 var sage_d = Color(0.32, 0.52, 0.36)
 _stamp(c, Color(0.99, 0.89, 0.85), Color(0.87, 0.58, 0.51), ink)
 _leaf(c, Vector2(44.0, 52.0), Vector2(24.0, 34.0), 6.0, sage_d, ink)
 _leaf(c, Vector2(50.0, 46.0), Vector2(46.0, 20.0), 5.8, sage, ink)
 _leaf(c, Vector2(57.0, 48.0), Vector2(74.0, 30.0), 6.0, sage_d, ink)
 _leaf(c, Vector2(60.0, 55.0), Vector2(77.0, 46.0), 5.0, sage, ink)
 _poly(c, [31.0, 49.0, 50.0, 36.0, 70.0, 49.0, 50.0, 78.0], Color(0.93, 0.82, 0.67), ink, 1.9)
 _bloom(c, Vector2(39.0, 41.0), 10.2, Color(0.96, 0.43, 0.31), Color(1.0, 0.84, 0.33), ink)
 _bloom(c, Vector2(59.0, 39.0), 9.8, Color(0.99, 0.58, 0.22), Color(1.0, 0.89, 0.46), ink)
 _bloom(c, Vector2(49.0, 49.0), 11.0, Color(0.98, 0.36, 0.27), Color(1.0, 0.85, 0.30), ink)
 _poly(c, [33.0, 53.0, 49.0, 58.0, 67.0, 53.0, 50.0, 81.0], Color(0.98, 0.92, 0.81), ink, 2.0)
 _poly(c, [49.0, 58.0, 67.0, 53.0, 50.0, 81.0], Color(0.91, 0.79, 0.63), ink, 1.8)
 _poly(c, [41.0, 66.0, 59.0, 66.0, 57.0, 71.0, 43.0, 71.0], Color(0.91, 0.31, 0.26), ink, 1.7)
 c.draw_circle(Vector2(50.0, 68.5), 3.0, Color(0.98, 0.47, 0.34), true, -1.0, true)
 c.draw_circle(Vector2(50.0, 68.5), 3.0, ink, false, 1.5, true)
static func _courier(c:Control) -> void:
 var ink = Color(0.11, 0.34, 0.30)
 var spd = Color(0.36, 0.70, 0.60)
 _stamp(c, Color(0.84, 0.96, 0.90), Color(0.45, 0.76, 0.66), ink)
 _poly(c, [33.0, 67.0, 54.0, 78.0, 77.0, 67.0, 56.0, 58.0], Color(0.68, 0.88, 0.79), ink, 0.0)
 c.draw_line(Vector2(21.0, 42.0), Vector2(31.0, 42.0), Color(1.0, 1.0, 1.0, 0.92), 2.8, true)
 c.draw_line(Vector2(17.0, 51.0), Vector2(29.0, 51.0), spd, 2.6, true)
 c.draw_line(Vector2(22.0, 60.0), Vector2(31.0, 60.0), Color(1.0, 1.0, 1.0, 0.92), 2.4, true)
 _poly(c, [54.0, 29.0, 76.0, 39.0, 54.0, 49.0, 32.0, 39.0], Color(0.99, 0.83, 0.41), ink, 2.1)
 _poly(c, [32.0, 39.0, 54.0, 49.0, 54.0, 74.0, 32.0, 64.0], Color(0.94, 0.70, 0.25), ink, 2.1)
 _poly(c, [54.0, 49.0, 76.0, 39.0, 76.0, 64.0, 54.0, 74.0], Color(0.83, 0.56, 0.18), ink, 2.1)
 _poly(c, [41.0, 35.0, 47.0, 32.2, 69.0, 42.2, 63.0, 45.0], Color(0.99, 0.93, 0.76), ink, 1.5)
 _poly(c, [63.0, 45.0, 69.0, 42.2, 69.0, 53.5, 63.0, 56.3], Color(0.95, 0.86, 0.66), ink, 1.5)
 _poly(c, [36.0, 47.0, 50.0, 53.5, 50.0, 66.5, 36.0, 60.0], Color(0.99, 0.97, 0.91), ink, 1.7)
 c.draw_line(Vector2(39.0, 52.5), Vector2(47.0, 56.2), ink, 1.6, true)
 c.draw_line(Vector2(39.0, 56.8), Vector2(45.0, 59.6), spd, 1.5, true)
static func _artist(c:Control) -> void:
 var ink = Color(0.11, 0.20, 0.39)
 var cream = Color(0.98, 0.96, 0.90)
 _stamp(c, Color(0.84, 0.93, 0.99), Color(0.49, 0.69, 0.87), ink)
 _poly(c, [31.0, 28.0, 69.0, 28.0, 69.0, 74.0, 31.0, 74.0], cream, ink, 1.9)
 _poly(c, [28.0, 25.0, 66.0, 25.0, 66.0, 70.0, 28.0, 70.0], Color(0.16, 0.28, 0.50), ink, 2.1)
 for i in range(4):
  c.draw_line(Vector2(25.0, 33.0 + float(i) * 10.0), Vector2(31.0, 33.0 + float(i) * 10.0), cream, 2.2, true)
 _poly(c, [34.0, 31.0, 61.0, 31.0, 61.0, 61.0, 34.0, 61.0], Color(0.76, 0.90, 0.99), ink, 1.7)
 c.draw_circle(Vector2(54.0, 38.0), 4.4, Color(0.99, 0.77, 0.24), true, -1.0, true)
 _poly(c, [34.0, 52.0, 61.0, 52.0, 61.0, 61.0, 34.0, 61.0], Color(0.24, 0.56, 0.82), ink, 1.5)
 c.draw_polyline(_pts([36.0, 56.5, 41.0, 55.0, 47.0, 56.8, 53.0, 55.0, 59.0, 56.5]), Color(0.86, 0.95, 1.0), 1.5, true)
 _poly(c, [45.0, 36.5, 45.0, 50.5, 54.0, 50.5], Color(1.0, 1.0, 1.0), ink, 1.5)
 _poly(c, [43.0, 41.0, 43.0, 50.5, 38.0, 50.5], Color(0.96, 0.98, 1.0), ink, 1.4)
 _poly(c, [37.5, 50.5, 54.5, 50.5, 51.5, 54.5, 40.5, 54.5], Color(0.92, 0.40, 0.29), ink, 1.5)
 var p0 = Vector2(53.0, 69.0)
 var p1 = Vector2(76.0, 45.0)
 var u = (p1 - p0).normalized()
 var n = Vector2(-u.y, u.x) * 3.1
 var a = p0 + u * 7.5
 var b = p1 - u * 6.0
 var e = p1 - u * 3.0
 _poly(c, [p0.x, p0.y, a.x + n.x, a.y + n.y, a.x - n.x, a.y - n.y], cream, ink, 1.7)
 c.draw_circle(p0 + u * 1.6, 1.5, ink, true, -1.0, true)
 _poly(c, [a.x + n.x, a.y + n.y, b.x + n.x, b.y + n.y, b.x - n.x, b.y - n.y, a.x - n.x, a.y - n.y], Color(0.98, 0.76, 0.20), ink, 1.8)
 _poly(c, [b.x + n.x, b.y + n.y, e.x + n.x, e.y + n.y, e.x - n.x, e.y - n.y, b.x - n.x, b.y - n.y], Color(0.84, 0.88, 0.92), ink, 1.6)
 _poly(c, [e.x + n.x, e.y + n.y, p1.x + n.x, p1.y + n.y, p1.x - n.x, p1.y - n.y, e.x - n.x, e.y - n.y], Color(0.96, 0.55, 0.57), ink, 1.7)
