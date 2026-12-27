extends RefCounted

# The camera is Alex's eye line. The cutaway borrows the resident's actual
# street skeleton but never reparents a walker or moves the exploration lens.
const Motion=preload("res://scripts/features/coast_motion.gd")
const Setting=preload("res://scripts/features/bay33/dialogue/art/setting.gd")
const FRAME=.44
const RATES=[20.,30.,30.]
var viewport:SubViewport
var camera:Camera3D
var setting
var motion=Motion.new()
var actor
var paint:ShaderMaterial
var npc=-1
var quality=1
var inside=false
var paused=false
var kind="listen"
var elapsed=0.
var beat=0.
var accumulator=0.
var gesture=Vector4.ZERO
var eye=Vector2.ZERO
var body_scale=1.
var ratio=1.

func mount(g,f,index,context):
 release()
 if not index is int or index<0 or index>19:return false
 npc=index
 quality=clampi(f.quality,0,2)
 inside=str(context.get("place","")).to_lower() in ["cafe","café","coffee shop","coffee house"]
 viewport=SubViewport.new()
 viewport.name="DialoguePortrait"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 viewport.msaa_3d=Viewport.MSAA_DISABLED if OS.has_feature("mobile") else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 g.add_child(viewport)
 camera=Camera3D.new()
 camera.near=.05
 camera.far=16.
 viewport.add_child(camera)
 camera.current=true
 _lighting()
 if quality>0:_lens()
 var scene=Node3D.new()
 viewport.add_child(scene)
 _size(g)
 setting=Setting.new()
 setting.build(scene,inside,ratio)
 var who=npc+1
 var key="mia" if who==1 else ("ruby" if who==16 else "neighbor_"+str(who))
 body_scale=.8 if who==16 else 1.
 paint=ShaderMaterial.new()
 paint.shader=preload("res://assets/coast/bay33/dialogue/art/expression.gdshader")
 paint.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 actor=motion._spawn(scene,load(Motion.ACTORS+"mini_"+key+".glb"),key,paint)
 _mark_face(who)
 _animate(0.)
 return true

func _size(g):
 ratio=clampf(g.view.x*FRAME/maxf(g.view.y,1.),.51,1.5)
 var h=[512,720,900][quality]
 viewport.size=Vector2i(roundi(h*ratio),h)
 camera.fov=rad_to_deg(2.*atan(maxf(1.276,.991/ratio)/4.26))

func _lighting():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("87cedc")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff6f1" if inside else "eaf7ff")
 # A little warm bounce replaces the portrait lens colour pass on low.
 if quality==0 and not inside:
  env.ambient_light_color=Color("fff5ea")
  env.ambient_light_energy=.59
 else:env.ambient_light_energy=.51
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-36,-31,0)
 key.light_color=Color("ffeaca" if inside else "fff4d5")
 key.light_energy=.51
 key.shadow_enabled=quality>0
 key.shadow_opacity=.46
 key.shadow_bias=.036
 key.shadow_normal_bias=.94
 key.directional_shadow_max_distance=4.4
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 viewport.add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-28,134,0)
 rim.light_energy=.34
 rim.light_color=Color("ffd794" if inside else "b9f6ff")
 viewport.add_child(rim)

func _lens():
 var sheet=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(2,2)
 sheet.mesh=quad
 sheet.extra_cull_margin=16.
 sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var lens=ShaderMaterial.new()
 lens.shader=preload("res://assets/coast/terrace_lens.gdshader")
 lens.render_priority=126
 lens.set_shader_parameter("clip_m",Vector2(camera.near,camera.far))
 lens.set_shader_parameter("high",quality==2)
 lens.set_shader_parameter("handheld",OS.has_feature("mobile"))
 lens.set_shader_parameter("portrait",1.)
 lens.set_shader_parameter("focus_m",1.913)
 sheet.material_override=lens
 camera.add_child(sheet)
 sheet.position.z=-.3

func _mark_face(who):
 # Tag the existing lip and eyebrow ribbons once in bind space. Only this
 # instance gets the extra UVs. The shared resource and skin stay intact.
 var face=actor.rig.get_node("Body")
 var arrays=face.mesh.surface_get_arrays(0)
 var points=arrays[Mesh.ARRAY_VERTEX]
 var uv=arrays[Mesh.ARRAY_TEX_UV]
 var offsets=PackedVector2Array()
 offsets.resize(points.size())
 var round_mouth=who in [1,11,16,18]
 for i in points.size():
  if floori(uv[i].x*16.)!=15:continue
  var p=points[i]/body_scale
  if p.z>-.18:continue
  if absf(p.x)<.052 and p.y>1.15 and p.y<1.207:
   var gap=p.y-1.18 if round_mouth else p.y-1.173-.016*pow(p.x/.045,2.)+.003*p.x/.045
   offsets[i].x=gap*(.84 if round_mouth else 1.9)*body_scale
  elif p.y>1.348 and p.y<1.401:offsets[i].y=.013*body_scale
 arrays[Mesh.ARRAY_TEX_UV2]=offsets
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 face.mesh=mesh

func pose(next:String):
 if not is_instance_valid(viewport) or next not in ["listen","think","speak","nod","bye"]:return
 if next=="think" and kind==next:return
 kind=next
 beat=0.

func tick(g,f,dt):
 if paused or not is_instance_valid(viewport):return
 if quality!=f.quality:mount(g,f,npc,{"place":"Cafe" if inside else "Harbor"})
 var aspect=clampf(g.view.x*FRAME/maxf(g.view.y,1.),.51,1.5)
 if not is_equal_approx(ratio,aspect):_size(g)
 accumulator+=maxf(dt,0.)
 if accumulator<1./RATES[quality]:return
 var step=accumulator
 accumulator=fmod(accumulator,1./RATES[quality])
 _animate(step-accumulator)

