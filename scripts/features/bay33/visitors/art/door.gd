extends RefCounted

const Motion=preload("res://scripts/features/coast_motion.gd")
const Visit=preload("res://scripts/features/lights/visit_book.gd")
const Joinery=preload("joinery.gd")
const KNOCK=1.36
const WAIT=2.60
const END=2.60
const HAND=Vector3(-.268,.594,-.009)
const LEVEL=.026

# The street actor, skin, stride, wardrobe and grip are shared with Coast.
# Only the bones in this view change, never the actor in the street or home.
var viewport:SubViewport
var scene:Node3D
var camera:Camera3D
var visitor
var host
var family=Motion.new()
var mats={}
var elapsed=0.
var after=0.
var choice=""
var story=""
var paused=false
var quality=1
var margin=0.
var hour=0
var reduced=false
var kind=0
var door
var landing
var pier
var sailboat
var card
var phone
var table
var glasses=[]
var tool
var shadows=[]
var dwelling=""

func texture():
 return viewport.get_texture() if is_instance_valid(viewport) else null

func ready():return elapsed>=WAIT
func finished():return after>=END

func decide(action):
 if choice=="" and action in ["accept","defer","decline"]:
  choice=action

func suspend():
 paused=true
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume():
 paused=false
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.free()
 viewport=null
 scene=null
 camera=null
 visitor=null
 host=null
 phone=null
 card=null
 door=null
 landing=null
 pier=null
 sailboat=null
 tool=null
 table=null
 glasses.clear()
 shadows.clear()
 mats.clear()
 family=Motion.new()
 paused=false
 elapsed=0.
 after=0.
 choice=""

