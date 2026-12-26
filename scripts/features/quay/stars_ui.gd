extends RefCounted

# The Desk already removed the toolbar offset. Keep control and art in the same
# local space so either edge can be reached by tapping anywhere in its column.
const Rules = preload("res://scripts/features/quay/stars_rules.gd")
const START = Rect2(397, 278, 206, 52)
const NAVY = "1c2149"
const INK = "202045ed"
const PAPER = "fff9df"
const HONEY = "ffda75"
const ICE = "aaf4fb"
const ROSE = "ffc7e1"
const POP_TIME = 0.56

var target_x = 500.0
var _pressed = false
var _drag = false
var _pops = []

func reset():
 target_x = 500.0
 _pressed = false
 _drag = false
 _pops.clear()

func input(game, kind, p):
 # Cancel also stops a tap that was still travelling when the host paused.
 if kind == "cancel":
  target_x = game.basket_x
  _drag = false
  _pressed = false
  return false
 if not p.is_finite():
  return false
 match kind:
  "down":
   if _drag or _pressed or p.y < 0 or p.y > 450 or p.x < 0 or p.x > 1000:
    return false
   _pressed = game.phase == "ready" and START.has_point(p)
   _drag = not _pressed
  "move":
   if _pressed and not START.grow(6).has_point(p):
    _pressed = false
  "up":
   var start = _pressed and START.has_point(p)
   _pressed = false
   if _drag:
    target_x = clampf(p.x, Rules.MIN_X, Rules.MAX_X)
   _drag = false
   return start
 if _drag and kind in ["down", "move"]:
  target_x = clampf(p.x, Rules.MIN_X, Rules.MAX_X)
 return false

func feedback(item, points, combo, age):
 # Fast-forward effects too. A stalled frame can contain a star and its moon.
 if age < POP_TIME:
  _pops.append({"x": item.x, "age": age, "points": points, "streak": combo})

func tick(dt):
 for i in range(_pops.size() - 1, -1, -1):
  _pops[i].age += dt
  if _pops[i].age >= POP_TIME:
   _pops.remove_at(i)

func draw(h, game):
 match game.phase:
  "ready":
   _tutorial(h, game)
  "countdown":
   _count(h, game)
  "play":
   _status(h, game)
   for pop in _pops:
    _burst(h, pop)
 if game.phase != "done":
  _guide(h, game)

func _spark(h, x, y, radius, color):
 var points = []
 for i in 8:
  var scale = 1.0 if i % 2 == 0 else 0.35
  points.append(Vector2(x,y) + Vector2.from_angle(i * PI / 4) * radius * scale)
 h.poly(points, color)

func _tutorial(h, game):
 # The three specimens between the title and labels are the actual toy meshes.
 var twinkle = sin(game.clock * 3.0)
 for side in [-1, 1]:
  _spark(h, 500 + 151 * side, 56, 12 + twinkle * 2, HONEY)
  _spark(h, 500 + 170 * side, 44, 5 - twinkle, PAPER)
  h.line(500 + 118 * side, 86, 500 + 40 * side, 86, "ffe598c4", 1.5)
 h.text("Star Catch", 500, 58, 49, NAVY, 274)
 h.text("Star Catch", 500, 54, 49, PAPER, 274)
 h.text("30 sec", 500, 86, 16, HONEY, 74)
 var labels = ["Star  +10", "Gold  +30", "Dodge moons"]
 for i in 3:
  var x = 340 + 160 * i
  h.box(x - 70, 209, 140, 33, INK, 16)
  h.text(labels[i], x, 225, 18, [ICE,HONEY,ROSE][i], 130)
 _caption(h, "Tap or drag to move the basket", 500, 259, 18, PAPER)
 var y = START.position.y + (3 if _pressed else 0)
 h.box(START.position.x, START.position.y + 5, START.size.x, START.size.y, "9e5034", 25)
 h.box(START.position.x, y, START.size.x, START.size.y, "ffbf52" if _pressed else HONEY, 25)
 h.box(415, y + 3, 170, 3, "fff5bb", 1)
 h.poly([Vector2(444,y+17),Vector2(444,y+35),Vector2(458,y+26)], NAVY)
 h.text("Start", 516, y + 25, 25, NAVY)

