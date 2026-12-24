extends SceneTree
# Isolated Godot viewport for the Maple Bay ocean drive. No game, autoload or save objects.
const HERE="res://tools/coast_study/"
const OUT="res://output/coast_study/"
const SHOTS=[
 ["cafe",0,Vector3(7.913,1.681,7.19),Vector3(10.56,2.011,-1.71),54.2],
 ["drive",1,Vector3(-.051,1.84,-38.635),Vector3(.972,1.722,-49.8),48.],
 ["hotel",2,Vector3(-6.394,1.335,3.297),Vector3(11.94,5.0,-15.37),56.],
 ["coast",0,Vector3(-3.71,1.345,-41.21),Vector3(2.24,1.785,-47.69),44.7],
 ["blue",2,Vector3(6.462,1.502,6.02),Vector3(10.768,2.28,-.736),53.],
 ["marina",1,Vector3(-9.014,2.57,-17.98),Vector3(-19.77,2.29,-28.18),44.4]]
var scene:Node3D
var cam:Camera3D
var mirror:Camera3D
var reflection:SubViewport
var env:Environment
var sky_mat:ShaderMaterial
var sun:DirectionalLight3D
var shaders={}
var mats={}
var colors={}
var textures={}
var library={}
var hours=-1
var lights=[]
var index=0
var advanced=false
var flags=OS.get_cmdline_user_args()
var input_ready=false
var errors=0
var lightmats=[]
var cars=[]
var probe:ReflectionProbe
var shower:MultiMeshInstance3D
var rng=RandomNumberGenerator.new()
var fast=false

func _init():
 start.call_deferred()

func shader(id):
 if not shaders.has(id):
  var s=Shader.new()
  var path=HERE+("surface" if id=="awning" else id)+".gdshader"
  var body=FileAccess.get_file_as_string(path)
  s.code=body.replace("cull_disabled","cull_back") if id=="awning" else body
  shaders[id]=s
 return shaders[id]

func texture(path):
 if not textures.has(path):
  var im=Image.load_from_file(path)
  if im==null:
   push_error(path)
   errors+=1
   return null
  if path.ends_with(".jpg"):im.generate_mipmaps()
  textures[path]=ImageTexture.create_from_image(im)
 return textures[path]

func mat(role,variant=0.):
 var id=str(role)+"/"+str(variant)
 if mats.has(id):return mats[id]
 var m=ShaderMaterial.new()
 if role<10:
  m.shader=shader("awning" if role==4 else "surface")
  m.set_shader_parameter("role",role)
  m.set_shader_parameter("variant",variant)
 else:
  m.shader=shader("ground")
  m.set_shader_parameter("kind",role-10)
  m.set_shader_parameter("asphalt",texture(HERE+"asphalt_02_diff_2k.jpg"))
  m.set_shader_parameter("bump",texture(HERE+"asphalt_02_nor_gl_2k.jpg"))
  m.set_shader_parameter("planar",reflection.get_texture())
 m.set_shader_parameter("grain",textures.grain)
 mats[id]=m
 return m

func model(key,pos,ry=0.,sz=1.,role=0,variant=0.):
 if not library.has(key):
  var source=""
  for base in [HERE,"res://tools/cafe_study/","res://tools/cafe_film/","res://assets/models/"]:
   var file=base+key+".glb"
   if FileAccess.file_exists(file):
    source=file
    break
  if source.is_empty():
   print("MISSING ",key)
   errors+=1
   return null
  var doc=GLTFDocument.new()
  var state=GLTFState.new()
  if doc.append_from_file(ProjectSettings.globalize_path(source),state)!=OK:
   errors+=1
   return null
  var tree=doc.generate_scene(state)
  var nodes=tree.find_children("*","MeshInstance3D",true,false)
  if tree is MeshInstance3D:nodes.push_front(tree)
  if nodes.size()!=1:
   push_error("Expected single mesh: "+key)
   tree.free()
   errors+=1
   return null
  library[key]=nodes[0].mesh
  tree.free()
 var item=MeshInstance3D.new()
 item.mesh=library[key]
 item.name=key
 item.material_override=mat(role,variant)
 item.position=pos
 item.rotation.y=ry
 item.scale=Vector3.ONE*sz
 scene.add_child(item)
 return item

