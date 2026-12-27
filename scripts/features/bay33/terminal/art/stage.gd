extends RefCounted

const Party=preload("res://scripts/features/lights/hearth_3d_family.gd")
const Motion=Party.Motion
const Model=preload("model.gd")
const Lounge=preload("lounge.gd")
const Apron=preload("apron.gd")
const Airside=preload("airside.gd")
const DETAIL=[Vector2(1000,450),Vector2(1500,675),Vector2(1920,864)]
var viewport:SubViewport
var camera:Camera3D
var style=[0,0,0,0]
var age=24
var field=Rect2(0,0,1000,450)
var scale_factor=Vector2.ONE
var room
var hall
var apron
var pier
var party
var hero
var people=[]
var suitcase
var pass_card
var shadow
var zone=""
var center=Vector3.ZERO
var angle=0.
var focal=37.

func obstacles(where:String)->Array:
 return Lounge.footprints() if where=="hall" else []

func start(g,quality:int):
 release()
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.name="TerminalView"
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 room=Model.new()
 viewport.add_child(room)
 room.prepare(quality)
 camera=Camera3D.new()
 room.add_child(camera)
 camera.current=true
 camera.set_perspective(37.,.072,136.)
 resize(field,quality)
 _light(quality)
 apron=Apron.new()
 room.add_child(apron)
 apron.build(room)
 hall=Lounge.new()
 room.add_child(hall)
 hall.build(room)
 pier=Airside.new()
 room.add_child(pier)
 pier.build(room)
 party=Party.new()
 party.animation.quality=quality
 hero=party._new_actor(room,{"id":0,"age":age,"key":"me"},style)
 suitcase=room.group("Carry")
 room.suitcase(0,0,0,Model.CORAL,true)
 room.flush(suitcase)
 shadow=room.group("Contact")
 room.shade(0,0,1.29,.898)
 room.shade(0,0,.835,.487)
 room.flush(shadow,false)
 pass_card=room.group("Pass")
 room.block(0,0,0,.224,.119,.013,Model.VANILLA)
 room.block(-.068,0,0,.052,.121,.017,Model.CORAL)
 for i in 5:room.block(.017+i*.013,0,0,.008,.064,.017,Model.INK)
 room.flush(pass_card)
 _person(1,-5.824,2.573,PI+.213,"talk",hall.canopies)
 _person(17,4.359,2.58,PI,"work",hall.canopies)
 _person(12,-1.939,-1.356,PI,"listen",hall.fence)
 _person(4,4.26,-4.64,PI,"sit",hall)
 if quality>0:
  _person(3,-5.13,-4.64,PI,"sit",hall)
  _person(11,-4.27,-4.64,PI,"sit",hall)
  _person(7,3.39,-4.64,PI,"sit",hall)
  _person(15,7.07,-9.462,PI,"talk",hall)
  _person(6,-8.93,-9.462,PI,"listen",hall)

func _person(id,x,z,yaw,pose,parent):
 var entry=party._new_actor(parent,{"id":id,"age":28,"key":"traveller"+str(id)},[])
 entry.yaw=yaw
 var y=.067 if pose=="sit" else .046
 entry.place=Vector3(x,y,z)
 entry.pose=pose
 people.append(entry)

func resize(rect:Rect2,quality:int):
 if not is_instance_valid(viewport) or not rect.has_area():return
 field=rect
 var budget=DETAIL[quality]
 var scale=sqrt(budget.x*budget.y/field.get_area())
 viewport.size=Vector2i((field.size*scale).round())
 viewport.msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
 scale_factor=Vector2(viewport.size)/field.size
 _lens()

func _lens():
 camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(focal*.5))*field.size.y/450.))

func ground(p:Vector2)->Vector2:
 if not is_instance_valid(camera) or not field.has_point(p):return Vector2.INF
 var px=(p-field.position)*scale_factor
 var point=Plane(Vector3.UP).intersects_ray(camera.project_ray_origin(px),camera.project_ray_normal(px))
 if point==null:return Vector2.INF
 return Vector2(point.x,point.z)

