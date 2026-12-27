extends Node

# A small host for the standalone build. Keep Coast in its pets sheet, freeze
# the old frame and input, and borrow only the real screen/Desk APIs.
const Activity = preload("main.gd")
const Controls = preload("feedback/panel.gd")
const PAGE = "screen/grooming"
const OPEN = "grooming:open"
const ENTRY_SIZE = Vector2(242, 62)
var game
var activity
var desk
var entry_rect := Rect2()
var entry = Controls.new()
var pressed := -1
var down := Vector2.ZERO
var process_before := false
var focus_before := -1
var staying := ""
var modes := {}
var pauses := {}
var automatic := false

func attach(g):
 if game != null: return
 if not g.venues.add_screen("grooming", _draw, _back, _command): return
 game = g
 g.venues.inputs.push_front(self)
 g.ui.draw.connect(_entry)
 g.ui.visibility_changed.connect(_visibility)
 g.add_child(self)
 var flags = OS.get_cmdline_user_args()
 automatic = g.testing and ("--visual" in flags or "--auto" in flags)
 set_process(false)
 g.ui.queue_redraw()

func _on_sheet(g, f) -> bool:
 return g.page == f.PAGE and f.mode == "pets" and f.active and g.room < 0 and g.sim.is_solo() \
  and is_instance_valid(f.stage) and not g.venues.lights.opened and not g.venues.social33.visitors.busy()

func _available(g, f) -> bool:
 return _on_sheet(g, f) and g.ui.is_visible_in_tree() and not g.get_tree().paused and not f.companions.paused \
  and not f.stroll.active() and not f.commons.on_site and f.guide.destination < 0 \
  and not f.companions.pets._vehicle(g, f) and not f.companions.pets.play.busy

func _entry():
 var g = game
 var f = g.venues.coast
 if not _on_sheet(g, f):
  entry_rect = Rect2()
  pressed = -1
  return
 var inset = g.margin
 entry_rect = Rect2(Vector2(inset, g.view.y - ENTRY_SIZE.y - 22.0), ENTRY_SIZE)
 var previous = g.origin
 g.origin = Vector2.ZERO
 entry.draw_entry(g, entry_rect, not _available(g, f))
 g.hit(entry_rect, OPEN)
 # This button is appended after the host has painted the other focus rings.
 if _focused(g):
  g.ui.draw_rect(entry_rect.grow(1), Color("f39842"), false, 4, true)
 g.origin = previous

func _focused(g) -> bool:
 return g.focus >= 0 and g.focus < g.hitboxes.size() and g.hitboxes[g.focus][1] == OPEN

func open(g) -> bool:
 var f = g.venues.coast
 pressed = -1
 if activity != null or not _available(g, f): return false
 focus_before = g.focus
 var pets = f.companions.pets
 staying = pets.profile.get("key", "") if pets.play.action == "stay" else ""
 process_before = g.is_processing()
 g.set_process(false)
 for surface in [f.stage.viewport, f.stage.reflection]:
  if is_instance_valid(surface): modes[surface] = surface.render_target_update_mode
 f.stage.set_rendering(false)
 g.display(PAGE)
 # No Desk.open: a new extension would modify a household just by visiting.
 desk = g.venues.lights.Desk.new()
 desk.sim = g.sim
 desk.s = g.s
 desk.ui = g.ui
 desk.begin(Activity, {})
 activity = desk.game
 activity.mount(desk, g)
 set_process(true)
 return true

func _draw(_g):
 if activity != null: activity.draw(desk)

func _process(dt):
 if activity == null: return
 if game.page != PAGE or activity.exit_requested:
  _close()
  return
 game.view = game.get_viewport().get_visible_rect().size
 if not activity.paused:
  desk.step(dt)
  game.ui.queue_redraw()

func _command(g, op):
 if op == "back": _back(g)

func _back(_g):
 if activity != null: _close()

func _close():
 set_process(false)
 if activity == null: return
 activity.release()
 activity = null
 desk = null
 pauses.clear()
 for surface in modes:
  if is_instance_valid(surface): surface.render_target_update_mode = modes[surface]
 var f = game.venues.coast
 if game.page == PAGE:
  # Main's app-pause handler cancels even a passive Stay command. Restore
  # only that command on the same street, actor and menu, never a toy.
  if staying != "" and f.mode == "pets" and is_instance_valid(f.stage) and modes.has(f.stage.viewport):
   var pets = f.companions.pets
   if pets.profile.get("key", "") == staying and pets.play.action == "follow":
    pets.play.start("stay", f.point, f.point)
  game.display(f.PAGE)
  game.focus = focus_before
 staying = ""
 modes.clear()
 game.set_process(process_before)

func capture_input(g, e) -> bool:
 var f = g.venues.coast
 if activity != null:
  activity.capture_input(g, f, e)
  if activity.exit_requested: _close()
  return true
 if not _on_sheet(g, f): return false
 if e is InputEventKey:
  if e.keycode == KEY_G or (e.keycode in [KEY_ENTER, KEY_SPACE] and _focused(g)):
   if e.pressed and not e.echo: open(g)
   return true
 elif e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A and _focused(g):
  if e.pressed: open(g)
  return true
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  return pressed != -1
 var touch = e is InputEventScreenTouch
 if not touch and not (e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT):
  return false
 var id: int = e.index if touch else -2
 if pressed != -1 and pressed != id: return true
 if touch and e.canceled:
  if pressed != id: return false
  pressed = -1
  return true
 if e.pressed:
  if not entry_rect.has_point(e.position) or g.tap_id >= 0: return false
  pressed = id
  down = e.position
 elif pressed == id:
  pressed = -1
  if entry_rect.has_point(e.position) and e.position.distance_to(down) < 20.0: open(g)
 else: return false
 return true

func _pause(reason, blocked: bool):
 if blocked: pressed = -1
 if activity == null: return
 if blocked:
  pauses[reason] = true
  activity.suspend()
 else:
  pauses.erase(reason)
  if pauses.is_empty(): activity.resume()

func _visibility():
 _pause("hidden", not game.ui.is_visible_in_tree())

func _notification(what):
 if what == NOTIFICATION_EXIT_TREE:
  if activity != null: activity.release()
  return
 if automatic and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_IN]: return
 if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  _pause(what, true)
 elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
  _pause(NOTIFICATION_APPLICATION_PAUSED if what == NOTIFICATION_APPLICATION_RESUMED else NOTIFICATION_WM_WINDOW_FOCUS_OUT, false)

func detach():
 if game == null: return
 _close()
 game.ui.draw.disconnect(_entry)
 game.ui.visibility_changed.disconnect(_visibility)
 game.venues.inputs.erase(self)
 game.venues.screens.erase("grooming")
 game.ui.queue_redraw()
 game = null
 queue_free()
