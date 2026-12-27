extends RefCounted

# A single still of the same prop shown in the room. No readback, new model,
# disk cache or second continuously rendered scene.
const SIZE = Vector2i(450,320)
var _view: SubViewport
var _camera: Camera3D
var _item: MeshInstance3D
var _shade: MeshInstance3D

func show(scene,slot:int) -> Texture2D:
 if slot < 0 or slot >= mini(15,scene._objects.size()) or not is_instance_valid(scene.viewport):
  release()
  return null
 if not is_instance_valid(_view):_open(scene.viewport.get_parent())
 _item.mesh = scene._objects[slot][0].mesh
 var box = _item.mesh.get_aabb()
 var flat = box.size.y < .48 * box.size.z
 var eye = Vector3(.26,1.05 if flat else .46,1.).normalized()
 _camera.position = eye * 4.
 _camera.look_at(Vector3.ZERO)
 # Fit the projected silhouette. A tight frame around the actual vertices
 # keeps round props and shallow dishes as legible as tall rectangular ones.
 var inverse = _camera.basis.transposed()
 var points = _item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var bounds = AABB(inverse * points[0],Vector3.ZERO)
 for p in points:bounds = bounds.expand(inverse * p)
 _camera.position += _camera.basis * bounds.get_center()
 _camera.set_orthogonal(1.29 * maxf(bounds.size.y,bounds.size.x * SIZE.y / SIZE.x),.05,10.)
 _shade.position = box.get_center() + Vector3(.02,-box.size.y * .5 + .002,-.01)
 _shade.mesh.size = Vector2(box.size.x,box.size.z) * 1.45
 _view.render_target_update_mode = SubViewport.UPDATE_ONCE
 return _view.get_texture()

func _open(parent):
 _view = SubViewport.new()
 _view.name = "WordHuntPortrait"
 _view.size = SIZE
 _view.own_world_3d = true
 _view.msaa_3d = Viewport.MSAA_2X
 _view.gui_disable_input = true
 parent.add_child(_view)
 _camera = Camera3D.new()
 _view.add_child(_camera)
 _camera.current = true
 var backdrop = Environment.new()
 backdrop.background_mode = Environment.BG_COLOR
 backdrop.background_color = Color("fff4db")
 backdrop.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 backdrop.ambient_light_color = Color("f8f5ff")
 backdrop.ambient_light_energy = .52
 backdrop.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 _camera.environment = backdrop
 _light(Vector3(-47,-32,0),Color("fff2da"),.68)
 _light(Vector3(-24,141,0),Color("ffe4af"),.34)
 _item = MeshInstance3D.new()
 _view.add_child(_item)
 var ramp = Gradient.new()
 ramp.offsets = PackedFloat32Array([0.,.32,.72,1.])
 ramp.colors = PackedColorArray([Color("58342499"),Color("60311f73"),Color("7a4d322e"),Color("7a4d3200")])
 var feather = GradientTexture2D.new()
 feather.gradient = ramp
 feather.fill = GradientTexture2D.FILL_RADIAL
 feather.fill_from = Vector2(.5,.5)
 feather.fill_to = Vector2(1.,.5)
 var mat = StandardMaterial3D.new()
 mat.albedo_texture = feather
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 _shade = MeshInstance3D.new()
 _shade.mesh = PlaneMesh.new()
 _shade.mesh.material = mat
 _view.add_child(_shade)

func _light(rotation,colour,energy):
 var sun = DirectionalLight3D.new()
 sun.rotation_degrees = rotation
 sun.light_color = colour
 sun.light_energy = energy
 _view.add_child(sun)

func release():
 if is_instance_valid(_view):
  _view.render_target_update_mode = SubViewport.UPDATE_DISABLED
  _view.queue_free()
 _view = null
 _camera = null
 _item = null
 _shade = null
