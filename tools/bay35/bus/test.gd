extends "res://tools/bay35/bus/play.gd"

const Route = preload("res://scripts/features/bay35/bus/route.gd")
const Shift = preload("res://scripts/features/bay35/bus/rules/shift.gd")
const Roads = preload("res://scripts/features/coast_motor_roads.gd")
const Words = preload("res://scripts/features/bay35/bus/feedback/words.tres")
const SHOTS = ["station","timetable","boarding-zh","request-zh","cab-zh","wide-zh","night-zh","result-zh","day-low","bakery-low"]
var output := ""
var shots := []
var peak := 0
var station := {}
var saw_change := false

func run():
 visual = "--visual" in OS.get_cmdline_user_args()
 if not await open_game(true): return
 if visual:
  var size = DisplayServer.window_get_size()
  output = "res://docs/screenshots/bay35/bus/%dx%d/" % [size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) == OK,"screenshot directory")
 _rules()
 check(await _sessions(),"real inputs through three qualities")
 if visual:
  check(shots == SHOTS,"complete visual evidence "+str(shots))
  print("Screens ",output," shots=",shots.size()," peak sampled draws=",peak)
 if not failed:
  await _restart()
  await _original()
 await finish("Bus test")

func _rules():
 check(Words.requests.size() >= 12 and Words.requests.has("The stop after the bakery, please."),"English relative stop")
 var lines := {}
 for line in Words.requests:
  check(not lines.has(line) and line != Words.line(line,true),"distinct bilingual request")
  lines[line] = true
 for night in [false,true]:
  var road = Route.new(night)
  var ids := []
  var last := -1.0
  for stop in road.stops:
   ids.append(stop.id)
   check(stop.s > last and Roads.road(stop.pos),"ordered road stop "+str(stop.id))
   if stop.id in f.stage.district.ENTRIES:
    check(stop.platform.distance_to(f.stage.district.door(stop.id)) < 1.6,"platform at the original address")
   last = stop.s
  check(ids == [14,-1,15,2,4,10],"five public stops plus one private marker")
  var previous = road.pose(0.)
  var safe := true
  for i in range(1,ceili(road.length * 4.0)):
   var p = road.pose(i * .25)
   if not Roads.road(p.pos) or previous.pos.distance_to(p.pos) > .251 or absf(angle_difference(p.yaw,previous.yaw)) > .1:
    safe = false
   previous = p
  check(safe,"lane is continuous and stays on the real asphalt")
  var b = Shift.new()
  b.reset(road)
  check(not b.act("bus:door"),"wait until stationary")
  for i in 20: b.step(DT,0.,false,false)
  check(b.docked and b.aligned(b.pos,b.yaw),"first platform")
  b.yaw += PI
  check(not b.act("bus:door") and not b.aligned(b.pos,b.yaw),"reverse approach rejected")
  b.yaw -= PI
  check(not b.aligned(b.pos - Roads.right(b.yaw),b.yaw),"front door too far from platform")
  var distances := []
  for hz in [30,120]:
   b.reset(road)
   for i in hz: b.step(1./hz,0.,false,false)
   check(b.act("bus:door") and b.act("bus:answer:"+str(b.answer)),"accept boarding request")
   for i in 5*hz: b.step(1./hz,0.,false,false)
   check(b.act("bus:door"),"close before brake trial")
   for i in hz: b.step(1./hz,0.,false,false)
   for i in 2*hz: b.step(1./hz,0.,true,false)
   check(b.speed > 0. and not b.act("bus:door") and b.door == 0.,"moving door interlock")
   var before = b.s
   var predicted = b.braking_distance
   for i in 2*hz: b.step(1./hz,0.,false,true)
   check(b.speed == 0. and absf(b.s-before-predicted) < .02,"stopping distance at "+str(hz))
   distances.append(b.s-before)
  print("Brake night=",night," 30/120 Hz metres=",distances)
  check(absf(distances[0]-distances[1]) < .001,"frame independent braking")
 check(Route.new().stops[2].pos.distance_to(Route.new(true).stops[2].pos) > 28.,"different park approaches")