func pigment(key,power=0.):
 var label=key+str(power)
 if colors.has(label):return colors[label]
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(key)
 m.roughness=.76
 if power>0:
  m.emission_enabled=true
  m.emission=Color(key)
  lightmats.append([m,power])
 colors[label]=m
 return m

func slab(pos,dimensions,m,zone=1,shadows=true):
 var item=MeshInstance3D.new()
 var box=BoxMesh.new()
 box.size=dimensions
 item.mesh=box
 item.material_override=m
 item.layers=zone
 item.position=pos
 if not shadows:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 scene.add_child(item)
 return item

func floorplate(pos,dimensions,role):
 var item=MeshInstance3D.new()
 var p=PlaneMesh.new()
 p.size=dimensions
 item.mesh=p
 item.position=pos
 item.layers=2
 item.material_override=mat(10+role)
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 scene.add_child(item)
 return item

func bulb(pos,tint,radius,strength):
 var lamp=OmniLight3D.new()
 lamp.position=pos
 lamp.light_color=Color(tint)
 lamp.light_specular=.15 if radius<3.4 else (.021 if radius<6.6 else .275)
 lamp.omni_range=radius
 lamp.omni_attenuation=1.8
 lamp.light_size=.25 if advanced else 0.
 scene.add_child(lamp)
 lights.append([lamp,strength])
 return lamp

func setup():
 scene=Node3D.new()
 scene.name="MapleBayWaterfront"
 root.add_child(scene)
 cam=Camera3D.new()
 cam.near=.085
 cam.far=1100.
 scene.add_child(cam)
 cam.current=true
 reflection=SubViewport.new()
 reflection.size=Vector2i(root.size*.69)
 reflection.world_3d=root.world_3d
 reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 reflection.disable_3d=false
 root.add_child(reflection)
 mirror=Camera3D.new()
 mirror.cull_mask=1
 mirror.far=cam.far
 mirror.near=.08
 reflection.add_child(mirror)
 mirror.current=true
 root.msaa_3d=Viewport.MSAA_2X if fast else Viewport.MSAA_4X
 if advanced and not fast and "--capture" in flags and "--travel" not in flags:root.scaling_3d_scale=1.36
 if advanced:root.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 var bytes=FileAccess.get_file_as_bytes("res://tools/cafe_study/grain.rgb")
 var grain=Image.create_from_data(512,512,false,Image.FORMAT_RGB8,bytes)
 grain.generate_mipmaps()
 textures.grain=ImageTexture.create_from_image(grain)
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky_mat=ShaderMaterial.new()
 sky_mat.shader=shader("sky")
 sky_mat.set_shader_parameter("compat",not advanced)
 env.sky.sky_material=sky_mat
 env.sky.radiance_size=Sky.RADIANCE_SIZE_256
 env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_AGX if advanced else Environment.TONE_MAPPER_ACES
 env.tonemap_white=6.
 env.fog_enabled=true
 env.fog_sky_affect=.02
 env.fog_sun_scatter=.034
 env.adjustment_enabled=true
 env.adjustment_contrast=1.078 if advanced else .997
 env.adjustment_saturation=1.234 if advanced else 1.01
 if advanced:
  env.glow_enabled=true
  env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
  env.glow_hdr_threshold=1.53
  env.glow_strength=.63
  env.glow_hdr_scale=.38
  env.ssao_enabled=true
  env.ssao_radius=1.27
  env.ssao_intensity=2.54
  env.ssao_power=1.68
  env.ssao_light_affect=.325
  env.ssao_ao_channel_affect=.51
  env.ssil_enabled=not fast
  env.ssil_radius=2.4
  env.ssil_intensity=.82
 if advanced:
  probe=ReflectionProbe.new()
  probe.name="Street reflections"
  probe.size=Vector3(52,22,53)
  probe.box_projection=true
  probe.cull_mask=1
  probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
  probe.max_distance=165.
  probe.intensity=1.036
  probe.update_mode=ReflectionProbe.UPDATE_ONCE
  scene.add_child(probe)
 var world=WorldEnvironment.new()
 world.environment=env
 scene.add_child(world)
 sun=DirectionalLight3D.new()
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=110.
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_split_1=.105
 sun.directional_shadow_split_2=.24
 sun.directional_shadow_split_3=.524
 sun.shadow_bias=.022
 sun.shadow_normal_bias=.89
 sun.shadow_blur=1.6
 scene.add_child(sun)
 RenderingServer.directional_shadow_atlas_set_size(4096,true)