func mat(role,variant=0.):
 if mats.has(variant):return mats[variant]
 var skin=ShaderMaterial.new()
 skin.shader=preload("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 skin.set_shader_parameter("role",role)
 skin.set_shader_parameter("hour",hour)
 skin.set_shader_parameter("variant",variant)
 mats[variant]=skin
 return skin

func mount(g,f,event):
 release()
 story=event.story
 var id=int(event.id)
 kind=Visit.personality(g.s,id)
 quality=clampi(int(f.quality),0,2)
 reduced=f.reduced_motion
 # Only the centre of the landscape texture is shown beside the narrow panel.
 margin=1.-smoothstep(1.3,1.78,g.view.x/maxf(1.,g.view.y))
 hour=2 if g.s.time>=1125 else (1 if g.s.time>=990 else 0)
 viewport=SubViewport.new()
 viewport.name="Visitors"
 viewport.own_world_3d=true
 viewport.size=[Vector2i(660,512),Vector2i(900,700),Vector2i(1056,820)][quality]
 viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 scene=Node3D.new()
 viewport.add_child(scene)
 camera=Camera3D.new()
 camera.near=.068
 camera.far=14.
 scene.add_child(camera)
 camera.current=true
 _light()
 var maker=Joinery.new()
 maker.configure_home(g.s,quality,hour)
 dwelling="villa" if maker.villa else "apartment"
 landing=Node3D.new()
 scene.add_child(landing)
 door=maker.porch(landing)
 if story=="wedding":
  pier=Node3D.new()
  scene.add_child(pier)
  sailboat=maker.pier(pier)
  card=maker.stationery(scene)
  glasses=[maker.flute(scene),maker.flute(scene)]
 if story=="help":
  phone=maker.mobile(scene)
  tool=maker.tool(scene,kind)
 if story!="visit":table=maker.table(scene,story=="wedding",kind)
 maker.camera.free()
 maker.free()
 var tag="mia" if id==1 else "neighbor_"+str(id)
 visitor=family._spawn(scene,load(Motion.ACTORS+"mini_"+tag+".glb"),tag,mat(7,id*.23))
 visitor.lane=id
 host=family._spawn(scene,load(Motion.ACTORS+"mini_alex.glb"),"alex",mat(7))
 family.family.append(host)
 g.venues.wardrobe.apply_coast(g,self)
 _contacts()
 tick(0.)

func _light():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color(["85c3e0","f6a372","62549a"][hour])
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(["e8edff","ecd7e3","b7c9ff"][hour])
 env.ambient_light_sky_contribution=0.
 env.ambient_light_energy=[.408,.396,.326][hour]
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_white=6.
 env.tonemap_exposure=[.764,.807,.895][hour]
 world.environment=env
 scene.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.light_energy=[.856,.816,.326][hour]
 sun.light_color=Color(["fff0d6","ffba81","b4cefe"][hour])
 sun.shadow_enabled=true
 sun.shadow_opacity=.66
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=8.
 sun.shadow_normal_bias=1.19
 sun.shadow_bias=.054
 sun.shadow_blur=2.3
 scene.add_child(sun)
 sun.look_at(Vector3(.43,-.92,-.68))
 _bulb(Vector3(-.35,1.82,-.87),3.71,[.469,.804,1.297][hour])
 if hour>0 or quality>0:
  for side in [-1,1]:
   _bulb(Vector3(1.129*side,1.678,.547),2.4,[.088,.303,.977][hour])

func _bulb(at,radius,power):
 var lamp=OmniLight3D.new()
 lamp.light_color=Color("ffce88")
 lamp.light_energy=power
 lamp.light_specular=.23
 lamp.position=at
 lamp.omni_range=radius
 lamp.omni_attenuation=1.19
 scene.add_child(lamp)

func _contacts():
 var gradient=Gradient.new()
 gradient.offsets=PackedFloat32Array([0.,.41,.71,1.])
 gradient.colors=PackedColorArray([Color("341e2aaa"),Color("351c245f"),Color("341d2721"),Color("31192700")])
 var map=GradientTexture2D.new()
 map.gradient=gradient
 map.fill=GradientTexture2D.FILL_RADIAL
 map.fill_from=Vector2(.5,.5)
 map.fill_to=Vector2(1.,.5)
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.albedo_texture=map
 var plane=PlaneMesh.new()
 plane.size=Vector2(.847,.584)
 plane.material=material
 for i in 2:
  var patch=MeshInstance3D.new()
  patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  patch.mesh=plane
  scene.add_child(patch)
  shadows.append(patch)

func tick(dt):
 if paused or not is_instance_valid(viewport):return
 var delta=maxf(dt,0.)
 var entrance=clampf(WAIT-elapsed,0.,delta)
 elapsed+=delta
 if choice!="":after+=delta-entrance
 family.clock=elapsed
 var t=elapsed
 if story=="help":_call(t,delta)
 else:_greet(t,delta)
 if table:
  table.visible=choice=="accept" and after>=1.44
  if pier:
   landing.visible=not table.visible
   pier.visible=table.visible
   if not reduced:
    sailboat.position.x=.123*sin(elapsed*.49)
    sailboat.rotation.z=.061*sin(elapsed*2.19)
  if tool:tool.visible=table.visible
  for glass in glasses:glass.visible=table.visible
  if table.visible:_outcome()
 for i in 2:
  var a=host if i==0 else visitor
  shadows[i].position=a.body.position+Vector3.UP*.003
  shadows[i].visible=a.body.visible

func _frame(target,offset,angle):
 target.x+=.038*margin
 camera.position=target+offset
 camera.look_at(target)
 camera.fov=angle+6.2*margin

func _pose(a,p,yaw,dt,look,nod,reverse=false):
 var at=Vector3(p.x,LEVEL,p.y)
 var dist=a.body.position.distance_to(at)
 var gait=0.
 if dt>.0001 and dist<.52 and dist>.0001:
  a.phase=fposmod(a.phase+dist/a.stride*(-1. if reverse else 1.),1.)
  gait=clampf(dist/(dt*.76),0.,1.)
 a.body.position=at
 a.body.rotation.y=yaw
 family._pose(a,gait,true,true,look,nod)

func _arm(actor,arm,raise_arm,bend,spread,amount=1.):
 var rig=actor.rig
 var side=-1. if arm==Motion.L_ARM else 1.
 var q=Quaternion(Vector3.BACK,side*spread)*Quaternion(Vector3.RIGHT,raise_arm)
 for j in 2:
  var bone=actor.bone[arm+j]
  var target=q if j==0 else Quaternion(Vector3.RIGHT,bend)
  rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(target,amount))

func _wave(a,arm,strength):
 var side=-1. if arm==Motion.L_ARM else 1.
 var upper=Quaternion(Vector3.BACK,side*1.10)*Quaternion(Vector3.RIGHT,.53)
 var fore=Quaternion(Vector3.BACK,side*(1.286+.266*sin(10.*elapsed)))
 for j in 2:
  var bone=a.bone[arm+j]
  a.rig.set_bone_pose_rotation(bone,a.rig.get_bone_pose_rotation(bone).slerp(upper if j==0 else fore,strength))