func project(pos:Vector2,height:float=0.)->Vector2:
 if not is_instance_valid(camera):return Vector2.INF
 var point=Vector3(pos.x,height,pos.y)
 if camera.is_position_behind(point):return Vector2.INF
 return field.position+camera.unproject_position(point)/scale_factor

func _light(quality):
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=ProceduralSkyMaterial.new()
 sky.sky_top_color=Color("4897d5")
 sky.sky_horizon_color=Color("fff2d0")
 sky.ground_horizon_color=sky.sky_horizon_color
 sky.ground_bottom_color=Color("b5d5d4")
 sky.sky_curve=.175
 sky.sun_angle_max=12.
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6f5ff")
 env.ambient_light_energy=.408 if quality else .452
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-48.,-47.,0.)
 key.light_color=Color("ffe5bf")
 key.light_energy=.524 if quality else .629
 key.shadow_enabled=quality>0
 key.shadow_opacity=.58
 key.shadow_bias=.047
 key.shadow_normal_bias=1.12
 key.shadow_blur=1.67
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 key.directional_shadow_max_distance=30.
 room.add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-23.,137.,0.)
 rim.light_color=Color("fff1e1")
 rim.light_energy=.161 if quality else .207
 room.add_child(rim)

func frame(view:Dictionary,dt:float):
 if not is_instance_valid(viewport):return
 party.animation.clock=view.time
 hall.visible=view.zone=="hall"
 pier.visible=not hall.visible
 if hall.visible:
  hall.update(view)
  for visitor in people:
   if not visitor.actor.body.is_visible_in_tree():continue
   _pose(visitor,visitor.place,visitor.yaw,visitor.pose,false,0.)
 else:pier.update(view)
 apron.update(view)
 var at=Vector3(view.pos.x,.044,view.pos.y)
 var pose="walk" if view.moving else "idle"
 var yaw=view.yaw
 var progress=view.progress
 var sit=0.
 var boarding=view.motion=="board"
 var loading=view.motion=="drop"
 if loading or view.motion=="scan" or boarding:
  pose="work"
  yaw=-.38
 if boarding:
  at=at.lerp(Vector3(view.target.x+.52,.044,-8.692),smoothstep(.0,.41,progress))
  at.z=lerpf(at.z,-9.689,smoothstep(.69,1.,progress))
 if view.motion=="fly":
  sit=smoothstep(.28,.51,progress)
  var x=Airside.SEATS[view.st]
  var z=Airside.ROWS[view.st]
  at=at.lerp(Vector3(x,.044,z-.777),smoothstep(.0,.361,progress))
  at=at.lerp(Vector3(x,.189,z-.137),sit)
  yaw=lerp_angle(-signf(x)*PI*.5,0.,smoothstep(.235,.456,progress))
  pose="sit" if sit>.36 else "walk"
 _pose(hero,at,yaw,pose,pose=="walk",dt)
 shadow.position=Vector3(at.x,0.,at.z)
 var hauling=hall.visible and (not view.checked or loading) and view.p<2
 suitcase.visible=hauling
 if hauling:_pull_case(yaw,progress if loading else 0.)
 pass_card.visible=boarding or (view.get("panel","")=="pass" and view.d>=0)
 if pass_card.visible:
  _arm(1.287,.328,.264)
  pass_card.position=_palm()+Vector3(.061,.032,-.048)
  pass_card.rotation=Vector3(.56,yaw,-.15)
 _camera(view,at,dt)
 zone=view.zone

func _pose(entry,at,yaw,pose,moving,dt):
 var actor=entry.actor
 if moving and entry.last.is_finite():
  var traveled=at.distance_to(entry.last)
  actor.phase=fposmod(actor.phase+minf(dt*3.41,traveled/(actor.stride*entry.scale)),1.)
 entry.last=at
 actor.body.transform=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*entry.scale),at)
 party._pose(actor,pose,1. if moving else 0.,party.animation.clock+actor.phase)

