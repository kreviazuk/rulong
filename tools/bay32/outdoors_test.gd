extends "res://tools/coast_test.gd"

# Exercise the shipping Coast registration, its menu and the live crowd.
# Do not inject trial hosts or force the flight / ocean showcase states.
const ROOTS = ["BayOcean", "BayFlights", "Bay32Traffic", "BaySeasons", "StreetLife"]
const CHESS = Vector2(94.2, -34.35)
const DT = .05
var outdoors
var captures = ""

func run():
 var flags = OS.get_cmdline_user_args()
 visual = "--visual" in flags
 if "--smoke" not in flags or "--coast" not in flags or (visual and DisplayServer.get_name() == "headless"):
  quit(2)
  return
 if visual:
  var size = DisplayServer.window_get_size()
  captures = ProjectSettings.globalize_path("user://outdoors-%dx%d/" % [size.x, size.y])
  if DirAccess.make_dir_recursive_absolute(captures) != OK:
   quit(2)
   return
  print("Outdoor views ", captures)
 seed(3205)
 g = load("res://main.tscn").instantiate()
 g.sim = g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace = false
 g.s.time = 720.
 f = g.venues.coast
 outdoors = f.outdoors
 check(g.testing and not g.sim.local and not g.slots and g.language.path == "", "memory only")
 check(g.page == f.PAGE and f.active and f.primary(g) == "cafe", "original entrance")
 if not _mounted():
  quit(1)
  return
 await _views()
 await _preferences()
 await _greet()
 await _lifecycle()
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))), "save round trip")
 for key in ["ocean", "air", "traffic", "seasons", "street"]:
  check(not g.s.extensions.get("lights", {}).has("bay32_" + key), "transient " + key)
 f.close(g)
 g.queue_free()
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Bay32 outdoors: ", checks, " checks, failures=", failed)
 quit(mini(failed, 1))

func _mounted():
 var present = true
 for path in ROOTS:
  var layer = f.stage.get_node_or_null(path)
  var single = layer != null and f.stage.find_children(path + "*", "Node3D", false, false).size() == 1
  check(single, "single " + path)
  present = present and single
 check(f.guide.NAMES.size() == 33 and f.stage.district.buildings.size() == 70, "original town")
 return present

func _draw(label = ""):
 for pass_index in (3 if visual else 1):
  g.ui.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)
 if visual and not label.is_empty():
  check(root.get_texture().get_image().save_png(captures + label + ".png") == OK, "capture " + label)
  var draws = f.stage.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
  check(draws > 0, "visible " + label)
  print("Outdoors ", label, " draws=", draws)

func _look(at, yaw, elevation = .02, zoom = 8.):
 f.point = at
 f.heading = yaw
 f.stage.orbit = yaw
 f.stage.elevation = elevation
 f.stage.zoom = zoom
 f.stage.update(0., at, yaw, false, true)
 f.tick(g, 0.)

func _clocks():
 return [outdoors.ocean.elapsed, outdoors.air.snapshot().position, outdoors.traffic.elapsed,
  outdoors.seasons.stats().clock]

func _views():
 f.show(g, "photo")
 _look(Vector2(-63., 52.), PI - .09)
 check(f.stage.can_stand(f.point, f.heading), "reachable bridge view")
 var before = _clocks()
 var car = outdoors.traffic.flow.cars[0].pose
 for i in 70:f.tick(g, DT)
 var after = _clocks()
 for i in before.size():check(before[i] != after[i], "moving layer " + str(i))
 check(outdoors.ocean.wildlife.surfaced > 0, "natural dolphin jump")
 check(outdoors.traffic.bridge.visible and car != outdoors.traffic.flow.cars[0].pose, "moving bridge traffic")
 check(outdoors.air.snapshot().phase == "taxi_out", "runway dispatch")
 check(is_equal_approx(after[0] - before[0], 70 * DT), "no duplicate update")
 await _draw("south")
 f.jump(g, 2)
 f.tick(g, DT)
 check(not outdoors.ocean.root.visible and f.stage.floated.size() == 10, "original sailing question")
 f.menu(g)
 g.activate(C + "settings")
 g.activate(C + "light:2")
 _look(Vector2(142.5, -26.), -PI * .5, -.048)
 f.tick(g, DT)
 var light = outdoors.traffic.lights.material
 check(outdoors.traffic.city.visible and light.get_shader_parameter("hour") == 2, "port after dark")
 check(outdoors.seasons.stats().state.weather == "Light rain" and light.get_shader_parameter("weather") == 1, "shared rain")
 await _draw("rain")
 f.menu(g)
 before = _clocks()
 for i in 4:f.tick(g, DT)
 check(before == _clocks(), "menu freeze")
 g.activate(C + "settings")
 g.activate(C + "light:0")
 f.tick(g, DT)
 check(not outdoors.traffic.city.visible and light.get_shader_parameter("hour") == 0, "daylight restored")
 f.preview = -1
 var real_time = g.s.time
 g.sky.preview = true
 g.sky.which = 3
 g.sky.period = 3
 g.sky.wet = true
 f.tick(g, DT)
 var winter = outdoors.seasons.stats().state
 check(winter.season == 3 and winter.weather == "Light snow", "winter preview")
 check(outdoors.traffic.city.visible and light.get_shader_parameter("weather") == 2, "winter harbour lights")
 check(f.stage.horizon.last_minute == g.sky.TIMES[3] and g.s.time == real_time, "preview clock only")
 await _draw("winter")
 g.sky.preview = false
 f.tick(g, DT)
 check(f.stage.horizon.last_minute == real_time and not outdoors.traffic.city.visible, "calendar restored")

