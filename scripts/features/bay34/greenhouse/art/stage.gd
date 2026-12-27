extends RefCounted

# One camera over the two benches. Hit positions are the same points used
# to place saucers, independent of resolution, camera or render scale.
const Terrace=preload("terrace.gd")
const SURFACE=preload("res://assets/coast/bay34/greenhouse/art/workshop.gdshader")
const GRAIN=preload("res://assets/coast/grain.res")
var shop
var finish
var sun
var sky
var pots=[]
var stems=[]
var selected
var shade=0.
var vent=0.
var viewport: SubViewport
var field := Rect2(0,0,1000,500)
var camera: Camera3D
var anchors := []
var clock := 0.0

func start(g, spec):
 clear()
 viewport = SubViewport.new()
 viewport.name = "BayWindow"
 viewport.own_world_3d = true
 g.add_child(viewport)
 camera = Camera3D.new()
 viewport.add_child(camera)
 camera.current = true
 shop=Terrace.new()
 shop.detail=spec.quality
 finish=ShaderMaterial.new()
 finish.shader=SURFACE
 finish.set_shader_parameter("grain",GRAIN)
 var scene=Node3D.new()
 viewport.add_child(scene)
 shop.build(scene,finish)
 shop.tools(scene,finish)
 for i in 6:
  var p=MeshInstance3D.new()
  p.material_override=finish
  scene.add_child(p)
  pots.append(p)
  var plant=MeshInstance3D.new()
  p.add_child(plant)
  plant.material_override=finish
  plant.position.y=.658
  stems.append(plant)
 shop.spin(Vector3.ZERO,[Vector2(.57,0),Vector2(.576,.025),Vector2(.611,.035),Vector2(.628,0)],"ffe481",40,shop.LAMP)
 selected=shop.add(scene,finish,"Selection",false)
 sun=DirectionalLight3D.new()
 scene.add_child(sun)
 sun.shadow_bias=.041
 sun.shadow_normal_bias=1.3
 sun.shadow_blur=2.4
 sun.shadow_opacity=.59
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=13.
 var light=DirectionalLight3D.new()
 scene.add_child(light)
 light.rotation_degrees=Vector3(-24,-36,0)
 light.light_energy=.247
 light.light_color=Color("fff2e2")
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky=ProceduralSkyMaterial.new()
 sky.sky_curve=.36
 sky.sun_angle_max=0.
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 vent=float(spec.vent)
 shade=float(spec.shade)
 resize(Rect2(Vector2.ZERO,g.get_viewport().get_visible_rect().size),spec.quality)
 update(spec,.0)

func resize(area: Rect2, quality: int):
 field = area
 var aspect = area.size.aspect()
 var height = minf([540.,780.,940.][quality], [1152.,1680.,1960.][quality]/aspect)
 viewport.size = Vector2i(roundi(height*aspect),roundi(height))
 viewport.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 var span = maxf(5.52,8.98/aspect)
 var distance = 6.3
 camera.set_perspective(rad_to_deg(2.*atan(span*.5/distance)),.055,180.)
 camera.position = Vector3(aspect*span*.14,2.57,distance)
 camera.rotation.x = -.209
 sun.shadow_enabled=quality>0
 anchors.clear()
 var spacing = clampf(aspect*span*.186,1.70,2.27)
 finish.set_shader_parameter('spacing',spacing)
 for i in 6:
  var upper = i < 3
  anchors.append(Vector3((i%3-1)*spacing*(1.12 if upper else .91),.79 if upper else .0,-1.13 if upper else 1.00))

func centers() -> Array:
 var result = []
 for pos in anchors:
  result.append(field.position+field.size*camera.unproject_position(pos+Vector3.UP*.49)/Vector2(viewport.size))
 return result

var action=""
var target=0
var age=0.
var previous
var was_tilted=false
var lighting_key=-1
func animate(what:String,index:int,arg:int=-1):
 action=what
 target=arg if what=="move" else index
 age=0.
 was_tilted=shop.can.visible
 if what=="harvest":previous=stems[index].mesh

