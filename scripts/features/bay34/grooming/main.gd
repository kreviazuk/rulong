extends RefCounted

# Full-screen Desk activity. All touch points, brush directions and projected
# landmarks use the game's logical canvas, independent of the 3D quality.
const Care = preload("rules/care.gd")
const Studio = preload("art/studio.gd")
const Controls = preload("feedback/panel.gd")
const WIDTH = [960, 1440, 1920]
const MOUSE = -2
const IDLE = -1

var rules = Care.new()
var art = Studio.new()
var ui = Controls.new()
var vp: SubViewport
var profiles: Array[Dictionary] = []
var index := 0
var state: Dictionary = {}
var yaw := 0.0
var paused := false
var active := false
var exit_requested := false
var game
var quality := 1
var pointer := IDLE
var action := ""
var origin := Vector2.ZERO
var last := Vector2.ZERO
var view := Vector2.ZERO

func start(_h):
 release()
 index = 0
 paused = false
 exit_requested = false

func _profiles(s, pets):
 # Read the exact same identities as the street, including named, living
 # litters. A temporary guest takes priority over the dog's follow flag.
 profiles.clear()
 for id in ["dog", "cat", "young"]:
  var p: Dictionary = pets._profile(s, id)
  if p.is_empty(): continue
  var fur = "ee924b" if p.species == "cat" else ("ffdb96" if p.name == "Cream" else "ca733b")
  p.merge({"coat":fur, "growth":3, "trait":0, "demo":false})
  if p.key == pets.profile.get("key", ""): profiles.push_front(p)
  else: profiles.append(p)
 if profiles.is_empty():
  for kind in ["cat", "dog"]:
   var cat = kind == "cat"
   profiles.append({"id":"demo_" + kind, "key":"studio/" + kind, "demo":true,
    "species":kind, "young":false, "growth":3, "name":"Pearl" if cat else "Cookie",
    "trait":0, "coat":"a8b5bf" if cat else "d29868", "bond":0})

func mount(h, g):
 if active: return
 game = g
 var coast = g.venues.coast
 _profiles(h.s, coast.companions.pets)
 quality = clampi(int(coast.quality), 0, 2)
 vp = SubViewport.new()
 vp.name = "GroomingStudio"
 vp.own_world_3d = true
 vp.gui_disable_input = true
 vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
 g.add_child(vp)
 active = true
 _resize()
 _select(0)
 _render()

func _resize():
 var size: Vector2 = game.get_viewport().get_visible_rect().size
 if size == view or size.x < 1 or size.y < 1: return
 _cancel()
 view = size
 var width = mini(WIDTH[quality], maxi(960, game.get_window().size.x))
 vp.size = Vector2i(width, roundi(width * view.y / view.x))

func _select(i: int):
 _cancel()
 if not state.is_empty(): art.release()
 yaw = 0.0
 index = i
 rules.setup(profiles[i])
 state = rules.state
 state.merge({"count":profiles.size(), "index":i, "yaw":yaw, "pointer":Vector2.INF,
  "hover":"", "elapsed":0.0, "help":false})
 art.mount(vp, state.profile, quality)
 art.pose(0.0, state, view)

func _render():
 if is_instance_valid(vp):
  vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if paused or exit_requested else SubViewport.UPDATE_ALWAYS

func tick(_h, dt):
 if not active or paused or exit_requested or not is_finite(dt): return
 _resize()
 var step := clampf(dt, 0.0, 0.1)
 state.elapsed += step
 rules.tick(step)
 art.pose(step, state, view)

func draw(_h):
 if not active or not is_instance_valid(vp): return
 game.ui.draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, view), false)
 ui.draw(game, self)

func _turn(radians: float):
 yaw = wrapf(yaw + radians, -PI, PI)
 state.yaw = yaw
 state.hover = ""
 art.pose(0.0, state, view)

