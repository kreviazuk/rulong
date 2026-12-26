extends RefCounted

# One visit to the studio. Only the outer desk records the final score.
const Rules = preload("res://scripts/features/quay/radio_rules.gd")
const Art = preload("res://scripts/features/quay/radio_art.gd")
const UI = preload("res://scripts/features/quay/radio_ui.gd")

var art
var ui = UI.new()
var rng = RandomNumberGenerator.new()
var reports: Array = []
var round_index := 0
var report: Dictionary = {}
var score := 0
var done := false
var clock := 0.0
var phase := "ready"
var phase_clock := 0.0
var selected := -1
var angle := 0.0
var _flip_start := -1.0
var _flip_from := 0.0
var asked := false
var replaying := false
var mistakes := 0
var earned := 0

func mount(h, g):
 if art != null:
  release()
 var minutes := 720.0
 if h.s is Dictionary:
  minutes = float(h.s.get("time", minutes))
 art = Art.new()
 art.mount(g)
 art.setup(minutes < 360.0 or minutes >= 1140.0)
 restart()

func release():
 if art != null:
  art.release()
  art = null
 _reset([])

func restart():
 if art != null:
  _reset(Rules.deal(rng))

func _reset(batch: Array):
 reports = batch
 score = 0
 done = false
 clock = 0.0
 round_index = 0
 _open_case("ready")

func _open_case(start_phase: String):
 ui.reset()
 report = {} if reports.is_empty() else reports[round_index]
 selected = -1
 angle = 0.0
 _flip_start = -1.0
 _flip_from = 0.0
 asked = false
 replaying = false
 mistakes = 0
 earned = 0
 _enter(start_phase)

func _enter(value: String):
 phase = value
 phase_clock = 0.0

func draw(h):
 if art == null:
  return
 art.tuning = ui.tuning if phase == "ready" else UI.STATION
 art.sync(report.items, selected, _view_angle(), phase, clock)
 art.paint(h)
 ui.draw(h, self)

func tick(_h, dt):
 if art == null or done or phase == "ready":
  return
 clock += dt
 phase_clock += dt

func input(_h, kind, p):
 if art != null and not done:
  ui.input(self, kind, p)

func rotate_item(delta: float):
 if phase == "search" and selected >= 0:
  _flip_start = -1.0
  angle = wrapf(angle + delta, -PI, PI)

func _view_angle() -> float:
 var elapsed := clock - _flip_start
 if elapsed >= 0.28:
  return angle
 return lerp_angle(_flip_from, angle, smoothstep(0.0, 0.28, elapsed))

func act(action: String, index: int = -1):
 if art == null or done:
  return
 match phase:
  "ready":
   if action == "tune":
    _enter("search")
  "search":
   match action:
    "select":
     if index >= 0 and index < report.items.size() and index != selected:
      selected = index
      angle = 0.0
      _flip_start = -1.0
    "flip":
     if selected >= 0:
      _flip_from = _view_angle()
      _flip_start = clock
      angle = PI if absf(angle) < PI * 0.5 else 0.0
    "ask":
     asked = true
     replaying = false
     phase_clock = 0.0
    "replay":
     replaying = true
     phase_clock = 0.0
    "return":
     if asked and selected >= 0:
      _enter("confirm")
    "skip":
     _enter("skip")
  "confirm", "skip":
   if action == "cancel":
    _enter("search")
   elif action == "confirm":
    if phase == "skip":
     _enter("skipped")
    elif Rules.matches(report, report.items[selected]):
     earned = Rules.points(mistakes)
     score += earned
     _enter("thanks")
    else:
     mistakes += 1
     _enter("wrong")
  "wrong":
   if action == "cancel":
    _enter("search")
  "thanks", "skipped":
   # Keep the last caller's response readable until the player leaves it.
   if action == "next":
    if round_index + 1 == reports.size():
     done = true
     _enter("done")
    else:
     round_index += 1
     _open_case("search")
