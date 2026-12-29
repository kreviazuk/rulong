extends Node3D

# The street is an isolated world. Only its texture enters the main UI.
const HERE="res://assets/coast/"
const Traffic=preload("res://scripts/features/coast_traffic.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const WIDTH=[896,1600,1920]
const ANDROID_WIDTH=[1152,1920,2340]
var handheld=OS.has_feature("android") and RenderingServer.get_current_rendering_method()=="gl_compatibility"
const FAR_CLIP=760.
const DEFAULT_FOV=44.6
const PIER_GAP=2.9
var tables=[]
var last_feet=Vector2.INF
var traffic=Traffic.new()
var motor
var mia
var garden=preload("res://scripts/features/coast_garden.gd").new()
var welcome={"pos":Vector2(12.25,.90),"yaw":1.35,"walking":false,"gesture":"wave"}
var lens_filter:ShaderMaterial
const HOUSES=["inn","bakery","home","library","florist","diner","market","museum","clinic","garage","school","post","bank","station","fountain","hedge"]
var horizon=preload("res://scripts/features/coast_horizon.gd").new()
var district=preload("res://scripts/features/coast_district.gd").new()
var swim=preload("res://scripts/features/wilds/swim.gd").new()
var travel="walk"
var signals=preload("res://scripts/features/coast_signals.gd").new()
var family=Motion.new()
var viewport:SubViewport
var cam:Camera3D
var mirror:Camera3D
var reflection:SubViewport
var env:Environment
var sky_mat:ShaderMaterial
var sun:DirectionalLight3D
var bounce:DirectionalLight3D
var mats={}
var colors={}
var textures={}
var library={}
var hours=-1
var rain=false
var front=-1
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
# The broadleaf mesh has a wide, low crown. Stretch Y in the sight test
# to fit that ellipsoid without removing trees seen from below.
const CANOPY_SPACE=Vector3(1.,1.28,1.)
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
  var path=("res://assets/models/" if key in HOUSES or key in ["wheel","bicycle","sailboat"] else HERE+"mesh/")+key+".glb"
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
  if pos.x>18.:near*=[.42,.81,.86][quality]
  if key=="tree_a" and pos.x< -17. and pos.z>16.:near=[0.,19.,31.][quality]
  if absf(pos.z)<9. and pos.x>10. and key in ["tree_a","planter","verge"]:near=22.5
  if quality<2 and (key.begins_with("tower") or key=="coastal_bush"):near=0.
  if quality==0 and absf(pos.z)>6. and key in ["palm_a","palm_b","tree_a","planter","verge","suv","coupe"]:near=0.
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
 if key=="tree_a" and absf(pos.z)<9. and pos.x<17.:
  item.layers=1
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 if key in ["flowers","accents","tea","hydrant","steelwork"]:
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if key!="steelwork":item.visibility_range_end=[17.,21.,32.][quality]
  if key=="tea":item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 if key=="sailboat":floated.append([item,pos.y])
 if key in ["palm_a","palm_b","tree_a","mast","signal","hydrant","menu","bench","bicycle","bistro","tea"]:
  var radius=.37
  if key in ["palm_a","palm_b","tree_a"]:radius=.59
  if key in ["bicycle","bench","bistro","tea"]:radius=.82
  if pos.z> -90. and pos.z<20.:
   var point=Vector2(pos.x,pos.z)
   obstacles.append([point,radius*radius])
   if key in ["palm_a","palm_b","tree_a","mast","signal"]:
    var blocker=[item,point]
    if key=="tree_a":
     blocker.append((pos+Vector3.UP*3.12*sz)*CANOPY_SPACE)
     blocker.append(pow(2.02*sz,2.))
    trees.append(blocker)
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
 cam.far=FAR_CLIP
 cam.fov=DEFAULT_FOV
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
 # Keep a single-sample depth attachment for the GLES lens on Android.
 # Use more actual pixels for outlines instead of resolving multisampled depth.
 viewport.msaa_3d=Viewport.MSAA_DISABLED if handheld else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 if advanced:viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 texture("grain")
 setup_sky()
 avenue()
 shops()
 seafront(g.sim.is_solo())
 horizon.build(self)
 district.setup(self)
 traffic.setup(self,quality)
 signals.setup(self)
 set_companion(g.sim.with_ruby())
 swim.setup(self,g.sim.is_solo())
 if g.sim.is_solo():district.forest.build(self,g)
 if g.sim.is_solo():g.venues.wardrobe.apply_coast(g,self)
 mia=family._spawn(self,load("res://assets/coast/actors/mini_mia.glb"),"mia",mat(7,4.))
 mia.delay=.9
 if quality>0:install_lens()

func install_lens():
 # Post-process only the main lens, never the water reflection or UI.
 var sheet=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(2,2)
 sheet.mesh=quad
 sheet.layers=4
 sheet.extra_cull_margin=64.
 sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 lens_filter=ShaderMaterial.new()
 lens_filter.shader=shader("terrace_lens")
 lens_filter.render_priority=126
 lens_filter.set_shader_parameter("clip_m",Vector2(cam.near,cam.far))
 lens_filter.set_shader_parameter("high",quality==2)
 lens_filter.set_shader_parameter("handheld",handheld)
 sheet.material_override=lens_filter
 cam.add_child(sheet)
 sheet.position.z=-.3

func set_companion(with_ruby):
 if family.family.is_empty():
  family.setup(self,mat(7),[mat(6,0.),mat(6,1.),mat(6,2.)],quality,true,"",with_ruby)
 else:family.set_companion(self,mat(7),with_ruby)

func resize(size):
 var px=ANDROID_WIDTH[quality] if handheld else WIDTH[quality]
 var target=Vector2i(px,roundi(px*size.y/maxf(1.,size.x)))
 if viewport.size==target:return
 viewport.size=target
 if reflection:reflection.size=Vector2i(Vector2(target)*(.42 if quality==1 else .66))

# Full-screen activities own their camera, so the hidden street and its
# water reflection need not render while the player is away.
func set_rendering(enabled):
 for view in [viewport,reflection]:
  if is_instance_valid(view):view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED

func release():
 set_rendering(false)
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
 env.adjustment_contrast=1.078 if advanced else 1.04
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
 sun.shadow_blur=2.35
 sun.shadow_opacity=.94
 add_child(sun)
 # Soft reflected light from the open water on east-facing façades.
 bounce=DirectionalLight3D.new()
 bounce.light_color=Color("ffedce")
 bounce.light_specular=.08
 bounce.light_cull_mask=5
 bounce.visible=false
 add_child(bounce)
 bounce.look_at(Vector3(-1.,-.44,-.26),Vector3.UP)

var blackout=false

func weather_light(t,sky,season,outage=false):
 var effect=0
 match sky:
  "Light rain":effect=1
  "Light snow":effect=2
  "Cloudy":effect=3
  "Breezy":effect=4+int(season)
 if front==effect and hours==t and blackout==outage:return
 blackout=outage
 front=effect
 hours=-1
 daylight(t,effect==1)
 if effect in [1,2,3]:
  sun.light_energy*=.67 if effect==3 else .54
  env.ambient_light_color=env.ambient_light_color.lerp(Color("bfdbef"),.42)
  env.ambient_light_energy*=1.24
  env.fog_density*=2.6 if effect==2 else 1.69
  env.fog_light_color=env.fog_light_color.lerp(Color("b9d5e5"),.69)
 if not shower:return
 var field=shower.multimesh
 shower.visible=effect in [1,2] or effect>=4
 field.visible_instance_count=field.instance_count/7 if effect>=4 else -1
 var mat=field.mesh.material
 mat.set_shader_parameter("effect",2 if effect>=4 else (1 if effect==2 else 0))
 mat.set_shader_parameter("tint",Color(["ffbad0","b6dd83","ff9947","d6ebff"][season]) if effect>=4 else Color("f3fbff"))

func daylight(t,wet):
 if hours==t and rain==wet:return
 hours=t
 rain=wet
 lamp_clock=0.
 if shower:shower.visible=rain
 district.bay.highlands.surface.set_shader_parameter("humidity",.88 if rain else .08)
 if probe:probe.origin_offset=Vector3(0.,0.,.102+.01*t)
 var az=[-2.22,-.87,-1.07][t]
 var height=[.94,.31,.55][t]
 sky_mat.set_shader_parameter("clouds",load(HERE+"sky"+str(t)+".res"))
 sky_mat.set_shader_parameter("azimuth",az)
 sky_mat.set_shader_parameter("hour",t)
 sun.look_at(-Vector3(sin(az)*cos(height),sin(height),-cos(az)*cos(height)),Vector3.UP)
 sun.light_color=Color(["ffebcf","ffae72","9eb8ff"][t])
 sun.light_energy=[3.264,2.42,.492][t] if advanced else [1.61,1.21,.29][t]
 env.ambient_light_color=Color(["ccdaee","d8b5a6","a7a3c8"][t])
 env.ambient_light_energy=[.503,.437,.194][t] if advanced else [.318,.326,.206][t]
 env.ambient_light_sky_contribution=.0
 env.tonemap_exposure=[.932,.818,1.045][t] if advanced else [.753,.885,1.014][t]
 env.fog_light_color=Color(["c5dacd","ef9a8d","54528f"][t])
 env.fog_light_energy=[1.04,.735,.43][t]
 env.fog_density=[.0024,.0036,.0042][t]
 horizon.daylight(self)
 garden.daylight(0 if blackout else t,wet)
 if lens_filter:lens_filter.set_shader_parameter("hour",t)
 env.glow_intensity=[.11,.143,.29][t]
 for m in mats.values():
  m.set_shader_parameter("hour",t)
  if m.shader==shader("surface") or m.shader==shader("awning"):m.set_shader_parameter("blackout",blackout)
  if m.shader==shader("ground"):m.set_shader_parameter("humidity", .89 if rain else [.001,.34,.27][t])
 for pair in lights:
  pair[0].visible=false
  pair[0].light_energy=pair[1]*[.028,.012,.244][t] if advanced else pair[1]*[.035,.079,.48][t]
 for pair in lightmats:pair[0].emission_energy_multiplier=pair[1]*[.01,.4,1.][t]
 if blackout:
  for pair in lights:pair[0].light_energy=0.
  for pair in lightmats:pair[0].emission_energy_multiplier=0.

func avenue():
 floorplate(Vector3(0,0,-45),Vector2(13.1,426),0)
 floorplate(Vector3(10.25,.15,-45),Vector2(7.5,426),2)
 floorplate(Vector3(-8.15,.15,-45),Vector2(3.3,426),2)
 floorplate(Vector3(-32,-.84,-142),Vector2(1450,1570),1)
 slab(Vector3(2.,-.61,-43),Vector3(23.,1.18,424.),pigment("7d7466"),2,false)
 for sign in [-1.,1.]:
  slab(Vector3(6.515*sign,.064,-45),Vector3(.143,.15,425.),pigment("aea590"),2,false)
  if sign<0:
   var pier=district.bay.quay.EAST_Z
   for span in [Vector2(-257.5,-52.),Vector2(-44.,pier-PIER_GAP),Vector2(pier+PIER_GAP,167.5)]:
    var z=(span.x+span.y)*.5
    slab(Vector3(-9.453,.273,z),Vector3(.475,.55,span.y-span.x),pigment("b9ad9a"))
    for h in [.83,1.085]:
     slab(Vector3(-9.453,h,z),Vector3(.058,.06,span.y-span.x),pigment("7c8a8e"))
   for end in [-1.,1.]:
    # Close the cut rail against the pier's timber parapet.
    var at=Vector3(-9.478,.643,pier+end*(PIER_GAP+.03))
    slab(at,Vector3(.469,1.07,.216),pigment("235475"))
    slab(at+Vector3.UP*.565,Vector3(.489,.067,.237),pigment("eeb556"))
   add_rails()
 # Broadleaf shade on the promenade, with a clear lane by the crossing.
 for z in [16.,-10.,-14.9,-24.,-35.,-45.,-53.,-66.,-76.,-88.,-105.,-121.]:
  for side in [-1.,1.]:
   var at=Vector3(7.28*side,.15,z+(.55 if side<0 else 0.))
   model("tree_a",at,rng.randf_range(0,TAU),rng.randf_range(1.15,1.49),3)
   if side>0:model("coastal_bush",at,.34,.57,3)
 for z in [-30.8,-85.]:model("signal",Vector3(6.81,.15,z),0.,1.,5)
 for j in [2.,-15.8,-32.16,-54.4]:
  model("bench",Vector3(-8.6,.151,j),PI*.5)
  if j<0:model("hydrant",Vector3(6.965,.151,j-6.))
 # Keep the first row behind the promenade, leaving the four street mouths open.
 for i in 5:
  var z=[23.,-32.5,-63.,-92.,-103.][i]
  district.house(self,"cottage"+str(i),Vector2(16.24,z),-PI/2,1.16)
  for side in [-1.,1.]:
   model("tree_a",Vector3(13.1,.15,z+side*5.6),z,1.38,3)
   model("verge",Vector3(12.96,.15,z+side*5.51),-PI/2,1.,3)
  bulb(Vector3(12.63,2.4,z),"ffb46c",5.47,4.7)
 for i in 10:
  model("tree_a",Vector3(12.-i*3,.08,-120.+rng.randf_range(-4.,3.)),i,2.25,3)

func shops():
 var ctr=Vector3(15.04,.15,0)
 var turn=-PI/2
 var cafe=model("shop",ctr,turn,1.135,4)
 var trim=model("accents",ctr,turn,1.135,3)
 district.buildings.append([AABB(Vector3(12.56,0.,-8.04),Vector3(5.5,7.,16.08)),cafe,trim])
 preload("res://scripts/features/coast_cafe.gd").new().build(self,ctr,turn,1.135)
 var cycle=Vector3(10.1,.151,3.69)
 model("bicycle",cycle,-.28)
 for d in [-.46,.55]:
  model("wheel",cycle+Vector3(0,.266,d).rotated(Vector3.UP,-.28),-.28)
 if quality>0:model("flowers",cycle+Vector3(0,1.097,.58).rotated(Vector3.UP,-.28),.056,.46,3)
 model("menu",Vector3(11.11,.157,-1.02),turn+.23)
 for s in [-1.,1.]:
  model("planter",Vector3(12.47,.85,2.13*s),turn,1.1,3)
  tables.append(model("tea",Vector3(11.33,.15,s*2.55),turn+s*.20,1.04,8))
  bulb(Vector3(12.182,2.24,3.42*s),"ffb869",5.,4.15)
  bulb(Vector3(13.34,1.99,2.12*s),"ffbe74",3.2,4.)
  model("tree_a",Vector3(11.97,.15,s*4.84),.71 if s>0 else -.21,1.41,3)
  model("tree_a",Vector3(15.86,.15,s*5.22),.25*s,1.68,3)
  model("tree_a",Vector3(11.78,.15,s*7.05),.11*s,1.4,3)
  model("tree_a",Vector3(10.79,.15,s*8.96),2.03*s,1.53,3)
  model("coastal_bush",Vector3(11.7,.15,s*6.26),1.4*s,1.2,3)
  model("tree_a",Vector3(19.83,.15,s*3.74),s,1.71,3)
 garden.setup(self)
 # Moor beyond the island chain and clear the bridge approaches.
 for at in [Vector2(-48,-92),Vector2(-28,-11),Vector2(-93,7),Vector2(-84,-78),Vector2(-75,14),Vector2(-144,-21),Vector2(-101,-96),Vector2(-43,8)]:
  model("sailboat",Vector3(at.x,-.82,at.y),rng.randf_range(0.,PI),rng.randf_range(.9,2.3))

func seafront(solo=false):
 drizzle()
 # The former skyline now sits across the channel beyond the range.
 model("shore",Vector3(0,0,-98),0.,1.,2)
 model("steelwork",Vector3.ZERO,0.,1.,0)
 model("jetty",Vector3(-23.87,.138,-31.54),0.,.53,5)
 # The outer jetty bounds the open swimming lanes north of White Beach.
 model("jetty",Vector3(-35.94,.138,swim.PIER_Z if solo else -72.54),0.,1.,5)
 model("gulls",Vector3(-47.,12.13,-47.),-.91,.713)
 model("gulls",Vector3(-16.,18.2,-108.),.8,1.2)
 for k in 7:
  if k!=4 and k!=6:continue
  model("sailboat",Vector3(-34.5+k*2.74,-.772,-34.16-.08*k),1.04+.105*k,1.72 if k==4 else (1.155 if k==2 else .945))
 for k in range(13):
  var x=-235.+k*18.57
  if x>-156 and x< -69:continue
  model("palm_a",Vector3(x,.31,-259.9),.625*k,.92+.13*(k%4),3)

 slab(Vector3(-9.88,.17,-31.54),Vector3(1.5,.17,1.81),pigment("695446"))
 for z in [-20.95,-13.05,-60.05,-67.95]:
  clip_boxes.append(Rect2(10.47,z-1.57,2.,3.14))
  slab(Vector3(11.33,.391,z),Vector3(1.11,.482,2.69),pigment("995e56"))
  slab(Vector3(11.33,.664,z),Vector3(1.136,.071,2.728),pigment("f4d6ae"))
  for s in [-1.,1.]:
   model("coastal_bush",Vector3(11.34,.681,z+.55*s),s*.84,.735,3)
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
 material.render_priority=127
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
 var posts=[]
 for i in 60:
  var z=(12-i)*3.41
  if absf(z+48.)>=4. and absf(z-district.bay.quay.EAST_Z)>=PIER_GAP:posts.append(z)
 batch.instance_count=posts.size()
 for i in posts.size():batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(-9.453,.79,posts[i])))
 var fence=MultiMeshInstance3D.new()
 fence.multimesh=batch
 fence.material_override=pigment("90979d")
 fence.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(fence)

