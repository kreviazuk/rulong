extends RefCounted
const Market=preload("meals.gd")
const Customers=preload("customers.gd")
var viewport:SubViewport
var room
var crowd
var field=Rect2()
var sun
var rain
var boards=[]
var elapsed=0.
var raised=0.
var inside=false

func start(g,a):
 clear()
 viewport=SubViewport.new()
 viewport.name="FoodTruckView"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 room=Market.new()
 viewport.add_child(room)
 room.init()
 room.assemble(a.quality)
 room.camera.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("1a2559")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c1d4ff")
 env.ambient_light_energy=.39
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 room.camera.environment=env
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-53,-38,0)
 sun.light_color=Color("ffdecb")
 sun.light_energy=.68
 sun.shadow_opacity=.53
 sun.shadow_bias=.046
 sun.shadow_blur=2.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=17.
 room.add_child(sun)
 var sky=DirectionalLight3D.new()
 sky.rotation_degrees=Vector3(-22,126,0)
 sky.light_color=Color("8caeff")
 sky.light_energy=.26
 room.add_child(sky)
 for side in [-1,1]:
  var glow=OmniLight3D.new()
  glow.position=Vector3(side*1.164,1.869,1.281)
  glow.light_color=Color("ffc273")
  glow.light_energy=1.33
  glow.omni_range=2.96
  glow.omni_attenuation=.82
  room.add_child(glow)
  _station()
 _showers()
 crowd=Customers.new()
 crowd.start(room)
 resize(a.field,a.quality)

func _showers():
 rain=MultiMeshInstance3D.new()
 var streaks=MultiMesh.new()
 var drop=QuadMesh.new()
 drop.size=Vector2(.004,.124)
 var shader=ShaderMaterial.new()
 shader.shader=preload("res://assets/coast/drizzle.gdshader")
 drop.material=shader
 streaks.mesh=drop
 streaks.transform_format=MultiMesh.TRANSFORM_3D
 streaks.instance_count=1190
 for k in streaks.instance_count:
  var x=fposmod(k*4.931,14.)-7.
  var z=fposmod(k*2.3347,12.)-6.
  if absf(x)<2.35 and absf(z)<1.864:z=2.216+absf(z)
  var p=Vector3(x,1.6+sin(k*7.22)*3.91,z)
  streaks.set_instance_transform(k,Transform3D(Basis(Vector3.BACK,.089),p))
 rain.multimesh=streaks
 rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(rain)

func _station():
 var dish=MeshInstance3D.new()
 room.add_child(dish)
 # Soft contact darkening on the griddle, including low quality.
 var footprint=PlaneMesh.new()
 footprint.size=Vector2.ONE
 var shadow=MeshInstance3D.new()
 var shade=StandardMaterial3D.new()
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var fade=GradientTexture2D.new()
 fade.gradient=Gradient.new()
 fade.gradient.offsets=PackedFloat32Array([0.,.63,1.])
 fade.gradient.colors=PackedColorArray([Color(.04,.02,.05,.94),Color(.04,.02,.05,.82),Color(.04,.02,.05,0.)])
 fade.fill=GradientTexture2D.FILL_RADIAL
 fade.fill_from=Vector2(.5,.5)
 fade.fill_to=Vector2(1.,.5)
 shade.albedo_texture=fade
 footprint.material=shade
 shadow.mesh=footprint
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(shadow)
 var wisps=[]
 for j in 4:
  room.oval(0.,0.,0.,.061,.052,.054,"ffffff")
  var mist=room.pack(room,"Steam")
  var vapor=StandardMaterial3D.new()
  vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mist.material_override=vapor
  wisps.append(mist)
 boards.append({"dish":dish,"shadow":shadow,"steam":wisps,"last":"","flip":1.})

