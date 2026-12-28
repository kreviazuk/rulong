extends RefCounted

const Text = preload("words.tres")
const FontFace = preload("res://assets/maple.ttf")
const DARK = Color("113543")
const GLASS = Color("0e3143ef")
const WASH = Color("0e3143bd")
const TEAL = Color("087570")
const JADE = Color("89e5c2")
const GOLD = Color("ffca61")
const PAPER = Color("fff8e8")
const SLATE = Color("44656a")
const CORAL = Color("ff956d")
const DIM = Color("d0e4df")
const EDGE = Color("ffffff3a")
const SIGNALS = {
 "align":"Pull right", "missed":"Stop missed", "empty":"Pass through", "skip":"Square passed",
 "brake":"Brake before opening", "wait":"Hold still", "correct":"Stop requested",
 "recover":"Line up again", "slow":"Ease off the gas"
}
var _ui: Control
var _hot: Dictionary
var _card := Rect2()
var _mid: float
var _bottom: float
var _zh := false
var _styles := {}

func layout(a, margin: float) -> Dictionary:
 var size: Vector2 = a.field.size
 var left := maxf(18., margin)
 var right := size.x - left
 _mid = size.x * .5
 _bottom = size.y - 17.
 var b = a.shift
 var zones := {"bus:exit":Rect2(left, 14, 46, 46), "bus:language":Rect2(right - 62, 14, 62, 46)}
 if a.guide:
  _card = Rect2(size * .5 - Vector2(356, 183), Vector2(712, 366))
  zones.erase("bus:exit")
  zones["bus:map"] = Rect2(_card.end - Vector2(155, 63), Vector2(134, 46))
  if not a.last_line.is_empty():
   zones["bus:repeat"] = Rect2(_card.position + Vector2(22, 303), Vector2(136, 46))
 elif a.menu:
  zones["bus:mute"] = Rect2(right - 188, 14, 116, 46)
  _card = Rect2(left + 4, size.y * .5 - 161, 348, 346)
  for i in 2:
   zones[["bus:day", "bus:night"][i]] = Rect2(_card.position + Vector2(18, 112 + 91 * i), Vector2(312, 80))
 elif b.phase == "done":
  _card = Rect2(size * .5 - Vector2(312, 191), Vector2(624, 382))
  for i in 3:
   zones[["bus:retry", "bus:lines", "bus:exit"][i]] = Rect2(_card.position + Vector2(24 + 195 * i, 310), Vector2(186, 51))
 else:
  zones["bus:view"] = Rect2(right - 191, 14, 120, 46)
  zones["bus:map"] = Rect2(left + 55, 14, 289, 53)
  if b.question >= 0:
   _card = Rect2(_mid - 312, _bottom - 143, 624, 143)
   zones["bus:repeat"] = Rect2(_card.position + Vector2(414, 12), Vector2(98, 46))
   zones["bus:mute"] = Rect2(_card.position + Vector2(518, 12), Vector2(94, 46))
   for i in b.choices.size():
    zones["bus:answer:" + str(b.choices[i])] = Rect2(_card.position + Vector2(14 + i * 201, 75), Vector2(194, 55))
  else:
   zones["bus:door"] = Rect2(_mid + 40, _bottom - 62, 132, 62)
   if b.phase == "drive" and not b.pending:
    if b.can_recover():
     zones["bus:recover"] = Rect2(_mid + 40, _bottom - 117, 132, 47)
    if not b.missed:
     zones["bus:left"] = Rect2(left, _bottom - 78, 87, 78)
     zones["bus:right"] = Rect2(left + 95, _bottom - 78, 87, 78)
     zones["bus:brake"] = Rect2(right - 190, _bottom - 81, 90, 81)
     zones["bus:gas"] = Rect2(right - 92, _bottom - 93, 92, 93)
 return zones

func _t(key: String) -> String:
 return Text.line(key, _zh)

