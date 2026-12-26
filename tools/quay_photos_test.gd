extends SceneTree

# -s tools/quay_photos_test.gd -- --smoke --coast [--visual]
# -s tools/quay_photos_test.gd -- --play  (standalone, no household or map)
const Desk = preload("res://scripts/features/lights/desk.gd")
const Photos = preload("res://scripts/features/quay/photos.gd")
const Rules = Photos.Rules
const UI = Photos.UI
const MOVES = {
 "Step left": "left", "Step right": "right", "Turn left": "turn_left",
 "Turn right": "turn_right", "Zoom in": "zoom_in", "Zoom out": "zoom_out"
}

# Mimic the outer 50-unit bar, one active pointer and suspension. No Life
# instance is created and no player files are opened, even in --play.
class Host extends Node2D:
 var h = Desk.new()
 var manual = false
 var stopped = false
 var finger = -1
 var draws = 0

 func _ready():
  h.s = {"cash": 42, "time": 713, "extensions": {"other": {"best": 71}}}
  h.ui = self
  h.game = Photos.new()
  h.game.mount(h, self)
  center()
  get_viewport().size_changed.connect(center)
  set_process(manual)
  set_process_input(manual)

 func center():
  position = ((get_viewport_rect().size - Vector2(1000,500)) * 0.5).round() + Vector2(0,50)
  queue_redraw()

 func suspend(value):
  h.event("cancel", Vector2.ZERO)
  finger = -1
  stopped = value
  queue_redraw()

 func touch(id, kind, point):
  var p = point - position
  if kind == "down" and finger == -1:
   if manual and p.y >= -50 and p.y < 0:
    if p.x >= 0 and p.x < 120:
     h.game.release()
     get_tree().quit()
    elif p.x >= 760 and p.x < 880:
     suspend(not stopped)
    elif p.x >= 880 and p.x < 1000:
     suspend(false)
     h.game.restart()
    return
   if not stopped and Desk.FIELD.has_point(p):
    finger = id
  if finger != id or stopped: return
  if kind in ["up","cancel"]: finger = -1
  h.event(kind, p)
  queue_redraw()

 func _input(e):
  if e is InputEventScreenTouch:
   touch(e.index, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position)
  elif e is InputEventScreenDrag:
   touch(e.index, "move", e.position)
  elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
   touch(99, "down" if e.pressed else "up", e.position)
  elif e is InputEventMouseMotion and e.device != -1:
   touch(99, "move", e.position)

 func _notification(what):
  if manual and what == NOTIFICATION_APPLICATION_FOCUS_OUT and h.game:
   suspend(true)

 func _process(dt):
  if not stopped:
   h.step(dt)
   queue_redraw()

 func _draw():
  draw_rect(Rect2(-position,get_viewport_rect().size), Color("102c31"))
  h.box(0,-50,1000,50,"153849")
  h.btn(8,-47,104,42,"Back","fff3d5")
  h.text("Then & Now",225,-25,22,"fff2c8")
  h.text("Score   %d  /  3000" % h.game.score,550,-25,18,"ffffff")
  h.btn(765,-47,110,42,"Resume" if stopped else "Pause","fff3d5")
  h.btn(885,-47,110,42,"Restart","fff3d5")
  h.game.draw(h)
  draws += 1
  if stopped or h.game.done:
   h.box(0,0,1000,450,"153849b0")
   h.text("Paused" if stopped else "Album complete   ·   %d / 3000" % h.game.score,500,225,32,"fff3d5")

var host = Host.new()
var game
var checks = 0
var failures = 0
var out = ""

func check(ok, label):
 checks += 1
 if not ok:
  failures += 1
  push_error("Photos: " + label)
 return ok

func _initialize():
 run.call_deferred()

func rules(index):
 var site = Photos.Art.location(index)
 var n = site.marks.size()
 var result = Rules.evaluate(site, site)
 check(n >= 3 and result.matched == n and result.score == 1000, "reference " + site.title)
 var away = Rules.adjusted(site, Vector3i(0,180,0))
 check(Rules.evaluate(site, away).score == 0, "facing away")
 var framed = Rules.adjusted(site, Vector3i(-2,3,2))
 for pose in [site,framed,away]:
  check(Rules.evaluate(site, pose, 1544./696.) == Rules.evaluate(site, pose, 1024./768.), "fixed film aspect")
 # Put tiny blockers on distinct rays, first one, then all but one, then all.
 var blocked = site.duplicate(true)
 for i in n:
  var mid = site.eye.lerp(site.marks[i].pos, 0.5)
  blocked.occluders.append(AABB(mid - Vector3.ONE * 0.025, Vector3.ONE * 0.05))
  var partial = Rules.evaluate(blocked, site)
  check(partial.visible == n-i-1 and partial.points[i] == Rules.HIDDEN and partial.score < 1000, "partial occlusion")
  if i == n-2:
   check(partial.matched == 1 and partial.score < 120, "one exact landmark cannot win")
  if i == n-1:
   check(partial.score == 0, "blocked view")

