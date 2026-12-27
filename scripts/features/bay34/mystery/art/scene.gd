extends RefCounted

# One reversible inspection lens. Street instances and the lens share rigid
# surfaces, never cameras, skeletons, actor state or the exploration viewport.
const Objects=preload("res://scripts/features/bay34/mystery/art/evidence.gd")
const SetArt=preload("res://scripts/features/bay34/mystery/art/set.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const Book=preload("res://scripts/features/bay34/mystery/rules/book.gd")
const FACE=preload("res://assets/maple.ttf")
var viewport:SubViewport
var street:Node3D
var camera:Camera3D
var room:Node3D
var pivot:Node3D
var portrait={}
var scenes={}
var models={}
var stamps={}
var motion=Motion.new()
var timer=0.
var elapsed=0.
var quality=1
var paused=false
var open=false
var key=""

func _object(item):
 var id=str(item.site)+item.kind
 if not models.has(id):
  var sculpt=Objects.new()
  stamps[id]=sculpt.evidence(item)
  models[id]=sculpt.finish()
 return id

func _piece(parent,id,pos=Vector3.ZERO,scale_by=1.):
 var obj=MeshInstance3D.new()
 obj.mesh=models[id]
 obj.position=pos
 obj.scale=Vector3.ONE*scale_by
 obj.layers=4
 parent.add_child(obj)
 return obj

func _mark(parent,pos,w,d):
 # An unobtrusive contact patch survives the low preset with shadows off.
 if not models.has("shade"):
  var gradient=Gradient.new()
  gradient.offsets=PackedFloat32Array([0.,.52,1.])
  gradient.colors=PackedColorArray([Color("270f23ba"),Color("270f2353"),Color("270f2300")])
  var shade=GradientTexture2D.new()
  shade.gradient=gradient
  shade.fill=GradientTexture2D.FILL_RADIAL
  shade.fill_from=Vector2(.5,.5)
  shade.fill_to=Vector2(1.,.5)
  var mat=StandardMaterial3D.new()
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_texture=shade
  var plane=PlaneMesh.new()
  plane.size=Vector2.ONE
  plane.material=mat
  models.shade=plane
 var shadow=_piece(parent,"shade",pos)
 shadow.scale=Vector3(w,1.,d)
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _actor(parent,npc,at):
 var who=Book.CASES[npc/2].witnesses[npc%2].person
 var tag="neighbor_"+str(who)
 var skin=ShaderMaterial.new()
 skin.shader=preload("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 skin.set_shader_parameter("role",7)
 skin.set_shader_parameter("hour",1)
 skin.set_shader_parameter("variant",who*.23)
 var actor=motion._spawn(parent,load(Motion.ACTORS+"mini_"+tag+".glb"),tag,skin)
 actor.body.position=at
 for part in actor.body.find_children("*","MeshInstance3D",true,false):part.layers=4
 var token="hand%d"%npc
 if not models.has(token):models[token]=SetArt.new().keepsake(npc)
 return {"index":npc,"person":actor,"held":_piece(parent,token),"skin":skin}

func _animate(subject,t,closeup):
 var a=subject.person
 var npc=subject.index
 var beat=sin(t*1.84+npc*.35)
 var nod=sin(t*5.4)*(.034 if closeup else .017)
 var yaw=.152 if closeup else -.3
 motion.clock=t
 motion._pose(a,0.,false,false,-yaw*.72+.072*beat,.034+nod)
 a.body.rotation=Vector3(0,PI+yaw+.025*beat,.014*beat)
 var rig=a.rig
 var cue=.23+.16*beat if closeup else .04
 var pointing=.244+.221*sin(t*3.4) if closeup else .041
 rig.set_bone_pose_rotation(a.bone[Motion.L_ARM],Quaternion(Vector3.FORWARD,.103+cue)*Quaternion(Vector3.RIGHT,cue))
 rig.set_bone_pose_rotation(a.bone[Motion.L_ARM+1],Quaternion(Vector3.RIGHT,.17+cue+pointing))
 rig.set_bone_pose_rotation(a.bone[Motion.R_ARM],Quaternion(Vector3.RIGHT,.702+.042*beat))
 var elbow=a.bone[Motion.R_ARM+1]
 rig.set_bone_pose_rotation(elbow,Quaternion(Vector3.RIGHT,1.471+.06*sin(t*1.73)))
 var palm=rig.get_bone_global_pose(elbow)*Vector3(.016,-.179,-.009)
 var grip=[Vector3(0,.073,.041),Vector3(-.109,.028,.043),Vector3(-.009,.077,.054),Vector3(0,.023,.038)][npc]
 subject.held.position=subject.held.get_parent().to_local(rig.to_global(palm))+grip.rotated(Vector3.UP,yaw)
 subject.held.rotation=Vector3(-.131,yaw,.067*beat+(.24 if npc==3 else -.083))

func _site(spot):
 var at=spot.pos
 var node=Node3D.new()
 node.name="Evidence%d"%spot.site
 node.position=Vector3(at.x,.152,at.y)
 node.rotation.y=PI if spot.site==11 else 0.
 street.add_child(node)
 if not models.has("stand"):
  var set_art=SetArt.new()
  models.stand=set_art.stand()
  models.marker=set_art.marker()
 var desk=Vector3(1.32,0,-.211)
 _piece(node,"stand",desk)
 _mark(node,desk+Vector3.UP*.003,1.43,1.044)
 var marker=_piece(node,"marker",desk+Vector3.UP*1.79)
 marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in spot.items.size():
  var item=spot.items[i]
  var x=.507*i-.244 if spot.items.size()>1 else 0.
  var prop=_piece(node,_object(item),desk+Vector3(x,.712,0),.29 if spot.items.size()>1 else .427)
  prop.rotation.y=-.24+x
 var subject={}
 if not str(spot.witness).is_empty():
  var people=Book.CASES[spot.case_id].witnesses
  for i in people.size():
   if people[i].site==spot.site:
    # Stand by the luggage at the station, clear of the uniformed attendant.
    var base=Vector3(-2.47,0,.35) if spot.site==14 else Vector3(-1.326,0,-.191)
    subject=_actor(node,spot.case_id*2+i,base)
    _mark(node,base+Vector3.UP*.003,1.13,.71)
    _animate(subject,timer,false)
 scenes[spot.site]={"node":node,"marker":marker,"subject":subject}

func _detach():
 if is_instance_valid(street):
  street.visible=false
  street.queue_free()
 street=null
 scenes.clear()
 key=""

func sync(_g,f,spots:Array):
 var stage=f.stage
 quality=clampi(f.quality,0,2)
 if spots.is_empty() or not is_instance_valid(stage) or stage.is_queued_for_deletion():
  _detach()
  if spots.is_empty():
   if not open:_dispose_lens()
   models.clear()
   stamps.clear()
  return
 var next=str(spots)
 if is_instance_valid(street) and street.get_parent()==stage and key==next:return
 _detach()
 key=next
 street=Node3D.new()
 street.name="MysterySites"
 stage.add_child(street)
 for spot in spots:
  if not scenes.has(spot.site):_site(spot)
 _proximity()

func _proximity():
 if not is_instance_valid(street):return
 var stage=street.get_parent()
 if not is_instance_valid(stage) or not is_instance_valid(stage.cam):return
 for site in scenes.values():
  var node=site.node
  var distance=node.global_position.distance_squared_to(stage.cam.global_position)
  node.visible=distance<[16.*16.,26.*26.,33.*33.][quality]
  if not node.visible:continue
  var phase=timer+node.position.x
  site.marker.position.y=1.837+.081*sin(phase*2.251)
  site.marker.rotation.y=.41*sin(phase*1.59)
  if not site.subject.is_empty():
   site.subject.skin.set_shader_parameter("hour",maxi(stage.hours,0))
   _animate(site.subject,phase,false)

func _studio(g,portrait_mode):
 if not is_instance_valid(viewport):
  viewport=SubViewport.new()
  viewport.name="MysteryLens"
  viewport.own_world_3d=true
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  g.add_child(viewport)
 var side=[384,544,704][quality]
 viewport.size=Vector2i(side,side)
 viewport.msaa_3d=Viewport.MSAA_DISABLED if quality==0 or OS.has_feature("mobile") else Viewport.MSAA_2X
 if is_instance_valid(room):room.free()
 pivot=null
 portrait={}
 room=Node3D.new()
 viewport.add_child(room)
 camera=Camera3D.new()
 room.add_child(camera)
 camera.current=true
 camera.near=.05
 camera.far=12.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("24464a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f3f3ff")
 env.ambient_light_energy=.525 if portrait_mode else .447
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-37,-32,0)
 sun.light_color=Color("fff0da")
 sun.light_energy=.53 if portrait_mode else .72
 sun.shadow_enabled=quality>0
 sun.shadow_opacity=.48
 sun.shadow_bias=.042
 sun.shadow_normal_bias=.93
 sun.directional_shadow_max_distance=7.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 room.add_child(sun)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-21,141,0)
 rim.light_energy=.43
 rim.light_color=Color("ffd7a5")
 room.add_child(rim)
 open=true
 elapsed=0.
 _update()