func _box(rect: Rect2, color: Color, radius := 16, stroke := EDGE):
 var key := [color, radius, stroke]
 if not _styles.has(key):
  var box := StyleBoxFlat.new()
  box.bg_color = color
  box.set_corner_radius_all(radius)
  box.corner_detail = 8
  box.border_color = stroke
  box.set_border_width_all(1)
  box.shadow_size = 4
  box.shadow_color = Color("001d302c")
  box.shadow_offset = Vector2(0, 2)
  _styles[key] = box
 _ui.draw_style_box(_styles[key], rect)

func _text(s: String, p: Vector2, pt: int, color: Color, width: float, center := true):
 var w := FontFace.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
 if w > width:
  pt = maxi(10, floori(pt * width / w))
  w = FontFace.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
 var origin := p + Vector2(-w * .5 if center else 0., (FontFace.get_ascent(pt) - FontFace.get_descent(pt)) * .5)
 _ui.draw_string(FontFace, origin.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, color)

func _button(id: String, key: String, fill := GLASS, tint := PAPER, pt := 16):
 var rect: Rect2 = _hot[id]
 _box(rect, fill, 15)
 _text(_t(key), rect.get_center(), pt, tint, rect.size.x - 14.)

func _arrow(p: Vector2, direction: int, color: Color, span := 10.):
 var tip := Vector2(span * direction, 0)
 var side := Vector2(0, span)
 _ui.draw_polyline(PackedVector2Array([p - side, p + tip, p + side]), color, 3.6, true)

func paint(canvas: Control, a, chinese: bool):
 _ui = canvas
 _zh = chinese
 _hot = a.hot
 var b = a.shift
 if a.guide or b.phase == "done":
  _ui.draw_rect(a.field, Color("06203275"))
 if _hot.has("bus:exit") and b.phase != "done":
  var rect: Rect2 = _hot["bus:exit"]
  _box(rect, GLASS, 23)
  _arrow(rect.get_center() + Vector2(4, 0), -1, PAPER, 9)
 _button("bus:language", "EN" if _zh else Text.line("Chinese", true))
 if a.guide: _guide(a)
 elif a.menu:
  _button("bus:mute", "Sound on" if a.muted else "Sound off")
  _timetable()
 elif b.phase == "done": _results(b)
 else:
  _button("bus:view", "Follow bus" if a.cockpit else "Driver view")
  _next(b)
  if b.question >= 0: _question(a)
  else: _instruments(a)
 _ui = null

func _timetable():
 var p := _card.position
 _box(_card, PAPER, 24)
 _box(Rect2(p + Vector2(21, 22), Vector2(53, 33)), TEAL, 10)
 _text("31", p + Vector2(47, 38), 21, PAPER, 45)
 _text(_t("Seaside Station"), p + Vector2(87, 38), 17, TEAL, 230, false)
 _text(_t("Sightseeing bus"), p + Vector2(21, 80), 31, DARK, 306, false)
 for i in 2:
  var rect: Rect2 = _hot[["bus:day", "bus:night"][i]]
  var c := rect.get_center()
  var fill := GOLD if i == 0 else DARK
  var ink := DARK if i == 0 else PAPER
  _box(rect, fill)
  var sun := c - Vector2(119, 0)
  _ui.draw_circle(sun, 10 if i == 0 else 15, ink, true, -1, true)
  if i == 0:
   for ray in 8:
    var unit := Vector2.from_angle(ray * PI / 4.)
    _ui.draw_line(sun + unit * 14, sun + unit * 19, ink, 2.3, true)
  else:
   _ui.draw_circle(sun + Vector2(6, -5), 13, fill, true, -1, true)
   _ui.draw_circle(sun + Vector2(10, -5), 2, GOLD)
  _text(_t("Day shift" if i == 0 else "Rainy night"), c - Vector2(84, 11), 21, ink, 204, false)
  _text(_t("South Park  /  Practice run" if i == 0 else "North Park  /  Last bus"), c + Vector2(-84, 15), 14, ink, 204, false)
  _arrow(c + Vector2(125, 0), 1, ink, 8)
 _text(_t("No time limit. Take it easy."), p + Vector2(174, 316), 15, SLATE, 300)