func _caption(h, label, x, y, size, color):
 h.text(label, x, y + 2, size, NAVY)
 h.text(label, x, y, size, color)

func _count(h, game):
 var left = game.countdown
 var center = Vector2(500, 161)
 h.dot(500, 161, 61, INK)
 var end = TAU * (left - ceilf(left) + 1.0)
 h.ui.draw_arc(center, 58, -PI / 2, -PI / 2 + end, 72, Color(HONEY), 5, true)
 h.text(ceili(left), 500, 157, 71, PAPER)
 h.box(291, 241, 418, 65, INK, 20)
 h.text("Catch stars in a row!", 500, 258, 22, HONEY)
 h.text("A miss or a moon breaks your streak.", 500, 285, 18, PAPER)

func _guide(h, game):
 var x = game.basket_x
 if game.phase != "play" and not _drag:
  for side in [-1, 1]:
   var a = x + (99 + 6 * sin(game.clock * 4.0)) * side
   if a < 14 or a > 986:
    continue
   for d in [-1, 1]:
    h.line(a, 390, a - 10 * side, 390 + 10 * d, PAPER, 4)
 # A small floor marker makes the distance still to travel visible after a tap.
 if _drag or absf(target_x - x) > 3:
  h.oval(target_x, 432, 26, 4, "26183e88")
  h.box(target_x - 21, 429, 42, 5, HONEY, 2)

func _status(h, game):
 var seconds = ceili(Rules.DURATION - game.elapsed)
 var rush = Rules.RUSH_AT - game.elapsed
 var accent = HONEY if rush > 0 else ROSE
 h.box(18, 9, 160, 40, INK, 20)
 _spark(h, 41, 29, 12, HONEY)
 h.text("Score", 83, 28, 18, PAPER)
 h.text(game.score, 142, 27, 23, HONEY, 58)
 h.box(822, 9, 160, 40, INK, 20)
 h.text("Streak", 873, 24, 18, PAPER)
 h.text(game.combo, 941, 27, 23, ICE, 55)
 # A five-light marquee fills as the streak grows. Keep it out of the lanes.
 var lit = (game.combo - 1) % 5 + 1 if game.combo > 0 else 0
 for i in 5:
  h.dot(845 + i * 14, 39, 3, HONEY if i < lit else "575778")
 if lit == 5:
  _spark(h, 965, 26, 6 + sin(game.clock * 7.0), HONEY)
 h.box(413, 9, 174, 40, INK, 20)
 h.text("%d s" % seconds, 500, 22, 20, PAPER)
 h.box(432, 37, 136, 5, "524e78", 2)
 h.box(432, 37, 136 * (1.0 - game.elapsed / Rules.DURATION), 5, accent, 2)
 if rush <= 3.0:
  var warning = "Faster in %d" % ceili(rush) if rush > 0 else "Star rush!"
  h.box(596, 12, 146, 34, accent, 17)
  h.text(warning, 669, 28, 18, NAVY, 135)

func _burst(h, pop):
 var t = pop.age / POP_TIME
 # At expiry a tiny spark would collapse into a degenerate polygon.
 if t >= 0.97:
  return
 var gold = pop.points == 30
 var moon = pop.points == 0
 var c = Color(ROSE if moon else (HONEY if gold else ICE))
 c.a = 1.0 - smoothstep(0.60, 1.0, t)
 var x = pop.x
 var y = Rules.RIM_Y - 31 - 38 * sqrt(t)
 var n = 10 if gold or (pop.streak > 0 and pop.streak % 5 == 0) else 6
 for i in n:
  var p = Vector2(x, Rules.RIM_Y) + Vector2.from_angle(PI * (1.0 + i / float(n-1))) * (14 + 42 * sqrt(t))
  if moon:
   h.dot(p.x, p.y, 3 * (1.0 - t), c)
  else:
   _spark(h, p.x, p.y, 5 * (1.0 - t), c)
 # Float off the lane so the next moon stays readable behind the number.
 if not moon:
  x += (1 if x < 500 else -1) * 49.0 * smoothstep(0.0, 0.6, t)
 var label = "Moon!" if moon else "+%d" % pop.points
 var size = 18 if moon else (29 if gold else 24)
 h.text(label, x, y + 2, size, Color(Color(NAVY), c.a), 120)
 h.text(label, x, y, size, c, 120)