func _update():
 if open and not paused and is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func show_item(g,item:Dictionary):
 _studio(g,false)
 var id=_object(item)
 if not models.has("bench"):models.bench=SetArt.new().bench()
 _piece(room,"bench")
 pivot=Node3D.new()
 room.add_child(pivot)
 _piece(pivot,id)
 _mark(pivot,Vector3.ZERO,2.017,1.317 if item.kind=="basket" else .572)
 var lines=item.stamp.split(" / ")
 for i in lines.size():
  var label=Label3D.new()
  label.text=lines[i]
  label.font=FACE
  label.font_size=76
  label.pixel_size=.00367 if not i else .00282
  label.modulate=Color("192638" if not i else "a1212f")
  label.outline_size=0
  label.rotation.y=PI
  label.position=stamps[id]+Vector3.UP*(.131 if not i else -.125)
  pivot.add_child(label)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.308
 var h=stamps[id].y
 var target=.681 if item.kind=="basket" else clampf(h,.479,.738)
 camera.position=Vector3(0,target+1.647,5.)
 camera.look_at(Vector3(0,target,0))

func turn(radians:float):
 if is_instance_valid(pivot):
  pivot.rotation.y=radians
  _update()

func show_witness(g,case_id:int,index:int):
 _studio(g,true)
 var npc=case_id*2+index
 var backdrop="porch%d"%npc
 if not models.has(backdrop):models[backdrop]=SetArt.new().porch(npc)
 _piece(room,backdrop)
 portrait=_actor(room,npc,Vector3.ZERO)
 _animate(portrait,0.,true)
 camera.fov=34.
 camera.position=Vector3(.06,1.327,2.216)
 camera.look_at(Vector3(0,1.135,0))

func tick(dt):
 if paused:return
 timer+=dt
 if open and not portrait.is_empty() and is_instance_valid(room):
  elapsed+=dt
  _animate(portrait,elapsed,true)
  _update()
 elif not open:_proximity()

func texture():
 if open and is_instance_valid(viewport):return viewport.get_texture()
 return null

func hide_item():
 open=false
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if scenes.is_empty():_dispose_lens()

func suspend():
 paused=true
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume():
 paused=false
 _update()

func _dispose_lens():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 room=null
 pivot=null
 camera=null
 portrait={}
 open=false

func release():
 _dispose_lens()
 _detach()
 paused=false
 models.clear()
 stamps.clear()

func stats():
 var total=0
 for root in [street,viewport]:
  if is_instance_valid(root):total+=1+root.find_children("*","",true,false).size()
 var live=is_instance_valid(viewport)
 return {"nodes":total,"viewports":1 if live else 0,"sites":scenes.size(),
  "draws":viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME) if live else 0}
