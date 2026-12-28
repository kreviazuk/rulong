extends "play.gd"

const Pilot = preload("res://scripts/features/bay35/rov/rules/pilot.gd")
const Book = preload("res://scripts/features/dive_book.gd")
const Position = preload("res://scripts/features/coast_position.gd")
const OUTPUT = "res://docs/screenshots/bay35/rov/"
var out = ""
var quality = 1
var old = {}
var anchor = {}
var peak = 0
var shots = []
var wrist_home = Vector3.ZERO
var jaw_open = 0.0
var item_home = Vector3.ZERO
var screws = Vector2.ZERO
var camera_pose = Transform3D.IDENTITY

func run():
 visual = "--visual" in OS.get_cmdline_user_args()
 if not await open_game(true): return
 if visual:
  var size = DisplayServer.window_get_size()
  out = OUTPUT + "%dx%d/" % [size.x, size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) == OK, "evidence directory")
 _physics()
 # A non-empty valid album, awarded compass and fish record protect against
 # accidental resets which an empty slot would not detect.
 g.s.extensions.dive = {"dates":[1,1,1,1,1,1,1,1,1], "compass":1}
 g.s.extensions.pastimes = {"casts":7, "landed":4, "fish":{"1":45,"3":81}}
 g.sim.save()
 check(g.sim.valid(g.s) and g.sim.saved and Book.claimed(g.s), "valid prior dive and catch")
 old = _legacy(g.s)
 anchor = _stored().extensions[Position.KEY]
 if check(await _sessions(), "three complete trips and emergency drill"):
  await _restart()
 if visual:
  print("ROV evidence path=", out, " shots=", shots, " peak sampled draw calls=", peak)
  check(shots.size() >= 8, "both languages, multiple views and low quality")
 await finish("ROV test")

func _physics():
 var pilot = Pilot.new()
 var state = pilot.begin()
 check(state.targets.size() >= 6 and state.cargo.is_empty(), "six recoverable objects")
 var zones = {}
 for item in state.targets:
  var probe = pilot.begin()
  probe.pos = item.pos + Vector3(0, Pilot.DROP, Pilot.ARM)
  pilot.scan(probe)
  check(pilot.collect(probe, item.id) == "ok", "accessible target " + item.id)
  zones[item.zone] = true
 check(zones.size() >= 3, "three regions")
 var start = state.pos
 check(pilot.check(state, "case") == "scan", "no recovery without a ping")
 pilot.scan(state)
 var data = pilot.bearing(state, "case")
 check(state.pos == start and data.distance > 6. and absf(data.angle) < .001, "relative range and direction")
 check(pilot.collect(state, "case") == "blocked" and state.cargo.is_empty(), "wreck blocks long reach")
 state.hold = true
 pilot.step(state, 4., Vector4(0,0,1,0))
 check(state.contact and state.pos.z >= 4.82 - .001 and state.pos.z < 4.9, "no tunnelling through wreck")
 state = pilot.begin()
 pilot.scan(state)
 state.pos = Vector3(0,1.15,1.55)
 state.obstacles.append({"kind":"hull", "box":AABB(Vector3(-.25,0,.58), Vector3(.5,1.6,.025))})
 check(pilot.collect(state, "case") == "blocked" and state.cargo.is_empty(), "thin occluder inside grasp radius")
 state.obstacles.pop_back()
 var fish = state.fish
 state.fish = Vector3(0,.72,.37)
 check(pilot.collect(state, "case") == "fish" and state.cargo.is_empty(), "exclude marine life in jaws")
 state.fish = fish
 state.yaw = .39
 check(pilot.check(state, "case") == "aim", "heading tolerance")
 state.yaw = 0.
 state.pos.y += .46
 check(pilot.check(state, "case") == "depth", "vertical tolerance")
 state.pos.y -= .46
 state.spin = .2
 check(pilot.check(state, "case") == "fast", "relative claw speed includes rotation")
 state.spin = 0.
 check(pilot.collect(state, "case") == "ok" and pilot.collect(state, "case") == "duplicate", "one award per object")
 state.cargo.append_array(["camera", "radio"])
 check(pilot.collect(state, "lamp") == "full" and state.cargo.size() == 3, "basket capacity")
 for fps in [20,30,60,120]:
  var drifting = pilot.begin()
  var holding = pilot.begin()
  holding.hold = true
  for i in fps * 2:
   pilot.step(drifting, 1./fps, Vector4.ZERO)
   pilot.step(holding, 1./fps, Vector4.ZERO)
  check(drifting.pos.x > .36 and drifting.pos.y > start.y and holding.pos == start, "current, buoyancy and station keeping at %d Hz" % fps)
  check(holding.battery < drifting.battery, "trim consumes extra charge")
 var light = pilot.begin()
 var heavy = pilot.begin()
 heavy.cargo.append_array(["case","camera","lamp"])
 for boat in [light, heavy]:
  pilot.step(boat, .6, Vector4(1,0,0,0))
  var speed = boat.vel.x
  pilot.step(boat, .08, Vector4.ZERO)
  check(boat.vel.x > boat.current.x and boat.vel.x < speed, "inertial braking")
 check(heavy.pos.x < light.pos.x and heavy.pos.y < light.pos.y and heavy.battery < light.battery, "payload changes trim and power")

