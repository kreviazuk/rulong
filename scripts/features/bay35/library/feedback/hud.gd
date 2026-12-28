extends RefCounted

# Draw and hit-test in the same logical canvas coordinates. A sleeve around
# the hand / reader card blocks picks through the paper, but leaves the
# middle of each close-up entirely free for selecting the actual 3D spines.
const FONT = preload("res://assets/maple.ttf")
const WORDS = preload("words.tres")
const INK = Color("182e36")
const PINE = Color("245958")
const GLASS = Color("122933ec")
const PAPER = Color("fff3d9")
const LIGHT = Color("fffaf0")
const SAND = Color("f2dfbb")
const HONEY = Color("ffce75")
const BRICK = Color("963e2c")
const MINT = Color("a5ead0")
const EVENTS = {
 "parked":"Cart parked.", "pushing":"Pushing the cart.", "far":"Move closer first.",
 "muted":"Muted. Subtitles stay on.", "no_voice":"Audio unavailable. Read the subtitles.",
 "stop":"Stopped.", "returned":"Put back.", "placed":"Back on the shelf.",
 "scanned":"No hold. Check the shelf number.", "reserved":"On hold. Leave this at the desk.",
 "desk":"Set aside at the desk.", "served":"Pickup complete.", "complete":"Every book accounted for",
 "busy":"Return the book in hand first.", "empty":"Pick up a book first.", "invalid":"Try a different spot.",
 "occupied":"That spot is taken.", "wrong_slot":"Wrong spot. Check the number and author.",
 "on_hold":"On hold. Leave this at the desk.", "not_held":"No hold. Shelve this book instead.",
 "served_already":"This reader already picked up their book.", "wrong_book":"Check the title, volume and copy.",
 "ask_first":"Ask for a pickup number.", "desk_first":"Put the book on the desk first.",
 "wrong_ticket":"Wrong number. Try again."
}

var _ui: Control
var _zh: bool
var _w: float
var _h: float
var _hot: Dictionary
var _blocks: Array
var _styles := {}

static func entry_label(zh: bool) -> String:
 return WORDS.line("Library night shift", zh)

func _t(key: String) -> String:
 return WORDS.line(key, _zh)

func _box(r: Rect2, fill: Color, radius := 12, border := Color("ffffff32")):
 var key := [fill, radius, border]
 if not _styles.has(key):
  var style := StyleBoxFlat.new()
  style.bg_color = fill
  style.set_corner_radius_all(radius)
  style.set_border_width_all(1)
  style.border_color = border
  style.shadow_color = Color("08141542")
  style.shadow_size = 4
  style.shadow_offset = Vector2(0, 2)
  _styles[key] = style
 _ui.draw_style_box(_styles[key], r)

func _label(s: String, p: Vector2, width: float, size := 16, tint := INK):
 var length := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
 if length > width:
  size = maxi(10, floori(size * width / length))
  length = FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
 p += Vector2(-length * .5, (FONT.get_ascent(size) - FONT.get_descent(size)) * .5)
 _ui.draw_string(FONT, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)

func _button(id: String, r: Rect2, label: String, fill := GLASS, size := 16):
 _hot[id] = r
 _box(r, fill)
 var color := LIGHT if fill in [PINE, GLASS, BRICK, INK] else INK
 _label(_t(label), r.get_center(), r.size.x - 14., size, color)

func _rule(p: Vector2, width: float):
 _ui.draw_line(p, p + Vector2(width, 0), Color("d6bd92"), 1.4)

func _paper(r: Rect2):
 _box(r, PAPER, 18, LIGHT)
 _blocks.append(r)

func draw(ui: Control, a) -> Dictionary:
 _ui = ui
 _w = a.field.size.x
 _h = a.field.size.y
 _zh = a.zh
 _hot = {}
 _blocks = []
 if a.confirm or a.verify:
  _ui.draw_rect(a.field, Color("0a1928aa"))
  _blocks.append(a.field)
  if a.confirm: _exit()
  else: _keypad(a)
 else:
  _toolbar(a)
  match a.phase:
   "intro": _intro()
   "work": _work(a)
   "end": _report(a)
 for i in _blocks.size():
  _hot["block:" + str(i)] = _blocks[i]
 _ui = null
 return _hot

