extends RefCounted
const HolidayText=preload("res://scripts/features/bay34/language.tres")

const FONT = preload("res://assets/maple.ttf")
const WORDS = preload("words.tres")
const INK = Color("123948")
const GLASS = Color("103647ed")
const SEA = Color("1d5763")
const FOAM = Color("fff6db")
const PEARL = Color("fffdf4")
const GOLD = Color("ffcb5f")
const MINT = Color("91ead4")
const PEACH = Color("ff996b")
const ROUTES = ["Sea breeze", "Harbour lights", "Crosswinds"]
const NAMES = {"lighthouse":"Lighthouse", "bridge":"Sky Bridge", "pier":"Ribbon Pier",
 "tower":"Control tower", "wheel":"Sky Wheel"}
const CLUES = {
 "lighthouse":"Find the red and white lighthouse.",
 "bridge":"Spot the arches on Sky Bridge.",
 "pier":"Find Ribbon Pier by the shore.",
 "tower":"Find the airport control tower.",
 "wheel":"Spot the Ferris wheel at the quay."
}
const MESSAGES = {
 "wrong":"Aim at another landmark.", "empty":"Centre a landmark in the ring.",
 "found":"Photo saved to your postcard.", "miss":"Missed the lawn. Going around.",
 "rescue":"At the boundary. Returning."
}
var _ui: Control
var _zh := false
var _styles := {}
var _card := Rect2()
var _pad := 20.

static func entry_label(chinese: bool) -> String:
 return WORDS.line("Balloon adventure", chinese)

func layout(a, margin: float) -> Dictionary:
 var size: Vector2 = a.field.size
 _pad = maxf(18., margin)
 var right := size.x - _pad
 var bottom := size.y - 18.
 var middle := size.x * 0.5
 var hot := {"exit":Rect2(_pad, 14, 46, 44), "language":Rect2(right - 63, 14, 63, 44),
  "motion":Rect2(right - 193, 14, 122, 44)}
 if a.phase == "board":
  _card = Rect2(right - 365., (size.y - 354.) * 0.5 + 15., 350., 354.)
  var p := _card.position
  hot.dawn = Rect2(p + Vector2(20, 92), Vector2(151, 48))
  hot.dusk = Rect2(p + Vector2(179, 92), Vector2(151, 48))
  hot.route = Rect2(p + Vector2(20, 181), Vector2(310, 51))
  hot.start = Rect2(p + Vector2(20, 278), Vector2(310, 55))
 elif a.phase == "review":
  _card = Rect2(middle - 386., (size.y - 378.) * 0.5 + 15., 772., 378.)
  hot.again = Rect2(middle - 196., _card.end.y - 72., 189, 52)
  hot.exit = Rect2(middle + 7., _card.end.y - 72., 189, 52)
 else:
  hot.burn = Rect2(right - 94., bottom - 77., 94, 77)
  hot.vent = Rect2(right - 197., bottom - 77., 94, 77)
  if a.phase in ["tether", "free"]:
   hot.close = Rect2(right - 118., 65, 118, 44)
   hot.next = Rect2(middle - 97., bottom - 52., 194, 52)
  if a.phase == "hunt":
   hot.hint = Rect2(right - 118., 65, 118, 44)
   hot.aim = Rect2(middle - 144., bottom - 52., 140, 52) if a.aiming else Rect2(middle - 96., bottom - 52., 192, 52)
   if a.aiming: hot.snap = Rect2(middle + 4., bottom - 52., 140, 52)
 return hot

func _box(r: Rect2, fill: Color, radius := 15, border := Color("ffffff36")):
 var key := [fill, radius, border]
 if not _styles.has(key):
  var style := StyleBoxFlat.new()
  style.bg_color = fill
  style.set_corner_radius_all(radius)
  style.set_border_width_all(1)
  style.border_color = border
  style.shadow_size = 4
  style.shadow_color = Color("0c283633")
  style.shadow_offset = Vector2(0, 2)
  _styles[key] = style
 _ui.draw_style_box(_styles[key], r)

