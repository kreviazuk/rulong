extends RefCounted

const Estate=preload("res://scripts/features/bay32/villa/art/estate.gd")
const Effects=preload("res://scripts/features/bay32/villa/feedback/effects.gd")
const Swim=preload("res://scripts/features/bay32/villa/feedback/swim.gd")
const Paths=preload("res://scripts/features/bay32/villa/paths.gd")
const Hearth=preload("res://scripts/features/lights/hearth_art.gd")
const Party=preload("res://scripts/features/lights/hearth_3d_family.gd")
const Motion=Party.Motion
const SIZE=Vector2(1000,450)
const DETAIL=[Vector2i(1000,450),Vector2i(1500,675),Vector2i(2000,900)]
const COMPANY=[Vector2(-3.18,1.74),Vector2(-4.39,1.22),Vector2(2.85,1.86),Vector2(4.24,1.45)]
var viewport:SubViewport
var room
var party
var estate
var props
var effects
var preview
var sun
var fill
var sky
var camera
var focus=Vector3.ZERO
var radius=0.
var yaw=.24
var pitch=.376
var close=false
var day=-1
var camera_yaw=0.
var target_pitch=0.
var scale_factor=Vector2.ONE
var offset=Vector2.ZERO
var player=Vector3.ZERO
var style=[]

func start(g,spec,members):
 clear()
 viewport=SubViewport.new()
 viewport.name="VillaView"
 viewport.own_world_3d=true
 viewport.size=DETAIL[spec.quality]
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 scale_factor=Vector2(viewport.size)/SIZE
 if spec.quality==2:viewport.msaa_3d=Viewport.MSAA_2X
 g.add_child(viewport)
 room=Hearth.new()
 viewport.add_child(room)
 room.prepare()
 camera=room.camera
 camera.set_perspective(38.,.09,220.)
 camera.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky=ProceduralSkyMaterial.new()
 sky.sun_angle_max=12.
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 sun=DirectionalLight3D.new()
 sun.shadow_enabled=spec.quality>0
 sun.shadow_opacity=.67
 sun.shadow_bias=.039
 sun.shadow_normal_bias=1.35
 sun.shadow_blur=2.2
 sun.directional_shadow_max_distance=43.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 room.add_child(sun)
 fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-27,-142,0)
 room.add_child(fill)
 effects=Effects.new()
 room.add_child(effects)
 party=Party.new()
 party.animation.quality=spec.quality
 style=spec.style
 for k in members:
  var info=members[k].duplicate()
  info.key=k
  party.actors[k]=party._new_actor(room,info,style)
 layout(spec)

func resize(field,quality):
 # Extend the lens on tablets instead of stretching the 1000 x 450 view.
 # Bound the pixel budget while keeping hit testing at design resolution.
 var detail=Vector2(DETAIL[quality])
 var factor=sqrt((detail.x*detail.y)/(field.size.x*field.size.y))
 viewport.size=Vector2i((field.size*factor).round())
 scale_factor=Vector2(viewport.size)/field.size
 offset=field.position
 camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(19.))*field.size.y/SIZE.y))

func clear():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 party=null
 camera=null
 effects=null
 room=null
 sun=null
 fill=null
 sky=null
 estate=null
 props=null
 preview=null
 radius=0.
 day=-1

func _light(index):
 if day==index:return
 day=index
 var env=camera.environment
 env.ambient_light_color=Color(["e8f5ff","f5dfed","a2bcf7"][day])
 env.ambient_light_energy=[.38,.38,.37][day]
 sky.sky_top_color=Color(["65b3da","9883aa","1f335d"][day])
 sky.sky_horizon_color=Color(["fff4db","ffd399","7278a6"][day])
 sky.ground_horizon_color=sky.sky_horizon_color
 sky.ground_bottom_color=Color(["82c7de","c88975","364579"][day])
 sky.ground_curve=.65
 sky.sky_curve=.24
 sun.rotation_degrees=Vector3([-51.,-18.,-46.][day],[-34.,-66.,39.][day],0)
 sun.light_color=Color(["fff0d2","ffb066","c1cbff"][day])
 sun.light_energy=[.59,.72,.39][day]
 fill.light_color=Color(["fff8ec","ffd9c4","c6d8ff"][day])
 fill.light_energy=[.115,.115,.085][day]
 for who in party.actors.values():who.skin.set_shader_parameter("hour",day)