func _toolbar(a):
 if a.phase != "end":
  _button("exit", Rect2(14, 10, 46, 44), "←", GLASS, 23)
 _button("lang", Rect2(_w - 74, 10, 60, 44), "EN" if _zh else WORDS.line("Chinese", true))
 if a.phase == "end": return
 _button("mute", Rect2(_w - 126, 10, 46, 44), "")
 var p := Vector2(_w - 103, 32)
 _ui.draw_rect(Rect2(p.x - 11, p.y - 4, 6, 8), PAPER)
 _ui.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -4), p + Vector2(0, -10),
  p + Vector2(0, 10), p + Vector2(-7, 4)]), PAPER)
 if a.muted:
  for sign_x in [-1., 1.]:
   _ui.draw_line(p + Vector2(8 - sign_x * 4, -4), p + Vector2(8 + sign_x * 4, 4), HONEY, 2.4, true)
 else:
  for radius in [6., 11.]:
   _ui.draw_arc(p, radius, -.8, .8, 12, PAPER, 2., true)
 if a.phase == "work":
  _button("contrast", Rect2(_w - 226, 10, 94, 44), "Contrast", HONEY if a.pose.contrast else GLASS)
  _button("hint", Rect2(_w - 296, 10, 64, 44), "Hint", HONEY if a.hint else GLASS)

func _intro():
 var p := Vector2(_w - 390, (_h - 362) * .5 + 15)
 _paper(Rect2(p, Vector2(358, 362)))
 var c := p + Vector2(179, 0)
 # Folded bookmark and a tiny moon on the library's lending slip.
 _ui.draw_colored_polygon(PackedVector2Array([p + Vector2(24, 0), p + Vector2(58, 0),
  p + Vector2(58, 56), p + Vector2(41, 45), p + Vector2(24, 56)]), BRICK)
 _ui.draw_circle(p + Vector2(41, 23), 10, HONEY, true, -1, true)
 _ui.draw_circle(p + Vector2(46, 19), 9, BRICK, true, -1, true)
 _label(_t("MAPLE BAY   /   LIBRARY  09"), c + Vector2(21, 30), 238, 14, PINE)
 _label(_t("Night librarian"), c + Vector2(0, 75), 315, 30)
 _rule(p + Vector2(22, 105), 314)
 var lines := ["Check each return for holds.", "Shelve by section, number and author.", "Ask each reader for their pickup number."]
 for i in lines.size():
  var q := p + Vector2(35, 134 + 31 * i)
  _ui.draw_circle(q, 11., PINE, true, -1, true)
  _label(str(i + 1), q, 20., 14, PAPER)
  _label(_t(lines[i]), q + Vector2(161, 0), 283., 16)
 _rule(p + Vector2(22, 226), 314)
 for i in 2:
  var r := Rect2(p + Vector2(19 + 164 * i, 249), Vector2(155, 52))
  _button("begin" if i == 0 else "rush", r, "First shift" if i == 0 else "Evening rush", HONEY if i == 0 else PINE, 18)
  _label(_t("3 returns   ·   2 readers" if i == 0 else "6 returns   ·   8 readers"), r.get_center() + Vector2(0, 48), 153, 14, PINE)

func _clock(seconds: float) -> String:
 return "%02d:%02d" % [floori(seconds / 60.), int(seconds) % 60]

func _work(a):
 var s = a.shift
 var counts: Dictionary = s.counts()
 var zoom: String = a.pose.zoom
 var desk: bool = zoom == "desk" and counts.out < s.requests.size()
 var text := Rect2(68, 8, _w - 372, 50)
 _box(text, GLASS)
 _blocks.append(text)
 var p := text.get_center()
 if desk:
  var line: String = a.dialogue
  _label(line, p - Vector2(0, 10 if _zh else 0), text.size.x - 18., 17, LIGHT)
  if _zh: _label(_t(line), p + Vector2(0, 11), text.size.x - 18., 15, HONEY)
 else:
  var stat := "%s   %d / %d    ·    %s" % [_t("Loans"), counts.out, s.requests.size(), _clock(a.elapsed)]
  _label(stat, Vector2(153, p.y), 152, 15, HONEY)
  _ui.draw_line(Vector2(237, 19), Vector2(237, 47), Color("ffffff4a"))
  _label(_guide(a, counts), p + Vector2(84, 0), text.size.x - 191., 16, LIGHT)
 _navigation(a, counts)
 _note(a, counts, desk)
 _status(a, counts, desk)

