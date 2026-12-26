extends "res://scripts/features/lights/outing_panel.gd"
const Circuit=preload("res://scripts/features/lights/drive_circuit.gd")
const PAINTS=Circuit.Car.PAINTS
var circuit
var chase=false
const PNAMES = ["Coral", "Mint", "Sun", "Sky"]
const ROADS = [Rect2(48, 58, 760, 54), Rect2(48, 288, 760, 54), Rect2(48, 58, 56, 284), Rect2(752, 58, 56, 284), Rect2(398, 58, 52, 284), Rect2(48, 174, 402, 50)]
const SOLIDS = [Rect2(120, 122, 82, 42), Rect2(214, 122, 74, 42), Rect2(300, 122, 82, 42), Rect2(120, 236, 94, 42), Rect2(226, 236, 70, 42), Rect2(308, 236, 74, 42), Rect2(560, 168, 86, 62), Rect2(674, 140, 48, 44), Rect2(478, 224, 52, 40), Rect2(822, 34, 44, 44)]
const BCOLS = ["f2a488", "7ec8b5", "e8949e", "247574", "ecc16a", "c6a4d9", "73c2cf", "f0b47c", "d99b78", "fff7e5"]
const CPS = [Rect2(742, 165, 76, 65), Rect2(480, 278, 70, 74), Rect2(38, 170, 76, 65), Rect2(226, 48, 44, 74)]
var mode = "garage"
var trial = false
var cx = 240.0
var cy = 85.0
var ang = 0.0
var spd = 0.0
var steer = 0.0
var braking = false
var brake_t = 0.0
var touch_on = false
var lap_t = 0.0
var last_lap = 0.0
var run_laps = 0
var cp = 0
var bump_t = 0.0

var trace_at=0.
var replay=[]
var ghost=[]
var session_best=INF

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=6:return false
 for key in ["eng","grip","paint"]:
  if not Num.integer(d.get(key),0,3):return false
 if not Num.integer(d.get("best"),0,9999) or not Num.integer(d.get("laps"),0,9999):return false
 if d.best>0 and (d.best<40 or d.laps==0):return false
 return Num.integer(d.get("day"),0,s.day) and (d.day>0 or not d.laps)

func _sync(h):
 h.data.merge({"paint": 0, "eng": 0, "grip": 0, "best": 0, "laps": 0, "day": 0}, false)

func _reset_car():
 replay.clear()
 trace_at=0.
 hot.clear()
 cx = 240.0
 cy = 85.0
 ang = 0.0
 spd = 0.0
 steer = 0.0
 braking = false
 brake_t = 0.0
 touch_on = false
 lap_t = 0.0
 cp = 0
 bump_t = 0.0

func start(h):
 _sync(h)
 mode = "garage"
 _reset_car()

func mount(h,g):
 circuit=Circuit.new()
 circuit.start(h,g,self)

func release():
 if circuit:circuit.release()
 circuit=null

func suspend():
 hot.clear()
 brake_t=0.
 steer = 0.0
 braking = false
 touch_on = false
 if mode == "drive":
  mode = "pause"

func back(_h):
 hot.clear()
 if mode == "drive":
  suspend()
  return true
 if mode == "pause":
  mode = "garage"
  return true
 return false

func input(h,kind,p):
 if mode!="drive":
  super.input(h,kind,p)
  return
 if kind in ["up","cancel"]:
  steer=0.
  brake_t=0.
  braking=false
  touch_on=false
  return
 if kind=="down":
  if Rect2(757,8,130,44).has_point(p):
   chase=not chase
   return
  if Rect2(896,8,92,44).has_point(p):
   suspend()
   return
  touch_on=true
 if touch_on and kind in ["down","move"]:
  braking=p.x>=805 and p.y>=335
  if not braking:brake_t=0.
  steer=0.
  if p.x<=300 and p.y>=335:
   var axis=(p.x-140.)/64.
   if absf(axis)>=.12:steer=clampf(axis,-1.,1.)

