extends Node3D

# The street is an isolated world. Only its texture enters the main UI.
const HERE="res://assets/coast/"
const Traffic=preload("res://scripts/features/coast_traffic.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const WIDTH=[896,1280,1920]
var traffic=Traffic.new()
var signals=preload("res://scripts/features/coast_signals.gd").new()
var family=Motion.new()
var viewport:SubViewport
var cam:Camera3D
var mirror:Camera3D
var reflection:SubViewport
var env:Environment
var sky_mat:ShaderMaterial
var sun:DirectionalLight3D
var mats={}
var colors={}
var textures={}
var library={}
var hours=-1
var rain=false
var lights=[]
var advanced=false
var lightmats=[]
var probe:ReflectionProbe
var shower:MultiMeshInstance3D
var rng=RandomNumberGenerator.new()
var quality=1
const REDUCED={"coupe":13.,"suv":13.,"palm_a":14.,"palm_b":14.,"tree_a":13.,"hotel":32.,"shop":25.,"coastal_bush":6.,"planter":8.,"verge":7.,"tower_a":41.,"tower_b":41.,"tower_c":41.}
var detail_clock=0.
var distant=[]
var obstacles=[]
var lamp_clock=0.
var angle=0.
var orbit=0.
var elevation=.075
var zoom=5.25
var lens=zoom
var pitch=elevation
var focus=Vector3.ZERO
var trees=[]
var clip_boxes=[]
var floated=[]
var seconds=0.

func shader(id):
 if id=="awning":
  if not textures.has(id):
   var copy=Shader.new()
   copy.code=shader("surface").code.replace("cull_disabled","cull_back")
   textures[id]=copy
  return textures[id]
 return load(HERE+id+".gdshader")

func texture(key):
 if not textures.has(key):textures[key]=load(HERE+key+".res")
 return textures[key]

func mesh_for(key):
 if not library.has(key):
  var path=("res://assets/models/" if key in ["wheel","bicycle","sailboat"] else HERE+"mesh/")+key+".glb"
  var art=load(path).instantiate()
  var piece=art if art is MeshInstance3D else art.find_children("*","MeshInstance3D",true,false)[0]
  library[key]=piece.mesh
  art.free()
 return library[key]

func model(key,pos,ry=0.,sz=1.,role=0,variant=0.):
 var item=MeshInstance3D.new()
 if REDUCED.has(key):
  item.mesh=mesh_for("far_"+key)
  var near=REDUCED[key]*[.6,.84,1.9][quality]
  if quality<2 and (key.begins_with("tower") or key=="coastal_bush"):near=0.
  if quality==0 and key in ["palm_a","palm_b","tree_a","planter","verge","suv","coupe"]:near=0.
  if near>0. and (role==1 or pos.z> -85.-near):
   distant.append([item,mesh_for(key),item.mesh,near])
 else:item.mesh=mesh_for(key)
 item.name=key
 item.material_override=mat(role,variant)
 item.position=pos
 item.rotation.y=ry
 item.scale=Vector3.ONE*sz
 if key in ["bench","hydrant","menu","flowers","mast","verge","tea","signal","bistro","accents","planter","tree_a","coastal_bush","bicycle","wheel"]:
  item.visibility_range_end=[29.,46.,66.][quality]
 elif key in ["palm_a","palm_b"]:item.visibility_range_end=[76.,102.,154.][quality]
 if key in ["tower_a","tower_b","tower_c","gulls","shore","jetty","steelwork","sailboat"] or pos.z< -110.:
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Small props contribute little to the low-resolution reflection.
 if quality==1 and key not in ["palm_a","palm_b","tower_a","tower_b","tower_c","shop","hotel","suv","coupe","sailboat","jetty","shore","mast","signal"]:
  item.layers=4
 if quality<2 and key in ["tree_a","verge","planter","coastal_bush","bistro","signal","menu","wheel","jetty","gulls"]:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if key in ["flowers","accents","tea","hydrant","steelwork"]:
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if key!="steelwork":item.visibility_range_end=[8.,15.,32.][quality]
 if key=="sailboat":floated.append([item,pos.y])
 if key in ["palm_a","palm_b","tree_a","mast","signal","hydrant","menu","bench","bicycle","bistro","tea"]:
  var radius=.37
  if key in ["palm_a","palm_b","tree_a"]:radius=.59
  if key in ["bicycle","bench","bistro","tea"]:radius=.82
  if pos.z> -90. and pos.z<16.:
   var point=Vector2(pos.x,pos.z)
   obstacles.append([point,radius*radius])
   if key in ["palm_a","palm_b","tree_a","mast","signal"]:
    trees.append([item,point])
 add_child(item)
 return item

func compose(g,level):
 quality=level
 rng.seed=221
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 viewport.mesh_lod_threshold=[3.,1.8,1.][quality]
 g.add_child(viewport)
 viewport.add_child(self)
 advanced=RenderingServer.get_current_rendering_method()=="forward_plus" and quality==2
 cam=Camera3D.new()
 cam.near=.075
 cam.far=530.
 cam.fov=54.
 add_child(cam)
 cam.current=true
 if quality>0:
  reflection=SubViewport.new()
  reflection.world_3d=viewport.world_3d
  reflection.mesh_lod_threshold=3.6
  reflection.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  viewport.add_child(reflection)
  mirror=Camera3D.new()
  mirror.cull_mask=1
  mirror.far=152. if quality==1 else 300.
  mirror.near=.06
  reflection.add_child(mirror)
  mirror.current=true
 resize(g.view)
 viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 if advanced:viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 texture("grain")
 setup_sky()
 avenue()
 shops()
 seafront()
 traffic.setup(self,quality)
 signals.setup(self)
 set_companion(g.sim.with_ruby())

func set_companion(with_ruby):
 if family.family.is_empty():
  family.setup(self,mat(7),[mat(6,0.),mat(6,1.),mat(6,2.)],quality,true,"",with_ruby)
 else:family.set_companion(self,mat(7),with_ruby)

func resize(size):
 var px=WIDTH[quality]
 var target=Vector2i(px,roundi(px*size.y/maxf(1.,size.x)))
 if viewport.size==target:return
 viewport.size=target
 if reflection:reflection.size=Vector2i(Vector2(target)*(.42 if quality==1 else .66))

func release():
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if reflection:reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
 viewport.queue_free()

func mat(role,variant=0.):
 var id=str(role)+"/"+str(variant)
 if mats.has(id):return mats[id]
 var m=ShaderMaterial.new()
 if role<10:
  m.shader=shader("actors" if role in [6,7] else ("awning" if role==4 else "surface"))
  m.set_shader_parameter("role",role)
  m.set_shader_parameter("variant",variant)
 else:
  m.shader=shader("ground")
  m.set_shader_parameter("kind",role-10)
  m.set_shader_parameter("asphalt",texture("diff"))
  m.set_shader_parameter("bump",texture("nor_gl"))
  m.set_shader_parameter("use_mirror",quality>0)
  if reflection:m.set_shader_parameter("planar",reflection.get_texture())
 m.set_shader_parameter("grain",textures.grain)
 mats[id]=m
 return m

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
 add_child(item)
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
 add_child(item)
 return item

func bulb(pos,tint,radius,strength):
 var lamp=OmniLight3D.new()
 lamp.position=pos
 lamp.light_color=Color(tint)
 lamp.light_specular=.15 if radius<3.4 else (.021 if radius<6.6 else .275)
 lamp.omni_range=radius
 lamp.omni_attenuation=1.8
 lamp.light_size=.25 if advanced else 0.
 add_child(lamp)
 lights.append([lamp,strength])
 return lamp

func setup_sky():
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky_mat=ShaderMaterial.new()
 sky_mat.shader=shader("sky")
 sky_mat.set_shader_parameter("compat",not advanced)
 env.sky.sky_material=sky_mat
 env.sky.radiance_size=Sky.RADIANCE_SIZE_128 if quality<2 else Sky.RADIANCE_SIZE_256
 env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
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
  env.ssil_enabled=true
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
  add_child(probe)
 var world=WorldEnvironment.new()
 world.environment=env
 add_child(world)
 sun=DirectionalLight3D.new()
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=[21.,33.,75.][quality]
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if quality<2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_split_1=.105
 sun.directional_shadow_split_2=.24
 sun.directional_shadow_split_3=.524
 # Avoid shadow-map stripes on curved skin in the close cascade.
 sun.shadow_bias=.07
 sun.shadow_normal_bias=1.35
 sun.shadow_blur=1.6
 add_child(sun)

func daylight(t,wet):
 if hours==t and rain==wet:return
 hours=t
 rain=wet
 lamp_clock=0.
 if shower:shower.visible=rain
 if probe:probe.origin_offset=Vector3(0.,0.,.102+.01*t)
 var az=[-1.788,-.41,-1.07][t]
 var height=[.839,.086,.46][t]
 sky_mat.set_shader_parameter("clouds",load(HERE+"sky"+str(t)+".res"))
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
  if m.shader==shader("ground"):m.set_shader_parameter("humidity", .89 if rain else [.001,.34,.27][t])
 for pair in lights:
  pair[0].visible=false
  pair[0].light_energy=pair[1]*[.028,.012,.244][t] if advanced else pair[1]*[.035,.079,.48][t]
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
   add_rails()
 for z in [11.6,-6.55,-11.25,-25.89,-32.9,-44.,-55.,-67.,-77.,-91.,-103.,-121.,-137.,-149.]:
  for s in [-1.,1.]:
   if s>0 and z==-11.25:continue
   var at=Vector3(7.4*s,.143,z+s*rng.randf_range(-1.4,1.4))
   if z==-6.55 and s>0:at.z=-4.28
   var p=rng.randf_range(.87,1.26)
   model("palm_a" if p>.965 else "palm_b",at,rng.randf_range(0,6.28),p,3)
   if z>-80.:
    slab(at+Vector3.UP*.026,Vector3(1.33,.057,1.35),pigment("5a4936"))
    if z<0. and (quality!=0 or s>0):model("coastal_bush",at,.98*p,.684,3)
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
  if quality<2 and absf(x)>65. and i%2:continue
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
   if quality==2:model("flowers",Vector3(7.496,1.248,2.314)+Vector3(0,0,.58).rotated(Vector3.UP,-.885),.056,.562,3)
   for d in [-.46,.55]:
    model("wheel",Vector3(7.496,.417,2.314)+Vector3(0,0,d).rotated(Vector3.UP,-.885),-.885)
   model("menu",Vector3(11.18,.157,-.216),turn+.55)
  for s in [-1.,1.]:
   model("planter",Vector3(12.47,.85,z+2.13*s),turn,1.1,3)
   model("tea" if z==0 and quality==2 else "bistro",Vector3(11.33,.15,z+s*2.31),turn+s*.28,1.)
   bulb(Vector3(12.182,2.24,z+3.42*s),"ffb869",5.,4.5)
   bulb(Vector3(13.34,1.99,z+2.12*s),"ffbc76",3.2,4.)
  model("tree_a",Vector3(11.98,.15,z+4.24),.07,1.33,3)
  model("verge",Vector3(11.98,.16,z+4.24),turn,1.,3)
 for z in [-28.,-50.,-54.,-107.,-116.,-122.,-143.,-158.]:
  model("palm_b",Vector3(10.57,.15,z),.67,1.285,3)
 for z in [-4.,-83.,-54.,12.]:
  model("palm_a",Vector3(11.97,.15,z),.15,1.35,3)
 for j in range(8):
  model("sailboat",Vector3(rng.randf_range(-110.,-37.),-.82,rng.randf_range(-143.,34.)),rng.randf_range(0.,PI),rng.randf_range(.9,2.3))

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

 slab(Vector3(-9.88,.17,-31.54),Vector3(1.5,.17,1.81),pigment("695446"))
 for z in [-20.95,-13.05,-60.05,-67.95]:
  clip_boxes.append(Rect2(10.47,z-1.57,2.,3.14))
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
 var material=ShaderMaterial.new()
 material.shader=shader("drizzle")
 streak.material=material
 var multi=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D
 multi.mesh=streak
 multi.instance_count=[620,1420,2800][quality]
 for i in multi.instance_count:
  var loc=Vector3(seed_gen.randf_range(-17.,17.),seed_gen.randf_range(-1.3,16.),seed_gen.randf_range(-17.,17.))
  var axis=Basis(Vector3(0,0,1),-.117).scaled(Vector3.ONE*seed_gen.randf_range(.51,1.22))
  multi.set_instance_transform(i,Transform3D(axis,loc))
 shower=MultiMeshInstance3D.new()
 shower.multimesh=multi
 shower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shower.layers=2
 add_child(shower)


func add_rails():
 var post=BoxMesh.new()
 post.size=Vector3(.085,.66,.084)
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=post
 batch.instance_count=60
 for i in 60:batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(-9.453,.79,(12-i)*3.41)))
 var fence=MultiMeshInstance3D.new()
 fence.multimesh=batch
 fence.material_override=pigment("90979d")
 fence.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(fence)