func _guide(a, counts: Dictionary) -> String:
 var s = a.shift
 if a.hint: return _hint(a, counts)
 if a.destination != "":
  var dest: String = a.destination
  if dest in ["cart", "desk"]: dest = _t("Cart" if dest == "cart" else "Desk")
  return _t("Heading to %s") % dest
 if s.hand != "":
  var b: Dictionary = s.books[s.hand]
  if a.pose.zoom == b.section and b.hold < 0 and b.scanned: return _t("Tap the gap that fits this call number.")
  if not b.scanned: return _t("Scan the book to check for holds.")
  if b.hold >= 0: return _t("Bring reserved books to the desk.")
  return _t("Books go in order by section, number, then author.")
 if a.pose.zoom == "cart" and counts.cart: return _t("Tap a book, then scan it.")
 if counts.out == s.requests.size(): return _t("No readers waiting. Finish the returns.")
 if a.pose.zoom in ["A", "B", "C"]: return _t("Tap any spine to inspect the label.")
 if counts.cart: return _t("Choose Cart to check the returns.")
 return _t("All returns sorted. Check the desk for holds.")

func _hint(a, counts: Dictionary) -> String:
 var s = a.shift
 if s.hand != "":
  var b: Dictionary = s.books[s.hand]
  if b.hold == -1:
   return _t("This book belongs on shelf %s, spot %d.") % [b.section, int(b.home[1]) + 1]
  if a.pose.zoom != "desk": return _t("Bring reserved books to the desk.")
  if s.origin != "desk": return _t("Put the book on the desk first.")
  return _t("This hold is for %s.") % s.requests[b.hold].name
 if counts.out == s.requests.size(): return _t("No readers waiting. Finish the returns.")
 var request: Dictionary = s.requests[s.reader]
 var loc: String = s.books[request.book].loc
 if loc == "cart": return _t("Look on the cart.")
 if loc == "desk": return _t("Check the desk for %s.") % request.name
 return _t("Look on shelf %s, spot %d from the left.") % [loc[0], int(loc[1]) + 1]

func _navigation(a, counts: Dictionary):
 var y := _h - 57
 var zoom: String = a.pose.zoom
 var x := 14.
 for place in ["cart", "A", "B", "C", "desk"]:
  var title: String = place
  if place == "cart": title = _t("Cart") + "  " + str(counts.cart)
  if place == "desk": title = _t("Desk") + "  " + str(counts.desk)
  var w := 102. if place in ["cart", "desk"] else 53.
  var color := HONEY if zoom == place or a.destination == place else GLASS
  _button("go:" + place, Rect2(x, y, w, 46), title, color, 17)
  x += w + 6.
 _button("push", Rect2(x + 8, y, 103, 46), "Park cart" if a.pose.pushing else "Push cart", PINE)
 if zoom != "":
  _button("wide", Rect2(x + 117, y, 102, 46), "Zoom out", PINE)
 else:
  var p := Vector2(90, y - 75)
  _hot.stick = Rect2(p - Vector2(59, 59), Vector2(118, 118))
  _ui.draw_circle(p, 57., Color("132e38a6"), true, -1, true)
  _ui.draw_arc(p, 57., 0, TAU, 64, Color("fff3d994"), 2., true)
  _ui.draw_circle(p + a.stick * 34., 21., PAPER, true, -1, true)

func _question(reader: Dictionary) -> String:
 match reader.book:
  "b10", "b11": return "Which volume did you reserve?"
  "b20", "b21": return "Who wrote the book?"
  "b03", "b13": return "Which title did you reserve?"
 return "What's your pickup number?"