func layout(spec):
 if not is_instance_valid(viewport):return
 _light(spec.night)
 var opening=0.
 var clock=0.
 if is_instance_valid(estate):
  opening=estate.opening
  clock=estate.clock
 if is_instance_valid(estate):estate.free()
 estate=Estate.new()
 room.add_child(estate)
 estate.build(spec)
 estate.opening=opening
 estate.clock=clock
 estate.animate(0.,opening>.5)
 room.swatch(spec.theme)
 if is_instance_valid(props):props.free()
 props=Node3D.new()
 room.add_child(props)
 preview=null
 for i in spec.items.size():
  var kind=int(spec.items[i])
  if not kind:continue
  var node=room.fixture(kind,spec.plants)
  var p=Paths.slot(i)
  node.position=Vector3(p.x,.035,p.y)
  node.rotation.y=-spec.turns[i]*PI*.5
  props.add_child(node)
  if kind==8 and day!=0 and spec.quality>0:
   var lamp=OmniLight3D.new()
   lamp.position=node.position+Vector3.UP*1.42
   lamp.light_color=Color("ffb364")
   lamp.omni_range=2.3
   lamp.light_energy=1.2
   props.add_child(lamp)

func sample(slot,item,allowed):
 if is_instance_valid(preview):preview.free()
 preview=null
 if not is_instance_valid(viewport) or slot<0:return
 preview=Node3D.new()
 var p=Paths.slot(slot)
 preview.position=Vector3(p.x,.04,p.y)
 props.add_child(preview)
 var ring=MeshInstance3D.new()
 var mesh=TorusMesh.new()
 mesh.rings=28
 mesh.ring_segments=6
 mesh.inner_radius=.92
 mesh.outer_radius=1.04
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("fddb7a" if allowed else "ff6356")
 mesh.material=mat
 ring.mesh=mesh
 preview.add_child(ring)
 if item>0:
  var node=room.fixture(item,0)
  preview.add_child(node)

func ground(p):
 var screen=(p-offset)*scale_factor
 var q=Plane(Vector3.UP,.03).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
 if q==null:return Vector2.INF
 return Vector2(q.x,q.z)

func project(p,y=.04):
 var at=Vector3(p.x,y,p.y)
 if not is_instance_valid(camera) or camera.is_position_behind(at):return Vector2.INF
 return camera.unproject_position(at)/scale_factor+offset

func turn(delta):
 yaw=wrapf(yaw-delta.x*.008,-PI,PI)
 pitch=clampf(pitch+delta.y*.004,.12,1.13)

func change_view():
 close=not close
 yaw=.24
 pitch=.31 if close else .376

