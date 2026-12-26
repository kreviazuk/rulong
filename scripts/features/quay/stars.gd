extends RefCounted

const Rules = preload("res://scripts/features/quay/stars_rules.gd")
const Art = preload("res://scripts/features/quay/stars_art.gd")
const Controls = preload("res://scripts/features/quay/stars_ui.gd")
const LEAD_IN = 3.0
const EPSILON = 0.0000001

var art
var controls = Controls.new()
var phase = "ready"
var clock = 0.0
var countdown = LEAD_IN
var elapsed = 0.0
var basket_x = 500.0
var score = 0
var combo = 0
var best_combo = 0
var done = false
var plan = []
var drops = []
var round_seed = 0
var _next_hit = 0
var _caught = {}

func mount(h, g):
 if art != null:
  release()
 art = Art.new()
 art.mount(h, g)
 restart()

func _clear_round():
 clock = 0.0
 countdown = LEAD_IN
 elapsed = 0.0
 done = false
 score = 0
 combo = 0
 best_combo = 0
 basket_x = 500.0
 _next_hit = 0
 _caught.clear()
 drops.clear()
 plan.clear()
 controls.reset()

func restart():
 _clear_round()
 phase = "ready"
 round_seed += 1
 plan = Rules.schedule(round_seed)
 if art != null:
  art.sync(self)

func release():
 if art != null:
  art.release()
  art = null
 _clear_round()
 phase = "released"
 round_seed = 0

func input(_h, kind, p):
 if art == null or done:
  return
 if controls.input(self, kind, p) and phase == "ready":
  phase = "countdown"

func draw(h):
 if art != null:
  art.draw(h)
  controls.draw(h, self)

func tick(_h, dt):
 if art == null or done or dt <= 0.0 or not is_finite(dt):
  return
 clock += dt
 controls.tick(dt)
 if phase == "ready":
  basket_x = Rules.move(basket_x, controls.target_x, dt)
 # Move during the warm-up, carrying any fraction of this frame into play.
 elif phase == "countdown":
  var warm_up = minf(dt, countdown)
  basket_x = Rules.move(basket_x, controls.target_x, warm_up)
  dt -= warm_up
  countdown -= warm_up
  if countdown < EPSILON:
   countdown = 0.0
   phase = "play"
 if phase == "play":
  _advance(dt)
 art.sync(self)

func _advance(dt):
 var start = elapsed
 elapsed = minf(start + dt, Rules.DURATION)
 if Rules.DURATION - elapsed < EPSILON:
  elapsed = Rules.DURATION

 # Resolve each crossing once, in order, even if the whole flight occurred
 # during this frame. The sweep needs the basket's *starting* position.
 while _next_hit < plan.size() and plan[_next_hit].hit <= elapsed:
  var item = plan[_next_hit]
  _next_hit += 1
  if Rules.caught(item, start, elapsed, basket_x, controls.target_x):
   _caught[item.id] = true
   var points = Rules.points(item.kind)
   score = clampi(score + points, 0, 999999)
   combo = combo + 1 if points > 0 else 0
   best_combo = maxi(combo, best_combo)
   controls.feedback(item, points, combo, elapsed - item.hit)
  elif item.kind != "moon":
   combo = 0
 basket_x = Rules.move(basket_x, controls.target_x, elapsed - start)

 drops.clear()
 if elapsed == Rules.DURATION:
  phase = "done"
  done = true
  controls.reset()
  return
 # Uncaught toys fall past the rim. Their hit cannot fire a second time.
 for item in plan:
  if elapsed < item.birth or _caught.has(item.id):
   continue
  var y = Rules.y_at(item, elapsed)
  if y <= 500.0:
   drops.append({"id": item.id, "kind": item.kind, "x": item.x, "y": y})