func _note(a, counts: Dictionary, desk: bool):
 var s = a.shift
 var holding: bool = s.hand != ""
 if not desk and not holding: return
 var height := (96 if desk else 0) + (160 if holding else 0)
 if a.pose.zoom == "desk" and holding: height += 49
 if desk and not holding: height += 31 if s.requests[s.reader].asked else (61 if _zh else 39)
 var p := Vector2(_w - 218, (_h - height - 26.) * .5)
 _paper(Rect2(p, Vector2(204, height + 26)))
 p += Vector2(10, 13)
 if desk:
  var r: Dictionary = s.requests[s.reader]
  _label(r.name, p + Vector2(30, 20), 60, 18)
  _label("%d/%d" % [counts.out, s.requests.size()], p + Vector2(83, 20), 41, 14, PINE)
  _button("next", Rect2(p + Vector2(108, 0), Vector2(76, 42)), "Next", SAND)
  _button("listen", Rect2(p + Vector2(0, 48), Vector2(89, 42)), "Replay", PINE)
  _button("ask", Rect2(p + Vector2(95, 48), Vector2(89, 42)), "First clue" if r.asked and a.detail else "Ask", HONEY if not r.asked else SAND)
  p.y += 96
  if not holding:
   if r.asked:
    _label(_t("At the desk") + "   " + str(counts.desk), p + Vector2(92, 16), 180, 15, PINE)
   else:
    var question := _question(r)
    _rule(p + Vector2(0, 3), 184)
    _label(question, p + Vector2(92, 22), 185, 15, PINE)
    if _zh: _label(_t(question), p + Vector2(92, 46), 185, 15, BRICK)
   return
  _rule(p + Vector2(0, 3), 184)
  p.y += 4
 var b: Dictionary = s.books[s.hand]
 var scanned: bool = b.scanned
 var header := "IN HAND"
 if scanned: header = "ON HOLD" if b.hold >= 0 else "TO SHELVE"
 _label(_t(header) + "   /   " + str(b.id).to_upper(), p + Vector2(92, 14), 181, 14, BRICK)
 _label(b.title, p + Vector2(92, 38), 184, 17)
 var r_code := Rect2(p + Vector2(0, 52), Vector2(184, 34))
 if a.pose.contrast: _box(r_code, Color.BLACK, 4)
 _label(b.code, r_code.get_center(), 180, 24, Color.YELLOW if a.pose.contrast else PINE)
 if a.pose.scan > 0. and scanned:
  var y := r_code.position.y + 32. * clampf(1. - a.pose.scan / .72, 0., 1.)
  _ui.draw_line(Vector2(r_code.position.x, y), Vector2(r_code.end.x, y), Color("ed5245bd"), 2., true)
 _label(_t("Vol. %d   ·   Copy %d") % [b.volume, b.copy], p + Vector2(92, 100), 183, 15)
 _button("scan", Rect2(p + Vector2(0, 117), Vector2(80, 42)), "Scan", SAND if scanned else HONEY)
 _button("undo", Rect2(p + Vector2(86, 117), Vector2(98, 42)), "Put back", PINE)
 if a.pose.zoom != "desk": return
 p.y += 166
 if s.origin == "desk":
  _button("match", Rect2(p, Vector2(94, 42)), "Scan & give", HONEY, 15)
  _button("verify", Rect2(p + Vector2(100, 0), Vector2(84, 42)), "Enter no.", SAND, 15)
 else:
  if scanned and b.hold < 0:
   _label(_t("Return to shelf %s.") % b.section, p + Vector2(92, 20), 184, 16, BRICK)
  else:
   _button("desk", Rect2(p, Vector2(184, 42)), "Keep at desk", HONEY, 16)

func _status(a, counts: Dictionary, desk: bool):
 var line: String = _t(EVENTS.get(a.event, ""))
 if line == "" and desk:
  var s = a.shift
  if a.hint: line = _hint(a, counts)
  elif s.hand != "" and s.books[s.hand].scanned and s.books[s.hand].hold < 0:
   line = _t(EVENTS.not_held)
  elif not s.requests[s.reader].asked:
   line = _t("Ask for a pickup number.") if s.hand == "" else _question(s.requests[s.reader])
  elif s.origin == "desk": line = _t("Compare the volume and copy before giving.")
  elif s.hand != "": line = _t("Put the book on the desk first.")
  elif counts.desk: line = _t("Tap the reserved book to pick it up.")
  else: line = _t("Find the book the reader described.")
 if line == "": return
 var r := Rect2(641, _h - 57, _w - 655, 46)
 _box(r, GLASS)
 _blocks.append(r)
 _label(line, r.get_center(), r.size.x - 14., 16, HONEY)