func _preferences():
 f.menu(g)
 g.activate(C + "bay32")
 await _draw("options")
 await tap(C + "reduce_motion")
 check(f.reduced_motion, "motion preference")
 f.show(g, "options")
 for level in [0, 2]:
  var old = f.stage
  var east = old.get_node("CoastHorizon/East")
  var source = old.get_node("CoastHorizon/West").material_override
  g.activate(C + "level:" + str(level))
  check(old != f.stage and f.stage.quality == level, "quality rebuild " + str(level))
  check(east.material_override == source and old.horizon.materials.size() == 3, "restored skyline")
  await _draw()
  check(not is_instance_valid(old), "destroyed prior viewport")
  _mounted()
  check(outdoors.seasons.stats().state.reduced_motion, "reduced weather survives rebuild")
 f.show(g, "walk")
 var before = _clocks()
 f.tick(g, DT)
 check(before[3] == _clocks()[3] and before[0] != _clocks()[0], "still weather and moving sea")
 f.menu(g)
 g.activate(C + "bay32")
 g.activate(C + "reduce_motion")
 f.show(g, "walk")
 f.tick(g, DT)
 check(not f.reduced_motion and outdoors.seasons.stats().clock > before[3], "wind resumed")

func _meet():
 _look(CHESS + Vector2(.74, 2.65), .27, .30, 3.25)
 for i in 540:
  f.tick(g, DT)
  var event = outdoors.street.event
  if event.get("kind") != "chess" or event.phase != "live" or event.elapsed < 1.:continue
  for actor in event.actors:
   for side in 12:
    var angle = side * PI / 6.
    var at = actor.pos + Vector2(0., 1.86).rotated(angle)
    if not f.stage.can_stand(at, -angle):continue
    _look(at, -angle + .37, .30, 3.85)
    var item = outdoors.nearby(g, f)
    if not item.is_empty() and f.action(g) == item.id:return item
  break
 return {}

func _greet():
 var item = _meet()
 check(not item.is_empty(), "live public street action")
 if item.is_empty():return
 check(f.primary(g) == "" and item.label == "Ask who's ahead", "original action leaves room")
 check(f.stage._blocked(CHESS) and outdoors.street.ids.size() == 2, "board and two visitors")
 f.menu(g)
 g.activate(C + "language")
 f.back(g)
 check(outdoors.nearby(g, f).get("label") == "问问战况", "localized prompt")
 await _draw("chess")
 var boxes = g.hitboxes.filter(func(pair):return pair[1] == C + item.id)
 check(boxes.size() == 1 and g.hitboxes.size() == 2, "only clock and one street action")
 if boxes.size() != 1:return
 var at = boxes[0][0].get_center()
 check(g.get_hit(at) == C + item.id, "real touch target")
 var saved = g.s.duplicate(true)
 f.guide.destination = 1
 g.activate(C + item.id)
 check(f.action(g) == "stop" and outdoors.nearby(g, f).is_empty(), "navigation takes priority")
 f.guide.clear()
 touch(3, at, true)
 var cancel = InputEventScreenTouch.new()
 cancel.index = 3
 cancel.position = at
 cancel.canceled = true
 g._input(cancel)
 touch(3, at, false)
 check(g.tap_id == -1 and f.action(g) == item.id, "canceled press")
 touch(4, at, true)
 touch(4, at, false)
 check(g.message in ["一人赢了一局。当心那边的车！", "上局我赢了。这局就难说了。"], "localized reply")
 g.activate(C + item.id)
 check(outdoors.nearby(g, f).is_empty() and g.s == saved, "one reply, no settlement")
 await _draw("reply")
 for control in ["keyboard", "gamepad"]:
  # Walk away so the cast clears. Each new encounter has a fresh token.
  _look(f.STOPS[0][1], 0.)
  item = _meet()
  check(not item.is_empty(), "another encounter for " + control)
  if item.is_empty():continue
  var event
  if control == "keyboard":
   event = InputEventKey.new()
   event.keycode = KEY_ENTER
  else:
   event = InputEventJoypadButton.new()
   event.button_index = JOY_BUTTON_A
  event.pressed = true
  g.message = ""
  g._input(event)
  event.pressed = false
  g._input(event)
  check(g.message != "" and outdoors.nearby(g, f).is_empty(), "greeting via " + control)

func _lifecycle():
 var before = _clocks()
 touch(5, g.joy_origin(), true)
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 f.tick(g, DT)
 check(g.joystick_id < 0 and before == _clocks(), "app pause freezes clocks and clears inputs")
 check(outdoors.street.ids.is_empty() and not f.stage._blocked(CHESS), "pause returns visitors and clears board")
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 f.tick(g, DT)
 check(is_equal_approx(_clocks()[0] - before[0], DT), "resume without catch-up")
 var old = f.stage
 f.close(g)
 check(outdoors.street.actors.is_empty() and f.neighbors.crowd.pool.is_empty(), "empty visitor pool")
 for path in ROOTS:check(not old.has_node(path), "released " + path)
 await process_frame
 f.open(g)
 _mounted()
 check(outdoors.ocean.elapsed == 0. and outdoors.air.snapshot().phase == "parked", "fresh entry")
 await _draw()
