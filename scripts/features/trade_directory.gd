extends RefCounted

const Catalog = preload("res://scripts/features/trade_catalog.gd")
const Art = preload("res://scripts/features/trade_art.gd")
const Coach = preload("res://scripts/features/trade_coach.gd")
const C = "screen/learning/"

static func draw(g, f):
 var ui = g.ui
 var pw = 904.0
 var ph = 462.0
 var px = floor((g.view.x - pw) * 0.5)
 var py = floor((g.view.y - ph) * 0.5)
 ui.draw_rect(g.rect(0, 0, g.view.x, g.view.y), Color(0.05, 0.10, 0.16, 0.48))
 g.card(g.rect(px, py, pw, ph), g.PAPER, 22, 5)
 g.card(g.rect(px + 24, py + 8, pw - 48, 4), g.TEAL, 2, 0)
 g.txt(f.trade.directory_title(g), px + 24, py + 34, 24, g.NAVY, 0, 320)
 g.txt("Order in person. Pay only after confirming.", px + 24, py + 58, 13, g.SLATE, 0, 520)
 var wx = px + pw - 208
 var wy = py + 22
 g.card(g.rect(wx, wy, 132, 36), Color("F4EBD7"), 18, 0)
 ui.draw_circle(Vector2(wx + 19, wy + 18), 8.5, g.GOLD)
 ui.draw_circle(Vector2(wx + 19, wy + 18), 4.5, Color("FFF4CC"))
 g.txt("$" + str(int(g.s.cash)), wx + 34, wy + 18, 17, g.NAVY, 0, 90)
 g.close_btn(px + pw - 64, py + 18, C + "exit_trade")
 ui.draw_line(Vector2(px + 24, py + 76), Vector2(px + pw - 24, py + 76), Color("DFD6C4"), 1.0)
 var cw = 276.0
 var ch = 128.0
 for i in range(Catalog.SHOPS.size()):
  var npc = Catalog.SHOPS[i]
  var m = Catalog.MENU[npc]
  var x = px + 24 + (i % 3) * (cw + 14)
  var y = py + 88 + int(i / 3.0) * (ch + 12)
  g.card(g.rect(x, y, cw, ch), g.WHITE, 16, 0)
  g.hit(g.rect(x, y, cw, ch), C + "shop:" + str(npc))
  var sc = Vector2(x + 46, y + 64)
  ui.draw_circle(sc, 38.0, Color("F6F1E6"))
  Art.draw(ui, npc, sc, 34.0)
  var tx = x + 92
  g.txt(str(m[1]), tx, y + 42, 19, g.NAVY, 0, 172)
  g.txt(str(m[2]), tx, y + 74, 15, g.SLATE, 0, 148)
  if g.s.bike and npc == 7:
   g.card(g.rect(tx, y + 96, 68, 22), Color("E4F2EE"), 11, 0)
   g.txt("Bike owned", tx + 34, y + 107, 11, g.TEAL, 1, 68)
  var ax = x + cw - 24
  var ay = y + ch - 24
  ui.draw_circle(Vector2(ax, ay), 13.0, Color("E7F2F0"))
  ui.draw_polyline(PackedVector2Array([Vector2(ax - 3, ay - 5), Vector2(ax + 3, ay), Vector2(ax - 3, ay + 5)]), g.TEAL, 2.0, true)
 var bx = px + 24
 var by = py + 368
 var bw = pw - 48
 g.card(g.rect(bx, by, bw, 76), Color("E6F2EE"), 16, 0)
 var rc = Vector2(bx + 44, by + 38)
 ui.draw_circle(rc, 34.0, g.WHITE)
 Art.draw(ui, 15, rc, 32.0)
 var st = Coach.stats(g.s)
 var due = int(st["due"])
 var nw = int(st["new"])
 var lrn = int(st["learned"])
 var tot = int(st["total"])
 g.txt(f.trade.practice_title(g), bx + 92, by + 26, 18, g.NAVY, 0, 150)
 if due > 0:
  g.card(g.rect(bx + 220, by + 15, 80, 22), g.GOLD, 11, 0)
  g.txt("Review " + str(due), bx + 260, by + 26, 12, g.NAVY, 1, 80)
 var sub = "Learned %d / %d    ·    %s" % [lrn, tot, "%d new phrases left" % nw if nw else "Review anytime"]
 g.txt(sub, bx + 92, by + 52, 15, g.SLATE, 0, 520)
 g.button(bx + bw - 160, by + 17, 142, 42, "Family challenge" if g.sim.with_ruby() else "Practice orders", C + "drill", g.TEAL, "", 17)