func _pose():
 return [f.point,f.heading,f.lens_state.duplicate(true),f.pending_position,g.pos,g.page,f.mode,
  f.stage.orbit,f.stage.elevation,f.stage.zoom,f.stage.cam.global_transform,
  f.stage.family.family[0].body.global_transform,f.stage.traffic.cars[0].body.global_transform]

func _views():
 return g.find_children("*","SubViewport",true,false).size()

func _modes():
 var out := []
 for v in [f.stage.viewport,f.stage.reflection]:
  if is_instance_valid(v): out.append(v.render_target_update_mode)
 return out

func _saved():
 return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func _enter(quality):
 if f.quality != quality:
  f.quality = quality
  f.rebuild(g)
  g.ui.queue_redraw()
  await frames()
 g.sim.save()
 station = {"pose":_pose(),"modes":_modes(),"nodes":get_node_count(),"views":_views(),
  "s":g.s.duplicate(true),"checkpoint":_saved().extensions[Position.KEY]}
 check(f.stage.quality == quality and h.available(),"station at quality "+str(quality))
 if not await board(): return false
 print("Mounted q=",quality," nodes=",station.nodes," -> ",get_node_count()," views=",station.views," -> ",_views())
 check(a.field.size == root.get_visible_rect().size,"canvas follows aspect ratio")
 check(_views() == station.views+1 and a.viewport.own_world_3d,"single isolated viewport")
 check(not g.is_processing_input() and not g.is_processing(),"normal inputs suspended")
 check(_modes().all(func(x): return x == SubViewport.UPDATE_DISABLED),"street and reflection frozen")
 return true