func _blocked(p):
 if p.x< -9.02 or p.x>11.67 or p.y< -82. or p.y>7.:return true
 for item in obstacles:
  if item[0].distance_squared_to(p)<item[1]:return true
 for box in clip_boxes:
  if box.has_point(p):return true
 return false

func can_stand(p,heading):
 traffic.offset=family.companion_offset(heading)
 return not (_blocked(p) or (traffic.offset!=Vector2.ZERO and _blocked(p+traffic.offset)) or traffic.blocks(p))

func walk(point,heading,axis,dt):
 if axis.length()<=.1:return [point,heading]
 var v=axis.limit_length().rotated(-angle)
 var step=v*dt*2.68
 var turn=lerp_angle(heading,atan2(-v.x,-v.y),1.-exp(-dt*12.))
 # Let the pair step away from a curb even when turning would put Ruby in a tree.
 for yaw in [turn,heading]:
  for d in [step,Vector2(0.,step.y),Vector2(step.x,0.)]:
   if d.length_squared()>.0000001 and can_stand(point+d,yaw):return [point+d,yaw]
 return [point,heading]

func _camera(point,heading,blend):
 angle=lerp_angle(angle,orbit,blend)
 pitch=lerpf(pitch,elevation,blend)
 lens=lerpf(lens,zoom,blend)
 var center=point+family.companion_offset(heading)*(.42/Motion.SPAN)
 var high=smoothstep(.06,.82,pitch)
 var eye=Vector3(center.x,1.46+high*.31+(.15 if absf(center.x)>6.49 else 0.),center.y)
 focus=focus.lerp(eye,blend)
 var ray=Vector3(sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))
 var back=lens
 if ray.x>0.:back=minf(back,(11.94-focus.x)/ray.x)
 if ray.x<0.:back=minf(back,(-10.3-focus.x)/ray.x)
 # Reframe the family when the shop wall forces the camera forward.
 var clearance=1.-smoothstep(2.,5.,back)
 focus.y-=blend*.51*clearance
 # Lift the view over seats and parked cars in a tight space.
 cam.position=focus+ray*maxf(.4,back)
 cam.position.y=maxf(1.18,cam.position.y)
 if back<2.25:cam.position.y=maxf(cam.position.y,focus.y+.52)
 if absf(cam.position.x)<6.55 and cam.position.y<2.12:cam.position.y=2.12
 cam.look_at(focus)
 var end=Vector2(cam.position.x,cam.position.z)
 for pair in trees:
  var sight=Geometry2D.get_closest_point_to_segment(pair[1],center,end)
  pair[0].visible=(sight.distance_squared_to(pair[1])>.28 and end.distance_squared_to(pair[1])>.88) or cam.position.y>9.
 # Cull a car only while its roof or windscreen obstructs the line of sight.
 for car in traffic.cars:
  var pos=car.body.position
  var half=Vector3(car.half.x+.1,.98,car.half.y+.14)
  var box=AABB(pos+Vector3.UP*.9-half,half*2.)
  car.body.visible=not box.intersects_segment(cam.position,focus-Vector3.UP*.59)
 if reflection:
  mirror.position=cam.position*Vector3(1,-1,1)
  if center.x< -6.5 and sin(angle)>.3:mirror.position.y-=1.68
  mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  mirror.fov=cam.fov
 if shower and rain:shower.position=cam.position-cam.basis.z*10.

