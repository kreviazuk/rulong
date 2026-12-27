extends RefCounted

# Convert either Desk events or raw pointer events to the same local actions.
# Only the first finger can manipulate pieces. A second one is admitted for
# optical zoom, never for another concurrent tap or a purchase-like action.
const MOUSE = -2
const NONE = -3
const SLOP = 9.
const KEYS = {KEY_H:"hint",KEY_L:"lang",KEY_Z:"undo",KEY_LEFT:"left",
 KEY_RIGHT:"right",KEY_PLUS:"plus",KEY_EQUAL:"plus",KEY_MINUS:"minus"}
var primary := NONE
var secondary := NONE
var start := Vector2.ZERO
var last := Vector2.ZERO
var other := Vector2.ZERO
var moved := false
var pinching := false
var sweep := {}
var carrying := -1
var _shapes := {}

func clear(a):
 primary = NONE
 secondary = NONE
 a.pressed = ""
 a.drag = a.OFF
 a.contact = a.OFF
 sweep.clear()
 moved = false
 pinching = false
 carrying = -1

func forget_meshes():
 _shapes.clear()

# The tail and dorsal plates run far beyond a single finger-sized target.
# Test the actual casts in camera depth order, with no collision world or
# per-frame ray sweep. Generate a triangle index only for intersected boxes.
func _visible_cast(stage,p:Vector2) -> int:
 var pixel = p*Vector2(stage.viewport.size)/stage.size
 var eye = stage.lens.project_ray_origin(pixel)
 var ray = stage.lens.project_ray_normal(pixel)
 var closest = INF
 var result = -1
 for i in stage.parts.size():
  var cast = stage.parts[i]
  if not cast.visible: continue
  var local = cast.global_transform.affine_inverse()
  var start_local = local*eye
  var direction = local.basis*ray
  if cast.mesh.get_aabb().intersects_ray(start_local,direction)==null: continue
  var uid = cast.mesh.get_instance_id()
  if not _shapes.has(uid): _shapes[uid] = cast.mesh.generate_triangle_mesh()
  var hit = _shapes[uid].intersect_ray(start_local,direction)
  if hit.is_empty(): continue
  var distance = eye.distance_squared_to(cast.to_global(hit.position))
  if distance<closest:
   closest = distance
   result = i
 return result

func _hit(a,p:Vector2) -> String:
 if not a.field.has_point(p): return ""
 var best = ""
 var distance = INF
 for id in a.hot:
  var box:Rect2 = a.hot[id]
  if not box.has_point(p): continue
  if a.confirm and id not in ["yes","no"]: continue
  if a.blocked and id not in ["lang","exit"]: continue
  # Large digging targets can overlap the panel by a few pixels.
  if id.begins_with("slot:") or (id.begins_with("part:") and a.book.phase!="build"):
   if not a.area.has_point(p): continue
  else: return id
  var d = p.distance_squared_to(box.get_center())
  if d < distance:
   distance = d
   best = id
 # Keep the centre of a marked joint easy to hit, even through a gap in
 # the ribs. Outside that centre the nearer visible surface takes priority.
 if a.book.phase=="show" and not a.confirm and a.area.has_point(p) and distance>12.*12.:
  var cast = _visible_cast(a.stage,p-a.area.position)
  if cast>=0: return "part:"+str(cast)
 return best

func _number(id:String) -> int:
 return int(id.get_slice(":",1))

func _sweep(a,p):
 # Interpolate between events. A fast pass crosses just as much sand as a
 # slow one. A crust or clean bone is a hard stop for the brush.
 var steps = maxi(1,ceili(last.distance_to(p)/10.))
 for n in steps+1:
  var at = last.lerp(p,float(n)/steps)
  if not a.area.has_point(at): continue
  var id = _hit(a,at)
  if not id.begins_with("part:"): continue
  var i = _number(id)
  if a.book.depth[i] not in [0,1,3]: continue
  if sweep.has(i) and at.distance_to(sweep[i]) < 18.: continue
  a.stroke(i,at)
  sweep[i] = at
 if a.area.has_point(p): a.contact = p-a.area.position