func act(h, op, v):
 if op in ["paint","tune","drive","street"] and mode!="garage":return
 hot.clear()
 if op=="street":
  if h.action.is_valid() and ready(h,0):h.action.call("coast_drive",0)
 elif op == "paint":
  if typeof(v) != TYPE_INT or v < 0 or v > 3:
   return
  if int(h.data["paint"]) == v:
   h.toast("Already painted %s" % PNAMES[v])
   return
  if not ready(h, 10, 8):
   return
  h.sim.pay(8)
  h.sim.advance(10)
  h.data["paint"] = v
  h.sim.event("Painted the car %s at Coast Motors." % PNAMES[v])
  h.save()
  h.toast("Fresh %s coat!" % PNAMES[v])
 elif op == "tune":
  if v != "eng" and v != "grip":
   return
  var lv = int(h.data[v])
  if lv >= 3:
   h.toast("Already at max tune")
   return
  var cost = 18 + lv * 14
  if not ready(h, 15, cost):
   return
  h.sim.pay(cost)
  h.sim.advance(15)
  h.data[v] = lv + 1
  var nm = "speed" if v == "eng" else "handling"
  h.sim.event("Tuned car %s to Lv %d at Coast Motors." % [nm, lv + 1])
  h.save()
  h.toast("Tuned %s to Lv %d!" % [nm, lv + 1])
 elif op == "drive":
  if v != 0 and v != 1:
   return
  var is_t = v == 1
  var mins = 25 if is_t else 20
  var cost = 10 if is_t else 6
  if not ready(h, mins, cost):
   return
  h.sim.pay(cost)
  h.sim.advance(mins)
  if int(h.data["day"]) != h.s.day:
   h.data["day"] = h.s.day
   Daily.benefit(h.sim, {"fun": 6})
  h.sim.event("Ran coastal time trial laps at Coast Motors." if is_t else "Took a seaside cruise from Coast Motors.")
  h.save()
  ghost.clear()
  session_best=INF
  trial = is_t
  run_laps = 0
  last_lap = 0.0
  _reset_car()
  mode = "drive"
  h.toast("Time Trial! Hit all 4 gates" if is_t else "Free Drive! Enjoy the coast")
 elif op == "pause":
  suspend()
 elif op == "resume":
  if mode == "pause":
   mode = "drive"
 elif op == "restart":
  if mode == "pause":
   _reset_car()
   mode = "drive"
   h.toast("Lap restarted")
 elif op == "garage":
  suspend()
  mode = "garage"

func _on_road(x, y):
 var pt = Vector2(x, y)
 for r in ROADS:
  if r.has_point(pt):
   return true
 return false

func tick(h, dt):
 _physics(h,dt)
 if circuit:circuit.update(h,self)

func _physics(h,dt):
 if mode != "drive":
  return
 var step = clampf(dt, 0.0, 0.05)
 var eng = int(h.data["eng"])
 var grip = int(h.data["grip"])
 var top = 140.0 + eng * 18.0
 var turn = 2.45 + grip * 0.34
 var acc = 98.0 + eng * 16.0
 lap_t += step
 if bump_t > 0.0:
  bump_t = maxf(0.0, bump_t - step)
 if braking:
  brake_t += step
  if spd > 6.0:
   spd = maxf(0.0, spd - 260.0 * step)
  elif brake_t > 0.22:
   spd = maxf(-52.0, spd - 110.0 * step)
  else:
   spd = 0.0
 else:
  brake_t = 0.0
  var cap = top if _on_road(cx, cy) else top * (0.58 + grip * 0.05)
  if spd < cap:
   spd = minf(cap, spd + acc * step)
  else:
   spd = maxf(cap, spd - 120.0 * step)
 var dir = -1.0 if spd < -2.0 else 1.0
 var sf = clampf(absf(spd) / 64.0, 0.28, 1.0)
 ang += steer * turn * sf * dir * step
 cx += cos(ang) * spd * step
 cy += sin(ang) * spd * step
 var hit = false
 if cx < 24.0 or cx > 866.0 or cy < 36.0 or cy > 372.0:
  cx = clampf(cx, 24.0, 866.0)
  cy = clampf(cy, 36.0, 372.0)
  hit = true
 for r in SOLIDS:
  var nx = clampf(cx, r.position.x, r.end.x)
  var ny = clampf(cy, r.position.y, r.end.y)
  var dx = cx - nx
  var dy = cy - ny
  var d2 = dx * dx + dy * dy
  if d2 < 100.0:
   hit = true
   if d2 > 0.001:
    var dist = sqrt(d2)
    cx = nx + dx / dist * 10.2
    cy = ny + dy / dist * 10.2
   else:
    cy = r.position.y - 10.2
 if hit:
  spd *= 0.55
  bump_t = 0.3
 trace_at-=step
 if trace_at<=0:
  trace_at+=.075
  if trial and replay.size()<1800:replay.append(Vector3(cx,cy,ang))
 if CPS[cp].has_point(Vector2(cx, cy)):
  if cp < 3:
   cp += 1
  else:
   _finish_lap(h)
   cp = 0
   lap_t = 0.0