func ground_height(p:Vector2)->float:
 if swim.wet(p):return swim.height(p)
 if p.y< -82. and p.x>35. and is_instance_valid(district.forest.root):return district.forest.height(p)
 if p.y< -106. and p.x< -18.:return district.bay.highlands.height(p)
 return .15*smoothstep(6.48,6.61,absf(p.x))

func pick_ground(pixel,point):
 var origin=cam.project_ray_origin(pixel)
 var dir=cam.project_ray_normal(pixel)
 if point.y< -53. and point.x< -10. and swim.enabled:
  var water=Plane(Vector3.UP,swim.SEA).intersects_ray(origin,dir)
  var sand=Plane(Vector3.UP,.15).intersects_ray(origin,dir)
  if sand!=null and district.contains(Vector2(sand.x,sand.z)):return sand
  if water!=null and swim.contains(Vector2(water.x,water.z)):return water
 if point.y> -90.:return Plane(Vector3.UP,.15).intersects_ray(origin,dir)
 # March over the actual relief, then refine the first intersection. Looking
 # up a slope can hit the road even if the ray never crosses sea level.
 var prev=origin
 for i in range(1,113):
  var v=origin+dir*(.25*i)
  if v.y<=ground_height(Vector2(v.x,v.z)):
   for pass_id in 7:
    var mid=prev.lerp(v,.5)
    if mid.y>ground_height(Vector2(mid.x,mid.z)):prev=mid
    else:v=mid
   return v
  prev=v
 return null