func _leave(how):
 var old = a
 var view = old.viewport
 if how == "back":
  g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  h.focus_event(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  await frames(1)
 elif how == "key":
  key(KEY_ESCAPE,true)
  key(KEY_ESCAPE,false)
 else: tap("bus:exit")
 check(not a,"return via "+how)
 if a: h.leave()
 old.release()
 await frames()
 print("Return ",how," nodes=",get_node_count()," views=",_views())
 check(not is_instance_valid(view) and get_node_count() == station.nodes and _views() == station.views,"no extra nodes after repeated release")
 check(h.available() and _pose() == station.pose and _modes() == station.modes,"same station, camera, traffic, and render modes")
 check(g.s == station.s and _saved().extensions[Position.KEY] == station.checkpoint,"clock, inventory, career, learning and checkpoint unchanged")
 check(g.is_processing_input() and g.tap_id < 0 and g.joystick_id < 0 and g.held.is_empty(),"clear pointers before return")
 key(KEY_W,true)
 check(g.held.has("up"),"walking input restored")
 key(KEY_W,false)

func _sessions():
 var p = center(Host.DOOR)
 touch(1,p,true)
 touch(1,p,false,true)
 check(not h.menu and g.room < 0 and h.available(),"canceled station tap")
 tap(Host.DOOR)
 if not await wait_button(Host.CLOSE): return false
 await capture("station")
 tap(Host.CLOSE)
 await frames(1)
 check(h.available() and not h.menu and g.is_processing_input(),"close secondary menu")
 for q in [2,0,1]:
  if not await _enter(q): return false
  if q == 2:
   await capture("timetable")
   tap("bus:language")
   check(g.language.chinese,"actual language toggle")
  if q == 0:
   g.toggle_language()
   h.advance(DT)
   check(not g.language.chinese,"English restored through game")
   tap("bus:mute")
  saw_change = false
  if not await trip(q != 0,q == 2,q == 2): return false
  var b = a.shift
  check(saw_change and b.correct_count == 4 and b.delivered == 4 and b.onboard == 0,"honour all destinations")
  check(b.recovered == (2 if q == 2 else 0) and b.wrong_count == (1 if q == 2 else 0),"count mistakes only once")
  check(b.skipped == 1 and b.history.size() == b.route.stops.size(),"only empty station skipped")
  check(b.score.total > 0 and b.score.total <= 100 and b.score.service == (88 if q == 2 else 100),"service scoring")
  if q == 0: check(speech.is_empty(),"entire trip muted")
  if q == 2:
   var score = b.score.duplicate()
   check(not b.act("bus:door") and b.score == score,"no repeat settlement")
   tap("bus:retry")
   await frames()
   check(not a.menu and b.index == 0 and b.history.is_empty() and b.wrong_count == 0,"restart clears only the shift")
  if q == 1:
   tap("bus:lines")
   await frames()
   check(a.menu and a.hot.has("bus:day") and a.hot.has("bus:night"),"change line after a completed trip")
  await _leave(["back","key","tap"][q])
 return true

func answer():
 var b = a.shift
 var line = Words.requests[b.question]
 check(a.last_line == line and not a.hot.has("bus:door"),"caption retains the English request and locks the door")
 check(not b.act("bus:door"),"cannot depart while waiting for a decision")
 if not a.muted:
  check(not speech.is_empty() and speech.back() == line,"simulated speech matches subtitle")
  var n = speech.size()
  tap("bus:repeat")
  check(speech.size() == n+1 and speech.back() == line,"repeat current request")
 if b.phase == "drive":
  saw_change = true
  check(b.index == 2 and b.speed == 0.,"passenger rings between stops")
  if f.quality == 2:
   await capture("request-zh")
   var question = b.question
   var wrong = b.choices.filter(func(k):return k != b.answer)[0]
   tap("bus:answer:"+str(wrong))
   check(b.question == question and b.wrong_count == 1 and b.message == "wrong","wrong station preserves the request")
 if line == "The stop after the bakery, please.":
  check(b.route.stops[b.answer-1].id == 4 and b.route.stops[b.answer].id == 10,"resolve relative request on this line")
  await capture("bakery-low")
 return await super.answer()

func check_loading(b):
 var location = b.s
 key(KEY_W,true)
 h.advance(DT)
 key(KEY_W,false)
 check(b.s == location and b.speed == 0. and b.door > .99,"no driving through open doors")
 if b.alighting:
  check(b.service < 1. and not b.act("bus:door") and not b.closing,"do not close on an alighting passenger")
 if b.index == 0 and f.quality == 2: await capture("boarding-zh")

func recovery_locked():
 return super.recovery_locked() and not a.shift.act("bus:recover")

func check_handoff(b):
 check(b.closing and not b.act("bus:door"),"double departure ignored")
 key(KEY_SPACE,true)
 key(KEY_SPACE,false)

func _controls():
 var b = a.shift
 var right = center("bus:right")
 var gas = center("bus:gas")
 var brake = center("bus:brake")
 touch(3,right,true)
 touch(7,gas,true)
 check(a.controls.axis() > 0 and a.controls.gas(),"two independent thumbs")
 var drag := InputEventScreenDrag.new()
 drag.index = 7
 drag.position = brake
 drag.relative = brake - gas
 root.push_input(drag,true)
 check(a.controls.brake() and not a.controls.gas() and a.controls.axis() > 0,"slide to brake")
 touch(7,brake,false,true)
 check(a.controls.axis() > 0 and not a.controls.brake(),"cancel only second finger")
 touch(7,gas,true)
 var before = [b.s,b.speed,b.yaw,b.phase]
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 advance(1.0)
 check(a.paused and not a.controls.gas() and a.controls.axis() == 0 and before == [b.s,b.speed,b.yaw,b.phase],"pause clears two fingers and freezes time")
 check(a.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"no hidden rendering")
 check(_pose() == station.pose and _saved().extensions[Position.KEY] == station.checkpoint,"pause keeps station location")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_RESUMED)
 touch(7,gas,false)
 touch(3,right,false)
 check(not a.paused and a.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS,"resume after both interruptions")
 a.input(h,"down",right)
 check(a.controls.axis() > 0,"single pointer adapter")
 a.input(h,"cancel",right)
 check(a.controls.axis() == 0,"single pointer cancellation")
 for down in [true,false]:
  var e := InputEventMouseButton.new()
  e.device = 0
  e.button_index = MOUSE_BUTTON_LEFT
  e.position = center("bus:view")
  e.pressed = down
  root.push_input(e,true)
 check(a.cockpit,"mouse switches to cockpit")
 key(KEY_C,true)
 key(KEY_C,false)
 check(not a.cockpit,"keyboard returns to chase camera")

