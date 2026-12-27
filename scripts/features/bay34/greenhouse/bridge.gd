extends RefCounted

# Apartment adapter. Route capture_input before the ordinary UI and route
# frames to tick instead of the room while game != null. The room itself
# stays mounted, including its current camera, furniture and visitor.
const Activity = preload("main.gd")
const Hud = preload("feedback/panel.gd")
const KEY = Activity.Garden.KEY
const ACTION = "greenhouse:enter"
const NONE = -100

var game
var sim
var s
var store: Dictionary
var commit: Callable
var rest: Callable
var entry := Rect2()

var _g
var _room
var _mode := SubViewport.UPDATE_ALWAYS
var _paused := false
var _finger := NONE
var _origin := Vector2.ZERO

func attach(g, lights_copy: Dictionary, save_record: Callable):
 release()
 _g = g
 sim = g.sim
 s = sim.s
 store = lights_copy
 commit = save_record
 _paused = false

# The unregistered extension is held only in the caller's isolated copy.
# Publish the new record only after its entire disk transaction succeeds.
func greenhouse_record():
 if not store.has(KEY): return {}
 # An explicitly stored empty object is malformed. Only an absent key
 # means that a resident has never planted here.
 var record = store[KEY]
 return null if record is Dictionary and record.is_empty() else record

func greenhouse_save(candidate: Dictionary) -> bool:
 if not sim.is_solo() or not sim.housed(): return false
 if not Activity.Garden.valid(candidate,s) or candidate.trial or candidate.day != s.day: return false
 if not commit.is_valid() or commit.call(candidate.duplicate(true)) != true: return false
 store[KEY] = candidate.duplicate(true)
 return true

func greenhouse_can_rest() -> bool:
 return rest.is_valid() and sim.housed()

func greenhouse_rest() -> bool:
 return greenhouse_can_rest() and rest.call() == true

func _at_home() -> bool:
 if not is_instance_valid(_g) or _g.sim != sim or not sim.is_solo(): return false
 var f = _g.venues.coast
 return f.active and _g.page == f.PAGE and f.mode == "home" and f.home.mode == "roam" \
  and is_instance_valid(f.home.stage) and f.home.stage.furniture != null \
  and f.home.paths[0].is_empty() and (_g.venues.social33 == null or not _g.venues.social33.visitors.busy())

func _button() -> Rect2:
 if not _at_home(): return Rect2()
 # Anchor to the railing, behind the existing sofa. Camera rotation and
 # arbitrary saved layouts can hide the rail, so keep a safe edge inset.
 var p = _g.venues.coast.home.stage.screen(_g, Vector3(0,1.2,-4.65))
 var size = _g.view
 var x = clampf(p.x, _g.margin + 246., size.x - _g.margin - 106.)
 var y = clampf(p.y - 18., 89., size.y - 175.)
 return Rect2(Vector2(x-95.,y-22.).round(), Vector2(190,44))

func open(action := ACTION) -> bool:
 if action != ACTION or _paused or game != null or not _at_home(): return false
 if _g.joystick_id >= 0 or _g.tap_id >= 0 or not _g.held.is_empty(): return false
 _room = _g.venues.coast.home.stage
 _mode = _room.viewport.render_target_update_mode
 _room.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
 _g.clear_inputs()
 _g.hitboxes.clear()
 entry = Rect2()
 game = Activity.new()
 game.start(self)
 game.mount(self, _g)
 _g.ui.queue_redraw()
 return true

func back():
 if game == null: return
 game.release()
 game = null
 if is_instance_valid(_room) and is_instance_valid(_room.viewport):
  _room.viewport.render_target_update_mode = _mode
 _room = null
 if is_instance_valid(_g):
  _g.clear_inputs()
  _g.ui.queue_redraw()

func draw():
 if not is_instance_valid(_g): return
 var before = _g.origin
 _g.origin = Vector2.ZERO
 if game != null:
  _g.hitboxes.clear()
  game.draw(self)
 else:
  entry = _button()
  if entry.has_area(): Hud.entrance(_g, entry)
 _g.origin = before

func tick(dt: float):
 if game == null or _paused: return
 if not _at_home() or _room != _g.venues.coast.home.stage or game.leaving:
  back()
  return
 _g.view = _g.get_viewport().get_visible_rect().size
 game.tick(self,dt)
 _g.ui.queue_redraw()

func capture_input(g,f,e) -> bool:
 if g != _g: return false
 if _paused: return true
 if game != null:
  game.capture_input(g,f,e)
  if game.leaving: back()
  return true
 if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_G and _at_home():
  return open()
 var touch = e is InputEventScreenTouch
 var mouse = e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT
 if not touch and not mouse:
  return _finger != NONE and ((e is InputEventScreenDrag and e.index == _finger) or \
   (e is InputEventMouseMotion and _finger == -1))
 var id = e.index if touch else -1
 if _finger == NONE:
  if not e.pressed or e.canceled or not entry.has_point(e.position) or not _at_home(): return false
  _finger = id
  _origin = e.position
  return true
 # The apartment still owns its held joystick or camera pointer.
 if _finger != id: return false
 if not e.pressed or e.canceled:
  _finger = NONE
  if not e.canceled and _origin.distance_to(e.position) <= 18. and _button().has_point(e.position):
   open()
 return true

func suspend():
 _paused = true
 _finger = NONE
 if game != null: game.suspend()

func resume():
 _paused = false
 if game != null: game.resume()

func release():
 back()
 _finger = NONE
 _g = null
 sim = null
 s = null
 store = {}
 entry = Rect2()
 commit = Callable()
 rest = Callable()