func _blocked(p):
 if not district.contains(p):return true
 for item in obstacles:
  if item[0].distance_squared_to(p)<item[1]:return true
 for box in clip_boxes:
  if box.has_point(p):return true
 return false

func can_stand(p,heading):
 traffic.offset=family.companion_offset(heading)
 # Do not open the water to road routing, cars, followers or bikes.
 if swim.wet(p):return swim.can_enter(self,p)
 if _blocked(p) or traffic.blocks(p):return false
 if traffic.offset!=Vector2.ZERO:return not _blocked(p+traffic.offset)
 if travel=="bike":
  # The parked frame is cosmetic. The moving bike probes both axles so
  # neither wheel slips through walls, benches or stopped cars on a turn.
  var axis=Vector2(sin(heading),cos(heading))
  for wheel in [p-axis*.55,p+axis*.46]:
   if _blocked(wheel) or traffic.blocks(wheel):return false
 return true

func walk(point,heading,axis,dt):
 if axis.length()<=.1:return [point,heading]
 var v=axis.limit_length().rotated(-angle)
 var speed=6.7 if travel=="bike" else (4.5 if travel=="run" else 2.68)
 if swim.wet(point):speed=swim.speed(point)
 var step=v*minf(dt,.067)*speed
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
 var front=(1.-smoothstep(2.3,6.5,absf(center.y)))*smoothstep(6.3,8.2,center.x)*(1.-smoothstep(11.6,15.,center.x))*smoothstep(.56,.98,-sin(angle))*smoothstep(3.7,6.45,lens)
 var portal=district.storefront(self,center)*smoothstep(3.5,6.6,lens)*smoothstep(.43,.91,absf(cos(angle)))
 var eye=Vector3(center.x,1.39+high*.31+(.15 if absf(center.x)>6.49 else 0.)+1.12*front+1.16*portal,center.y)
 # Follow the exposed head down the sloped bank, then the water surface.
 if center.x>35. and center.y< -82. and is_instance_valid(district.forest.root):
  if center.y>=-90.:eye.y+=ground_height(center)-.15
  if district.forest.riding:eye.y+=.72
 var swimming=swim.wet(center)
 if swimming:eye.y+=(swim.height(center)-.15)*.91
 # Ease the lens up to the signs as the walker approaches a shop.
 eye.y+=.84*district.harbor.lift(center)*smoothstep(3.4,7.3,lens)
 # Keep the summit and capstone in frame as the trail levels out.
 var hills=district.bay.highlands
 var pyramid=1.-smoothstep(2.,14.,center.distance_to(hills.PLAZA))
 var summit=1.-smoothstep(2.,9.,center.distance_to(hills.SUMMIT))
 if center.y< -90. and not swimming:
  eye.y+=ground_height(center)-.15+(pyramid*1.83+summit*1.32)*smoothstep(3.,7.,lens)
 # Raise the walking lens gradually at the tall island landmarks.
 var sea=smoothstep(14.,38.,-center.x)
 bounce.visible=sea>.001
 bounce.light_energy=sea*[.57,.34,.165][maxi(0,hours)]*(1.76 if advanced else 1.)
 var beacon=1.-smoothstep(1.65,8.,center.distance_to(district.bay.GOALS[1]))
 # Frame the top of the wheel on approach without lifting close-up shots.
 var fair=1.-smoothstep(2.,9.,center.distance_to(district.Fair.GATE))
 eye.y+=fair*.95*smoothstep(3.4,7.3,lens)
 if center.distance_squared_to(district.Fair.GATE)<6400.:district.fair.turn(seconds)
 cam.fov=DEFAULT_FOV+sea*2.8+beacon*13.2+pyramid*13.+summit*7.
 var quay_lift=district.bay.quay.frame(center,seconds,angle,lens)
 eye.y+=quay_lift
 cam.fov+=quay_lift*4.2
 var pier_gap=absf(center.y-district.bay.quay.EAST_Z)
 if lens_filter:
  # The café portrait filter otherwise blurs the far end of Ribbon Pier.
  var quay_view=smoothstep(6.5,11.,-center.x)*smoothstep(3.,8.,center.y)
  # Ease the portrait blur down when looking out at the ends of town.
  var outlook=smoothstep(101.,133.,center.x)*smoothstep(.26,.84,-sin(angle))
  var avenue_end=maxf(smoothstep(56.,80.,-center.y),smoothstep(5.,14.,center.y))
  outlook=maxf(outlook,avenue_end*smoothstep(.42,.95,absf(cos(angle))))
  lens_filter.set_shader_parameter("bay_view",maxf(maxf(sea,quay_view),outlook))
 if center.x< -38.:
  var lift=0.
  for i in district.bay.GOALS.size():
   lift=maxf(lift,[1.18,1.98,1.66][i]*(1.-smoothstep(1.6,7.,center.distance_to(district.bay.GOALS[i]))))
  eye.y+=lift*smoothstep(3.4,7.3,lens)
 focus=focus.lerp(eye,blend)
 var ray=Vector3(sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))
 var back=lens
 if ray.x>0. and center.x<11.8 and absf(center.y)<6.:back=minf(back,(11.94-focus.x)/ray.x)
 if ray.x<0. and center.x>=-9.02 and absf(center.y+48.)>4.:
  var clipped=minf(back,(-10.3-focus.x)/ray.x)
  back=lerpf(back,clipped,smoothstep(district.bay.quay.HALF,PIER_GAP+1.,pier_gap))
 # Reframe the family when the shop wall forces the camera forward.
 var clearance=1.-smoothstep(2.,5.,back)
 focus.y-=blend*.51*clearance
 # Lift the view over seats and parked cars in a tight space.
 cam.position=focus+ray*maxf(.4,back)
 cam.position.y=maxf(1.18,cam.position.y)
 if center.y< -97. and not swimming:
  # Lift over the uphill bank when looking downhill or orbiting at a bend.
  var required=cam.position.y
  for i in range(1,10):
   var t=i/9.
   var probe_point=focus.lerp(cam.position,t)
   var floor_y=ground_height(Vector2(probe_point.x,probe_point.z))
   required=maxf(required,focus.y+(floor_y+.56-focus.y)/t)
  cam.position.y=required
 if back<2.25:cam.position.y=maxf(cam.position.y,focus.y+.52)
 if absf(cam.position.x)<6.55 and cam.position.y<2.12:cam.position.y=2.12
 cam.look_at(focus)
 if lens_filter:lens_filter.set_shader_parameter("focus_m",maxf(.52,cam.position.distance_to(focus)+front*.66))
 if motor:
  motor.view(self,center,blend)
  eye=focus
 district.sight(cam.position,eye-Vector3.UP*.54)
 var end=Vector2(cam.position.x,cam.position.z)
 var lens_pos=cam.position*CANOPY_SPACE
 var face=Vector3(center.x,ground_height(center)+1.44,center.y)*CANOPY_SPACE
 for pair in trees:
  if pair[1].distance_squared_to(center)>144.:
   if not pair[0].visible:pair[0].visible=true
   continue
  var sight=Geometry2D.get_closest_point_to_segment(pair[1],center,end)
  var blocked=sight.distance_squared_to(pair[1])<=.28 or end.distance_squared_to(pair[1])<=.88
  if not blocked and pair.size()==4:
   var crown=Geometry3D.get_closest_point_to_segment(pair[2],face,lens_pos)
   blocked=crown.distance_squared_to(pair[2])<=pair[3]
  pair[0].visible=not blocked or cam.position.y>9.
 # Cull a car only while its roof or windscreen obstructs the line of sight.
 for car in traffic.cars:
  var pos=car.body.position
  var half=Vector3(car.half.x+.1,.98,car.half.y+.14)
  var box=AABB(pos+Vector3.UP*.9-half,half*2.)
  car.body.visible=not box.intersects_segment(cam.position,focus-Vector3.UP*.59)
 if reflection:
  # At sea level keep the suspension bridge in the reflection from the pier.
  # Up the trail, avoid reflecting the whole street grid in the distance.
  if quality==1:mirror.far=lerpf(216.,152.,smoothstep(4.,12.,cam.position.y))
  mirror.position=cam.position*Vector3(1,-1,1)
  if swimming or (center.x< -6.5 and sin(angle)>.3):mirror.position.y-=1.68
  mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  mirror.fov=cam.fov
 if shower and shower.visible:shower.position=cam.position-cam.basis.z*10.