func daylight(t):
 hours=t
 if shower:shower.visible=t==2
 if probe:probe.origin_offset=Vector3(0.,0.,.102+.01*t)
 var az=[-1.788,-.41,-1.07][t]
 var height=[.839,.086,.46][t]
 var hdr=["kloofendal_48d_partly_cloudy_puresky","industrial_sunset_puresky","qwantani_dusk_2_puresky"][t]
 sky_mat.set_shader_parameter("clouds",texture(HERE+hdr+".hdr"))
 sky_mat.set_shader_parameter("azimuth",az)
 sky_mat.set_shader_parameter("hour",t)
 sun.look_at(-Vector3(sin(az)*cos(height),sin(height),-cos(az)*cos(height)),Vector3.UP)
 sun.light_color=Color(["ffeed2","ffb871","93bfff"][t])
 sun.light_energy=[3.264,2.42,.492][t] if advanced else [2.023,1.84,.328][t]
 env.ambient_light_color=Color(["aecaf1","b2b2e5","818ecd"][t])
 env.ambient_light_energy=[.503,.437,.194][t] if advanced else [.339,.392,.223][t]
 env.ambient_light_sky_contribution=.0
 env.tonemap_exposure=[.932,.818,1.045][t] if advanced else [.747,.93,1.138][t]
 env.fog_light_color=Color(["a7c9e5","e7868c","4866a2"][t])
 env.fog_light_energy=[1.04,.735,.43][t]
 env.fog_density=[.00193,.00253,.00376][t]
 env.glow_intensity=[.11,.143,.29][t]
 for m in mats.values():
  m.set_shader_parameter("hour",t)
  if m.shader==shaders.ground:m.set_shader_parameter("humidity", [.001,.34,.89][t])
 for pair in lights:
  pair[0].visible=t>0
  pair[0].light_energy=pair[1]*[.028,.012,.244][t] if advanced else [.051,.131,.683][t]
 for pair in lightmats:pair[0].emission_energy_multiplier=pair[1]*[.01,.4,1.][t]

func avenue():
 floorplate(Vector3(0,0,-45),Vector2(13.1,426),0)
 floorplate(Vector3(10.25,.15,-45),Vector2(7.5,426),2)
 floorplate(Vector3(-8.15,.15,-45),Vector2(3.3,426),2)
 floorplate(Vector3(-32,-.84,-142),Vector2(1450,1570),1)
 slab(Vector3(23.,-.61,-43),Vector3(65.,1.18,424.),pigment("7d7466"),2,false)
 for sign in [-1.,1.]:
  slab(Vector3(6.515*sign,.064,-45),Vector3(.143,.15,425.),pigment("aea590"),2,false)
  if sign<0:
   slab(Vector3(-9.453,.273,-45),Vector3(.475,.55,425.),pigment("b9ad9a"))
   for h in [.83,1.085]:
    slab(Vector3(-9.453,h,-45),Vector3(.058,.06,425.),pigment("7c8a8e"))
   for k in range(-12,48):
    slab(Vector3(-9.453,.79,-k*3.41),Vector3(.085,.66,.084),pigment("90979d"))
 for z in [11.6,-6.55,-11.25,-25.89,-32.9,-44.,-55.,-67.,-77.,-91.,-103.,-121.,-137.,-149.]:
  for s in [-1.,1.]:
   if s>0 and z==-11.25:continue
   var at=Vector3(7.4*s,.143,z+s*rng.randf_range(-1.4,1.4))
   if z==-6.55 and s>0:at.z=-4.28
   var p=rng.randf_range(.87,1.26)
   model("palm_a" if p>.965 else "palm_b",at,rng.randf_range(0,6.28),p,3)
   if z>-80.:
    slab(at+Vector3.UP*.026,Vector3(1.33,.057,1.35),pigment("5a4936"))
    if z<0.:model("coastal_bush",at,.98*p,.684,3)
 for k in range(-1,7):
  var side=-1. if k%2==1 else 1.
  var z=-21.1*k-5.52
  model("mast",Vector3(6.78*side,.151,z),0. if side>0 else PI,1.,5)
  bulb(Vector3(3.74*side,7.86,z),"ffc78d",13.1,17.)
 for z in [-30.8,-85.]:
  model("signal",Vector3(6.81,.15,z),0.,1.,5)
 for j in [2.,-15.8,-32.16,-54.4]:
  model("bench",Vector3(-8.6,.151,j),PI*.5)
  model("hydrant",Vector3(6.965,.151,j-6.))
 for i in range(44):
  var z=rng.randf_range(-271.,-193.)
  var x=-306.+i*13.14
  if x< -68. and x> -159.:continue
  var s=rng.randf_range(.485,1.156)
  if x> -42. and x<19.:s*=.473
  model("tower_"+["a","b","c"][i%3],Vector3(x,-.54,z),rng.randf_range(-.13,.13),s,2)
 slab(Vector3(-244.,-.498,-239.),Vector3(185.,1.46,148.),pigment("8b826c"))
 slab(Vector3(136.,-.498,-239.),Vector3(402.,1.46,148.),pigment("8b826c"))
 for k in range(12):
  var z=21.-k*16.92
  model("tower_"+["c","a","b"][k%3],Vector3(33.+rng.randf_range(-3.,7.),-.14,z),-PI/2,rng.randf_range(.53,1.05),2)
 for z in [-17.,-64.,-97.,23.6]:
  model("hotel",Vector3(20.46,.15,z),-PI/2,1.,2)
  for d in [-1.861,1.861]:
   bulb(Vector3(12.47,2.936,z+d),"ffb469",6.3,4.47)
  for y in [4.15,8.35,12.49]:
   bulb(Vector3(12.43,y,z),"ff1970",4.7,3.8)
  for d in [-6.,6.]:
   bulb(Vector3(13.,4.,z+d),"16efff",4.,3.1)

