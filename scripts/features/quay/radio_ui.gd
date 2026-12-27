extends RefCounted

# All rectangles are local to the 1000 x 450 field. The desk owns the toolbar.
const INK = "193c42"
const PINE = "17675f"
const CREAM = "fff7df"
const GOLD = "ffcb62"
const PEACH = "ffad87"
const MINT = "bae6d2"
const LETTERS = ["A", "B", "C"]
const CENTERS = [110, 305, 500]
const DIAL = Rect2(630, 227, 350, 78)
const RADIO = Rect2(182, 51, 246, 105)
const BENCH = Rect2(0, 0, 610, 450)
const TOP = Rect2(630, 290, 350, 59)
const BOTTOM = Rect2(630, 367, 350, 60)
const REPLAY = Rect2(630, 290, 166, 59)
const ASK = Rect2(810, 290, 170, 59)
const SKIP = Rect2(630, 367, 99, 60)
const RETURN = Rect2(743, 367, 237, 60)
const STATION = 0.53
const BAND = 0.04

var tuning := 0.12
var _held := ""
var _origin := Vector2.ZERO
var _item := -1
var _was_selected := -1
var _was_angle := 0.0
var _was_tuning := 0.0
var _dragging := false
var _last_caption := ""
var _lines: Array[String] = []

func reset():
 _held = ""
 _dragging = false
 _item = -1
 _was_selected = -1
 _was_angle = 0.0
 _was_tuning = 0.0
 _origin = Vector2.ZERO
 _last_caption = ""
 _lines.clear()
 tuning = 0.12

func _slot(p):
 for i in 3:
  if Rect2(CENTERS[i] - 94, 158, 188, 237).has_point(p):
   return i
 return -1

func _hit(game, p):
 match game.phase:
  "ready":
   if BOTTOM.has_point(p): return "tune"
   if DIAL.has_point(p): return "dial"
   if RADIO.has_point(p): return "radio"
  "search":
   if _slot(p) >= 0: return "select"
   if RADIO.has_point(p) or REPLAY.has_point(p): return "replay"
   if ASK.has_point(p): return "ask"
   if SKIP.has_point(p): return "skip"
   if RETURN.has_point(p) and game.asked and game.selected >= 0: return "return"
  "confirm", "skip":
   if TOP.has_point(p): return "confirm"
   if BOTTOM.has_point(p): return "cancel"
  "wrong":
   if BOTTOM.has_point(p): return "cancel"
  "thanks", "skipped":
   if BOTTOM.has_point(p): return "next"
 return ""

# Selection and tuning are previews until the finger is lifted. Rolling back
# here also covers a second down or a host pause in the middle of a drag.
func _abort(game):
 if _held == "select" and _dragging:
  game.selected = _was_selected
  game.angle = _was_angle
 if _held in ["dial", "radio"]:
  tuning = _was_tuning
 _held = ""

func input(game, kind, p):
 if kind == "cancel":
  _abort(game)
  return
 if kind == "down":
  if _held != "":
   _abort(game)
   return
  _held = _hit(game, p)
  _origin = p
  _dragging = false
  _was_tuning = tuning
  _was_selected = game.selected
  _was_angle = game.angle
  _item = _slot(p)
  if _held == "dial":
   tuning = clampf((p.x - 655.0) / 300.0, 0.0, 1.0)
  return
 if _held == "" or kind not in ["move", "up"]: return
 var dx: float = p.x - _origin.x
 var dy: float = p.y - _origin.y
 if _held == "select":
  if not BENCH.has_point(p) or (not _dragging and absf(dy) > maxf(18, absf(dx))):
   _abort(game)
   return
  if absf(dx) > 6 or _dragging:
   _dragging = true
   game.act("select", _item)
   game.angle = _was_angle if _was_selected == _item else 0.0
   game.rotate_item(dx * PI / 160.0)
  elif _slot(p) != _item:
   _abort(game)
   return
 elif _held in ["dial", "radio"]:
  if absf(dy) > 55 or not Rect2(0, 0, 1000, 450).has_point(p):
   _abort(game)
   return
  if _held == "dial":
   tuning = clampf((p.x - 655.0) / 300.0, 0.0, 1.0)
  elif absf(dx) > 5 or _dragging:
   _dragging = true
   tuning = clampf(_was_tuning + dx / 180.0, 0.0, 1.0)
 elif _hit(game, p) != _held or _origin.distance_to(p) > 30:
  _abort(game)
  return
 if kind != "up": return
 var action := _held
 _held = ""
 if action in ["dial", "radio"]:
  if (action == "radio" and not _dragging) or absf(tuning - STATION) <= BAND:
   game.act("tune")
 elif action == "select" and not _dragging and _item == _was_selected:
  game.act("flip")
 else:
  game.act(action, _item)