func observe(label):
 match label:
  "ready":
   if f.quality == 0:
    check(a.muted,"mute button")
   if f.quality == 2: _controls()
  "approach":
   if f.quality == 2 and a.shift.recovered == 0:
    tap("bus:view")
    await capture("cab-zh")
    tap("bus:view")
  "wide":
   check(not a.shift.act("bus:door"),"parallel but too far from curb")
   await capture("wide-zh")
   tap("bus:map")
   var where = a.shift.s
   check(a.guide and a.hot.has("bus:repeat") and a.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"timetable and caption review")
   advance(.5)
   tap("bus:map")
   check(not a.guide and a.shift.s == where,"resume at identical spot")
  "missed": check(not a.shift.act("bus:door"),"cannot open past the sign")
  "bend":
   if f.quality == 0: await capture("day-low")
   if f.quality == 2: await capture("night-zh")
  "result":
   if f.quality == 2: await capture("result-zh")

func capture(label):
 if not visual: return
 await frames()
 var image = root.get_texture().get_image()
 check(image != null and image.get_size() == DisplayServer.window_get_size() and image.save_jpg(output+label+".jpg",.94) == OK,"capture "+label)
 shots.append(label)
 if not a: return
 var view = a.viewport
 var draws = view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var shadow = view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var primitives = view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 peak = maxi(peak,draws+shadow)
 print("Render ",label," q=",f.quality," size=",view.size," nodes=",get_node_count()," visible=",draws," shadow=",shadow," primitives=",primitives)
 check(draws > 0 and primitives > 0,"3D geometry "+label)

func _restart():
 if not await _enter(1): return
 tap("bus:night")
 await frames()
 advance(.65)
 if not await service(): return
 pedals(true,false,true)
 advance(1.5)
 check(a.shift.speed > 1.0 and a.shift.s > 1.,"cold restart test during motion")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_PAUSED)
 check(a.paused and _saved().extensions[Position.KEY] == station.checkpoint,"background save keeps station during motion")
 _held.clear()
 await unload()
 await launch(true)
 if f.mode == "home":
  f.leave_home(g)
  await frames()
 if not check(is_instance_valid(f.stage),"outdoor stage after resume"): return
 check(g.sim.source == "primary" and h.available() and f.point.is_equal_approx(station.pose[0]),"cold restart at door 14")
 check(is_equal_approx(f.stage.orbit,station.checkpoint.lens[0]) and is_equal_approx(f.stage.zoom,station.checkpoint.lens[2]),"restored street lens")
 check(g.sim.valid(_saved()) and _saved().extensions[Position.KEY] == station.checkpoint,"valid original position on disk")

func _original():
 # Existing actions are exercised after the no-writes comparison. Only the
 # original fare command is expected to spend cash in this disposable slot.
 for action in [STREET+"menu",STREET+"short_ride","screen/learning/switch"]:
  if not await street_tap(action): return
 check(g.venues.learning.street == f.ride and target("screen/learning/pick:2").has_area(),"Ben's cab request and original ride choice")
 key(KEY_ESCAPE,true)
 key(KEY_ESCAPE,false)
 await frames()
 if not await wait_button(Host.DOOR) or not tap(Host.DOOR): return
 if not await wait_button(Host.HALL): return
 tap(Host.HALL)
 await frames()
 check(g.room == 14 and g.venues.visit.active() and not a,"original station interior")
 if not await street_tap("visit_job"): return
 check(g.page == "screen/jobs" and g.venues.screens.jobs.run.get_object().selected == "taxi","taxi interview")
 if not await street_tap("back"): return
 if not await street_tap("ride"): return
 if not await wait_button("bus:4"): return
 check(g.page == "map" and g.ride and target("bus:4").has_area(),"original transit map")
 var cash = g.s.cash
 if not await street_tap("bus:4"): return
 await frames()
 check(g.room < 0 and g.nearest() == 4 and g.s.cash == cash-3,"original bus reaches bakery for $3")