func _legacy(record):
 return JSON.parse_string(JSON.stringify([record.cash, record.extensions.dive.dates, record.extensions.dive.compass,
  record.extensions.pastimes, record.extensions.get("lights", {}), record.book]))

func _stored():
 return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func _verify_save(label):
 var data = _stored()
 check(data.extensions[Position.KEY] == anchor and _legacy(data) == old, label + " preserved anchor, wallet, photos, compass, fish, learning and lights")
 check(g.sim.valid(data) and _legacy(g.s) == old, label + " valid save and unchanged live records")

func _views():
 return g.find_children("*", "SubViewport", true, false).size()

func _pose():
 var stage = f.stage
 return [f.point, f.heading, stage.orbit, stage.elevation, stage.zoom, stage.cam.global_transform,
  f.lens_state.duplicate(), f.pending_position, g.page, f.mode, g.room]

func _render():
 var modes = []
 for v in [f.stage.viewport, f.stage.reflection, h.p.stage.view]:
  if is_instance_valid(v): modes.append(v.render_target_update_mode)
 return modes

func _sessions():
 for level in [1,2,0]:
  quality = level
  if f.quality != quality:
   f.quality = quality
   f.rebuild(g)
   await frames()
  if g.language.chinese != (level == 0):
   g.toggle_language()
   # The real toggle clears the previous language's hitboxes synchronously.
   await frames()
  if not await menu(): return false
  if level == 1:
   await observe("station")
   var entry = h.station.get_center()
   touch(4, entry, true)
   touch(4, entry, false, true)
   check(not a and h.available(), "canceled entry")
  var pose = _pose()
  var state = g.s.duplicate(true)
  var modes = _render()
  var before = [get_node_count(), _views()]
  if not await enter(): return false
  var mounted = [get_node_count(), _views()]
  _layouts()
  _geometry()
  check(_views() == before[1] + 1 and a.s.quality == level, "one additional viewport at selected quality")
  check(_render().all(func(m): return m == SubViewport.UPDATE_DISABLED), "freeze all three background views")
  check(not g.is_processing_input() and not g.is_processing(), "suspend outer controls")
  if not await trip(): return false
  if level == 2 and not await _radio(): return false
  if level == 0 and not await _emergency(): return false
  var prev = a
  var vp = weakref(a.vp)
  if level == 2: g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  else: tap("exit")
  if not check(not a, "leave via touch or device back"): return false
  prev.release()
  await frames()
  var after = [get_node_count(), _views()]
  print("ROV quality=", level, " [nodes, viewports] ", before, " -> ", mounted, " -> ", after)
  check(before == after and vp.get_ref() == null, "idempotent release, no surviving scene")
  check(g.is_processing_input() and h.available() and _pose() == pose and _render() == modes, "restore camera, preview and input")
  check(g.s == state, "entire life unchanged after dive")
  g.sim.save()
  _verify_save("exit q%d" % level)
  for button in ["dive","cast","tide","watersports:rent"]:
   check(g.hitboxes.any(func(row): return row[1] == P + button), "keep " + button)
  if level == 1:
   if not await original(P + "dive"): return false
   check(g.page == g.venues.dive.PAGE and g.venues.dive.mode == "swim" and not h.available(), "original snorkeling route")
   if not await original("back"): return false
  if not await original(P + "back"): return false
  check(g.page == f.PAGE and f.action(g) == "pastime", "close original panel to beach")
 return true