func _next(b):
 var rect: Rect2 = _hot["bus:map"]
 var p := rect.position
 _box(rect, GLASS)
 _box(Rect2(p + Vector2(9, 8), Vector2(44, 37)), GOLD if not b.route.night else JADE, 10)
 _text("31", p + Vector2(31, 26), 20, DARK, 40)
 var title: String = b.route.stops[b.index].name
 _text(_t(title), p + Vector2(65, 16), 17, PAPER, 124, false)
 var meter := "%.1f m" % absf(b.distance) if absf(b.distance) < 10. else "%d m" % roundi(b.distance)
 _text(meter, p + Vector2(233, 16), 16, GOLD if b.needed else DIM, 75)
 _text(_t("Route"), p + Vector2(234, 37), 13, JADE, 75)
 var start := p + Vector2(69, 38)
 _ui.draw_line(start, start + Vector2(110, 0), SLATE, 2)
 for i in b.route.stops.size():
  var at := start + Vector2(22 * i, 0)
  _ui.draw_circle(at, 5. if i == b.index else 3., GOLD if i == b.index else (JADE if i < b.index else DIM), true, -1, true)
  if i == b.index: _ui.draw_circle(at, 2., DARK)
 if b.request and b.phase == "drive":
  _box(Rect2(p + Vector2(0, 60), Vector2(127, 28)), GOLD, 12)
  _text(_t("Request"), p + Vector2(64, 74), 14, DARK, 115)

func _question(a):
 var b = a.shift
 var p := _card.position
 _box(_card, GLASS, 21)
 var wrong: bool = b.message == "wrong"
 _text(_t("Try another stop" if wrong else "Choose a stop"), p + Vector2(17, 20), 14, CORAL if wrong else JADE, 377, false)
 _text(a.last_line, p + Vector2(17, 46), 19, PAPER, 387, false)
 _button("bus:repeat", "Read again", TEAL if a.replay > 0. else DARK, PAPER, 14)
 _button("bus:mute", "Sound on" if a.muted else "Sound off", DARK, PAPER, 14)
 for i in b.choices.size():
  var index: int = b.choices[i]
  var rect: Rect2 = _hot["bus:answer:" + str(index)]
  _box(rect, PAPER, 13)
  var c := rect.get_center()
  _ui.draw_circle(c - Vector2(73, 0), 12, TEAL, true, -1, true)
  _text(str(i + 1), c - Vector2(73, 0), 15, PAPER, 20)
  var title: String = b.route.stops[index].name
  _text(title, c + Vector2(11, -9 if _zh else 0), 17, DARK, 136)
  if _zh: _text(_t(title), c + Vector2(11, 11), 13, SLATE, 136)

func _steer(a):
 for sign in [-1, 1]:
  var id := "bus:left" if sign < 0 else "bus:right"
  var rect: Rect2 = _hot[id]
  var down: bool = a.controls.down(id)
  _box(rect, JADE if down else WASH, 29)
  var c := rect.get_center()
  var ink := DARK if down else PAPER
  _arrow(c + Vector2(3 * sign, 0), sign, ink, 13)
  _ui.draw_line(c - Vector2(16 * sign, 0), c + Vector2(14 * sign, 0), ink, 3.6, true)
 for id in ["bus:brake", "bus:gas"]:
  var gas: bool = id == "bus:gas"
  var rect: Rect2 = _hot[id]
  var c := rect.get_center()
  var ink := JADE if gas else CORAL
  var down: bool = a.controls.down(id)
  _box(rect, ink if down else GLASS, 24, ink)
  for n in range(-1, 2):
   var pos := c + Vector2(n * 9, -12)
   var delta := Vector2(0, 12 if gas else 7)
   _ui.draw_line(pos - delta, pos + delta, DARK if down else ink, 4., true)
  _text(_t("Gas" if gas else "Brake"), c + Vector2(0, 17), 16, DARK if down else PAPER, 78)