func _finish_lap(h):
 var tenths = clampi(int(round(lap_t * 10.0)), 40, 9999)
 last_lap = tenths / 10.0
 if trial and lap_t<session_best and replay.size()<1800:
  session_best=lap_t
  ghost=replay.duplicate()
 replay.clear()
 trace_at=0.
 run_laps += 1
 h.data["laps"] = mini(9999, int(h.data["laps"]) + 1)
 var best = int(h.data["best"])
 if trial and (best == 0 or tenths < best):
  h.data["best"] = tenths
  h.sim.event("Set a %.1fs lap record at Coast Motors!" % last_lap)
  h.save()
  h.toast("New best lap  %.1fs!" % last_lap)
 else:
  h.save()
  h.toast("Lap %d  /  %.1fs" % [run_laps, last_lap])

func _rot(x, y, ca, sa, lx, ly):
 return Vector2(x + lx * ca - ly * sa, y + lx * sa + ly * ca)

func _draw_car(h, x, y, a, col, sc):
 var ca = cos(a)
 var sa = sin(a)
 for along in [-8,8]:
  for side in [-7,7]:
   var wheel=_rot(x,y,ca,sa,along*sc,side*sc)
   h.line(wheel.x-4*ca*sc,wheel.y-4*sa*sc,wheel.x+4*ca*sc,wheel.y+4*sa*sc,"263144",4*sc)
 h.poly([_rot(x + 2, y + 3, ca, sa, -13 * sc, -7 * sc), _rot(x + 2, y + 3, ca, sa, 13 * sc, -7 * sc), _rot(x + 2, y + 3, ca, sa, 13 * sc, 7 * sc), _rot(x + 2, y + 3, ca, sa, -13 * sc, 7 * sc)], "193c4d44")
 h.poly([_rot(x, y, ca, sa, -13 * sc, -7 * sc), _rot(x, y, ca, sa, 13 * sc, -7 * sc), _rot(x, y, ca, sa, 13 * sc, 7 * sc), _rot(x, y, ca, sa, -13 * sc, 7 * sc)], col)
 h.poly([_rot(x, y, ca, sa, 2 * sc, -5 * sc), _rot(x, y, ca, sa, 8 * sc, -5 * sc), _rot(x, y, ca, sa, 8 * sc, 5 * sc), _rot(x, y, ca, sa, 2 * sc, 5 * sc)], "d6f1f5")
 h.poly([_rot(x, y, ca, sa, -7 * sc, -5 * sc), _rot(x, y, ca, sa, 2 * sc, -5 * sc), _rot(x, y, ca, sa, 2 * sc, 5 * sc), _rot(x, y, ca, sa, -7 * sc, 5 * sc)], "fff7e5aa")
 var hl1 = _rot(x, y, ca, sa, 12 * sc, -4 * sc)
 var hl2 = _rot(x, y, ca, sa, 12 * sc, 4 * sc)
 h.dot(hl1.x, hl1.y, 2.2 * sc, "ffefc2")
 h.dot(hl2.x, hl2.y, 2.2 * sc, "ffefc2")

func draw(h):
 hot.clear()
 if circuit:h.ui.draw_texture_rect(circuit.viewport.get_texture(),Rect2(0,0,1000,450),false)
 else:h.box(0,0,1000,450,INK)
 if mode == "garage":
  _draw_garage(h)
 elif mode == "drive":
  _draw_hud(h)
 else:
  _draw_pause(h)

func _draw_garage(h):
 var pt = int(h.data["paint"])
 var eng = int(h.data["eng"])
 var grip = int(h.data["grip"])
 var best = int(h.data["best"])
 var laps = int(h.data["laps"])
 h.box(16, 12, 326, 48, "193c4de6", 12)
 h.text("COAST MOTORS", 179, 28, 20, GOLD, 300)
 h.text("Seaside Circuit & Custom Garage", 179, 47, 14, MILK, 300)
 button(h,16,306,331,53,"Drive in town  ·  Park & walk","street",null,GOLD,19)
 h.box(16,371,573,66,"193c4dee",14)
 h.text("Circuit: automatic throttle. Hold left or right to steer.",301,389,17,MILK,551)
 h.text("Follow four gates. Only timed laps set records.",301,417,16,GOLD,551)
 h.box(604, 12, 380, 426, MILK, 16)
 h.box(604, 12, 380, 44, INK, 14)
 h.text("GARAGE & TUNING", 794, 34, 19, MILK, 340)
 h.box(618, 66, 352, 80, PAPER, 12)
 _draw_car(h, 676, 106, sin(h.time * 1.4) * 0.14, PAINTS[pt], 1.9)
 var rec = ("Best %.1fs  |  Laps %d" % [best / 10.0, laps]) if best > 0 else ("No record yet  |  Laps %d" % laps)
 h.text(rec, 845, 82, 13, INK, 224)
 h.text("Speed", 764, 105, 13, INK, 60)
 h.text("Grip", 764, 128, 13, INK, 60)
 for i in 4:
  h.box(804 + i * 38, 98, 32, 13, TEAL if i <= eng else "d8cbb3", 4)
  h.box(804 + i * 38, 121, 32, 13, CORAL if i <= grip else "d8cbb3", 4)
 h.text("Paint · $8 / 10m    Tune · 15m each", 794, 161, 15, TEAL, 340)
 for i in 4:
  var bx = 618 + i * 90
  button(h, bx, 174, 82, 44, PNAMES[i], "paint", i, PAINTS[i], 15)
  if i == pt:
   h.box(bx + 18, 221, 46, 5, INK, 3)
 var ec = 18 + eng * 14
 var gc = 18 + grip * 14
 var elab = "Speed MAX" if eng >= 3 else ("Speed +%d $%d" % [eng + 1, ec])
 var glab = "Grip MAX" if grip >= 3 else ("Grip +%d $%d" % [grip + 1, gc])
 button(h, 618, 238, 172, 48, elab, "tune", "eng", MINT if eng < 3 else PAPER, 15)
 button(h, 798, 238, 172, 48, glab, "tune", "grip", MINT if grip < 3 else PAPER, 15)
 button(h, 618, 302, 352, 54, "Free Drive  ·  20m  ·  $6", "drive", 0, TEAL, 18)
 button(h, 618, 368, 352, 54, "Time Trial  ·  25m  ·  $10", "drive", 1, GOLD, 18)