func _t(key: String) -> String:
 return WORDS.line(key, _zh)

func _label(s: String, center: Vector2, size := 16, tint := FOAM, width := 320.):
 var length := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
 if length > width:
  size = maxi(10, floori(size * width / length))
  length = FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
 var start := center + Vector2(-length * 0.5, (FONT.get_ascent(size) - FONT.get_descent(size)) * 0.5)
 _ui.draw_string(FONT, start.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)

func _button(r: Rect2, title: String, fill := GLASS, size := 16):
 _box(r, fill)
 _label(_t(title), r.get_center(), size, FOAM if fill in [GLASS, SEA, INK] else INK, r.size.x - 13.)

func _chevron(p: Vector2, sign_x: float, tint: Color):
 _ui.draw_polyline(PackedVector2Array([p + Vector2(-4 * sign_x, -7), p + Vector2(3 * sign_x, 0),
  p + Vector2(-4 * sign_x, 7)]), tint, 3., true)

func draw(ui: Control, a, zh: bool):
 _ui = ui
 _zh = zh
 var h: Dictionary = a.hot
 if a.phase == "review":
  ui.draw_rect(a.field, Color("14374668"))
  _review(a)
 else:
  _box(h.exit, GLASS)
  _chevron(h.exit.get_center(), -1., FOAM)
  if a.phase == "board": _board(a)
  else: _flight(a)
 _button(h.language, "EN" if zh else str(HolidayText.get_message("Chinese")))
 _button(h.motion, _t("Low motion") + ("  ✓" if a.reduced else ""), MINT if a.reduced else GLASS, 15)

func _board(a):
 var p := _card.position
 var h: Dictionary = a.hot
 _box(_card, FOAM, 25, PEARL)
 _label(_t("Flower Island Park"), p + Vector2(175, 25), 15, SEA)
 _label(entry_label(_zh), p + Vector2(175, 56), 25, INK)
 _button(h.dawn, "Sunrise", PEARL if a.dusk else GOLD, 17)
 _button(h.dusk, "Sunset", GOLD if a.dusk else PEARL, 17)
 _label(_t("Choose a route"), p + Vector2(175, 160), 15, SEA)
 _button(h.route, ROUTES[a.route], INK, 18)
 _label("0%d" % (a.route + 1), p + Vector2(49, 206), 16, MINT)
 _chevron(p + Vector2(302, 206), 1., GOLD)
 _label(_t("Three photos, then land on the lawn."), p + Vector2(175, 254), 15, SEA, 312.)
 _button(h.start, "Catch the wind", GOLD, 19)

func _review(a):
 var p := _card.position
 _box(_card, FOAM, 24, PEARL)
 _label(_t("Postcard from Flower Island"), p + Vector2(386, 33), 24, INK, 560.)
 for i in 3:
  var r := Rect2(p + Vector2(38 + i * 240, 65), Vector2(216, 162))
  _box(r.grow_individual(6., 6., 6., 36.), PEARL, 5)
  if a.photos[i] != null: _ui.draw_texture_rect(a.photos[i], r, false)
  _label(_t(NAMES[a.found[i]]), Vector2(r.get_center().x, r.end.y + 18.), 16, INK, 208.)
 var record := "%s   ·   %s   ·   %s  %.1f m   ·   %s  %d" % [_t("Sunset" if a.dusk else "Sunrise"),
  _t(ROUTES[a.route]), _t("Highest point"), a.peak, _t("Go-arounds"), a.flight.misses]
 _label(record, p + Vector2(386, 284), 16, SEA, 716.)
 _button(a.hot.again, "Fly again", GOLD, 18)
 _button(a.hot.exit, "Return", SEA, 18)