func scale_and_direction():
 # A cluster at the optical axis barely shifts on screen. A wide lens or
 # orbit should still lose points for wrong scale or viewing direction.
 var cluster = {"eye":Vector3(0,0,10), "target":Vector3.ZERO, "fov":40.0, "marks":[]}
 for x in [-0.1, 0.0, 0.1]:
  cluster.marks.append({"name":"post","pos":Vector3(x,0,0),"radius":0.04})
 for eye in [Vector3(0,0,20), Vector3(6,0,8)]:
  var shot = Rules.evaluate(cluster, {"eye":eye,"target":Vector3.ZERO,"fov":40.0})
  check(shot.visible == 3 and shot.points[1] == shot.goals[1] and shot.score < 250, "scale or direction mismatch")

func controls():
 var rects = UI.buttons(game)
 for key in rects:
  var r = rects[key]
  check(Desk.FIELD.encloses(r) and r.size.x >= 44 and r.size.y >= 44 and UI.hit(game,r.get_center()) == key, "target " + key)
  for other in rects:
   if key < other:
    check(not r.intersects(rects[other]), "overlap " + key + "/" + other)

func point(key):
 var buttons = UI.buttons(game)
 if not check(buttons.has(key), "missing " + key): return Vector2(-1,-1)
 return buttons[key].get_center() + host.position

func tap(key):
 var p = point(key)
 host.touch(1,"down",p)
 host.touch(1,"up",p)

func capture(label):
 var prev = host.draws
 host.queue_redraw()
 await process_frame
 await process_frame
 check(host.draws > prev, "render " + label)
 if out.is_empty(): return
 RenderingServer.force_draw(false)
 var image = root.get_texture().get_image()
 check(image != null and image.save_png(out.path_join(label + ".png")) == OK, "image " + label)
 return image

func verify_split(then, now, split):
 if not then or not now or not split: return
 # Sample away from the divider and labels. Comparing to whole shots
 # also catches an overlay that compresses the image into half the frame.
 var scale = Vector2(split.get_size()) / root.get_visible_rect().size
 for side in 2:
  var photo = then if side == 0 else now
  var delta = 0.0
  for y in range(100,300,20):
   for x in range(90,270,20):
    var p = Vector2i((host.position + UI.FRAME.position + Vector2(x + side*352,y)) * scale)
    var diff = split.get_pixelv(p) - photo.get_pixelv(p)
    delta += absf(diff.r) + absf(diff.g) + absf(diff.b)
  check(delta / 270.0 < 0.025, "undistorted comparison side " + str(side))

func verify_prints():
 if out.is_empty(): return
 var then = game.old_view.get_texture().get_image()
 var now = game.view.get_texture().get_image()
 for shot in [then, now]:
  if not check(shot != null and not shot.is_empty(), "rendered view"): return
  var darkest = 1.0
  var brightest = 0.0
  for y in range(10,shot.get_height(),24):
   for x in range(10,shot.get_width(),24):
    var light = shot.get_pixel(x,y).get_luminance()
    darkest = minf(darkest,light)
    brightest = maxf(brightest,light)
  check(brightest - darkest > 0.25, "nonblank print")
 check(then.get_data() != now.get_data(), "old and new prints differ at same pose")

func gestures():
 var initial = game.pose.duplicate(true)
 var frame = UI.FRAME.get_center() + host.position
 var end = frame + Vector2(42,-32)
 host.touch(1,"down",frame)
 host.touch(1,"move",end)
 check(game.pose.target != initial.target and game.pose.fov < initial.fov, "drag pans and zooms")
 host.touch(1,"cancel",end)
 host.touch(1,"up",end)
 check(game.pose == initial, "drag rolls back")
 var snap = point("snap")
 host.touch(1,"down",snap)
 host.touch(1,"cancel",snap)
 host.touch(1,"up",snap)
 host.touch(1,"down",snap)
 host.touch(1,"up",frame)
 check(game.phase == "aim", "cancelled and off-target shutter")
 var right = point("right")
 host.touch(1,"down",right)
 tap_other_finger(snap)
 for i in 14: host._process(0.05)
 check(game.phase == "aim" and game.pose.eye.x > initial.eye.x + Rules.STEP, "repeat and ignore second touch")
 host.suspend(true)
 var time = host.h.time
 for i in 20: host._process(0.05)
 tap("snap")
 host.suspend(false)
 host.touch(1,"up",right)
 check(game.pose == initial and game.phase == "aim" and host.h.time == time, "pause rolls back and freezes")
 host.touch(1,"down",frame)
 host.touch(1,"move",end)
 host.touch(1,"up",end)
 check(game.pose != initial, "drag commits")
 tap("snap")
 var before = game.pose.duplicate(true)
 split_drag()
 tap("retry")
 check(game.split == -1.0 and game.flash == 0, "retake clears comparison")
 check(game.phase == "aim" and game.pose == before and game.results.is_empty(), "retake without credit")

