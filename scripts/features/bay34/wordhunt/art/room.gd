extends RefCounted

const Interior = preload("res://scripts/features/bay34/wordhunt/art/interior.gd")
const ROWS = {
 "cafe": ["on the top shelf","on the middle shelf","on the counter"],
 "market": ["in the top row","in the middle row","in the front row"],
 "home": ["on the shelf","on the cabinet","on the coffee table"]
}
const FOCUS = Vector3(0,1.82,0)
const TILT = .341
var viewport: SubViewport
var camera: Camera3D
var yaw = 0.
var zoom = 1.
var _pitch = TILT
var _pan = Vector2.ZERO
var _studio
var _name = ""
var _positions = []
var _objects = []
var _geometry = {}
var _interior: TriangleMesh
var _highlight: MeshInstance3D
var _marked = -1
var _correct = false
var _age = 0.
var _paused = false

func mount(g,room:String,layout:Array,size:Vector2i,quality:int):
 release()
 viewport = SubViewport.new()
 viewport.name = "WordHunt"
 viewport.own_world_3d = true
 viewport.size = size
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 if quality > 0:viewport.msaa_3d = Viewport.MSAA_2X
 g.add_child(viewport)
 _name = room
 _studio = Interior.new()
 viewport.add_child(_studio)
 _studio.setup()
 camera = _studio.camera
 camera.current = true
 _light(quality)
 var fixture = _studio.build_room(room)
 _interior = fixture.mesh.generate_triangle_mesh()
 for row in 3:
  for col in 5:
   _positions.append(Vector3((col-2)*[1.39,1.305,1.225][row],
    [2.05,1.495,.96][row],[-1.31,0.,1.365][row]))
 _studio.shadows(_positions)
 _highlight = MeshInstance3D.new()
 var ring = TorusMesh.new()
 ring.inner_radius = .484
 ring.outer_radius = .527
 ring.rings = 36
 ring.ring_segments = 6
 var glow = StandardMaterial3D.new()
 glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 ring.material = glow
 _highlight.mesh = ring
 _highlight.visible = false
 _highlight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _studio.add_child(_highlight)
 arrange(layout)
 reset_view()

func _light(quality):
 var env = Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("b8e3ec")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("f5f8ff")
 env.ambient_light_energy = .51
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 camera.environment = env
 var sun = DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48,-36,0)
 sun.light_color = Color("fff1da")
 sun.light_energy = .64
 sun.shadow_enabled = quality > 0
 sun.shadow_opacity = .59
 sun.shadow_bias = .036
 sun.shadow_normal_bias = 1.21
 sun.shadow_blur = 1.7
 sun.directional_shadow_max_distance = 19.
 sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 _studio.add_child(sun)
 var rim = DirectionalLight3D.new()
 rim.rotation_degrees = Vector3(-29.,143.,0.)
 rim.light_color = Color("fff0c4")
 rim.light_energy = .27
 _studio.add_child(rim)

func arrange(layout:Array):
 mark(-1,false)
 _objects.clear()
 for slot in layout.size():
  var key = layout[slot].key
  if not _geometry.has(key):
   var node = _studio.prop(_name,key)
   _geometry[key] = [node,node.mesh.generate_triangle_mesh()]
  var prop = _geometry[key][0]
  prop.position = _positions[slot]
  prop.rotation.y = -.058*prop.position.x+.054*sin(slot*5.)
  _objects.append(_geometry[key])

func resize(size:Vector2i):
 viewport.size = size
 _frame()

func reset_view():
 yaw = 0.
 zoom = 1.
 _pitch = TILT
 _pan = Vector2.ZERO
 _frame()

func orbit(delta:Vector2):
 # Sweep the enlarged image without losing the angle the player chose.
 if zoom > 1.:
  var span = Vector2(3.8,2.13)*(1.-1./zoom)
  _pan = (_pan + Vector2(-delta.x,delta.y)*.01/zoom).clamp(-span,span)
 else:
  yaw = clampf(yaw-delta.x*.0037,-1.32,1.32)
  _pitch = clampf(_pitch+delta.y*.0021,.105,.724)
 _frame()