func _flight(a):
 var h: Dictionary = a.hot
 var b = a.flight
 var middle: float = a.field.size.x * 0.5
 var base: float = a.field.size.y - 18.
 var status := Rect2(_pad + 54, 14, 193, 58)
 _box(status, GLASS)
 var mid := status.get_center()
 _label("%.1f m" % b.altitude, mid + Vector2(-49, -9), 19, PEARL)
 _label("%+.1f m/s" % b.speed, mid + Vector2(-49, 12), 13, MINT)
 _label(_t(["Low", "Mid", "High"][b.layer]), mid + Vector2(46, -9), 16, GOLD)
 _label("%.1f m/s" % b.wind.length(), mid + Vector2(46, 12), 13)
 _instruments(a, Vector2(_pad, base))
 _valve(h.vent, false, a.vent)
 _valve(h.burn, true, a.burn)
 if h.has("close"): _button(h.close, "Wide view" if a.close else "Close-up")
 var cue := ""
 if a.phase == "tether":
  var ready: bool = b.altitude >= 5.
  cue = "Ready to release the ropes." if ready else "Hold Burn to rise to 5 m."
  _button(h.next, "Release ropes", GOLD if ready else GLASS, 18)
 elif a.phase == "free":
  cue = "Try another height to change course."
  _button(h.next, "Start the hunt", GOLD, 18)
  if a.event == "": _label_strip("Drag to look around.", Vector2(middle, base - 77.))
 elif a.phase == "hunt":
  cue = CLUES[a.target]
  _button(h.hint, "Hide hint" if a.hint else "Hint", MINT if a.hint else GLASS)
  _button(h.aim, "Wide view" if a.aiming else "Viewfinder", GLASS if a.aiming else GOLD)
  if a.aiming:
   _viewfinder(a)
   _button(h.snap, "Snap", MINT if a.focus != "" else GOLD, 18)
 else:
  cue = "Hold Vent to land." if b.forecast.distance_to(b.pad) <= b.radius else "Guide the gold dot into the green ring."
 _cue(cue, a, middle)
 if MESSAGES.has(a.event):
  _label_strip(MESSAGES[a.event], Vector2(middle, base - 80.), MINT if a.event == "found" else PEACH)
 elif a.aiming:
  _label_strip("Drag to aim, then tap Snap.", Vector2(middle, base - 80.))

func _cue(line: String, a, middle: float):
 var hunt: bool = a.phase == "hunt"
 var translate: bool = hunt and (_zh or a.hint)
 var w := minf(394., 2. * (middle - _pad - 257.))
 var r := Rect2(middle - w / 2., 14, w, 66 if translate else 45)
 _box(r, GLASS)
 var prefix := "%d/3   " % (a.found.size() + 1) if hunt else ""
 _label(prefix + (line if hunt else _t(line)), r.get_center() - Vector2(0, 11 if translate else 0), 17, FOAM, w - 20.)
 if translate: _label(WORDS.line(line, true), r.get_center() + Vector2(0, 13), 16, GOLD, w - 20.)

func _label_strip(line: String, middle: Vector2, tint := FOAM):
 var s := _t(line)
 var w := minf(356., FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 30.)
 _box(Rect2(middle - Vector2(w / 2., 17), Vector2(w, 34)), GLASS)
 _label(s, middle, 15, tint, w - 15.)

func _viewfinder(a):
 var p: Vector2 = a.field.get_center()
 var radius: float = a.frame_radius
 var tint := MINT if a.focus != "" else PEARL
 for i in 4:
  var start := i * PI / 2. + 0.21
  _ui.draw_arc(p, radius, start, start + 1.15, 28, Color("103647a8"), 5., true)
  _ui.draw_arc(p, radius, start, start + 1.15, 28, tint, 2.5, true)
 _ui.draw_circle(p, 2.5, tint)
 if a.hint and a.focus != a.target:
  var d: Vector2 = a.aim_delta.normalized()
  var tangent := d.orthogonal() * 8.
  var base := p + d * (radius + 8.)
  var arrow := PackedVector2Array([base + tangent, base + d * 16., base - tangent])
  _ui.draw_colored_polygon(arrow, GOLD)
  arrow.append(arrow[0])
  _ui.draw_polyline(arrow, INK, 2.25, true)