func _frame(game,dt):
 var goal=player+Vector3.UP*1.03
 var zoom=6.3
 var angle=yaw
 var tilt=pitch
 if not close:
  goal=Vector3(player.x*.36,2.47,4.58+(player.z-4.)*.4)
  zoom=23.35
 if game.page=="style":
  goal=Vector3(3.54,3.36,-.4)
  zoom=17.1
  angle=.32
  tilt=.245
 elif game.page=="decor":
  goal=Vector3(Paths.slot(game.slot).x+2.1,.54,11.65)
  zoom=6.9
  angle=.19
  tilt=.57
 elif game.page in ["pool","garden","garage"] or game.motion!="":
  var at=Paths.STOPS[game.page] if game.page!="" else game.pos
  goal=player.lerp(Vector3(at.x,0,at.y),.17)+Vector3.UP*.79
  angle=.4 if game.pos.x<0 else -.43
  zoom=7.9
  tilt=.418
  if game.page!="":
   if game.page=="garden":
    goal=goal.lerp(Vector3(-7,.32,6.5),.47)
    angle=-.74
    tilt=.58
   elif game.page=="pool":
    goal=goal.lerp(Vector3(6.5,.27,7.25),.43)
   goal+=Vector3(2.35,.03,.1).rotated(Vector3.UP,angle)
  elif game.motion=="20":
   goal.y=.21
   tilt=.545
   zoom=6.7
  elif game.motion=="23":
   angle=.79
   tilt=.31
   zoom=4.83
  else:
   angle=1.63 if game.motion=="18" else (1.07 if game.pos.y<6.5 else .64)
   zoom=5.1
   tilt=.5 if game.motion=="18" else .395
 # Keep the camera in front of the facade even if the player turns at the door.
 var available=goal.z-.44
 if cos(angle)<0. and available<zoom*cos(tilt):
  var limit=acos(-clampf(available/(zoom*cos(tilt)),0.,1.))
  angle=clampf(angle,-limit,limit)
 var weight=1. if dt<=0. or radius==0. else 1.-exp(-dt*7.)
 focus=focus.lerp(goal,weight)
 radius=lerpf(radius,zoom,weight)
 camera_yaw=lerp_angle(camera_yaw,angle,weight)
 target_pitch=lerpf(target_pitch,tilt,weight)
 camera.position=focus+Vector3(0,sin(target_pitch),cos(target_pitch)).rotated(Vector3.UP,camera_yaw)*radius
 camera.position.z=maxf(.36,camera.position.z)
 camera.look_at(focus)

static func _swim(p,t):
 # A short loop from the actual pool edge. The tangent drives shoulders
 # through both turns, without snapping back to the ladder at the end.
 var center=Vector2(6.5,7.25)
 var edge=p.clamp(Vector2(3.34,5.52),Vector2(9.66,8.98))
 var dir=(edge-center).normalized()
 var side=dir.orthogonal()
 var u=clampf((t-.14)/.72,0.,1.)
 var q=edge.lerp(center-(edge-center)*.76,sin(u*PI))
 q+=side*sin(u*TAU)*.89
 return p.lerp(q,smoothstep(0.,.14,minf(t,1.-t)))

func _stroke(a,t,amount):
 var wave=TAU*t*5.
 for side in 2:
  var arm=Motion.L_ARM if not side else Motion.R_ARM
  var leg=Motion.L_LEG if not side else Motion.R_LEG
  var sign_side=1. if side else -1.
  var roll=Quaternion(Vector3.BACK,sign_side*(1.36+cos(wave)*.96)*amount)
  var reach=Quaternion(Vector3.RIGHT,(.73+.46*sin(wave))*amount)
  a.rig.set_bone_pose_rotation(a.bone[arm],roll*reach)
  a.rig.set_bone_pose_rotation(a.bone[arm+1],Quaternion(Vector3.RIGHT,(.5+.45*sin(wave))*amount))
  a.rig.set_bone_pose_rotation(a.bone[leg],Quaternion(Vector3.RIGHT,sign_side*.23*sin(wave*2.)*amount))
  a.rig.set_bone_pose_rotation(a.bone[leg+1],Quaternion(Vector3.RIGHT,-amount*(.24+.22*cos(wave*2.))))
 a.rig.set_bone_pose_rotation(a.bone[Motion.HEAD],Quaternion(Vector3.RIGHT,.72*amount))

