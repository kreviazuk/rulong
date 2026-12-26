extends RefCounted

const Data = preload("res://scripts/features/coast_stories.gd")
const Book = preload("res://scripts/features/coast_events.gd")
const Badges = preload("res://scripts/features/coast_badges.gd")
const C = "screen/coast/"
const WHEN = {"any": "Anytime", "morning": "Daytime", "evening": "Evening or night", "rain": "Rain"}

static func draw(g, f):
 var vw = int(g.view.x)
 var vh = int(g.view.y)
 var pw = 855
 var ph = 464
 var px = int((vw - pw) * 0.5)
 var py = int((vh - ph) * 0.5)
 var tints = [Color("e6f2ef"), Color("f6ede2"), Color("e8eff6")]
 var accents = [Color("5a9a94"), Color("c98456"), Color("6384ab")]
 var btns = [g.MINT, g.GOLD, Color("9ab8d4")]
 var done = Book.count(g.s)
 g.ui.draw_rect(Rect2(0, 0, vw, vh), Color(0.08, 0.14, 0.2, 0.36))
 g.card(g.rect(px, py, pw, ph), g.PAPER, 20, 10)
 g.txt("Town Journal", px + 24, py + 34, 24, g.INK, 0, 140)
 g.card(g.rect(px + 136, py + 20, 108, 28), Color("ebe4d4"), 14, 0)
 g.txt("Filed " + str(done) + " / " + str(Data.EVENTS.size()), px + 190, py + 34, 14, g.SLATE, 1, 100)
 g.close_btn(px + pw - 68, py + 12, C + "back")
 g.ui.draw_line(Vector2(px + 24, py + 64), Vector2(px + pw - 24, py + 64), Color("e2dacb"), 1.0)
 var cy = py + 74
 var cw = 257
 var ch = 370
 for i in range(3):
  var p = Data.PEOPLE[i]
  var cx = px + 24 + i * (cw + 18)
  var act = str(f.town.paths[i].activity)
  var sub = str(p.area) + " · " + act if str(p.area) != "" else act
  g.card(g.rect(cx, cy, cw, ch), g.WHITE, 16, 4)
  g.card(g.rect(cx + 8, cy + 8, cw - 16, 76), tints[i], 12, 0)
  Badges.draw(g.ui, i, Vector2(cx + 42, cy + 46), 24)
  g.txt(str(p.name), cx + 76, cy + 34, 20, g.INK, 0, cw - 92)
  g.txt(str(p.role), cx + 76, cy + 58, 13, g.SLATE, 0, cw - 92)
  g.ui.draw_circle(Vector2(cx + 22, cy + 102), 3.0, accents[i])
  g.txt(sub, cx + 32, cy + 102, 13, g.SLATE, 0, cw - 44)
  for j in range(4):
   var k = 4 * i + j
   var ev = Data.EVENTS[k]
   var sy = cy + 120 + j * 48
   var r = g.rect(cx + 12, sy, cw - 24, 42)
   if Book.found(g.s, k):
    g.card(r, tints[i], 10, 0)
    g.hit(r, C + "recall:" + str(k))
    g.txt(str(ev.title), cx + 24, sy + 21, 15, g.INK, 0, cw - 68)
    var tx = cx + cw - 28
    var ty = sy + 21
    g.ui.draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, ty - 5), Vector2(tx + 5, ty), Vector2(tx - 4, ty + 5)]), accents[i])
   else:
    var w = WHEN.get(str(ev["when"]), "Anytime")
    g.card(r, Color("f3efe7"), 10, 0)
    g.txt(str(ev.title), cx + 24, sy + 21, 14, Color("68777e"), 0, cw - 129)
    g.txt(w, cx + cw - 25, sy + 21, 13, g.SLATE, 2, 78)
  g.button(cx + 12, cy + 316, cw - 24, 42, "Find " + str(p.name), C + "visit:" + str(i), btns[i], "", 17)