func _button(h, rect: Rect2, action, label, fill, ink = INK):
 var inset := 3 if _held == action else 0
 h.btn(rect.position.x, rect.position.y + inset, rect.size.x, rect.size.y - inset,
     label, fill, ink, 21)

func _wrap(h, sentence: String, width: int) -> Array[String]:
 var lines: Array[String] = []
 var current := ""
 var delimiter := "" if not sentence.contains(" ") else " "
 for word in sentence.split(delimiter, false):
  var joined := word if current.is_empty() else current + delimiter + word
  if h.FONT.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > width:
   lines.append(current)
   current = word
  else:
   current = joined
 lines.append(current)
 return lines

func _caption(h, sentence: String, y: float):
 # Balance short subtitles once per line of dialogue, not once per frame.
 if h.has_method("localized"): sentence = h.localized(sentence)
 if sentence != _last_caption:
  _last_caption = sentence
  _lines = _wrap(h, sentence, 322)
  for width in range(306, 190, -16):
   var narrower := _wrap(h, sentence, width)
   if narrower.size() > _lines.size(): break
   _lines = narrower
 var spacing := 24 if _lines.size() >= 4 else 27
 for i in _lines.size():
  h.text(_lines[i], 805, y + (i - (_lines.size() - 1) * 0.5) * spacing, 20, INK, 326)

func _signal(h, x, y, elapsed, color):
 for i in 7:
  var length := 4.0 + (4 - absi(i-3)) * (2.8 + 2.3 * sin(elapsed * 9 + i * 1.45))
  h.box(x + 6*i - 2, y - length, 4, length*2, color, 2)

func _tuner(h):
 h.box(630, 66, 350, 280, CREAM, 20)
 h.text("Lost & Found", 805, 98, 28, PINE)
 h.text("Help three callers find their things.", 805, 137, 19, INK, 328)
 h.text("Read the report and ask for a clue.", 805, 164, 19, INK, 328)
 h.text("Match the place and the design.", 805, 191, 19, INK, 328)
 var locked := absf(tuning - STATION) <= BAND
 h.box(642, 221, 326, 83, INK, 13)
 h.text("%.1f FM" % (88 + 20 * tuning), 805, 241, 19, MINT if locked else CREAM)
 h.box(655 + 300 * (STATION - BAND), 259, 600 * BAND, 33, "357865", 6)
 for i in 41:
  var x := 655 + 7.5 * i
  h.line(x, 282, x, 264 if i % 5 == 0 else 273, MINT, 2)
 var needle := 655 + 300 * tuning
 h.box(needle-2, 260, 4, 30, GOLD, 2)
 h.dot(needle, 287, 5, GOLD)
 h.text("Slide to 98.6 FM or tap to tune in", 805, 324, 17, PINE, 320)
 _button(h, BOTTOM, "tune", "Tune in", GOLD)