func _gesture(spec,dt):
 age+=dt
 var tilt=spec.pour
 var i=spec.selected
 if action=="water" and age<1.05:
  tilt=maxf(tilt,(1. if was_tilted else smoothstep(.0,.23,age))*(1.-smoothstep(.72,1.03,age)))
  i=target
 shop.can.visible=tilt>.008
 shop.stream.visible=tilt>.65
 if shop.can.visible:
  var facing=-1. if i%3==2 else 1.
  shop.can.rotation=Vector3(0,PI if facing<0 else 0.,(.558 if i<3 else .748)*tilt)
  var rise=1.86-.198*tilt-(.12 if i<3 else .0)
  var rose=anchors[i]+Vector3(.282*facing,rise,.302)
  shop.can.position=rose-shop.can.basis*shop.ROSE
  shop.stream.position=rose
  shop.stream.rotation.y=PI if facing<0 else .0
  finish.set_shader_parameter("stream_height",rise-.667)
  finish.set_shader_parameter("stream_time",clock*2.6)
 if age<.71:
  match action:
   "harvest":
    var stem=stems[target]
    if previous and spec.pots[target].crop<0:
     var t=smoothstep(0.,.71,age)
     stem.mesh=previous
     stem.visible=true
     stem.position.y=.658+t*.84
     stem.scale=Vector3.ONE*maxf(.001,1.-t)
     stem.rotation.y=3.*t
   "move","plant":
    var t=minf(1.,age/.39)
    pots[target].position.y+=.161*sin(t*PI)
 if age>1.05:
  action=""
  previous=null

func _lighting(spec):
 var key=spec.time*2+int(spec.rain)
 if key==lighting_key:return
 lighting_key=key
 var hour=spec.time/60.
 var night=1.-smoothstep(5.6,6.62,hour)*(1.-smoothstep(18.6,19.8,hour))
 var dusk=(1.-night)*(1.-smoothstep(6.,8.,hour)*(1.-smoothstep(16.8,19.,hour)))
 var wet=float(spec.rain)
 var bearing=clampf((hour-12.)*.19,-1.,1.)
 sun.rotation_degrees=Vector3(-52.+absf(bearing)*22.,147.-57.*bearing,0.)
 sun.light_color=Color("ffefd5").lerp(Color("ffa764"),dusk).lerp(Color("a4ccff"),night)
 sun.light_energy=(1.034-.63*night)*(1.-.58*wet)
 sky.sky_top_color=Color("46afe3").lerp(Color("687381"),wet).lerp(Color("192447"),night)
 sky.sky_horizon_color=Color("fff9d8").lerp(Color("fcc58d"),dusk).lerp(Color("b9d9ea"),wet).lerp(Color("344a75"),night)
 sky.ground_horizon_color=sky.sky_horizon_color
 sky.ground_bottom_color=Color("9ecddc").lerp(Color("152948"),night)
 sky.ground_curve=.015
 camera.environment.ambient_light_color=Color("d5e5ee").lerp(Color("93a7cb"),night)
 camera.environment.ambient_light_energy=.58-.14*night+.08*wet
 for mat in [shop.glass,shop.sea]:
  mat.set_shader_parameter("rain",wet)
 for mat in [finish,shop.sea]:
  mat.set_shader_parameter("night",night)
 shop.sea.set_shader_parameter("dusk",dusk)
 finish.set_shader_parameter("sun_angle",bearing)
 shop.drips.visible=spec.rain

func update(spec,dt:float):
 clock+=dt
 _lighting(spec)
 shade=move_toward(shade,float(spec.shade),dt*2.)
 vent=move_toward(vent,float(spec.vent),dt*2.)
 shop.glass.set_shader_parameter("clock",clock)
 shop.sea.set_shader_parameter("clock",clock)
 finish.set_shader_parameter("shade",shade)
 finish.set_shader_parameter("tilt",-.095+shade*1.52)
 shop.drips.position.y=1.-fmod(clock*5.,3.)
 shop.yacht.position.y=-3.54+sin(2.*clock)*.05
 shop.yacht.position.x=6.36+3.21*sin(clock*.077)
 shop.yacht.rotation.z=.071*sin(clock*1.34)
 for window in shop.shutters:window.rotation.x=.83*vent
 for i in 6:
  var p=spec.pots[i]
  var pot=pots[i]
  pot.position=anchors[i]
  var vessel=shop.pot(i,int(p.water))
  if pot.mesh!=vessel:pot.mesh=vessel
  var plant=stems[i]
  plant.position.y=.658
  plant.scale=Vector3.ONE
  plant.rotation.y=0.
  plant.visible=p.crop>=0
  if plant.visible:
   var leaves=shop.crop(int(p.crop),int(p.stage),p.wilt,i>=3)
   if plant.mesh!=leaves:plant.mesh=leaves
   plant.rotation.z=(.008 if p.wilt else .016+.045*vent)*sin(1.54*clock+i)
  if i==spec.drag:
   var aim=(spec.pointer-field.position)*Vector2(viewport.size)/field.size
   pot.position=camera.project_position(aim,4.73)-Vector3.UP*.43
 _gesture(spec,dt)
 selected.position=anchors[spec.selected]+Vector3.UP*.015
 selected.scale=Vector3.ONE*(1.+.025*sin(3.65*clock))

func clear():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport = null
 camera = null
 clock = 0.
 anchors.clear()
 shop=null
 sun=null
 sky=null
 finish=null
 pots.clear()
 stems.clear()
 selected=null
 action=""
 previous=null
 lighting_key=-1
