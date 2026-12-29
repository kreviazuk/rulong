extends SceneTree
const Atlas=preload("res://tools/atlas_helper.gd")

# A disposable disk slot exercises the same save hooks as the regular game.
# Both modes use the original town map to walk to the open station door.
const Host = preload("res://tools/bay35/bus/host.gd")
const Slots = preload("res://scripts/features/life_slots.gd")
const Position = preload("res://scripts/features/coast_position.gd")
const DT = 1.0 / 30.0
const STREET = "screen/coast/"
var slot := ""
var checks := 0
var failed := 0
var visual := false
var errors := Errors.new()
var g
var f
var h
var a:
 get: return h.activity
var speech := []
var _held := {}

class Errors extends Logger:
 var found := false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
   found = true

func _init():
 run.call_deferred()

func run():
 var auto := "--auto" in OS.get_cmdline_user_args()
 if not await open_game(auto): return
 if not auto:
  print("Seaside Station | Enter the station, then choose the bus timetable. F8 quits.")
  return
 g.set_process(true)
 if await board():
  check(await trip(true,true),"complete rain service with a re-approach")
  tap("bus:exit")
  await frames()
  check(not a and h.available() and g.is_processing() and g.is_processing_input(),"restore live street")
  if await board():
   check(a.menu and not a.paused,"new timetable after leaving a finished trip")
   key(KEY_ESCAPE,true)
   key(KEY_ESCAPE,false)
   await frames()
   check(not a and h.available(),"keyboard return from re-entry")
   var start = f.point
   key(KEY_S,true)
   await frames(6)
   key(KEY_S,false)
   check(f.point != start,"walk away from the door")
 await finish("Bus play")

func open_game(auto):
 var args := OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast. For --visual use a graphical display.")
  quit(2)
  return false
 OS.add_logger(errors)
 seed(3531)
 slot = "user://qa-bus-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
 var paths = Slots.new(slot)
 for path in [slot, paths.other, paths.selector]:
  for suffix in ["",".bak",".writing"]:
   if FileAccess.file_exists(path+suffix):
    quit(2)
    return false
 await launch(auto)
 if not await arrive():
  await finish("Bus startup")
  return false
 if not auto: g.set_process(true)
 return true

func launch(auto):
 g = load("res://main.tscn").instantiate()
 g.set_meta("bay35_outdoor_trial", true)
 g.sim = Slots.new(slot).open_life()
 root.add_child(g)
 g.set_process(false)
 f = g.venues.coast
 var layer := CanvasLayer.new()
 layer.layer = 8
 g.add_child(layer)
 h = Host.new()
 layer.add_child(h)
 h.setup(g,auto)
 await frames()
 check(g.testing and g.sim.local and g.sim.is_solo() and g.sim.path == slot and g.language.path == "","temporary slot and language")
 check(f.integrated and f.guide.NAMES.size() == 33 and g.sim.valid(g.s),"original coast and life state")

func arrive():
 if f.mode == "home":
  f.leave_home(g)
  await frames()
 if not check(is_instance_valid(f.stage) and not h.available(),"start outside the station"): return false
 g.s.pace = false
 for action in ["menu","guide"]:
  if not await street_tap(STREET+action): return false
 _focus_for_street_input()
 if not await Atlas.choose(self,14):return false
 if not check(f.guide.destination == 14 and not h.available(),"route only, no boarding from map"): return false
 for i in 2600:
  if f.guide.destination < 0: break
  g._process(.065)
  if i%160 == 159: await process_frame
 for i in 20: g._process(.045)
 g.sim.save()
 await frames()
 var point = f.guide.goal(f.stage.district,14)
 return check(g.sim.saved and h.available() and f.point.distance_to(point) < .26 and g.s.extensions.has(Position.KEY),"saved at actual door 14")

func unload():
 h.leave()
 f.close(g)
 g.queue_free()
 await frames()

func finish(label):
 await unload()
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix): DirAccess.open("user://").remove(slot+suffix)
 check(not errors.found,"no script, load or shader errors")
 OS.remove_logger(errors)
 print(label," checks=",checks," failures=",failed)
 quit(mini(failed,1))

func check(ok,label):
 checks += 1
 if not ok:
  failed += 1
  printerr("FAIL ",label)
 return ok

func frames(count := 3):
 for i in count:
  await process_frame
  # Off-screen runs also need CanvasItem._draw to build actual hit boxes.
  RenderingServer.force_draw(false)

# A second desktop game window can defocus the scripted player during
# startup. Coast consumes every event while its companion controller is
# paused. Restore normal input for scripted street events only. Neither
# activity suspension nor manual input passes through this test helper.
func _focus_for_street_input():
 if not a and not h.menu and f.companions.paused:
  print("Restore game focus for street input")
  g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)

func key(code,down):
 _focus_for_street_input()
 var e := InputEventKey.new()
 e.keycode = code
 e.pressed = down
 root.push_input(e,true)

func touch(index,p,down,cancel := false):
 _focus_for_street_input()
 var e := InputEventScreenTouch.new()
 e.index = index
 e.position = p
 e.pressed = down
 e.canceled = cancel
 root.push_input(e,true)

func target(id):
 if a: return a.hot.get(id,Rect2())
 if h.menu: return h.zones.get(id,Rect2())
 for pair in g.hitboxes:
  if pair[1] == id and g.get_hit(pair[0].get_center()) == id: return pair[0]
 return Rect2()

func center(id):
 var box = target(id)
 check(box.has_area() and Rect2(Vector2.ZERO,h.size).encloses(box),"visible button "+id)
 return box.get_center()

func tap(id):
 var p = center(id)
 if not target(id).has_area(): return false
 touch(2,p,true)
 touch(2,p,false)
 return true