func tap_other_finger(p):
 host.touch(2,"down",p)
 host.touch(2,"up",p)

func shutter():
 check(game.flash == 1.0 and game.split == -1.0, "flash on shutter")
 host.suspend(true)
 host._process(0.05)
 check(game.flash == 1.0, "flash frozen during pause")
 host.suspend(false)
 host.h.step(0.05)
 check(game.flash > 0 and game.flash < 1, "flash fading")
 for i in 3: host.h.step(0.05)
 check(game.flash == 0, "flash cleared")

func split_drag():
 var center = UI.FRAME.get_center() + host.position
 var edge = Vector2.RIGHT * (UI.FRAME.size.x * 0.5 - 1)
 var pose = game.pose.duplicate(true)
 host.touch(1,"down",center)
 host.touch(1,"move",center-edge)
 check(is_equal_approx(game.split,0.04), "left limit")
 host.touch(1,"cancel",center-edge)
 check(game.split == -1.0, "cancel restores whole photo")
 host.touch(1,"down",center-edge)
 host.touch(1,"move",center)
 host.touch(1,"up",center)
 check(game.split == 0.5, "divider stays put")
 host.touch(1,"down",center)
 host.touch(1,"move",center+edge)
 check(is_equal_approx(game.split,0.96), "right limit")
 host.suspend(true)
 host.suspend(false)
 check(game.split == 0.5 and game.pose == pose, "pause restores split and pose")

func album(order, pictures):
 var total = 0
 for index in order:
  if game.index != index: tap("pick%d" % index)
  if not check(game.index == index and game.phase == "album", "choose card"): return false
  var site = game.site
  var prefix = "%d-" % index
  var old = game.old_view.get_camera_3d()
  var now = game.view.get_camera_3d()
  var layers = []
  for piece in game.view.find_children("*","MeshInstance3D",true,false):
   if piece.mesh: layers.append(piece.layers)
  check(old.cull_mask == 3 and now.cull_mask == 5 and not site.change.is_empty(), "different eras")
  check(1 in layers and 2 in layers and 4 in layers, "common landmarks and two eras of props")
  check(game.view.world_3d == game.old_view.world_3d and game.view.world_3d != root.world_3d, "private shared world")
  if pictures: await capture(prefix+"album")
  tap("start")
  check(game.phase == "aim" and game.review.score < 1000, "unmatched start")
  if pictures:
   controls()
   await capture(prefix+"start")
  elif not out.is_empty():
   await capture(prefix+"reverse")
  tap("old")
  check(game.show_old, "recall original")
  var frame = UI.FRAME.get_center() + host.position
  host.touch(1,"down",frame)
  host.touch(1,"up",frame)
  check(game.show_old, "tap alone leaves reference in place")
  tap("old")
  tap("ghost")
  check(not game.show_old and game.ghost, "overlay")
  for level in 3:
   var previous = game.hint_text
   tap("hint")
   check(game.hint_level == level+1 and not game.hint_text.is_empty() and previous != game.hint_text, "hint level " + str(level+1))
   if pictures and level == 0: await capture(prefix+"ghost")
  tap("hint")
  check(game.hint_level == 0 and game.hint_text.is_empty(), "dismiss hints")
  for level in 3: tap("hint")
  # Follow only the player-facing third hint, never set a pose directly.
  for step in 50:
   if game.review.score == 1000: break
   if not check(MOVES.has(game.hint_text), "actionable hint " + game.hint_text): return false
   tap(MOVES[game.hint_text])
   if pictures and step == 10: await capture(prefix+"hint")
  if not check(game.review.score == 1000 and game.review.matched == site.marks.size(), "align " + site.title): return false
  for i in site.marks.size():
   for camera in [old,now]:
    var uv = camera.unproject_position(site.marks[i].pos) / Vector2(game.view.size)
    check(uv.distance_to(game.review.goals[i]) < 0.0001, "real projection " + site.marks[i].name)
  if pictures:
   await capture(prefix+"aligned")
   verify_prints()
  tap("snap")
  check(game.phase == "compare" and game.score == total, "shutter pending")
  shutter()
  var live
  var half
  if pictures:
   controls()
   live = await capture(prefix+"compare")
  split_drag()
  if pictures: half = await capture(prefix+"split")
  tap("old")
  check(game.show_old and game.split == -1.0 and game.phase == "compare", "compare then")
  if pictures:
   var whole = await capture(prefix+"then")
   verify_split(whole,live,half)
  tap("old")
  var keep = point("keep")
  tap("keep")
  total += 1000
  check(game.results.get(index) == 1000 and game.score == total and game.done == (total == 3000), "credit once")
  if game.done:
   host.h.event("down",keep-host.position)
   host.h.event("up",keep-host.position)
   host.h.step(0.05)
   check(game.done and game.score == 3000 and game.results.size() == 3, "locked finish")
  else:
   var used = UI.buttons(game)["pick%d" % index].get_center()
   check(UI.hit(game, used) == "", "used card locked")
 return true