func _hint(b) -> String:
 if b.closing: return "Doors closing"
 if b.phase == "open": return "Let the rider finish." if b.message == "wait" else "Wait for riders"
 if b.phase == "ready": return "All aboard" if b.boarding > 0 else "Close doors"
 if b.missed: return "Stop missed"
 if b.pending: return "Rider calling"
 if b.docked: return "Open doors"
 if b.settled > 0.: return "Hold still"
 if b.needed and b.distance <= b.braking_distance + 1.05 and b.speed > 0.: return "Brake now"
 if b.message in SIGNALS: return SIGNALS[b.message]
 if not b.needed: return "Leave the empty square without stopping."
 if b.distance <= 1.12: return "Too far out"
 if b.distance < 14.5 and b.offset < .4: return "Pull right"
 if b.speed == 0.: return "Tap the gas"
 if b.distance < 14.5: return "Almost there"
 return "Steer right near the stop"

func _instruments(a):
 var b = a.shift
 if _hot.has("bus:left"): _steer(a)
 if _hot.has("bus:recover"): _button("bus:recover", "Try approach", CORAL, DARK)
 var active: bool = (b.phase == "drive" and b.docked) or b.phase == "ready"
 var door := "Open doors"
 if b.phase == "ready": door = "Finish" if b.index == b.route.stops.size() - 1 else "Depart"
 if b.closing: door = "Doors closing"
 elif b.phase == "open": door = "Boarding"
 _button("bus:door", door, GOLD if active and not b.closing else WASH, DARK if active and not b.closing else DIM)
 var p := Vector2(_mid - 174, _bottom - 62)
 _box(Rect2(p, Vector2(206, 62)), GLASS)
 var hint := _hint(b)
 var driving: bool = b.phase == "drive"
 var approaching: bool = driving and b.needed and b.distance < 14.5 and not b.pending
 if driving:
  _text("%02d" % roundi(b.speed * 3.6), p + Vector2(35, 22), 26, PAPER, 52)
  _text("km/h", p + Vector2(35, 45), 12, DIM, 56)
  if approaching:
   # The mint segment is the curb target, the dot follows the front
   # door. A second track predicts the remaining gap after braking.
   _text(_t("Pull in"), p + Vector2(69, 16), 13, JADE, 57, false)
   _text(_t("Brake"), p + Vector2(69, 44), 13, GOLD, 57, false)
   var side := clampf((b.offset + 1.65) / 2.27, 0., 1.)
   var stop := clampf(1. - (b.distance - b.braking_distance) / 14.5, 0., 1.)
   _meter(p + Vector2(128, 16), side, .845, JADE)
   _meter(p + Vector2(128, 44), stop, .92, GOLD)
  else:
   _text(_t("On board"), p + Vector2(87, 18), 14, DIM, 100, false)
   _text(str(b.onboard), p + Vector2(87, 41), 19, JADE, 65, false)
 else:
  _text("%s  %d" % [_t("Board"), b.boarding], p + Vector2(55, 22), 16, JADE, 88)
  _text("%s  %d" % [_t("Exit"), b.alighting], p + Vector2(154, 22), 16, PAPER, 88)
  _meter(p + Vector2(19, 45), b.service, 1., JADE, 166)
 var c := Vector2(_mid + 44, 38)
 var w := clampf(FontFace.get_string_size(_t(hint), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 34., 130., 279.)
 var warn := hint in ["Brake now", "Stop missed", "Too far out"]
 _box(Rect2(c - Vector2(w * .5, 21), Vector2(w, 42)), GOLD if warn else GLASS, 19)
 _text(_t(hint), c, 16, DARK if warn else PAPER, w - 23)

func _meter(p: Vector2, ratio: float, threshold: float, tint: Color, width := 61.):
 var tip := Vector2(width, 0)
 _ui.draw_line(p, p + tip, SLATE, 5)
 if threshold < 1.: _ui.draw_line(p + tip * threshold, p + tip, tint, 6)
 else: _ui.draw_line(p, p + tip * ratio, tint, 5)
 _ui.draw_circle(p + tip * ratio, 5., PAPER, true, -1, true)

func _guide(a):
 var p := _card.position
 _box(_card, PAPER, 21)
 _text(_t("Stations"), p + Vector2(24, 29), 22, DARK, 230, false)
 var b = a.shift
 _text(_t("Rainy night" if b.route.night else "Day shift"), p + Vector2(584, 29), 17, TEAL, 190)
 var start := p + Vector2(76, 68)
 _ui.draw_line(start, start + Vector2(560, 0), TEAL, 3)
 for i in b.route.stops.size():
  var c := start + Vector2(112 * i, 0)
  var title: String = b.route.stops[i].name
  _ui.draw_circle(c, 10, TEAL, true, -1, true)
  _ui.draw_circle(c, 6, GOLD if i == b.index else PAPER, true, -1, true)
  _text(title, c + Vector2(0, 29), 16, DARK, 106)
  if _zh: _text(_t(title), c + Vector2(0, 51), 14, SLATE, 106)
 if not a.last_line.is_empty():
  _box(Rect2(p + Vector2(20, 142), Vector2(672, 63)), DARK)
  _text(a.last_line, p + Vector2(356, 162 if _zh else 173), 19, PAPER, 640)
  if _zh: _text(_t(a.last_line), p + Vector2(356, 188), 15, JADE, 640)
  _button("bus:repeat", "Read again", TEAL)
 for i in 3:
  var key: String = ["Hold right from 12 m. Brake when the dot reaches the gold zone.",
   "Steer with A / D. W to drive, S to brake.", "Space for doors, C for camera, M for route."][i]
  _text(_t(key), p + Vector2(356, 225 + 25 * i), 16, DARK, 660)
 _button("bus:map", "Close", GOLD, DARK)

func _results(b):
 var p := _card.position
 _box(_card, PAPER, 24)
 _text(_t("Shift complete"), p + Vector2(26, 39), 26, DARK, 315, false)
 _text(_t("Total"), p + Vector2(468, 39), 16, TEAL, 92)
 _text(str(b.score.total), p + Vector2(554, 39), 33, TEAL, 86)
 for i in 3:
  var c := p + Vector2(116 + i * 195, 106)
  _box(Rect2(c - Vector2(92, 33), Vector2(184, 66)), DARK)
  _text(_t(["Comfort", "Parking", "Service"][i]), c - Vector2(76, 0), 16, DIM, 93, false)
  _text(str(b.score[["smooth", "dock", "service"][i]]), c + Vector2(50, 0), 25, GOLD, 65)
 for i in b.history.size():
  var c := p + Vector2(74 + i * 95, 173)
  var row: Dictionary = b.history[i]
  _text(_t(b.route.stops[i].name), c, 15, DARK, 90)
  var detail := _t("Pass through")
  if not row.skipped:
   var events := PackedStringArray()
   if row.boarding: events.append("+%d" % row.boarding)
   if row.alighting: events.append("-%d" % row.alighting)
   detail = "   ".join(events)
  _text(detail, c + Vector2(0, 27), 14, TEAL, 89)
 _ui.draw_line(p + Vector2(26, 226), p + Vector2(598, 226), Color("c0d2cb"), 1.)
 for i in 3:
  var label := _t(["Riders", "Mistakes", "Re-approaches"][i])
  var count: int = [b.delivered, b.wrong_count, b.recovered][i]
  _text("%s   %d" % [label, count], p + Vector2(116 + i * 195, 264), 17, SLATE, 181)
 _button("bus:retry", "Try again", TEAL)
 _button("bus:lines", "Timetable", GOLD, DARK)
 _button("bus:exit", "Back to station", DARK)
