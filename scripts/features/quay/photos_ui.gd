extends RefCounted

const Art = preload("res://scripts/features/quay/photos_art.gd")
static var _sites = [Art.location(0), Art.location(1), Art.location(2)]

# The same film gate is used to draw both prints and to interpret a drag.
# Desk has already moved the origin past the common toolbar.
const FRAME = Rect2(14, 12, 704, 396)
const INK = "17383c"
const PAPER = "fff4d9"
const GOLD = "ffca60"
const MINT = "93efcb"
const PALE = "b5d5ce"
const MID = 864
const ALBUM = {
 "pick0": Rect2(744, 113, 240, 61), "pick1": Rect2(744, 184, 240, 61),
 "pick2": Rect2(744, 255, 240, 61), "start": Rect2(744, 374, 240, 58)
}
const AIM = {
 "old": Rect2(744, 84, 115, 46), "ghost": Rect2(869, 84, 115, 46),
 "left": Rect2(744, 146, 115, 46), "right": Rect2(869, 146, 115, 46),
 "turn_left": Rect2(744, 201, 115, 46), "turn_right": Rect2(869, 201, 115, 46),
 "zoom_out": Rect2(744, 256, 115, 46), "zoom_in": Rect2(869, 256, 115, 46),
 "hint": Rect2(744, 318, 240, 44), "snap": Rect2(744, 374, 240, 58)
}
const COMPARE = {
 "old": Rect2(744, 90, 240, 160), "retry": Rect2(744, 318, 240, 44),
 "keep": Rect2(744, 374, 240, 58)
}

static func buttons(game) -> Dictionary:
 match game.phase:
  "album": return ALBUM
  "aim": return AIM
  _: return COMPARE

static func hit(game, p: Vector2) -> String:
 if game.done:
  return ""
 var layout := buttons(game)
 for key in layout:
  if layout[key].has_point(p):
   if key.begins_with("pick") and game.results.has(int(key.right(1))):
    return ""
   return key
 if FRAME.has_point(p):
  if game.phase == "aim":
   return "frame"
  if game.phase == "compare":
   return "wipe"
 return ""

static func draw(h, game):
 var album = game.phase == "album"
 var split = game.phase == "compare" and game.split >= 0
 var old = album or (game.show_old and not split)
 var overlay = game.phase == "aim" and not old and game.ghost
 h.box(0, 0, 1000, 450, "102c31")
 h.box(728, 0, 272, 450, INK)
 h.box(6, 4, 720, 440, PAPER, 5)
 var picture = game.old_view if old else game.view
 h.ui.draw_texture_rect(picture.get_texture(), FRAME, false)
 if overlay:
  h.ui.draw_texture_rect(game.old_view.get_texture(), FRAME, false, Color(1, 1, 1, .38))
  _guides(h, game.review)
 if album:
  _album(h, game)
 elif game.phase == "aim":
  _meter(h, game.review)
  _aim(h, game)
 else:
  _meter(h, game.review)
  if split:
   _wipe(h, game)
  if game.flash > 0:
   h.ui.draw_rect(FRAME, Color(1, .98, .91, .7 * game.flash))
  _compare(h, game)
 var caption = game.site.title
 if game.phase == "aim":
  caption = game.hint_text
  if caption == "":
   caption = "Drag sideways to turn, up or down to zoom."
   if old:
    caption = "Study the landmarks, then return to the live view."
   elif game.review.score == 1000:
    caption = "Everything lines up. Take the shot!"
   elif overlay and game.review.visible < game.review.goals.size():
    caption = "Step or turn to bring all four landmarks into view."
   elif overlay:
    caption = "Move the white dots into the gold rings."
 elif game.phase == "compare":
  caption = game.site.change
 var tag = game.site.year if old else ("BLEND" if overlay else "NOW")
 if split:
  tag = "SPLIT"
 h.box(15, 413, 72, 25, "9c543b" if old else "24675f", 4)
 h.text(tag, 51, 425, 16, PAPER, 66)
 h.text(caption, 383, 425, 18, INK, 570)
 h.text("%02d" % (game.index + 1), 692, 425, 17, "966443", 38)

static func _button(h, game, key, label, primary=false, active=false):
 var r: Rect2 = buttons(game)[key]
 var down = key == game.pressed
 var guided = game.hint_level == 3 and label == game.hint_text
 var fill = GOLD if primary else (MINT if active else "32575a")
 var ink = INK if primary or active else PAPER
 var y = r.position.y + (2 if down else 0)
 var x = r.position.x
 var w = r.size.x
 var center = y + r.size.y * .5
 h.box(x, r.position.y + 3, w, r.size.y, "90613c" if primary else "0d262b", 11)
 h.box(x, y, w, r.size.y, PAPER if down else fill, 11)
 if guided and not down:
  h.box(x, y, w, r.size.y, GOLD, 11)
  h.box(x + 2, y + 2, w - 4, r.size.y - 4, fill, 9)
  ink = GOLD
 if down:
  ink = INK
 if primary:
  _camera(h, x + 33, center)
 h.text(label, x + w * .5 + (13 if primary else 0), center - 1, 21 if primary else 17, ink, w - (62 if primary else 11))