func shops():
 for z in [0.,-34.,-44.,-78.,12.]:
  var ctr=Vector3(15.04,.15,z)
  var turn=-PI/2
  model("shop",ctr,turn,1.135,4)
  if z==0:
   model("accents",ctr,turn,1.135,3)
   model("bicycle",Vector3(7.496,.151,2.314),-.885)
   model("flowers",Vector3(7.496,1.248,2.314)+Vector3(0,0,.58).rotated(Vector3.UP,-.885),.056,.562,3)
   for d in [-.46,.55]:
    model("wheel",Vector3(7.496,.417,2.314)+Vector3(0,0,d).rotated(Vector3.UP,-.885),-.885)
   model("menu",Vector3(11.18,.157,-.216),turn+.55)
  for s in [-1.,1.]:
   model("planter",Vector3(12.47,.85,z+2.13*s),turn,1.1,3)
   model("tea" if z==0 else "bistro",Vector3(11.33,.15,z+s*2.31),turn+s*.28,1.)
   bulb(Vector3(12.182,2.24,z+3.42*s),"ffb869",5.,4.5)
   bulb(Vector3(13.34,1.99,z+2.12*s),"ffbc76",3.2,4.)
  model("tree_a",Vector3(11.98,.15,z+4.24),.07,1.33,3)
  model("verge",Vector3(11.98,.16,z+4.24),turn,1.,3)
 for z in [-28.,-50.,-54.,-107.,-116.,-122.,-143.,-158.]:
  model("palm_b",Vector3(10.57,.15,z),.67,1.285,3)
 for z in [-4.,-83.,-54.,12.]:
  model("palm_a",Vector3(11.97,.15,z),.15,1.35,3)
 model("alex",Vector3(9.155,.155,1.08))
 model("ruby",Vector3(10.055,.155,1.08))
 var idx=0
 for z in [-7.6,-24.,-14.,-14.9,-19.4,-35.,-38.,-52.,-33.,-64.,-49.]:
  var x=8.94+rng.randf_range(-.89,1.92)
  if z==-14.:x=10.59
  if z==-7.6:x=8.284
  var item="walker_a" if idx%2==0 else "walker_b"
  model(item,Vector3(x,.153,z),rng.randf_range(-.39,.39)+PI*(idx%2),rng.randf_range(.941,1.055),6,float(idx%3))
  idx+=1
 for z in [-1.,-18.45,-39.,-62.6]:
  model("walker_b",Vector3(-8.24,.16,z),PI*1.7,1.015)
 for j in range(8):
  model("sailboat",Vector3(rng.randf_range(-110.,-37.),-.82,rng.randf_range(-143.,34.)),rng.randf_range(0.,PI),rng.randf_range(.9,2.3))
 for p in [Vector3(1.884,0,-46.),Vector3(4.58,0,-13.86),Vector3(5.74,.0,-3.46),Vector3(-1.885,0,-31.5),Vector3(1.85,0,-76.5),Vector3(4.42,0,-99.67),Vector3(-2.05,0,-89.4),Vector3(-4.32,0,-145.),Vector3(1.82,0,-124.),Vector3(-4.94,0,7.94)]:
  var ry=PI if p.x<0. else 0.
  var main=cars.size()<2
  var key="suv" if cars.size() in [3,4,6,9] else "coupe"
  var m=model(key,p,ry,1.,1,0. if main else (.4 if cars.size()%2 else .91))
  cars.append(m)
  for d in [-.61,.61]:
   bulb(p+Vector3(d,.831 if key=="suv" else .55,-2.883).rotated(Vector3.UP,ry),"fff3dd",5.74,.941)
   if main:
    var tail=bulb(p+Vector3(d,.436,2.69),"ff2113",2.29,1.398)
    tail.light_cull_mask=2