func _valve(r: Rect2, flame: bool, active: bool):
 var accent := GOLD if flame else MINT
 var tint := INK if active else accent
 _box(r, accent if active else GLASS, 21, tint)
 var c := r.get_center() - Vector2(0, 12)
 if flame:
  _ui.draw_circle(c + Vector2(0, 4), 10., tint)
  _ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 4), c + Vector2(-7, -6), c + Vector2(-3, -2),
   c + Vector2(1, -15), c + Vector2(9, -1), c + Vector2(10, 4)]), tint)
 else:
  for i in [-1, 1]:
   var p := c + Vector2(0, i * 6.)
   _ui.draw_polyline(PackedVector2Array([p + Vector2(-11, -4), p + Vector2(0, 4), p + Vector2(11, -4)]), tint, 3., true)
 _label(_t("Burn" if flame else "Vent"), c + Vector2(0, 29), 17, INK if active else FOAM)

func _instruments(a, base: Vector2):
 var b = a.flight
 var land: bool = a.phase == "land"
 var p := base + Vector2(58, -67)
 _box(Rect2(base + Vector2(0, -136), Vector2(235, 136)), GLASS, 22)
 _ui.draw_circle(p, 46., SEA)
 _ui.draw_arc(p, 46., 0., TAU, 64, Color("ffffff66"), 1., true)
 # North remains fixed, while a white arc tracks the lens direction.
 var heading: float = a.yaw + PI * 0.5
 _ui.draw_arc(p, 45., heading - 0.22, heading + 0.22, 12, PEARL, 3., true)
 for i in 4:
  var offset := Vector2.UP.rotated(i * PI / 2.) * 54.
  _label(["N", "E", "S", "W"][i], p + offset, 11, MINT if i == 0 else PEARL)
 var direction: Vector2 = b.wind.normalized()
 if land:
  var scale := 40. / maxf(13., maxf(b.pos.distance_to(b.pad), b.forecast.distance_to(b.pad)))
  var here: Vector2 = p + (b.pos - b.pad) * scale
  var touch: Vector2 = p + (b.forecast - b.pad) * scale
  _ui.draw_circle(p, b.radius * scale, Color("66db9966"))
  _ui.draw_arc(p, b.radius * scale, 0, TAU, 48, MINT, 2., true)
  _ui.draw_line(here, touch, PEARL, 1.5, true)
  _ui.draw_circle(here, 4., PEARL)
  _ui.draw_circle(touch, 5., GOLD)
  _label(_t("Projected landing"), p + Vector2(113, -38), 14, MINT, 115.)
  _label("%.1f m" % b.forecast.distance_to(b.pad), p + Vector2(113, -13), 19, GOLD)
  _sock(p + Vector2(113, 27), direction, 0.76)
 else:
  _sock(p, direction, 1.)
  for i in 3:
   var row := p + Vector2(107., (1 - i) * 37.)
   var tint := GOLD if i == b.layer else FOAM
   _label(["0-13 m", "13-23 m", "23-36 m"][i], row - Vector2(13, 0), 14, tint, 66.)
   var wind: Vector2 = b.layers[i].normalized()
   var tip := row + Vector2(39, 0) + wind * 10.
   var foot := tip - wind * 8.
   _ui.draw_line(tip - wind * 20., foot, tint, 2.5, true)
   _ui.draw_colored_polygon(PackedVector2Array([tip, foot + wind.orthogonal() * 5., foot - wind.orthogonal() * 5.]), tint)

func _sock(p: Vector2, d: Vector2, size: float):
 var start := p - d * 23. * size
 var n := d.orthogonal() * size
 for i in 5:
  var left := start + d * 10. * i * size
  var right := left + d * 10. * size
  var w := 12. - i * 1.4
  _ui.draw_colored_polygon(PackedVector2Array([left + n * w, right + n * (w - 1.4),
   right - n * (w - 1.4), left - n * w]), PEACH if i % 2 == 0 else PEARL)
 _ui.draw_line(start + n * 13., start - n * 13., GOLD, 3., true)