static func _camera(h, x, y):
 h.box(x - 14, y - 9, 28, 20, INK, 4)
 h.box(x - 7, y - 13, 14, 6, INK, 2)
 h.dot(x, y + 1, 7, PAPER)
 h.dot(x, y + 1, 5, "397571")
 h.dot(x - 1.5, y - 1, 1.6, PAPER)
 h.dot(x + 10, y - 5, 1.5, GOLD)

static func _album(h, game):
 h.text("Then & Now", MID, 28, 28, GOLD, 232)
 h.text("Choose an old photo.", MID, 64, 17, PAPER, 232)
 h.text("Recreate it with your camera.", MID, 87, 17, PAPER, 239)
 for i in 3:
  var key = "pick%d" % i
  var r: Rect2 = ALBUM[key]
  var y = r.get_center().y
  var site = _sites[i]
  var kept = game.results.has(i)
  var selected = i == game.index or game.pressed == key
  var fg = INK if selected else PAPER
  h.box(744, y - 30, 240, 60, PAPER if selected else "294d50", 8)
  # Perforations and the frame number follow each negative into the album.
  for x in [750, 973]:
   for j in 5:
    h.box(x, y + (j - 2) * 10 - 3, 5, 6, INK, 1)
  h.text(site.title, 835, y, 18, fg if not kept else PALE, 144)
  h.box(914, y - 15, 53, 30, MINT if kept else ("edcf96" if selected else INK), 5)
  h.text(str(game.results[i]) if kept else site.year, 940, y, 16, INK if kept else fg, 51)
 h.text("%d / 3 kept      %d pts" % [game.results.size(), game.score], MID, 345, 18, PALE, 234)
 _button(h, game, "start", "Find this view", true)

static func _meter(h, review):
 var count: int = review.goals.size()
 var color = MINT if review.matched == count else GOLD
 h.text("%d / 1000" % review.score, MID, 21, 23, color, 230)
 h.box(748, 41, 232, 6, "091f23", 3)
 h.box(748, 41, 232 * review.score / 1000.0, 6, color, 3)
 h.text("%d in view     %d of %d aligned" % [review.visible, review.matched, count], MID, 64, 16, PALE, 237)

static func _aim(h, game):
 _button(h, game, "old", "Live view" if game.show_old else "Old photo", false, game.show_old)
 _button(h, game, "ghost", "Overlay", false, game.ghost and not game.show_old)
 _button(h, game, "left", "Step left")
 _button(h, game, "right", "Step right")
 _button(h, game, "turn_left", "Turn left")
 _button(h, game, "turn_right", "Turn right")
 _button(h, game, "zoom_out", "Zoom out")
 _button(h, game, "zoom_in", "Zoom in")
 _button(h, game, "hint", ["Get a hint", "Another clue", "Guide me", "Hide guide"][game.hint_level])
 _button(h, game, "snap", "Take photo", true)

static func _guides(h, review):
 for i in review.goals.size():
  var goal: Vector2 = FRAME.position + review.goals[i] * FRAME.size
  var color = MINT if review.aligned[i] else GOLD
  # Rings are fixed on the print. The small live dots move with the lens.
  h.ui.draw_arc(goal, 14, 0, TAU, 36, Color("142628ba"), 5, true)
  h.ui.draw_arc(goal, 14, 0, TAU, 36, Color(color), 2.5, true)
  var point: Vector2 = FRAME.position + review.points[i] * FRAME.size
  if FRAME.has_point(point):
   h.dot(point.x, point.y, 5.5, "102428ce")
   h.dot(point.x, point.y, 3.5, MINT if review.aligned[i] else "ffffff")

static func _wipe(h, game):
 # Crop the source and destination equally so both images stay registered.
 var left = Rect2(FRAME.position, Vector2(FRAME.size.x * game.split, FRAME.size.y))
 var photo = game.old_view.get_texture()
 var region = Rect2(Vector2.ZERO, photo.get_size() * Vector2(game.split, 1))
 h.ui.draw_texture_rect_region(photo, left, region)
 var x = left.end.x
 var y = left.get_center().y
 h.line(x, left.position.y, x, left.end.y, "13292699", 5)
 h.line(x, left.position.y, x, left.end.y, PAPER, 2)
 h.dot(x, y, 17, INK)
 h.dot(x, y, 15, GOLD if game.pressed == "wipe" else PAPER)
 for side in [-1, 1]:
  for dy in [-5, 5]:
   h.line(x + 9 * side, y, x + 4 * side, y + dy, INK, 2.5)

static func _compare(h, game):
 var old = game.show_old and game.split < 0
 var preview = game.view if old else game.old_view
 h.box(744, 90, 240, 160, GOLD if game.pressed == "old" else PAPER, 6)
 h.ui.draw_texture_rect(preview.get_texture(), Rect2(752, 97, 224, 126), false)
 var other = "your shot" if old else game.site.year
 h.text("Tap to see " + other, MID, 235, 16, INK, 225)
 var label = "Try a closer match"
 if game.review.score == 1000:
  label = "Perfect match!"
 elif game.review.score >= 850:
  label = "Beautiful match!"
 elif game.review.score >= 600:
  label = "Almost there"
 h.text(label, MID, 271, 20, PAPER, 235)
 h.text("Drag the photo to compare", MID, 296, 16, PALE, 235)
 _button(h, game, "retry", "Adjust & retake")
 _button(h, game, "keep", "Finish album" if game.results.size() == 2 else "Keep photo", true)