func _grip(a,arm):
 # Reconstruct only the arm chain; this is also correct when a rehearsal
 # jumps several frames before the next Skeleton3D update.
 var palm=HAND if arm==Motion.L_ARM else Motion.RIGHT_PALM
 var bone=a.bone[arm+1]
 var local=a.rig.get_bone_global_rest(bone).affine_inverse()*palm
 var pose=a.rig.get_bone_pose(a.bone[0])*a.rig.get_bone_pose(a.bone[arm])*a.rig.get_bone_pose(bone)
 return a.body.transform*pose*local

func _greet(t,dt):
 var walk=smoothstep(0.,1.06,t)
 var step=smoothstep(1.64,2.33,t)
 var swing=smoothstep(1.811,2.381,t)
 var alex=smoothstep(2.03,2.71,t)
 var outside=Vector2(1.06,1.69).lerp(Vector2(-.07,.514),walk)
 var yaw=.763*(1.-smoothstep(.63,1.11,t))
 var target=outside.lerp(Vector2(.526,.889),step)
 yaw+=2.111*smoothstep(1.72,2.49,t)
 var entrance=Vector2(-.14,-.903).lerp(Vector2(-.496,.664),alex)
 var facing=lerpf(-PI,-2.116,alex)
 var farewell=choice in ["defer","decline"]
 var welcome=choice=="accept" and story=="visit"
 var depart=smoothstep(.49,2.63,after) if farewell else 0.
 var pass_card=smoothstep(.27,.82,after) if choice=="accept" and card else 0.
 var greet_nod=sin(t*2.2)*.033
 var thanks=sin(smoothstep(.0,.71,after)*PI)
 if farewell:
  target=target.lerp(Vector2(2.733,2.737),depart)
  yaw=lerpf(yaw,3.986,smoothstep(.387,1.29,after))
  swing*=1.-smoothstep(1.89,2.641,after)
  entrance=entrance.lerp(Vector2(-.21,-.671),smoothstep(1.26,2.094,after))
  facing=lerpf(facing,-3.071,smoothstep(1.1,1.987,after))
 elif welcome:
  # Alex backs into the hall, leaving a full shoulder width for the guest.
  var usher=smoothstep(.19,1.498,after)
  entrance=entrance.lerp(Vector2(-.454,-1.134),usher)
  facing=lerpf(facing,-2.641,usher)
  var enter=smoothstep(.668,2.303,after)
  target=target.lerp(Vector2(.197,-.368),enter)
  yaw=lerpf(yaw,.298,smoothstep(.326,1.046,after))
  yaw=lerpf(yaw,2.424,smoothstep(1.884,2.598,after))
 else:
  target+=Vector2(-.148,-.065)*pass_card
  entrance+=Vector2(.119,.109)*pass_card
  yaw-=.405*pass_card
  facing+=.416*pass_card
 door.rotation.y=-1.61*swing
 var look=.219*step*(1.-depart)
 _pose(visitor,target,yaw,dt,-look,greet_nod-.122*thanks,t>1.62 and t<2.28)
 _pose(host,entrance,facing,dt,look,-.022-.11*thanks,after>.12)
 host.body.visible=t>1.78
 visitor.body.visible=depart<.855
 var raise_hand=smoothstep(.83,1.209,t)*(1.-smoothstep(1.57,1.82,t))
 # Two taps: pull the elbow back between each pair of contacts.
 var tap=pow(.5+.5*cos((t-KNOCK)*TAU/.218),2.)
 _arm(visitor,Motion.L_ARM,1.118+.371*tap,.8-.635*tap,.1,raise_hand)
 if card:
  var show=smoothstep(1.799,2.44,t)
  var reach=sin(PI*smoothstep(.476,1.37,after)) if choice=="accept" else 0.
  var lower=smoothstep(1.042,1.31,after)
  _arm(visitor,Motion.L_ARM,.614+.88*reach,.911-.762*reach,.31,show*(1.-lower))
  _arm(host,Motion.R_ARM,.616+.882*reach,.942-.796*reach,.312,pass_card)
  var left=_grip(visitor,Motion.L_ARM)
  var right=_grip(host,Motion.R_ARM)
  card.position=left.lerp(right,smoothstep(.831,1.027,after))+Vector3(0.,.071,.059)
  card.rotation=Vector3(-.17,-.209+.43*pass_card,-.174+.312*reach)
  card.visible=visitor.body.visible and after<1.44
 else:
  _wave(visitor,Motion.L_ARM,smoothstep(2.06,2.79,t)*(1.-smoothstep(.087,.622,after))*(1.-smoothstep(3.55,4.04,t)))
 if farewell:_wave(host,Motion.R_ARM,smoothstep(.0,.571,after)*(1.-smoothstep(1.3,1.92,after)))
 elif welcome:_wave(host,Motion.R_ARM,smoothstep(.0,.67,after)*(1.-smoothstep(1.,1.493,after)))
 else:_arm(host,Motion.R_ARM,.624,.742,.19,swing*(1.-pass_card))
 var frame=smoothstep(.79,2.559,t)
 var zoom=smoothstep(.612,2.54,after) if welcome else 0.
 var drift=0. if reduced else .041*sin(.71*elapsed)
 var offset=Vector3(-2.611,.91,2.122).lerp(Vector3(drift,.589,3.464),frame)
 var center=Vector3(.33,.944,.669).lerp(Vector3(0.,.981,.686),frame)
 if reduced:offset=Vector3(.0,.624,3.526)
 offset=offset.lerp(Vector3(-.362,.441,3.031),zoom)
 center=center.lerp(Vector3(-.105,.976,-.412),zoom)
 _frame(center,offset,lerpf(39.,38.,frame)+2.*zoom)