func update(dt,point,heading,moving,snap=false):
 seconds+=dt
 _camera(point,heading,1. if snap else 1.-exp(-dt*16.))
 traffic.offset=family.companion_offset(heading)
 traffic.wet=rain
 # Feed the queue both corners of the coupe just as it handles paired walkers.
 if motor:traffic.offset=motor.Roads.bounds(heading)*2.
 traffic.tick(dt,point-traffic.offset*.5 if motor else point,cam.position,hours)
 if motor:traffic.offset=Vector2.ZERO
 signals.update(traffic.junction.phase,traffic.junction.remaining())
 detail_clock-=dt
 if detail_clock<=0. or snap:
  detail_clock=.13
  for info in distant:
   var instance=info[0]
   var cutoff=info[3]+(1.5 if instance.mesh==info[1] else 0.)
   var desired=info[1] if instance.position.distance_squared_to(cam.position)<cutoff*cutoff else info[2]
   if instance.mesh!=desired:instance.mesh=desired
 swim.before_walk()
 family.tick(dt,point,heading,moving,cam.position)
 swim.update(self,dt,point,heading,moving)
 district.forest.update(self,dt,point,heading,moving)
 var feet=point if family.show_pair else Vector2(10000.,10000.)
 if feet!=last_feet:
  last_feet=feet
  district.bay.highlands.surface.set_shader_parameter("footprint",feet)
  mat(10).set_shader_parameter("footprint",feet)
  for role in [12,13,14,15,16]:mat(role).set_shader_parameter("footprint",feet)
 mia.body.visible=point.distance_squared_to(welcome.pos)<580.
 welcome.gesture="wave" if fmod(seconds,8.5)<2.5 and point.distance_squared_to(welcome.pos)<36. else "look"
 family.resident(mia,welcome,dt,false,0.)
 for pair in floated:pair[0].position.y=pair[1]+sin(seconds*1.27+pair[0].position.x)*.092
 lamp_clock-=dt
 if hours>0 and lamp_clock<=0.:
  lamp_clock=.27
  var radius=[13.,22.,42.][quality]
  for pair in lights:
   var lamp=pair[0]
   lamp.visible=lamp.position.distance_squared_to(cam.position)<radius*radius
 if probe and (snap or absf(probe.position.z-focus.z)>18.):probe.position=Vector3(-.65,2.04,focus.z-4.)
