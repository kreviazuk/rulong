extends "res://scripts/features/coast_stage.gd"

# Use the same lighting, sky and skinning as the promenade but only one viewport.
const LAYERS=[["","meal"],["dishes","clean"],["toys_floor","toys_box"],["","story_open"],["sheets_messy","sheets_neat"],["laundry_floor","laundry_fold"]]
var props={}
var cloth=[]
var spots=[Vector2(-.99,1.17),Vector2(.94,1.47)]
var yaws=[PI-.22,PI+.19]
var fill:DirectionalLight3D
var close_view=false
var framing=0.
var look_target=Vector3.ZERO
var gesture=0.

func _surface(shell:bool):
 var m=ShaderMaterial.new()
 m.shader=shader("hearth")
 m.set_shader_parameter("grain",texture("grain"))
 m.set_shader_parameter("shell",shell)
 cloth.append(m)
 return m

func _add_piece(key,m):
 var packed=load(HERE+"home/"+key+".glb")
 var parent=packed.instantiate()
 add_child(parent)
 for instance in parent.find_children("*","MeshInstance3D",true,false):
  instance.material_override=m
 if parent is MeshInstance3D:parent.material_override=m
 props[key]=parent

func compose(g,level):
 quality=level
 rng.seed=181
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 viewport.add_child(self)
 cam=Camera3D.new()
 cam.near=.065
 cam.far=470.
 cam.fov=43.
 add_child(cam)
 cam.current=true
 resize(g.view)
 viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 setup_sky()
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=16.
 sun.shadow_normal_bias=1.02
 sun.shadow_bias=.052
 # Soft light from the open side of the room. Keep a single shadow
 # map on the mobile low preset.
 fill=DirectionalLight3D.new()
 fill.light_color=Color("fff3dc")
 fill.light_specular=.24
 fill.shadow_enabled=quality>0
 fill.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 fill.directional_shadow_max_distance=14.
 fill.shadow_normal_bias=1.15
 fill.shadow_bias=.042
 fill.shadow_blur=3.7
 add_child(fill)
 fill.look_at(Vector3(-.14,-1.,-.42),Vector3.UP)
 var cloth_mat=_surface(false)
 _add_piece("interior",_surface(true))
 for key in ["balcony","kitchen","lounge","bedroom"]:_add_piece(key,cloth_mat)
 for group in LAYERS:
  for key in group:
   if key!="":_add_piece(key,cloth_mat)
 # The actual bay is visible through the open curtains.
 var water=floorplate(Vector3(0,-1.52,-140),Vector2(624,310),1)
 water.material_override.set_shader_parameter("use_mirror",false)
 for boat in [Vector3(2.4,-1.45,-17.),Vector3(-7.,-1.46,-28.),Vector3(-1.,-1.45,-41.)]:
  model("sailboat",boat,1.16,1.36)
 for i in 16:
  if i in [6,7,8,9]:continue
  model("tower_"+["a","b","c"][i%3],Vector3((i-7.5)*9.2,-2.,-139.+rng.randf_range(-4.,4.)),.27,rng.randf_range(.18,.49),2)
 model("gulls",Vector3(-6.,6.,-39.),1.2,.69)
 family.setup(self,mat(7),[],quality,false,HERE+"home/alex_home.glb")
 bulb(Vector3(-1.83,1.49,-2.34),"ffd392",3.7,3.6)
 bulb(Vector3(3.28,1.1,-3.),"ffb66b",3.9,3.4)
 bulb(Vector3(-4.01,1.86,-2.91),"ffdd99",4.1,3.6)
 bulb(Vector3(-3.96,2.4,.31),"ffdeb4",5.4,2.)
 bulb(Vector3(1.2,2.83,1.58),"ffe3ba",6.2,2.3)
 # Filament sources stay local to their own pool of light.
 for pair in lights:pair[0].omni_attenuation=1.28
 orbit=0.
 elevation=.38
 zoom=6.24
 update_room(0.,[0.,0.],false,true)

func daylight(t,wet):
 if hours==t:return
 super.daylight(t,false)
 sun.look_at(Vector3(.47,-.68,1.),Vector3.UP)
 sun.light_energy=[1.65,1.61,.24][t]
 sun.light_color=Color(["fff0d9","ffb675","b6cffa"][t])
 fill.light_energy=[.56,.44,.232][t]
 env.ambient_light_color=Color(["cedce8","d3cde0","acbcea"][t])
 env.ambient_light_energy=[.488,.404,.296][t]
 env.tonemap_exposure=[.927,.976,1.101][t]
 env.fog_density=.0016
 for m in cloth:m.set_shader_parameter("hour",t)
 for pair in lights:
  pair[0].visible=true
  pair[0].light_energy=pair[1]*[.13,.22,.492][t]

func refresh(s,book):
 for i in LAYERS.size():
  var pair=LAYERS[i]
  var done=book.done(s,i)
  for j in 2:
   if pair[j]!="":props[pair[j]].visible=done==(j==1)

func view_at(p):
 return Vector3(p.x,.015,p.y)

func update_room(dt,steps,chat,snap=false):
 seconds+=dt
 gesture=move_toward(gesture,1. if chat else 0.,dt*4.)
 family.indoors(dt,spots,yaws,steps,gesture)
 for m in cloth:
  m.set_shader_parameter("dad",spots[0])
  m.set_shader_parameter("kid",spots[1])
 var speed=1. if snap else 1.-exp(-dt*7.)
 angle=lerpf(angle,orbit,speed)
 pitch=lerpf(pitch,elevation,speed)
 lens=lerpf(lens,zoom,speed)
 var pivot=view_at(spots[0])
 var middle=view_at(spots[0].lerp(spots[1],.32))
 var want=Vector3(clampf(pivot.x*.88,-4.65,4.65),.89,clampf(middle.z-.54,-2.65,2.41))
 if chat:
  want=middle.lerp(look_target,.28)
  want.y=1.07
  want.z+=.42
 framing=lerpf(framing,1. if close_view else 0.,speed)
 want.y=lerpf(want.y,.809,framing)
 var span=lerpf(lens if not chat else 5.15,3.11,framing)
 var turn=clampf(angle,-.64,.64)*(1.-.9*framing)
 var depression=lerpf(pitch,.195,framing)
 var offset=Vector3(sin(turn)*cos(depression),sin(depression),cos(turn)*cos(depression))*span
 focus=focus.lerp(want,speed)
 cam.position=focus+offset
 cam.position.x=clampf(cam.position.x,-5.79,5.79)
 cam.position.z=maxf(cam.position.z,1.66)
 cam.look_at(focus)
 for pair in floated:pair[0].position.y=pair[1]+sin(seconds*1.27+pair[0].position.x)*.092

func screen(g,pos):
 if cam.is_position_behind(pos):return Vector2(-400.,-400.)
 return cam.unproject_position(pos)*g.view/Vector2(viewport.size)

func ground(g,p):
 var pixel=p*Vector2(viewport.size)/g.view
 var floor_hit=Plane(Vector3.UP,.0).intersects_ray(cam.project_ray_origin(pixel),cam.project_ray_normal(pixel))
 if floor_hit==null:return null
 return Vector2(floor_hit.x,floor_hit.z)