func _command(op: String):
 match op:
  "exit", "done":
   exit_requested = true
   _render()
  "switch":
   if state.phase == "welcome" and profiles.size() > 1: _select((index + 1) % profiles.size())
  "again":
   if state.phase == "review": _select(index)
  "left": _turn(-PI / 6.0)
  "right": _turn(PI / 6.0)
  "home": _turn(-yaw)
  "help": state.help = not state.help
  _:
   var previous: String = state.phase
   rules.act(op)
   if previous != state.phase:
    state.help = false
    if state.phase in ["wash", "review"]: _turn(-yaw)

func _cancel():
 pointer = IDLE
 action = ""
 if not state.is_empty():
  state.dragging = false
  state.pointer = Vector2.INF
  state.hover = ""

func _down(p: Vector2):
 origin = p
 last = p
 action = ui.hit(p)
 if action != "": return
 var zone: String = art.pick(p)
 if zone != "" and state.tool != "" and not state.tense:
  action = "stroke"
  state.pointer = p
  state.hover = zone
  state.dragging = true
 else:
  action = "rotate"
  if state.phase == "inspect": state.hover = zone

func _move(p: Vector2):
 var delta := p - last
 last = p
 if action == "rotate":
  if delta.x != 0.0: _turn(delta.x * TAU / view.x)
 elif action == "stroke":
  var zone: String = art.pick(p) if ui.hit(p) == "" else ""
  state.pointer = p
  state.hover = zone
  if zone == "" or delta.is_zero_approx(): return
  var pass_info: Dictionary = ui.motion_op(delta, art.grain(zone))
  var previous: String = state.phase
  rules.stroke(zone, pass_info.amount, pass_info.with_grain)
  # Crossing a phase boundary must never start a new tool on the same drag.
  if state.tense or previous != state.phase:
   state.help = false
   action = "block"
   state.pointer = Vector2.INF
   state.dragging = false
   state.hover = ""

func input(_h, kind, p):
 _pointer(MOUSE, kind, p)

func _pointer(id: int, kind: String, p: Vector2):
 if not active or paused or exit_requested: return
 if kind == "cancel" or not p.is_finite():
  if pointer == id: _cancel()
 elif kind == "down":
  if pointer != IDLE: return
  pointer = id
  _down(p)
 elif id == pointer:
  if kind == "move": _move(p)
  elif kind == "up":
   var op := action
   _cancel()
   if op not in ["", "stroke", "rotate", "block"] and p.distance_to(origin) < 22.0 and ui.hit(p) == op:
    _command(op)

func capture_input(_g, _f, e) -> bool:
 if not active: return false
 if paused or exit_requested: return true
 if e is InputEventScreenTouch:
  _pointer(e.index, "cancel" if e.canceled else ("down" if e.pressed else "up"), e.position)
 elif e is InputEventScreenDrag:
  _pointer(e.index, "move", e.position)
 elif e is InputEventMouseButton and e.device != -1:
  if e.button_index == MOUSE_BUTTON_LEFT:
   _pointer(MOUSE, "down" if e.pressed else "up", e.position)
  elif e.pressed and pointer == IDLE and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
   _turn(PI / 12.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -PI / 12.0)
 elif e is InputEventMouseMotion and e.device != -1:
  _pointer(MOUSE, "move", e.position)
 elif e is InputEventKey and e.pressed and not e.echo:
  var op: String = ui.key(e)
  if op == "exit": _cancel()
  if pointer == IDLE and op != "":
   if op == "next" and state.phase == "review": op = "done"
   elif op == "next" and state.tense: op = "calm"
   _command(op)
 return true

func suspend():
 paused = true
 _cancel()
 _render()

func resume():
 paused = false
 _render()

func release():
 suspend()
 if active: art.release()
 active = false
 if is_instance_valid(vp): vp.queue_free()
 vp = null
 game = null
 view = Vector2.ZERO
 state = {}
 profiles.clear()