func position_view(id):
 index=posmod(id,SHOTS.size())
 var shot=SHOTS[index]
 if hours!=shot[1]:daylight(shot[1])
 cam.position=shot[2]
 cam.look_at(shot[3],Vector3.UP)
 cam.fov=shot[4]
 if probe:
  probe.position=Vector3(-.63,2.044,cam.position.z-5.742)
  probe.origin_offset=Vector3(0,0,.007*index)
 root.title="枫叶湾   ·   海岸大道      "+shot[0]+"   /   "+RenderingServer.get_current_rendering_method()+"     1–6 机位   T 换光   WASD 移动   拖动环视"
 sync_mirror()

func sync_mirror():
 mirror.position=cam.position*Vector3(1,-1,1)
 if index==5:mirror.position.y-=1.68
 if shower:shower.position=cam.position+cam.basis.z*(-12.)
 mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
 mirror.fov=cam.fov

class Controls extends Node:
 var owner_tree
 func _input(e):
  var c=owner_tree
  if not c.input_ready:return
  if e is InputEventKey and e.pressed and not e.echo:
   match e.keycode:
    KEY_ESCAPE:c.quit()
    KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:c.position_view(e.keycode-KEY_1)
    KEY_RIGHT:c.position_view(c.index+1)
    KEY_LEFT:c.position_view(c.index-1)
    KEY_T:c.daylight((c.hours+1)%3)
    KEY_R:c.position_view(c.index)
  if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
   c.cam.rotation.y-=e.relative.x*.004
   c.cam.rotation.x=clampf(c.cam.rotation.x-e.relative.y*.004,-1.45,1.45)
   c.sync_mirror()
  if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
   c.cam.fov=clampf(c.cam.fov+(2 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -2),22.,88.)
   c.sync_mirror()
 func _process(dt):
  var c=owner_tree
  if not c.input_ready:return
  var v=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
  if v.length_squared()>0:
   c.cam.position+=c.cam.basis*v*dt*7.
   c.cam.position.y=maxf(.35,c.cam.position.y)
   c.sync_mirror()