func _arm(shoulder,bend,spread):
 var a=hero.actor
 a.rig.set_bone_pose_rotation(a.bone[Motion.R_ARM],Quaternion(Vector3.RIGHT,shoulder)*Quaternion(Vector3.BACK,spread))
 a.rig.set_bone_pose_rotation(a.bone[Motion.R_ARM+1],Quaternion(Vector3.RIGHT,bend))

func _palm():
 var a=hero.actor
 var hand=Motion.R_ARM+1
 var wrist=Motion.RIGHT_PALM-a.shoulder-a.rig.get_bone_rest(a.bone[hand]).origin
 return a.body.transform*(a.rig.get_bone_global_pose(a.bone[hand])*wrist)

func _pull_case(yaw,progress):
 var lift=smoothstep(.0,.42,progress)
 _arm(lerpf(-.486,1.38,lift),.094+.256*lift,.302)
 var hand=_palm()
 var lean=Vector3(0.,0.,.255).rotated(Vector3.UP,yaw)
 var pos=Vector3(hand.x,0.,hand.z)+lean
 var pitch=-.382
 if progress>0.:
  var belt=Vector3(5.934,.62,3.183)
  var slide=smoothstep(.42,.94,progress)
  pos=pos.lerp(belt,lift)
  pos.y+=.216*sin(lift*PI)
  pos.z-=.971*slide
  pos.y-=.627*smoothstep(.83,1.,progress)
  yaw*=1.-lift
  pitch*=1.-lift
  suitcase.scale=Vector3.ONE*(1.-smoothstep(.88,1.,progress)*.99)
 else:suitcase.scale=Vector3.ONE
 suitcase.position=pos
 suitcase.rotation=Vector3(pitch,yaw,0.)

func _camera(view,at,dt):
 var fresh=zone!=view.zone or dt<=0.
 var smooth=1.-exp(-10.*dt)
 center=at if fresh else center.lerp(at,smooth)
 angle=view.angle
 var distance=6.4
 var height=3.623
 var pitch=17.
 focal=38.
 if view.zone=="hall":
  var gate=1.-smoothstep(-8.,-2.,center.z)
  pitch-=gate*4.7
  height-=gate*.723
  var edge=1.-smoothstep(8.3,11.6,absf(center.x))
  angle=angle*edge-signf(center.x)*.176*(1.-edge)
 elif view.zone=="bridge":
  distance=4.31
  height=2.324
  pitch=11.8
  focal=45.
  angle=clampf(angle-center.x*.13,-.29,.29)
 else:
  distance=3.962
  height=2.379
  pitch=13.2
  focal=48.
  if view.motion=="fly":
   _takeoff_camera(view,at)
   return
 # Keep the eye on the same side of the glass as the player, including
 # at the limit of a drag while standing next to either wall.
 var half_width={"hall":12.04,"bridge":1.49,"cabin":1.31}[view.zone]
 var camera_x=clampf(center.x+sin(angle)*distance,-half_width,half_width)
 angle=asin(clampf((camera_x-center.x)/distance,-1.,1.))
 var focus=center
 focus.y=0.
 camera.position=focus+Vector3(0,height,distance).rotated(Vector3.UP,angle)
 camera.rotation=Vector3(-deg_to_rad(pitch),angle,0.)
 _lens()

# Dolly down the free aisle first, then pivot to face the seated passenger.
# At the front row, the galley is only 1.92 m beyond the seat centre.
func _takeoff_camera(view,at):
 var t=view.progress
 var x=Airside.SEATS[view.st]
 var z=Airside.ROWS[view.st]
 var slide=smoothstep(.04,.63,t)
 var close=smoothstep(.47,.83,t)
 var eye=Vector3((x-signf(x)*1.39)*close,2.379-.54*slide,z+lerpf(3.962,-1.674,slide))
 var focus=Vector3(at.x,1.233+.084*close,at.z)
 camera.position=eye
 camera.look_at(focus)
 focal=48.-5.*close
 _lens()

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 camera=null
 room=null
 hall=null
 apron=null
 pier=null
 party=null
 hero=null
 shadow=null
 people.clear()
 pass_card=null
 suitcase=null
 zone=""