# Reach both ends of the rail using the same long presses a player can
# use. A wide-angle pan here would expose any unfinished scenery.
func edges():
 for index in 3:
  game.restart()
  if index != 0: tap("pick%d" % index)
  tap("start")
  for key in ["zoom_out", "left", "right"]:
   var p = point(key)
   host.touch(1,"down",p)
   for i in 68: host.h.step(0.05)
   var limit = game.pose.duplicate(true)
   for i in 8: host.h.step(0.05)
   host.touch(1,"up",p)
   check(game.pose == limit and game.pose.fov > game.site.fov, "hold stops at " + key)
   if key == "zoom_out": continue
   var sign_x = -1 if key == "left" else 1
   var center = UI.FRAME.get_center() + host.position
   var reach = Vector2(270 * sign_x, 0)
   host.touch(1,"down",center-reach)
   host.touch(1,"move",center+reach)
   check((game.pose.eye.x-game.site.eye.x)*sign_x > 0 and game.review.score < 300, "pan away " + key)
   if not out.is_empty(): await capture("%d-%s" % [index,key])
   host.touch(1,"cancel",center+reach)
   check(game.pose == limit, "wide pan cancel")

func run():
 var flags = OS.get_cmdline_user_args()
 host.manual = "--play" in flags
 if not host.manual and ("--smoke" not in flags or "--coast" not in flags):
  host.free()
  quit(2)
  return
 root.add_child(host)
 if host.manual: return
 if "--visual" in flags:
  if check(DisplayServer.get_name() != "headless", "graphics required"):
   out = OS.get_environment("HOME").path_join("photos-%dx%d" % [root.size.x,root.size.y])
   check(DirAccess.make_dir_recursive_absolute(out) == OK, "output folder")
   print("Photos captures: ",out)
 game = host.h.game
 var original = host.h.s.duplicate(true)
 var view = game.view
 var old_view = game.old_view
 var cam = view.get_camera_3d()
 var old_cam = old_view.get_camera_3d()
 scale_and_direction()
 for i in 3: rules(i)
 for i in 120: host.h.step(0.05)
 check(game.phase == "album" and game.index == 0 and game.score == 0 and not game.done, "no autostart")
 controls()
 tap("start")
 gestures()
 var subtotal = 0
 for i in 2:
  if i: tap("start")
  var points = game.review.score
  tap("snap")
  tap("keep")
  subtotal += points
  check(points < 1000 and game.results.get(i) == points and game.score == subtotal and not game.done, "partial credit")
 tap("start")
 host.touch(1,"down",point("snap"))
 game.restart()
 host.touch(1,"up",UI.FRAME.get_center()+host.position)
 check(game.phase == "album" and game.pressed.is_empty() and not game.ghost and game.score == 0 and game.results.is_empty(), "restart mid-shot")
 if check(await album([0,1,2],true), "first album"):
  game.restart()
  check(game.index == 0 and not game.done and game.results.is_empty() and game.score == 0 and game.view == view, "replay in place")
  check(await album([2,0,1],false), "second album")
  await edges()
  for action in ["restart","release"]:
   game.restart()
   tap("start")
   tap("hint")
   tap("snap")
   split_drag()
   game.call(action)
   check(game.split == -1.0 and game.flash == 0 and game.hint_level == 0, action + " clears comparison")
 check(host.h.s == original and host.h.data.is_empty(), "read-only household")
 game.release()
 game.release()
 await process_frame
 await process_frame
 check(not is_instance_valid(view) and not is_instance_valid(old_view) and host.get_child_count() == 0, "released views")
 check(not is_instance_valid(cam) and not is_instance_valid(old_cam) and game.results.is_empty(), "released cameras and session")
 host.free()
 print("Quay photos: ",checks-failures," passed, failures=",failures)
 quit(mini(failures,1))