func update(dt,point,heading,moving,snap=false):
 seconds+=dt
 _camera(point,heading,1. if snap else 1.-exp(-dt*16.))
 traffic.offset=family.companion_offset(heading)
 traffic.wet=rain
 traffic.tick(dt,point,cam.position,hours)
 signals.update(traffic.junction.phase,traffic.junction.remaining())
 detail_clock-=dt
 if detail_clock<=0. or snap:
  detail_clock=.13
  for info in distant:
   var instance=info[0]
   var cutoff=info[3]+(1.5 if instance.mesh==info[1] else 0.)
   var desired=info[1] if instance.position.distance_squared_to(cam.position)<cutoff*cutoff else info[2]
   if instance.mesh!=desired:instance.mesh=desired
 family.tick(dt,point,heading,moving,cam.position)
 for pair in floated:pair[0].position.y=pair[1]+sin(seconds*1.27+pair[0].position.x)*.092
 lamp_clock-=dt
 if hours>0 and lamp_clock<=0.:
  lamp_clock=.27
  var radius=[13.,22.,42.][quality]
  for pair in lights:
   var lamp=pair[0]
   lamp.visible=lamp.position.distance_squared_to(cam.position)<radius*radius
 if probe and (snap or absf(probe.position.z-focus.z)>18.):probe.position=Vector3(-.65,2.04,focus.z-4.)