func _broadcast(h, game):
 var call = game.report
 var heading = "Bay bulletin"
 var line = call.broadcast
 var accent = PINE
 var next_label := "Next call" if game.round_index < 2 else "Finish"
 match game.phase:
  "search":
   if game.replaying:
    heading = "Bulletin replay"
   elif game.asked:
    heading = call.caller + " says"
    line = call.reply
   _button(h, REPLAY, "replay", "Replay", MINT)
   _button(h, ASK, "ask", "Ask again" if game.asked else "Ask " + call.caller,
       MINT if game.asked else GOLD)
   _button(h, SKIP, "skip", "Skip", "38606a", CREAM)
   var enabled: bool = game.asked and game.selected >= 0
   var label: String = "Return item " + LETTERS[game.selected] if enabled else "Return item"
   _button(h, RETURN, "return", label, GOLD if enabled else "30515a", INK if enabled else "b4c7c5")
  "confirm":
   heading = "Check the tag"
   line = "Return item %s from the %s to %s?" % [
       LETTERS[game.selected], call.items[game.selected].place, call.caller]
   _button(h, TOP, "confirm", "Hand it over", GOLD)
   _button(h, BOTTOM, "cancel", "Keep looking", MINT)
  "skip":
   heading = "Skip this call?"
   line = "The station will keep looking for %s. You'll earn no points for this call." % call.caller
   _button(h, TOP, "confirm", "Skip call", PEACH)
   _button(h, BOTTOM, "cancel", "Keep looking", MINT)
  "wrong":
   heading = "Try again"
   accent = "9c4638"
   line = call.wrong
   h.text("This call is now worth %d pts" % game.Rules.points(game.mistakes), 805, 317, 20, PEACH, 346)
   _button(h, BOTTOM, "cancel", "Check again", GOLD)
  "thanks", "skipped", "done":
   if game.earned > 0:
    heading = call.caller + " says"
    line = call.thanks
    h.text("Returned!    +%d pts" % game.earned, 805, 317, 23, GOLD)
   else:
    heading = "Left on file"
    line = "The next shift will pick up %s's call." % call.caller
    h.text("Call skipped", 805, 317, 20, MINT)
   if not game.done:
    _button(h, BOTTOM, "next", next_label, GOLD)
 h.box(630, 66, 350, 204, CREAM, 20)
 h.dot(675, 108, 31, MINT if game.phase != "wrong" else PEACH)
 h.face(call.face, 675, 108, 59)
 h.text(heading, 812, 108, 23, accent, 201)
 _signal(h, 921, 108, minf(game.phase_clock, 1.7), accent)
 h.line(649, 148, 961, 148, "e3d6b9", 2)
 _caption(h, line, 207)

func _tags(h, game):
 var hint = "Tap an item or drag it sideways to turn it."
 match game.phase:
  "ready": hint = "Tap the radio to start your shift."
  "search":
   if game.selected >= 0:
    hint = "Tap the same item to flip it, or drag to turn." if game.asked else "Ask %s about the design." % game.report.caller
  "confirm": hint = "Check the place and the design."
  "skip", "skipped": hint = "Unclaimed items stay at the station."
  "wrong": hint = "You can review both clues and try again."
  "thanks", "done": hint = "Back with %s, safe and sound!" % game.report.caller if game.earned else "The shift is over."
 for i in 3:
  var x: int = CENTERS[i]
  var selected: bool = i == game.selected and game.phase not in ["skipped", "done"]
  var paper = CREAM
  if selected:
   paper = PEACH if game.phase == "wrong" else GOLD
   if game.earned > 0: paper = MINT
  h.box(x-88, 354, 176, 40, "14292e8c", 12)
  h.box(x-88, 351, 176, 40, paper, 12)
  h.dot(x-66, 371, 14, INK if selected else PINE)
  h.text(LETTERS[i], x-66, 371, 17, paper)
  h.text(game.report.items[i].place, x+16, 371, 18, INK, 132)
 h.box(12, 404, 586, 38, "102e37eb", 16)
 h.text(hint, 305, 423, 18, CREAM, 552)

func draw(h, game):
 var ready: bool = game.phase == "ready"
 var live: bool = not ready and not game.done
 h.box(14, 12, 119, 34, "162f39eb", 10)
 h.dot(32, 29, 6, "ff7057" if live else "afc6c7")
 h.text("ON AIR" if live else "OFF AIR", 83, 29, 16, CREAM)
 _tags(h, game)
 h.box(607, 0, 3, 450, "b17a4c")
 h.box(610, 0, 390, 450, "163c46")
 if ready:
  _signal(h, 644, 33, 0, PEACH)
  h.text("Bay Radio", 805, 33, 26, CREAM)
  _signal(h, 930, 33, 0, PEACH)
  _tuner(h)
 else:
  h.text("98.6 FM", 680, 33, 21, GOLD)
  h.text("Call %d / 3" % (game.round_index + 1), 806, 33, 19, CREAM)
  h.box(880, 14, 100, 38, "0e2c35", 16)
  h.text("%d pts" % game.score, 930, 33, 18, MINT)
  _broadcast(h, game)