func _begin(a,p,pointer):
 if primary != NONE:
  if pointer!=primary and secondary==NONE and a.book.phase in ["show","kit"] \
   and a.area.has_point(start) and a.area.has_point(p) and not a.confirm and not a.blocked:
   secondary = pointer
   other = p
   pinching = true
   a.pressed = ""
  return
 primary = pointer
 start = p
 last = p
 a.pressed = _hit(a,p)
 if a.confirm or a.blocked: return
 if a.book.phase=="build":
  if a.pressed=="preview": carrying = a.selected
  if a.pressed.begins_with("part:"):
   var i = _number(a.pressed)
   if not (a.book.slots & (1<<i)): carrying = i
 if a.book.phase=="dig" and a.area.has_point(p): a.contact = p-a.area.position

func _move(a,p):
 moved = moved or start.distance_to(p)>SLOP
 if moved and not a.confirm and not a.blocked:
  if carrying >= 0: a.drag = p
  elif a.area.has_point(start):
   if a.book.phase in ["kit","show"]: a.orbit((p.x-last.x)*TAU/a.area.size.x)
   elif a.book.phase=="dig" and a.tool=="brush": _sweep(a,p)
 last = p

func _end(a,p):
 var pressed = a.pressed
 var hit = _hit(a,p)
 var piece = carrying
 var did_move = moved or start.distance_to(p)>SLOP
 var from_scene = a.area.has_point(start)
 clear(a)
 if did_move and piece >= 0:
  a.place(piece,_number(hit) if hit.begins_with("slot:") else -1)
 elif did_move and from_scene:
  return
 elif hit!="" and hit==pressed:
  if a.book.phase=="dig" and hit.begins_with("part:"): a.stroke(_number(hit),p)
  else: a.command(hit)

func touch(a,kind,p:Vector2,pointer:int):
 if kind=="cancel" or not p.is_finite():
  if pointer in [primary,secondary]: clear(a)
  return
 if kind=="down":
  _begin(a,p,pointer)
  return
 if pointer not in [primary,secondary] or primary==NONE: return
 if pinching:
  if kind=="up":
   clear(a)
   return
  var old = last.distance_to(other)
  if pointer==primary: last=p
  else: other=p
  if old>12.: a.magnify(last.distance_to(other)/old)
 elif kind=="move": _move(a,p)
 elif kind=="up": _end(a,p)

func _key(a,key):
 if key==KEY_ESCAPE:
  clear(a)
  a.back()
  return
 if primary!=NONE or a.confirm: return
 var id = KEYS.get(key,"")
 if key in [KEY_SPACE,KEY_ENTER]: id = "kit" if a.book.phase=="kit" else "tag"
 if key>=KEY_1 and key<=KEY_8:
  var i = key-KEY_1
  match a.book.phase:
   "dig":
    if i<3: id = a.TOOLS[i]
   "sort": id = "cat:"+str(i)
   "build": id = "part:"+str(i)
 if a.hot.has(id): a.command(id)

func capture(a,e):
 if e is InputEventScreenTouch:
  touch(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position-a.origin,e.index)
 elif e is InputEventScreenDrag:
  touch(a,"move",e.position-a.origin,e.index)
 elif e is InputEventMouse and e.device!=-1:
  if e is InputEventMouseMotion: touch(a,"move",e.position-a.origin,MOUSE)
  elif e is InputEventMouseButton:
   if e.button_index==MOUSE_BUTTON_LEFT:
    touch(a,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position-a.origin,MOUSE)
   elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] \
    and not a.confirm and not a.blocked and a.area.has_point(e.position-a.origin):
    a.magnify(1.12 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.12)
 elif e is InputEventKey and e.pressed and not e.echo: _key(a,e.keycode)