func resize(rect:Rect2,quality:int):
 if not is_instance_valid(viewport) or not rect.has_area():return
 field=rect
 var pixels=[500000.,1060000.,1610000.][quality]
 viewport.size=Vector2i((rect.size*sqrt(pixels/rect.get_area())).round())
 viewport.msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
 sun.shadow_enabled=quality>0
 rain.multimesh.visible_instance_count=[304,732,1190][quality]
 room.wet.set_shader_parameter("drizzle",quality>0)
 crowd.motion.quality=quality
 _frame()

func _frame():
 var lens=room.camera
 var ratio=field.size.aspect()
 if inside:
  lens.set_perspective(46.+maxf(0.,1.79-ratio)*9.,.046,42.)
  lens.position=Vector3(0,2.317,-.812)
  lens.look_at(Vector3(0,1.073,1.296))
 else:
  var fov=rad_to_deg(2.*atan(5.37/(9.83*ratio)))
  lens.set_perspective(maxf(31.,fov),.061,42.)
  lens.position=Vector3(3.583,2.881,9.146)
  lens.look_at(Vector3(-1.317,1.297,.413))

func anchor(slot:int,customer:bool=false)->Vector2:
 var side=1.-2.*slot
 var pos=Vector3(side*.598,1.322,1.765) if customer else Vector3(side*.536,1.123,.735)
 return field.position+room.camera.unproject_position(pos)*field.size/Vector2(viewport.size)

func served(slot:int,order:Dictionary):
 if crowd:crowd.served(room,slot,order)

func _cook(slot,order,dt):
 var board=boards[slot]
 var dish=board.dish
 var step=order.get("step","empty")
 var heating=step in ["front","back","ready","burnt"]
 if step=="back" and board.last=="front":board.flip=0.
 board.last=step
 board.flip=minf(1.,board.flip+dt*2.33)
 dish.visible=step!="empty" and inside
 var point=Vector3((1.-2.*slot)*.536,1.056,.735)
 board.shadow.visible=dish.visible
 if dish.visible:
  board.shadow.position=point-Vector3.UP*.004
  var width=.55 if order.qty==1 else .94
  board.shadow.scale=Vector3(.992 if step=="packed" else width,1.,.531 if order.dish==0 and step!="packed" else .723)
  dish.mesh=room.meal(order.dish,order.qty,order.add_onion,order.add_cheese,step,order.bag)
  dish.position=point+Vector3.UP*.279*sin(PI*board.flip)
  dish.rotation=Vector3(TAU*board.flip,.10*(1.-slot*2.),0.)
 for i in board.steam.size():
  var mist=board.steam[i]
  mist.visible=heating and inside
  if not mist.visible:continue
  var burnt=step=="burnt"
  var t=fposmod(elapsed*(.94 if burnt else 1.39)+i*.257,1.)
  var col=Color("332237" if burnt else "fff5d8")
  col.a=sin(t*PI)*(.82 if burnt else .32)
  mist.material_override.albedo_color=col
  mist.position=point+Vector3(.115*sin(t*5.+i*1.482),.181+t*.472,.147*cos(t*3.+i))
  mist.scale=Vector3.ONE*(.32+t*(2.24 if burnt else .84))

func update(a,dt):
 if not is_instance_valid(viewport):return
 elapsed+=dt
 var next=a.phase in ["open","closing"]
 if next!=inside:
  inside=next
  _frame()
 # The whole hinged stripe panel stays on its top axle.
 raised=move_toward(raised,1. if inside or a.phase=="prep" else 0.,dt*1.43)
 room.shutter.rotation.x=-1.429*smoothstep(0.,1.,raised)
 room.shutter.visible=not inside
 room.fascia.visible=raised>.88
 room.exterior.visible=not inside
 room.terrace.visible=inside
 room.wet.set_shader_parameter("clock",elapsed)
 crowd.update(a.shop,inside,a.phase=="prep",dt,elapsed)
 for slot in 2:_cook(slot,a.shop.orders[slot],dt)

func clear():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 room=null
 crowd=null
 sun=null
 rain=null
 elapsed=0.
 raised=0.
 inside=false
 boards.clear()
