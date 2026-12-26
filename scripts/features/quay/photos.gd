extends RefCounted

const Art = preload("res://scripts/features/quay/photos_art.gd")
const Rules = preload("res://scripts/features/quay/photos_rules.gd")
const UI = preload("res://scripts/features/quay/photos_ui.gd")

# Integer clicks along the rail, pan angle and lens angle. A swipe and
# the fine controls share a grid, so every starting pose is reversible.
const STARTS = [Vector3i(6, -7, 6), Vector3i(-6, 7, -6), Vector3i(-6, -7, 6)]
const LIMIT = Vector3i(12, 22, 12)
const NUDGES = {
 "left": Vector3i(-1, 0, 0), "right": Vector3i(1, 0, 0),
 "turn_left": Vector3i(0, -1, 0), "turn_right": Vector3i(0, 1, 0),
 "zoom_in": Vector3i(0, 0, -1), "zoom_out": Vector3i(0, 0, 1)
}
const SIZE = Vector2i(1280, 720)
const PRINT_SHADER = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D photograph : hint_screen_texture, repeat_disable, filter_nearest;
void fragment() {
 vec3 ink = texture(photograph, SCREEN_UV).rgb;
 float tone = dot(ink, vec3(0.299, 0.587, 0.114));
 vec3 print_color = mix(vec3(0.16, 0.102, 0.072), vec3(1.0, 0.93, 0.76), tone);
 vec2 edge = SCREEN_UV * 2.0 - 1.0;
 float falloff = smoothstep(0.24, 2.0, dot(edge, edge));
 float grain = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
 COLOR = vec4(print_color * (1.0 - 0.18 * falloff) + (grain - 0.5) * 0.037, 1.0);
}
"""

var phase = "album"
var index = -1
var site = {}
var pose = {}
var review = {}
var results = {}
var score = 0
var done = false
var hint_text = ""
var hint_level: int = 0
var split: float = -1.0
var flash: float = 0.0
var pressed = ""
var show_old = false
var ghost = false
var view: SubViewport
var old_view: SubViewport

var _room: Node3D
var _camera: Camera3D
var _reference: Camera3D
var _offset = Vector3i.ZERO
var _variation = 1
var _previous_split = -1.0
var _origin = Vector2.ZERO
var _before = Vector3i.ZERO
var _was_old = false
var _repeat_in = 0.0
var _repeated = false

func mount(_h, g):
 release()
 # Two cameras, one private world. The archive print only renders once
 # per location and the present-day picture only on camera changes.
 var world = World3D.new()
 view = _viewport(g, world)
 old_view = _viewport(g, world)
 _camera = _make_camera(view, 1 | 4)
 _reference = _make_camera(old_view, 1 | 2)
 var paper = ColorRect.new()
 paper.size = SIZE
 paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var film = ShaderMaterial.new()
 film.shader = Shader.new()
 film.shader.code = PRINT_SHADER
 paper.material = film
 old_view.add_child(paper)
 _variation = -1
 restart()

func _viewport(g, world):
 var v = SubViewport.new()
 v.world_3d = world
 v.size = SIZE
 v.msaa_3d = Viewport.MSAA_2X
 v.render_target_update_mode = SubViewport.UPDATE_DISABLED
 g.add_child(v)
 return v

func _make_camera(v, mask):
 var camera = Camera3D.new()
 camera.cull_mask = mask
 v.add_child(camera)
 camera.current = true
 return camera

func _place(camera, v, settings):
 camera.position = settings.eye
 camera.look_at(settings.target)
 camera.fov = settings.fov
 v.render_target_update_mode = SubViewport.UPDATE_ONCE

func _select(n):
 if n != index:
  if is_instance_valid(_room):
   _room.free()
  index = n
  site = Art.location(index)
  _room = Node3D.new()
  view.add_child(_room)
  Art.new().build(_room, index)
  _place(_reference, old_view, site)
 phase = "album"
 ghost = false
 show_old = false
 split = -1.0
 flash = 0.0
 hint_level = 0
 _offset = STARTS[index] * _variation
 _focus()

func _focus():
 pose = Rules.adjusted(site, _offset)
 _place(_camera, view, pose)
 review = Rules.evaluate(site, pose)
 _update_hint()

func _update_hint():
 hint_text = Rules.hint(site, pose, hint_level) if hint_level else ""

func _adjust(offset: Vector3i):
 var next = offset.clamp(-LIMIT, LIMIT)
 if next != _offset:
  show_old = false
  _offset = next
  _focus()

func draw(h):
 if is_instance_valid(view):
  UI.draw(h, self)

func tick(_h, dt):
 flash = maxf(0.0, flash - maxf(0.0, dt) / 0.14)
 if done or not NUDGES.has(pressed):
  return
 _repeat_in -= clampf(dt, 0.0, 0.1)
 if _repeat_in <= 0:
  _adjust(_offset + NUDGES[pressed])
  _repeated = true
  _repeat_in += 0.105

func _cancel():
 if pressed == "wipe":
  split = _previous_split
  show_old = _was_old
 elif pressed == "frame" or NUDGES.has(pressed):
  _adjust(_before)
  show_old = _was_old
 pressed = ""

func _drag(p):
 var delta = p - _origin
 _adjust(_before + Vector3i(0, roundi(delta.x / 14.0), roundi(delta.y / 16.0)))
 if _offset == _before:
  show_old = _was_old

func _wipe(p):
 show_old = false
 split = clampf((p.x - UI.FRAME.position.x) / UI.FRAME.size.x, 0.04, 0.96)

func input(_h, kind, p):
 if done or not is_instance_valid(view):
  return
 if kind == "cancel":
  _cancel()
  return
 if kind == "down":
  if pressed != "":
   _cancel()
   return
  pressed = UI.hit(self, p)
  if pressed != "":
   flash = 0.0
  _origin = p
  _before = _offset
  _was_old = show_old
  _repeat_in = 0.35
  _repeated = false
  if pressed == "wipe":
   _previous_split = split
   _wipe(p)
  return
 if pressed == "" or kind not in ["move", "up"]:
  return
 # Keep the divider captured at either edge, even past the frame.
 if pressed == "wipe":
  _wipe(p)
 elif UI.hit(self, p) != pressed:
  _cancel()
  return
 elif pressed == "frame":
  _drag(p)
 if kind == "up":
  var action = pressed
  pressed = ""
  if not _repeated:
   _act(action)

func _act(action):
 if NUDGES.has(action):
  _adjust(_offset + NUDGES[action])
  return
 match action:
  "pick0", "pick1", "pick2":
   var n = int(action.right(1))
   if n != index and not results.has(n):
    _select(n)
  "start":
   phase = "aim"
  "old":
   split = -1.0
   show_old = not show_old
  "ghost":
   show_old = false
   ghost = not ghost
  "hint":
   hint_level = (hint_level + 1) % 4
   _update_hint()
  "snap":
   show_old = false
   flash = 1.0
   phase = "compare"
  "retry":
   show_old = false
   split = -1.0
   phase = "aim"
  "keep":
   if results.has(index):
    return
   split = -1.0
   results[index] = review.score
   score += review.score
   if results.size() == STARTS.size():
    done = true
    return
   for n in STARTS.size():
    if not results.has(n):
     _select(n)
     return

func restart():
 if not is_instance_valid(view):
  return
 pressed = ""
 done = false
 score = 0
 results.clear()
 _variation *= -1
 _select(0)

func release():
 for v in [old_view, view]:
  if is_instance_valid(v):
   v.queue_free()
 old_view = null
 view = null
 _camera = null
 _reference = null
 _room = null
 index = -1
 phase = "album"
 pressed = ""
 hint_text = ""
 hint_level = 0
 split = -1.0
 flash = 0.0
 ghost = false
 show_old = false
 done = false
 score = 0
 site = {}
 pose = {}
 review = {}
 results.clear()
