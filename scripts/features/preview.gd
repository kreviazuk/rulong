extends RefCounted
# Render one model only when the selection changes. Keep UI previews out of the town.
const Road=preload("res://scripts/features/drive_street.gd")
var viewport
var object
var current=""
var camera

func select(g,key):
 if not is_instance_valid(viewport):
  viewport=SubViewport.new()
  viewport.size=Vector2i(448,448)
  viewport.own_world_3d=true
  viewport.transparent_bg=true
  viewport.msaa_3d=Viewport.MSAA_2X
  g.add_child(viewport)
  var light=DirectionalLight3D.new()
  light.rotation_degrees=Vector3(-41,-32,0)
  light.light_energy=.82
  viewport.add_child(light)
  var studio=WorldEnvironment.new()
  studio.environment=Environment.new()
  studio.environment.background_mode=Environment.BG_COLOR
  studio.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
  studio.environment.ambient_light_color=Color.WHITE
  studio.environment.ambient_light_energy=.76
  viewport.add_child(studio)
  camera=Camera3D.new()
  camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  viewport.add_child(camera)
  camera.current=true
 if current==key and is_instance_valid(object):return
 current=key
 if is_instance_valid(object):object.free()
 var car=key.begins_with("auto")
 object=Road.private_car(g,viewport,key) if car else g.model(key,viewport,Vector3.ZERO)
 camera.size=4.25 if car else 10.55
 var center=Vector3(0,.78 if car else 3.12,0)
 camera.position=center+Vector3(6,4.4,12)
 camera.look_at(center)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
func draw(g,x,y,size):
 if is_instance_valid(viewport):
  g.ui.draw_texture_rect(viewport.get_texture(),g.rect(x-size/2.,y-size/2.,size,size),false)