func _animate(dt):
 elapsed+=dt
 beat+=dt
 var t=elapsed
 var rhythm=t*(1.94+.059*(npc%5))+.33*npc
 var think=1. if kind=="think" else 0.
 var speaking=1.-smoothstep(2.27,3.12,beat) if kind=="speak" else 0.
 var nod=1.-smoothstep(.42,.85,beat) if kind=="nod" else 0.
 var bye=1. if kind=="bye" else 0.
 gesture=gesture.lerp(Vector4(think,speaking,nod,bye),1.-exp(-dt*12.))
 think=gesture.x
 speaking=gesture.y
 nod=gesture.z
 bye=gesture.w
 var breath=sin(rhythm)
 var glance=think*(.56+.43*sin(t*1.73))
 var sway=.014*sin(t*1.08)
 # Small saccades lead the head. Even on long generations, gaze returns to
 # the player periodically. A blink only affects the two corneal surfaces.
 var away=Vector2(-.133,.123)*glance
 var focus=Vector2(.038*sin(t*3.31),.014*sin(t*1.832))
 eye=eye.lerp(focus+away,1.-exp(-dt*21.))
 var blink=1.-smoothstep(.016,.104,absf(fposmod(t+npc*.51,3.57+.105*(npc%4))-2.49))
 var syllable=.48+.33*sin(beat*17.1)+.19*cos(beat*24.9)
 paint.set_shader_parameter("blink",blink)
 paint.set_shader_parameter("gaze",eye)
 paint.set_shader_parameter("speech",(2.*syllable-1.)*speaking if npc in [0,10,15,17] else syllable*speaking)
 paint.set_shader_parameter("brow",glance+.67*speaking*(.5+.5*breath))
 var tilt=.035+glance*.10+.026*sin(t*2.33)
 var bow=nod*.174*sin(beat*10.)+.051*speaking*sin(beat*6.9)+.072*bye
 var lean=.047*(1.-think)-.018*breath
 var yaw=.21+.063*breath
 actor.body.position=Vector3(sway,1.24*(1.-body_scale)+.005*breath,.011*sin(t*.91))
 actor.body.rotation=Vector3(-lean,PI+yaw,.012*breath)
 var rig=actor.rig
 var head=Quaternion(Vector3.UP,-yaw*.84-glance*.18+sway)
 head*=Quaternion(Vector3.RIGHT,.052+glance*.141-bow-lean)
 head*=Quaternion(Vector3.FORWARD,tilt-.062*speaking)
 rig.set_bone_pose_rotation(actor.bone[Motion.HEAD],head)
 _arms(think,speaking,bye,breath)
 setting.animate(t)
 camera.position=Vector3(.053+.012*sin(t*.66),1.363,2.13+.018*cos(t*.87)+.102*(1.-smoothstep(0.,.51,t)))
 camera.look_at(Vector3(0,1.131,0))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _arms(think,speaking,bye,breath):
 var rig=actor.rig
 var arm=actor.bone[Motion.L_ARM]
 var elbow=actor.bone[Motion.L_ARM+1]
 var accent=speaking*(.59+.25*sin(beat*5.8))
 var lift=.082+bye*(1.13+.034*breath)-think*.22
 rig.set_bone_pose_rotation(arm,Quaternion(Vector3.FORWARD,lift)*Quaternion(Vector3.RIGHT,.13+.036*breath+accent+think*.63+bye*.24))
 rig.set_bone_pose_rotation(elbow,Quaternion(Vector3.FORWARD,bye*(1.46+.39*sin(beat*13.)))*Quaternion(Vector3.RIGHT,.18+.74*accent+think*1.57))
 # Anchor the cup or postcard to the same palm through every arm rotation,
 # keeping the cup upright and the postcard facing the listener.
 arm=actor.bone[Motion.R_ARM]
 elbow=actor.bone[Motion.R_ARM+1]
 rig.set_bone_pose_rotation(arm,Quaternion(Vector3.RIGHT,.71+.023*breath))
 rig.set_bone_pose_rotation(elbow,Quaternion(Vector3.RIGHT,1.43+.05*breath))
 var palm=rig.get_bone_global_pose(elbow)*(Vector3(.016,-.179,-.009)*body_scale)
 setting.prop.position=rig.to_global(palm)
 var anchor=Vector3(.128,0,.042) if inside else Vector3(.095,.012,.068)
 setting.prop.position+=anchor*body_scale
 setting.prop.rotation=Vector3(-.044 if inside else -.135,.12,.014*breath if inside else .17+.038*breath)
 setting.prop.scale=Vector3.ONE*body_scale

func draw(g):
 if is_instance_valid(viewport):
  g.ui.draw_texture_rect(viewport.get_texture(),Rect2(0,0,ceilf(g.view.x*FRAME),g.view.y),false)

func stats():
 var live=is_instance_valid(viewport)
 return {"nodes":viewport.find_children("*","",true,false).size()+1 if live else 0,
  "viewports":1 if live else 0,
  "draws":viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) if live else 0,
  "pose":kind,"paused":paused,"elapsed":elapsed,"npc":npc}

func suspend():
 paused=true
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume():
 paused=false
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 camera=null
 actor=null
 setting=null
 paint=null
 paused=false
 elapsed=0.
 beat=0.
 gesture=Vector4.ZERO
 eye=Vector2.ZERO
 accumulator=0.
 npc=-1
 kind="listen"