# Original clock, map and hall buttons use main.gd's input handler, as in
# coast_test.gd. Wait for the actual hit target, not a frame-count guess.
func wait_button(id):
 for i in 10:
  if target(id).has_area(): return true
  g.ui.queue_redraw()
  h.queue_redraw()
  await frames(1)
 printerr("No hit for ",id," mode=",f.mode," page=",g.page," available=",g.hitboxes.map(func(row): return row[1]))
 return check(false,"missing "+id)

func street_tap(id):
 if not await wait_button(id): return false
 _focus_for_street_input()
 var p = center(id)
 for down in [true,false]:
  var event := InputEventScreenTouch.new()
  event.index = 1
  event.position = p
  event.pressed = down
  g._input(event)
 await frames(1)
 return true

func board():
 if not await wait_button(Host.DOOR) or not tap(Host.DOOR): return false
 if not await wait_button(Host.BOARD): return false
 if not check(h.menu and h.zones.has(Host.HALL),"station options include the original hall"): return false
 if not tap(Host.BOARD): return false
 await frames()
 if not check(a != null and a.menu and a.hot.has("bus:night") and a.hot.has("bus:day"),"day and night timetable"): return false
 speech.clear()
 a.speaker = func(line): speech.append(line)
 return true

# Maintain real independent touch IDs throughout a leg. No state or pose is
# written by the automated driver. Only the fixed tick is accelerated.
func _hold(id,index,down):
 if down == _held.has(id): return
 if down:
  _held[id] = center("bus:"+id)
  touch(index,_held[id],true)
 else:
  touch(index,_held[id],false)
  _held.erase(id)

func pedals(gas := false,brake := false,right := false):
 _hold("gas",5,gas)
 _hold("brake",6,brake)
 _hold("right",4,right)

func advance(seconds):
 for i in ceili(seconds/DT): h.advance(DT)

func observe(_label): pass
func check_handoff(_b): pass
func recovery_locked(): return not a.hot.has("bus:recover")
func check_loading(_b): pass

func answer():
 var b = a.shift
 await frames(1)
 if not check(b.question >= 0 and b.answer in b.choices,"rider chooses a station on the current line"): return false
 if not tap("bus:answer:"+str(b.answer)): return false
 await frames(1)
 return check(b.question < 0,"request accepted")

func service():
 var b = a.shift
 var index = b.index
 await frames(1)
 if not tap("bus:door"): return false
 if not check(b.phase == "open","doors unlocked at "+str(index)): return false
 for i in 300:
  if b.phase == "ready": break
  if b.question >= 0:
   if not await answer(): return false
  h.advance(DT)
  if i == 32: await check_loading(b)
 if not check(b.phase == "ready","everyone aboard or clear of the door"): return false
 await frames(1)
 if not tap("bus:door"): return false
 check_handoff(b)
 advance(.75)
 await frames(1)
 return check(b.phase == "done" or (b.phase == "drive" and b.index > index),"single departure at "+str(index))

func drive_leg(aim := true,overshoot := false):
 var b = a.shift
 var braking := false
 var seen := false
 var checked_miss := false
 for i in 900:
  if b.question >= 0:
   pedals()
   if not await answer(): return false
   continue
  if b.pending or b.missed:
   pedals()
   if b.missed and b.speed <= .001: break
   if b.missed and not checked_miss:
    check(recovery_locked(),"no immediate jump during emergency stop")
    checked_miss = true
   h.advance(DT)
   continue
  if braking and b.speed <= .001: break
  if b.needed and not overshoot and b.distance <= b.braking_distance+.25: braking = true
  var steer = aim and b.needed and b.distance < 14.0 and b.offset < .52
  pedals(not braking,braking,steer)
  h.advance(DT)
  if b.index == 3 and aim and not seen and b.s > b.route.stops[2].s + 8.0:
   seen = true
   await observe("bend")
  if b.index == 2 and not b.pending and b.question < 0 and not seen and b.distance < 12.5:
   seen = true
   await observe("approach")
  if i%48 == 47: await process_frame
 pedals()
 if aim and not overshoot:
  check(not b.docked and recovery_locked(),"hold still before opening without a false re-approach")
 if overshoot: check(checked_miss,"observed deceleration after missed stop")
 advance(.65)
 await frames(1)
 print("Stop ",b.index," distance=",snappedf(b.distance,.01)," offset=",snappedf(b.offset,.01)," speed=",b.speed," docked=",b.docked)
 if not aim or overshoot: return check(not b.docked,"deliberately missed the platform")
 return check(b.docked and b.needed,"normal service stop "+str(b.index))

func trip(night,correction := false,overshoot := false):
 if not tap("bus:night" if night else "bus:day"): return false
 await frames()
 var b = a.shift
 if not check(not a.menu and b.route.night == night and b.index == 0,"line choice"): return false
 advance(.65)
 await observe("ready")
 var served := []
 for n in b.route.stops.size():
  if b.phase == "done": break
  if n > 0:
   if (correction and n == 1) or (overshoot and n == 2):
    var wide = n == 1
    if not await drive_leg(false,not wide): return false
    if not check(b.missed != wide and b.speed == 0.0,"wide or overshot, stopped safely"): return false
    await observe("wide" if wide else "missed")
    if not tap("bus:recover"): return false
    await frames(1)
    if not check(not b.missed and b.distance > 1.1 and b.speed == 0.0,"second approach before the same stop"): return false
   if not await drive_leg(): return false
  served.append(b.index)
  if not await service(): return false
 print("Trip night=",night," served=",served," result=",b.score)
 await observe("result")
 return check(b.phase == "done" and served == [0,2,3,4,5],"skip the empty square only and finish")