func start():
 print("ENGINE ",Engine.get_version_info().string," | ",RenderingServer.get_current_rendering_method()," | ",RenderingServer.get_current_rendering_driver_name()," | ",RenderingServer.get_video_adapter_name())
 advanced=RenderingServer.get_current_rendering_method()=="forward_plus"
 fast="--fast" in flags
 rng.seed=221
 setup()
 avenue()
 shops()
 seafront()
 print("3D objects ",scene.get_child_count()," | Models ",library.size()," | 3D scale ",root.scaling_3d_scale)
 if errors>0:
  quit(1)
  return
 if "--travel" in flags:
  await travel()
 elif "--capture" in flags:
  var label="fast-" if fast else ("plus-" if advanced else "compat-")
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
  for j in SHOTS.size():
   if "--all" not in flags and SHOTS[j][0] not in flags:continue
   position_view(j)
   for f in (16 if advanced else 4):
    await process_frame
    RenderingServer.force_draw(false)
   var image=root.get_texture().get_image()
   var file=OUT+label+SHOTS[j][0]+".png"
   if image.save_png(file)!=OK:errors+=1
   print("VIEWPORT ",file," ",image.get_size(),"  |  draw calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  quit(0 if errors==0 else 1)
 else:
  position_view(0)
  var ctl=Controls.new()
  ctl.owner_tree=self
  root.add_child(ctl)
  input_ready=true
func seafront():
 drizzle()
 model("shore",Vector3.ZERO,0.,1.,2)
 model("steelwork",Vector3.ZERO,0.,1.,0)
 model("jetty",Vector3(-36.45,.138,-31.54),0.,1.,5)
 model("jetty",Vector3(-64.46,.138,-83.54),0.,1.,5)
 model("gulls",Vector3(-47.,12.13,-47.),-.91,.713)
 model("gulls",Vector3(-16.,18.2,-108.),.8,1.2)
 for k in 7:
  if k%2==1 or k==2:continue
  model("sailboat",Vector3(-34.5+k*2.74,-.772,-36.1-.08*k),1.04+.105*k,1.72 if k==4 else (1.155 if k==2 else .945))
 for k in range(13):
  var x=-235.+k*18.57
  if x>-156 and x< -69:continue
  model("palm_a",Vector3(x,.31,-161.9),.625*k,.92+.13*(k%4),3)
 model("walker_b",Vector3(-28.76,.283,-31.48),-1.637)
 model("walker_a",Vector3(-30.13,.283,-31.58),1.34,1.05,6,2.)
 slab(Vector3(-9.88,.17,-31.54),Vector3(1.5,.17,1.81),pigment("695446"))
 for z in [-20.95,-13.05,-60.05,-67.95]:
  slab(Vector3(11.33,.391,z),Vector3(1.11,.482,2.69),pigment("995e56"))
  slab(Vector3(11.33,.664,z),Vector3(1.136,.071,2.728),pigment("f4d6ae"))
  for s in [-1.,1.]:
   model("coastal_bush",Vector3(11.34,.681,z+.55*s),s*.84,.735,3)
 for s in [-1.,1.]:
  var entrance=Vector3(11.674,2.22,-17.+2.84*s)
  bulb(entrance,"ff3072",5.93,5.193)
  bulb(entrance+Vector3(1.01,3.29,2.21*s),"32e7ff",5.489,6.871)
 bulb(Vector3(8.378,2.263,2.864),"ffc17e",4.8,3.048)
 for z in [-.015,-34.,-44.]:
  bulb(Vector3(11.13,2.793,z),"ffd99c",6.052,4.387)

func drizzle():
 var seed_gen=RandomNumberGenerator.new()
 seed_gen.seed=82
 var streak=BoxMesh.new()
 streak.size=Vector3(.0028,.132,.0028)
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.albedo_color=Color(.737,.815,.964,.236)
 streak.material=material
 var multi=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D
 multi.mesh=streak
 multi.instance_count=4624
 for i in multi.instance_count:
  var loc=Vector3(seed_gen.randf_range(-17.,17.),seed_gen.randf_range(-1.3,16.),seed_gen.randf_range(-17.,17.))
  var axis=Basis(Vector3(0,0,1),-.117).scaled(Vector3.ONE*seed_gen.randf_range(.51,1.22))
  multi.set_instance_transform(i,Transform3D(axis,loc))
 shower=MultiMeshInstance3D.new()
 shower.multimesh=multi
 shower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shower.layers=2
 scene.add_child(shower)

# A short, repeatable camera move. All frames are taken from the same 3D viewport.
func travel():
 var folder=OUT+".frames/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 var n=0
 for shot in [1,2]:
  position_view(shot)
  for i in range(-16,96):
   var t=smoothstep(0.,1.,float(i)/95.)
   if shot==1:
    cam.position=Vector3(-3.389,1.327,-41.46).lerp(Vector3(.845,2.055,-38.59),t)
    cam.look_at(Vector3(1.59,1.38,-47.07).lerp(Vector3(.906,1.69,-50.92),t),Vector3.UP)
   else:
    cam.position=Vector3(-4.79,1.132,.734).lerp(Vector3(-6.27,1.627,5.34),t)
    cam.look_at(Vector3(11.94,4.14,-17.4).lerp(Vector3(11.93,5.616,-11.4),t),Vector3.UP)
   sync_mirror()
   await process_frame
   RenderingServer.force_draw(false)
   if i>=0:
    var file=folder+"%04d.png"%n
    if root.get_texture().get_image().save_png(file)!=OK:
     quit(1)
     return
    n+=1
 print("VIEWPORT camera pass ",n," frames")
 quit()
