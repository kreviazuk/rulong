extends SceneTree

# Bake the coast actors into a single transparent atlas. No live 3D viewports
# are needed when browsing the full address book on a phone.
# Godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 -s art/friend_portraits.gd
const Portrait=preload("res://scripts/features/coast_neighbor_portrait.gd")
const SIZE=192
const OUT="res://assets/coast/friend_portraits.png"

func _init():bake.call_deferred()

func bake():
 if DisplayServer.get_name()=="headless":
  quit(2)
  return
 var stage=Portrait.new()
 var view=SubViewport.new()
 view.own_world_3d=true
 view.transparent_bg=true
 view.size=Vector2i(20*SIZE,SIZE)
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var camera=Camera3D.new()
 view.add_child(camera)
 camera.current=true
 camera.set_orthogonal(1.04,.1,8.)
 camera.position=Vector3(0,1.33,3)
 var sky=Environment.new()
 sky.background_mode=Environment.BG_COLOR
 sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.ambient_light_color=Color("fff6f3")
 sky.ambient_light_energy=.82
 sky.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=sky
 for item in [[-43,-36,"fff0d5",.59],[-23,144,"ffda92",.32]]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=Vector3(item[0],item[1],0)
  light.light_color=Color(item[2])
  light.light_energy=item[3]
  view.add_child(light)
 stage.scene=Node3D.new()
 view.add_child(stage.scene)
 stage.moment=1.35
 for i in 20:
  var id=i+1 if i<15 else (i+2 if i<19 else 0)
  var person=stage._person(null,id)
  stage._actor(person,1,0.)
  person.node.position=Vector3((i-9.5)*camera.size,0,0)
  if id==5: # Leave space for Louis's chef hat.
   person.node.scale=Vector3.ONE*.91
   person.node.position.y=.07
  person.node.rotation.y=PI+.23
  for mesh in person.node.find_children("*","MeshInstance3D",true,false):
   mesh.material_override.set_shader_parameter("variant",0.)
 for i in 3:await RenderingServer.frame_post_draw
 var strip=view.get_texture().get_image()
 var atlas=Image.create(5*SIZE,4*SIZE,false,strip.get_format())
 for y in 4:atlas.blit_rect(strip,Rect2i(y*5*SIZE,0,5*SIZE,SIZE),Vector2i(0,y*SIZE))
 var result=atlas.save_png(OUT)
 print("Friend portraits: ",atlas.get_size()," ",error_string(result))
 view.queue_free()
 await process_frame
 quit(0 if result==OK else 1)