func magnify(amount:float):
 zoom = clampf(zoom+.35*amount,1.,2.75)
 orbit(Vector2.ZERO)

func _frame():
 var aspect = float(viewport.size.x)/viewport.size.y
 var height = maxf(4.17,7.92/aspect)
 var direction = Vector3(0,sin(_pitch),cos(_pitch)).rotated(Vector3.UP,yaw)
 camera.position = FOCUS+direction*11.
 camera.look_at(FOCUS)
 camera.position += camera.basis*Vector3(_pan.x,_pan.y,0)
 camera.set_perspective(rad_to_deg(2.*atan(height/(22.*zoom))),.05,60.)

func location(slot:int):
 return ROWS[_name][slot/5]

func point(slot:int):
 # A doughnut hole, a basket handle and an open fan can all be at the
 # centre of their bounding box. Find a point on this prop in isolation.
 var item = _objects[slot]
 var center = item[0].mesh.get_aabb().get_center()
 var inverse = item[0].transform.affine_inverse()
 var eye = inverse*camera.position
 for offset in [Vector3.ZERO,Vector3.DOWN*.14,Vector3.LEFT*.17,
  Vector3.UP*.125,Vector3.BACK*.17,Vector3.RIGHT*.18,Vector3.DOWN*.23]:
  var p = center+offset
  if not item[1].intersect_ray(eye,(p-eye).normalized()).is_empty():
   return camera.unproject_position(item[0].transform*p)
 return camera.unproject_position(item[0].transform*center)

func pick(p:Vector2):
 if _paused or not Rect2(Vector2.ZERO,Vector2(viewport.size)).has_point(p):return -1
 var origin = camera.project_ray_origin(p)
 var direction = camera.project_ray_normal(p)
 # Intersect the rendered surfaces, including all shelving, before accepting
 # any item. Local-space acceleration trees survive both animation and swaps.
 var wall = _interior.intersect_ray(origin,direction)
 var nearest = origin.distance_squared_to(wall.position) if not wall.is_empty() else INF
 var hit = -1
 for slot in _objects.size():
  var item = _objects[slot]
  var inverse = item[0].transform.affine_inverse()
  var eye = inverse*origin
  var result = item[1].intersect_ray(eye,inverse.basis*direction)
  if result.is_empty():continue
  var distance = eye.distance_squared_to(result.position)
  if distance < nearest:
   nearest = distance
   hit = slot
 return hit

func mark(slot:int,correct:bool):
 if _marked >= 0:_objects[_marked][0].position = _positions[_marked]
 _marked = slot
 _age = 0.
 _correct = correct
 _highlight.visible = slot >= 0
 if slot >= 0:
  _highlight.position = _positions[slot]+Vector3.UP*.034
  _highlight.mesh.material.albedo_color = Color("40ffa4" if correct else "ff5c42")

func tick(dt):
 if _paused or _marked < 0:return
 _age += dt
 var t = minf(1.,_age/.43)
 var offset = Vector3.UP*.148 if _correct else Vector3.RIGHT*.076*sin(t*TAU*3.)
 _objects[_marked][0].position = _positions[_marked]+offset*sin(t*PI)
 _highlight.scale = Vector3.ONE*(.975+.051*sin(_age*5.))

func suspend():
 _paused = true
 if is_instance_valid(viewport):viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func resume():
 _paused = false
 if is_instance_valid(viewport):viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func release():
 suspend()
 if is_instance_valid(viewport):viewport.queue_free()
 _positions.clear()
 _geometry.clear()
 _objects.clear()
 _marked = -1
 _interior = null
 _highlight = null
 _studio = null
 viewport = null
 camera = null
 _name = ""
 _paused = false
