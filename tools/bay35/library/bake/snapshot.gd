extends SceneTree

# Offline geometry audit. The normal game and the visual tests never invoke
# this. Export actual headless transforms, skinned vertices and 3D labels only
# to a caller-created temporary directory. No player state is needed.
const Room = preload("res://scripts/features/bay35/library/art/room.gd")
const Shift = preload("res://scripts/features/bay35/library/rules/shift.gd")
const Aisles = preload("res://scripts/features/bay35/library/aisles.gd")
var viewport = SubViewport.new()
var aisle = Aisles.new()
var pose = aisle.initial()
var shift = Shift.new()
var room = Room.new()
var stream: FileAccess
var folder := ""

func _initialize():
 call_deferred("_run")

func _floats(v):
 stream.store_buffer(PackedFloat32Array(v).to_byte_array())

func _vec(v: Vector3):
 _floats([v.x,v.y,v.z])

func _surface(node: MeshInstance3D, index: int):
 var a = node.mesh.surface_get_arrays(index)
 var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
 var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
 var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
 var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
 var actor = a[Mesh.ARRAY_BONES] != null
 var uv := PackedVector2Array()
 if actor:
  uv = a[Mesh.ARRAY_TEX_UV]
  var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
  var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
  var skeleton = node.get_node(node.skeleton)
  var joints = []
  for i in node.skin.get_bind_count():
   var j = node.skin.get_bind_bone(i)
   if j < 0: j = skeleton.find_bone(node.skin.get_bind_name(i))
   joints.append(skeleton.global_transform*skeleton.get_bone_global_pose(j)*node.skin.get_bind_pose(i))
  var width = bones.size()/v.size()
  for i in v.size():
   var p := Vector3.ZERO
   var normal := Vector3.ZERO
   for k in width:
    var lane = i*width+k
    if weights[lane] == 0.: continue
    var t = joints[bones[lane]]
    p += t*v[i]*weights[lane]
    normal += t.basis*n[i]*weights[lane]
   v[i] = p
   n[i] = normal.normalized()
 else:
  var t = node.global_transform
  v = t*v
  for i in n.size(): n[i] = (t.basis*n[i]).normalized()
 stream.store_32(v.size())
 stream.store_32(indices.size())
 stream.store_32(int(actor))
 stream.store_32(int(node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
 stream.store_buffer(v.to_byte_array())
 stream.store_buffer(n.to_byte_array())
 stream.store_buffer(c.to_byte_array())
 if actor: stream.store_buffer(uv.to_byte_array())
 stream.store_buffer(indices.to_byte_array())

func _snapshot(name: String, size: Vector2i):
 viewport.size = size
 for i in 21: room.sync(shift,pose,1./30.)
 var cam = room.camera
 stream = FileAccess.open(folder.path_join(name+".bin"),FileAccess.WRITE)
 _floats([size.x,size.y,size.y*.5/tan(deg_to_rad(cam.fov*.5)),cam.near])
 _vec(cam.position)
 for i in 3: _vec(cam.basis[i])
 var walker = room.finish.get_shader_parameter("walker")
 var trolley = room.finish.get_shader_parameter("trolley")
 _floats([walker.x,walker.y,trolley.x,trolley.y])
 for child in room.root.find_children("*","MeshInstance3D",true,false):
  if not child.is_visible_in_tree(): continue
  for i in child.mesh.get_surface_count(): _surface(child,i)
 stream.store_32(0)
 for tag in room.root.find_children("*","Label3D",true,false):
  if not tag.is_visible_in_tree(): continue
  stream.store_pascal_string(tag.text)
  _vec(tag.global_position)
  for axis in [0,1]: _vec(tag.global_transform.basis[axis]*tag.pixel_size*tag.font_size)
  _floats([tag.modulate.r,tag.modulate.g,tag.modulate.b])
 stream.store_32(0)
 stream.close()
 print("CPU geometry ",name," ",size)

func _run():
 folder = OS.get_environment("LIBRARY_AUDIT_DIR")
 if folder == "" or not DirAccess.dir_exists_absolute(folder):
  push_error("Set LIBRARY_AUDIT_DIR to an isolated directory.")
  quit(1)
  return
 viewport.own_world_3d = true
 root.add_child(viewport)
 shift.reset(false)
 room.mount(viewport,shift,1)
 _snapshot("aisle",Vector2i(1544,696))
 pose.zoom = "cart"
 _snapshot("cart",Vector2i(1544,696))
 pose.zoom = "A"
 pose.point = aisle.FRONT.A
 pose.cart = pose.point + Vector2.UP*aisle.HANDLE
 _snapshot("shelf",Vector2i(1024,768))
 shift.act("take","b01")
 shift.act("desk")
 shift.act("ask")
 pose.zoom = "desk"
 pose.point = aisle.FRONT.desk
 pose.cart = pose.point + Vector2.UP*aisle.HANDLE
 _snapshot("desk",Vector2i(1024,768))
 room.release()
 viewport.queue_free()
 await process_frame
 quit()