func _mini(h):
 h.box(821,64,163,81,"193c4dbc",12)
 for r in ROADS:h.box(822+r.position.x*.184,68+r.position.y*.18,r.size.x*.184,r.size.y*.18,"bde7d9b5",3)
 var m=CPS[cp].get_center()
 h.dot(822+m.x*.184,68+m.y*.18,6,GOLD)
 h.dot(822+cx*.184,68+cy*.18,4,CORAL)

func _draw_hud(h):
 if chase:_mini(h)
 if bump_t>0:h.box(0,0,1000,450,"ff986529")
 h.box(14, 8, 386, 42, "193c4de0", 12)
 var tag = "TRIAL" if trial else "CRUISE"
 var best = int(h.data["best"])
 var btxt = ("Best %.1fs" % (best / 10.0)) if best > 0 else "Best --"
 h.text("%s  |  %.1fs  |  Gate %d/4  |  %s" % [tag, lap_t, cp + 1, btxt], 207, 29, 14, MILK, 368)
 button(h,757,8,130,44,"Track view" if chase else "Chase view","view",null,MINT,16)
 button(h, 896, 8, 92, 44, "Pause", "pause", null, PAPER, 16)
 var lc = GOLD if steer < -0.12 else "193c4dd8"
 var rc = GOLD if steer > 0.12 else "193c4dd8"
 var bc = CORAL if braking else "193c4dd8"
 h.box(18, 356, 118, 82, lc, 14)
 h.text("< LEFT", 77, 397, 20, INK if steer < -0.12 else MILK, 110)
 h.box(144, 356, 118, 82, rc, 14)
 h.text("RIGHT >", 203, 397, 20, INK if steer > 0.12 else MILK, 110)
 h.box(846, 356, 136, 82, bc, 14)
 h.text("BRAKE", 914, 388, 20, INK if braking else MILK, 124)
 h.text("Hold to reverse", 914, 414, 14, INK if braking else MINT, 124)
 if run_laps>0:
  h.box(409,8,337,42,"193c4de0",12)
  caption(h)
 h.box(382, 394, 236, 36, "193c4dc8", 12)
 h.text("%d mph  |  Auto-Cruise" % int(absf(spd) * 0.45), 500, 412, 14, MILK, 224)

func caption(h):
 var rival="    Chase the ghost" if not ghost.is_empty() else ""
 h.text("Lap %d   /   %.1fs%s"%[run_laps,last_lap,rival],578,29,16,MINT,317)

func _draw_pause(h):
 h.box(0, 0, 1000, 450, "193c4d88", 0)
 h.box(310, 86, 380, 276, MILK, 16)
 h.box(310, 86, 380, 44, INK, 14)
 h.text("PAUSED", 500, 108, 20, MILK, 340)
 var info = "Time Trial" if trial else "Free Drive"
 h.text("%s  |  Lap %.1fs  |  Done %d" % [info, lap_t, run_laps], 500, 152, 15, INK, 340)
 button(h, 340, 176, 320, 48, "Resume Drive", "resume", null, TEAL, 18)
 button(h, 340, 234, 320, 48, "Restart Lap", "restart", null, GOLD, 18)
 button(h, 340, 292, 320, 48, "Return to Garage", "garage", null, CORAL, 18)