func _call(t,dt):
 var bye=smoothstep(.141,1.336,after)
 var ring=smoothstep(.037,.931,t)*(1.-bye)
 var turn=smoothstep(.176,1.044,t)
 var approach=smoothstep(.0,1.558,t)
 var target=Vector2(.119,.543).lerp(Vector2(.021,1.176),approach)
 var depart=smoothstep(.831,2.722,after) if choice in ["defer","decline"] else 0.
 target=target.lerp(Vector2(-1.97,2.205),depart)
 var yaw=PI-.16*turn-.91*depart
 _pose(visitor,target,yaw,dt,.131*turn,-.151*(1.-turn)-.041*sin(t*4.4))
 host.body.visible=false
 visitor.body.visible=depart<.899
 _arm(visitor,Motion.L_ARM,.491+.821*ring,1.17+.912*ring,.304+.129*ring)
 phone.position=_grip(visitor,Motion.L_ARM)+Vector3(.042,.105,-.013)
 phone.rotation=Vector3(.238,-.982,.083)
 phone.visible=visitor.body.visible
 var distance=2.947 if reduced else lerpf(3.45,2.673,approach)
 _frame(Vector3(0.,1.071,.994),Vector3(.708,.39,distance),38.)

func _outcome():
 # A cut from the call or the invitation to the shared task. Keep the
 # wardrobe and both skeletons live across the cut, with one viewport.
 var t=after-1.44
 var lift=smoothstep(.115,.873,t)
 var wave=.5+.5*sin(t*4.8)
 var wedding=story=="wedding"
 door.rotation.y=-1.62
 host.body.visible=true
 visitor.body.visible=true
 var turn=2.128-.317*lift if wedding else 2.164
 var gap=.484-.066*lift if wedding else .477
 var glance=-.416*lift if wedding else -.197*lift
 _pose(host,Vector2(-gap,.669),-turn,0.,glance,-.176+.142*lift+.054*wave)
 _pose(visitor,Vector2(gap,.669),turn,0.,-glance,-.171+.142*lift-.041*wave)
 if wedding:
  for i in 2:
   var a=host if i==0 else visitor
   var arm=Motion.R_ARM if i==0 else Motion.L_ARM
   _arm(a,arm,.828+.577*lift,.817-.262*lift,.041)
   var palm=_grip(a,arm)
   glasses[i].position=palm+Vector3(.031*(1-2*i),.031,.031)
   glasses[i].rotation.z=(2*i-1)*(.09+.363*lift)
  _wave(visitor,Motion.R_ARM,.626*lift)
 else:
  phone.visible=false
  _arm(host,Motion.R_ARM,1.174+.249*wave,.528,.172)
  _arm(visitor,Motion.L_ARM,1.011+.219*(1.-wave),.697,.126)
  tool.position=_grip(host,Motion.R_ARM)+Vector3(.061,-.037 if kind==1 else 0.,.047)
  tool.rotation.z=-.263-.274*wave
 _frame(Vector3(.0,.931,.848),Vector3(.0,.501,3.488),39.)
