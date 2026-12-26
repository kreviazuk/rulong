extends RefCounted

# One private, demand-rendered world per active game. Positions and input
# belong to the simulation; a viewport is never part of its save state.
const Painter=preload("res://scripts/features/decor_room.gd")
var host
var view
var room
var camera
var rect=Rect2()
var scene_key=""
var nodes={}
var meshes={}

func mount(g):
 host=g

func release():
 clear()
 host=null

func clear():
 if is_instance_valid(view):view.queue_free()
 view=null
 room=null
 camera=null
 nodes.clear()
 meshes.clear()
 scene_key=""

# Call once at the beginning of draw(). Build stationary and moving meshes
# only on true. A different key replaces the entire scene.
func begin(key,field,sky="a4dfeb"):
 if is_instance_valid(view) and typeof(scene_key)==typeof(key) and scene_key==key:return false
 clear()
 scene_key=key
 rect=field
 view=SubViewport.new()
 view.own_world_3d=true
 view.size=Vector2i(field.size*1.25)
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 view.msaa_3d=Viewport.MSAA_2X
 host.add_child(view)
 room=Node3D.new()
 view.add_child(room)
 camera=Camera3D.new()
 room.add_child(camera)
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color(sky)
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff5f0")
 env.ambient_light_energy=.82
 world.environment=env
 room.add_child(world)
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-52,-34,0)
 light.light_color=Color("fff2dc")
 light.light_energy=1.08
 room.add_child(light)
 return true

func ortho(height,eye,target=Vector3.ZERO):
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=height
 camera.position=eye
 camera.look_at(target,Vector3.FORWARD if eye.x==target.x and eye.z==target.z else Vector3.UP)

func painter():
 var p=Painter.new()
 p._primitives()
 return p

func finish(p):
 p.camera.free()
 p.free()

func put(key,p,at=Vector3.ZERO,parent=null):
 meshes[key]=p._mesh()
 return copy(key,key,at,parent)

func copy(key,source,at=Vector3.ZERO,parent=null):
 var obj=MeshInstance3D.new()
 obj.mesh=meshes[source]
 obj.position=at
 nodes[key]=obj
 (room if parent==null else parent).add_child(obj)
 return obj

func paint(h):
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 h.ui.draw_texture_rect(view.get_texture(),rect,false)