func _focus(event):
 g._notification(event)
 h.focus_event(event)

func controls():
 if quality != 1: return
 var left = center("stick")
 var right = center("up")
 var move = Vector2(0,-46)
 touch(5,left,true)
 drag(5,left+move,move)
 touch(7,right,true)
 check(a.panel.axes().z > .95 and a.panel.axes().y == 1., "surge with one finger, rise with another")
 touch(7,right,false,true)
 check(a.panel.axes().z > .95 and a.panel.axes().y == 0., "cancel leaves other contact active")
 touch(5,left,false,true)
 check(a.panel.axes() == Vector4.ZERO, "cancel both fingers")
 var echo = a.s.focus
 tap("next")
 check(a.s.focus != echo, "choose second echo")
 tap("next")
 check(a.s.focus == echo, "choose first again")
 var count = h.spoken.size()
 tap("repeat")
 check(h.spoken.size() == count + 1 and h.spoken.back() == a.panel.line(a.s), "repeat English cue into silent recorder")
 tap("mute")
 tap("repeat")
 check(a.s.muted and h.spoken.size() == count + 1, "muted replay never speaks")
 var old_line = a.panel.line(a.s)
 tap("language")
 check(g.language.chinese and a.panel.line(a.s) == old_line, "Chinese UI keeps English line")
 tap("language")
 check(not g.language.chinese, "return to English")
 var snapshot = [a.s.time, a.s.pos, a.s.battery]
 touch(6, right, true)
 key(KEY_D, true)
 _focus(Node.NOTIFICATION_APPLICATION_PAUSED)
 _focus(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 _focus(Node.NOTIFICATION_APPLICATION_RESUMED)
 advance(.5)
 check(a.paused and a.vp.render_target_update_mode == SubViewport.UPDATE_DISABLED, "remain frozen during partial resume")
 check([a.s.time,a.s.pos,a.s.battery] == snapshot and a.panel.axes() == Vector4.ZERO, "input reset, clock, battery and pose frozen")
 _verify_save("background")
 _focus(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(not a.paused and a.vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "foreground resume")
 touch(6,right,false)
 key(KEY_D,false)
 press(KEY_ESCAPE)
 check(a.paused, "keyboard pause")
 tap("pause")
 check(not a.paused and a.panel.axes() == Vector4.ZERO, "single-finger resume")
 await frames()

func _emergency():
 tap("retry")
 await frames()
 if not check(a.s.phase == "check" and a.s.cargo.is_empty() and a.s.trail.is_empty(), "retry clears local data"): return false
 tap("mission")
 check(a.s.mission != "case", "select a new expedition")
 press(KEY_ENTER)
 if not check(until(func(): return a.s.phase == "dive", 4.), "relaunch via keyboard"): return false
 # Simulate sustained load by running the same controller in quarter-second
 # chunks. No changes to battery, switches or position outside the controls.
 key(KEY_D, true)
 key(KEY_R, true)
 for i in 500:
  if a.s.phase != "dive": break
  h.advance(.25)
 key(KEY_D, false)
 key(KEY_R, false)
 if not check(a.s.low and a.s.phase == "return" and a.s.battery <= 5., "low-power automatic ascent"): return false
 if not check(until(func(): return a.s.phase == "report", 5.) and a.s.cargo.is_empty(), "safe empty return"): return false
 await frames()
 await observe("low-power")
 return true

func _restart():
 # Re-enter, suspend in mid-dive and dispose of the process-level game
 # without any manual settlement. The next instance must read the beach.
 if not await menu() or not await enter(): return
 tap("launch")
 if not check(until(func(): return a.s.phase == "dive", 4.), "re-enter for cold restart"): return
 drive(KEY_D, 1.6)
 _focus(Node.NOTIFICATION_APPLICATION_PAUSED)
 _verify_save("mid-dive restart")
 await unload()
 if not await load_game(true): return
 var street = anchor.street
 check(g.sim.source == "primary" and f.point.is_equal_approx(Vector2(street[0], street[1])) and f.action(g) == "pastime", "cold launch at original beach")
 check(is_equal_approx(f.stage.orbit,anchor.lens[0]) and is_equal_approx(f.stage.zoom,anchor.lens[2]), "cold launch with street camera")
 _verify_save("cold launch")
 key(KEY_W, true)
 check(g.held.has("up"), "street accepts movement again")
 key(KEY_W, false)

func observe(id):
 if a: _animation(id)
 if not visual: return
 var keep = [["sonar","lift","report","low-power"],["station","check","sonar"],["bypass","cockpit","claw","stowed","report","reef"]]
 if id not in keep[quality]: return
 await frames()
 var name = ["low-zh","medium-en","high-en"][quality] + "-" + id
 var calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var triangles = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 peak = maxi(peak, calls)
 print("ROV ", name, " draws=", calls, " primitives=", triangles, " nodes=", get_node_count(), " views=", _views())
 var image = root.get_texture().get_image()
 if check(image != null and image.save_jpg(out + name + ".jpg",.95) == OK, "capture " + name):
  shots.append(name)

func _layouts():
 var panel = Host.ROV.Hud.new()
 var sample = a.s.duplicate(true)
 var total = 0
 for pixels in [Vector2(1544,696), Vector2(1024,768)]:
  # project.godot uses 1000x500, canvas_items, aspect expand.
  sample.size = pixels / minf(pixels.x / 1000., pixels.y / 500.)
  var area = Rect2(Vector2.ZERO, sample.size)
  for zh in [false, true]:
   sample.chinese = zh
   for screen in ["check", "dive", "paused", "report"]:
    sample.paused = screen == "paused"
    sample.phase = "dive" if sample.paused else screen
    panel.layout(sample)
    var visible = []
    check(not panel.rectangles.is_empty(), "layout for " + screen)
    for id in panel.rectangles:
     var rect: Rect2 = panel.rectangles[id]
     var label = "%s q%d %s %s" % [pixels, quality, screen, id]
     check(area.encloses(rect) and minf(rect.size.x,rect.size.y) >= 44., "visible touch area " + label)
     check(not visible.any(func(other): return other.intersects(rect)), "separate controls " + label)
     visible.append(rect)
     total += 1
 print("ROV layouts q=", quality, " 1544x696 / 1024x768, EN/ZH button checks=", total)

func _triangles(mesh):
 var count = 0
 for i in mesh.get_surface_count():
  var arrays = mesh.surface_get_arrays(i)
  if arrays.is_empty(): continue
  var indices = arrays[Mesh.ARRAY_INDEX]
  count += (indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
 return count

func _geometry():
 # All instantiated geometry, before frustum culling. This is not a GPU
 # performance counter. The visual runner samples frame draw calls separately.
 var parts = a.vp.find_children("*", "MeshInstance3D", true, false)
 var clouds = a.vp.find_children("*", "MultiMeshInstance3D", true, false)
 var tris = 0
 for part in parts: tris += _triangles(part.mesh)
 var instanced = 0
 for cloud in clouds:
  instanced += _triangles(cloud.multimesh.mesh) * cloud.multimesh.instance_count
 print("ROV geometry q=", quality, " mesh_instances=", parts.size(), " triangles=", tris,
  " multimeshes=", clouds.size(), " instanced_triangles=", instanced,
  " frame_draw_calls=", "see visual samples" if visual else "N/A (headless)")
 check(parts.size() > 10 and tris > 1000, "actual 3D scene meshes")
 check(a.vp.get_camera_3d() != null and a.vp.own_world_3d, "independent underwater camera")

func _radio():
 tap("retry")
 await frames()
 for i in 2: tap("mission")
 if not check(a.s.mission == "radio" and "west" in a.panel.line(a.s), "choose the western reef clue"): return false
 tap("launch")
 if not check(until(func(): return a.s.phase == "dive", 4.), "reef descent"): return false
 tap("hold")
 drive(KEY_A, 6.)
 drive(KEY_W, 3.65)
 key(KEY_R, true)
 advance(.23)
 key(KEY_R, false)
 advance(.62)
 tap("scan")
 if not check(a.s.zone == 1 and a.s.focus == "radio" and a.s.ready == "ok", "align above the ledge " + str(a.s.pos)): return false
 await observe("reef")
 tap("grab")
 advance(2.4)
 tap("return")
 if not check(until(func(): return a.s.phase == "report", 5.), "reef report"): return false
 return check(a.s.cargo == ["radio"] and a.s.mission == "radio", "second mission, different manifest")

# Measure actual transforms as well as the rule state. An instant inventory
# mutation, a static arm or a camera switch that only changes text must fail.
func _animation(id):
 var sub = a.ocean.sub
 var sample = sub.samples["case"]
 match id:
  "sonar":
   screws = Vector2(sub.wheels[0].rotation.z, sub.wheels[1].rotation.z)
  "bypass":
   check(not is_equal_approx(screws.x, sub.wheels[0].rotation.z) and not is_equal_approx(screws.y, sub.wheels[1].rotation.z), "both screws turning")
  "cockpit":
   wrist_home = sub.wrist.position
   jaw_open = sub.fingers[0].rotation.y
   item_home = sample.global_position
   camera_pose = a.ocean.camera.global_transform
  "claw":
   check(not a.ocean.camera.global_transform.is_equal_approx(camera_pose), "move camera to arm")
   var midway = (_pad_at(sub, 0) + _pad_at(sub, 1)) * .5
   var handle = sample.to_global(Vector3(0, .23, 0))
   check(sub.wrist.position.z < wrist_home.z - .50 and midway.distance_to(handle) < .10, "extend to the handle")
   check(midway.y < sub.root.to_global(wrist_home).y and sample.to_local(sub.wrist.global_position).y > .23, "pads descend while wrist stays above case")
   check(sample.global_position.is_equal_approx(item_home), "sample stays put before contact")
  "contact", "lift", "swing", "deposit":
   check(absf(jaw_open - sub.fingers[0].rotation.y) > .3 and is_equal_approx(sub.fingers[0].rotation.y, -sub.fingers[1].rotation.y), "opposing jaws close")
   if id == "lift": check(sample.global_position.distance_to(item_home) > .12, "sample rises away from the shelf")
   # The test uses real pad and handle surfaces, not the wrist origin or
   # inventory flags. Check both sides even while the stowed prop scales.
   var left = _pad_at(sub, 0)
   var right = _pad_at(sub, 1)
   var left_error = left.distance_to(sample.to_global(Vector3(-.09, .23, 0)))
   var right_error = right.distance_to(sample.to_global(Vector3(.09, .23, 0)))
   check(maxf(left_error, right_error) < .001, "pad contact within 1 mm at %s (%f, %f)" % [id, left_error, right_error])
   check(((left + right) * .5).distance_to(sample.to_global(Vector3(0, .23, 0))) < .001, "centered handle during " + id)
  "stowed":
   var local = sub.root.to_local(sample.global_position)
   check(sub.wrist.position.is_equal_approx(wrist_home) and is_equal_approx(sub.fingers[0].rotation.y, jaw_open), "wrist retracts and jaws reopen")
   check(absf(local.x) < .32 and local.y > .18 and local.y < .53 and local.z > .08 and local.z < .54, "case inside basket " + str(local))

func _pad_at(sub, index):
 var inset = .018 if index == 0 else -.018
 return sub.fingers[index].to_global(Vector3(inset, 0, -.215))