func _keypad(a):
 var p := Vector2((_w - 334) * .5, (_h - 388) * .5)
 _paper(Rect2(p, Vector2(334, 388)))
 _label(_t("Manual pickup") + "   ·   " + a.shift.requests[a.shift.reader].name, p + Vector2(167, 31), 297, 20)
 var wrong: bool = a.event == "wrong_ticket"
 _label(_t(EVENTS.wrong_ticket if wrong else "Enter the three-digit pickup number."), p + Vector2(167, 61), 298, 15, BRICK if wrong else PINE)
 for i in 3:
  _label(a.digits[i] if a.digits.length() > i else "_", p + Vector2(119 + i * 48, 98), 39, 30)
 for i in 9:
  _button("digit:" + str(i + 1), Rect2(p + Vector2(23 + (i % 3) * 98, 128 + floori(i / 3.) * 50), Vector2(92, 44)), str(i + 1), LIGHT, 19)
 _button("cancel", Rect2(p + Vector2(23, 278), Vector2(92, 44)), "Cancel", SAND)
 _button("digit:0", Rect2(p + Vector2(121, 278), Vector2(92, 44)), "0", LIGHT, 19)
 _button("erase", Rect2(p + Vector2(219, 278), Vector2(92, 44)), "Delete", SAND)
 _button("give", Rect2(p + Vector2(23, 329), Vector2(288, 45)), "Give book", HONEY if a.digits.length() == 3 else PINE, 18)

func _exit():
 var p := Vector2((_w - 350) * .5, (_h - 180) * .5)
 _paper(Rect2(p, Vector2(350, 180)))
 _label(_t("Leave this shift?"), p + Vector2(175, 40), 320, 23)
 _label(_t("Progress lasts for this shift only."), p + Vector2(175, 79), 319, 16, BRICK)
 _button("no", Rect2(p + Vector2(21, 110), Vector2(150, 48)), "Stay", HONEY)
 _button("yes", Rect2(p + Vector2(179, 110), Vector2(150, 48)), "Leave", PINE)

func _report(a):
 var s = a.shift
 var count: Dictionary = s.counts()
 var r := Rect2((_w - 460.) * .5, (_h - 368.) * .5, 460, 368)
 _paper(r)
 var c := Vector2(_w * .5, r.position.y)
 _label(_t("Closing count"), c + Vector2(0, 31), 407, 16, PINE)
 _label(_t("A perfect shift" if s.errors == 0 else "Every book accounted for"), c + Vector2(0, 70), 402, 26)
 _rule(c + Vector2(-200, 100), 400)
 var labels := ["Cart", "Shelf", "Desk", "Loans", "Books"]
 var values := [count.cart, count.shelf, count.desk, count.out, s.books.size()]
 for i in 5:
  var x := float(i - 2) * 82.
  _label(_t(labels[i]), c + Vector2(x, 128), 77, 15, PINE)
  _label(str(values[i]), c + Vector2(x, 166), 77, 25, BRICK if i == 4 else INK)
 _rule(c + Vector2(-200, 197), 400)
 _label("%s   %s       ·       %s   %d" % [_t("Time"), _clock(a.elapsed), _t("Corrections"), s.errors], c + Vector2(0, 225), 400, 18)
 var next := "Try another shift without a mix-up." if s.errors else ("Can you beat your time?" if s.rush else "Try the rush with eight readers.")
 _label(_t(next), c + Vector2(0, 264), 403, 16, PINE)
 _button("again", Rect2(c + Vector2(-194, 293), Vector2(188, 50)), "Play again", HONEY, 18)
 _button("exit", Rect2(c + Vector2(6, 293), Vector2(188, 50)), "Leave", PINE, 18)