func _pose(entry,game,dt):
 var a=entry.actor
 var t=game.progress
 var op=game.motion if game.route.is_empty() else ""
 var p=game.pos
 var pose="idle"
 var face=game.heading
 var tilt=0.
 var lift=.034
 var w=0.
 var stride=entry.last.distance_to(Vector3(p.x,0,p.y))
 Swim.outfit(entry,op=="20")
 if op=="20":
  p=_swim(game.pos,t)
  var offset=_swim(game.pos,t+.005)-_swim(game.pos,t-.005)
  face=atan2(-offset.x,-offset.y)
  w=smoothstep(0.,.155,minf(t,1.-t))
  tilt=-1.04*w
  lift+=w*(-.43*entry.scale+.047*sin(t*TAU*5.))+.32*sin(PI*w)
 elif op!="":
  pose="work"
  var aim=Vector2(-9,-1.25) if op=="23" else Paths.closest(p,Paths.BED.grow(-.96))
  if op=="18":aim=Vector2(-9.,5.58)
  var station=Vector2(-9.36,-.23) if op=="23" else Paths.closest(p,Paths.BED.grow(.105))
  p=p.lerp(station,smoothstep(0.,.24,minf(t,1.-t)))
  face=atan2(p.x-aim.x,p.y-aim.y)
  tilt=-.13*(1.-cos(TAU*t*3.))
 elif stride>.00001 and stride<.75:
  pose="walk"
  a.phase=fposmod(a.phase+minf(dt*3.4,stride/(a.stride*entry.scale)),1.)
 entry.last=Vector3(game.pos.x,0,game.pos.y)
 entry.yaw=lerp_angle(entry.yaw,face,1.-exp(-dt*16.)) if dt>0. else face
 player=Vector3(p.x,lift,p.y)
 party._pose(a,pose,1. if pose=="walk" else 0.,party.animation.clock)
 if op=="20":_stroke(a,t,w)
 var basis=Basis(Vector3.UP,entry.yaw)*Basis(Vector3.RIGHT,tilt)
 a.body.transform=Transform3D(basis.scaled(Vector3.ONE*entry.scale),player)
 effects.show_action("pick" if op=="18" and game.life.receipt=="Fruit picked. Food +1" else op,t,player,entry.yaw,a)

func _companion(entry,i,game,dt):
 # A short promenade along the clear strip of decking. Step aside when
 # the walking player approaches, rather than hiding the companion.
 var a=entry.actor
 var at=COMPANY[i]
 var clock=party.animation.clock+i*3.6
 var progress=fposmod(clock,19.)
 var along=smoothstep(4.,7.,progress)-smoothstep(12.,15.,progress)
 at.x+=along*(-1. if at.x<0. else 1.)*(1.57+.13*i)
 var avoid=1.-smoothstep(.3,1.38,game.pos.distance_to(at))
 var shift=Vector2(0.,.91 if game.pos.y<=at.y else -.91)*avoid
 entry.offset=entry.get("offset",Vector2.ZERO).lerp(shift,1.-exp(-dt*8.))
 at+=entry.offset
 var p=Vector3(at.x,.037,at.y)
 var dir=p-entry.last
 var pace=0.
 var face=atan2(at.x-game.pos.x,at.y-game.pos.y)
 if entry.last.is_finite() and dir.length()>.003:
  face=atan2(-dir.x,-dir.z)
  a.phase=fposmod(a.phase+minf(.12,dir.length()/(a.stride*entry.scale)),1.)
  pace=clampf(dir.length()/maxf(.001,dt),0.,1.)
 entry.last=p
 entry.yaw=lerp_angle(entry.yaw,face,1.-exp(-dt*7.))
 var pose="walk" if pace>.02 else ("talk" if progress<3. else "idle")
 party._pose(a,pose,pace,clock)
 a.body.transform=Transform3D(Basis(Vector3.UP,entry.yaw).scaled(Vector3.ONE*entry.scale),p)

func update(game,dt):
 if not is_instance_valid(viewport):return
 estate.animate(dt,game.garage_open)
 party.animation.clock+=dt
 var i=0
 for k in party.actors:
  var entry=party.actors[k]
  if k==game.actor:
   _pose(entry,game,dt)
   continue
  _companion(entry,i,game,dt)
  i+=1
 _frame(game,dt)
