extends RefCounted

const Rider=preload("rider.gd")
const Valley=preload("valley.gd")
var rider
var valley
var camera:Camera3D
var track
var clock:=0.
var swing:=0.

func mount(root:Node3D,cam:Camera3D,g,trail,quality:int,coat:int):
 camera=cam
 track=trail
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 camera.near=.068
 camera.far=168.
 _light(root,quality)
 valley=Valley.new()
 valley.build(root,track,quality)
 rider=Rider.new()
 rider.build(root,g,coat)

func _light(root,quality):
 var world=WorldEnvironment.new()
 var env=Environment.new()
 var sky=Sky.new()
 var palette=ProceduralSkyMaterial.new()
 palette.sky_top_color=Color("63b3e1")
 palette.sky_horizon_color=Color("f9eacc")
 palette.sky_curve=.22
 palette.ground_horizon_color=palette.sky_horizon_color
 palette.ground_bottom_color=Color("789979")
 sky.sky_material=palette
 env.sky=sky
 env.background_mode=Environment.BG_SKY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f3f5ff")
 env.ambient_light_energy=.58
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_depth_begin=16.
 env.fog_depth_end=129.
 env.fog_density=.77
 env.fog_light_color=Color("c2dfec")
 world.environment=env
 root.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.light_color=Color("fff1cd")
 sun.light_energy=.67
 sun.shadow_opacity=.69
 sun.rotation_degrees=Vector3(-47.,126.,0.)
 sun.shadow_enabled=quality>0
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=18. if quality==1 else 24.
 sun.shadow_bias=.043
 root.add_child(sun)

func tick(state:Dictionary,dt:float,phase:String):
 clock+=dt
 var spot=track.sample(state.s,state.branch)
 rider.update(state,dt,spot,track.LOG)
 valley.ramp.visible=state.vehicle=="bike"
 valley.log_rail.visible=not valley.ramp.visible
 valley.start_flags.visible=phase!="select"
 valley.time_flags.visible=state.flags and phase!="select"
 if not state.get("reduced",false):valley.shimmer.position.x=.639*sin(clock*.798)
 if phase=="select":
  swing=0.
  _portrait(state)
 else:
  _follow(state,spot,dt)

func _portrait(state):
 var pony=state.vehicle=="horse"
 var center=rider.rig.position+Vector3.UP*(1.32 if pony else .98)
 var angle=.51 if state.get("reduced",false) else .51+.09*sin(clock*.57)
 var eye=Vector3(cos(angle),.216,-sin(angle))*(4.74 if pony else 3.89)
 camera.fov=38.
 var size=camera.get_viewport().size
 camera.h_offset=-.17*2.*eye.length()*tan(deg_to_rad(camera.fov*.5))*float(size.x)/size.y
 camera.position=center+eye
 camera.look_at(center)

func _follow(state,spot,dt):
 # Slide inward between sign posts, near the bridge rail or at the edge of
 # a bend. The camera stays inside the clear strip beneath the canopy.
 var side=state.get("side",false)
 var pony=state.vehicle=="horse"
 var speed=.45 if state.get("reduced",false) else clampf(absf(state.speed)*.1,0.,1.)
 swing=lerpf(swing,1. if side else 0.,1.-exp(-dt*5.7))
 var s=state.s
 var trail=track.sample(s-lerpf(5.72,4.16 if pony else 3.75,swing),state.branch)
 var eye_side=lerpf(state.x*.72,clampf(state.x*.52+3.16,-3.34,3.34),swing)
 var rise=1.21 if pony else .91
 var lift=state.jump if pony else rider.bike.position.y
 var origin=rider.rig.position
 var focus=origin+Vector3.UP*(rise+lift*.86)
 var distance=lerpf(1.71,.34,swing)
 var look=spot.forward*distance
 var eye=trail.pos+trail.right*eye_side
 eye.y=lerpf(eye.y,origin.y,.46)+lerpf(3.49,2.57,swing)+lift*.39
 camera.position=eye
 camera.h_offset=0.
 camera.fov=lerpf(49.+speed*2.7,47. if pony else 44.,swing)
 camera.look_at(focus+look+Vector3.UP*(.13+speed*.135+swing*(.13 if pony else .03)))

func release():
 rider=null
 valley=null
 camera=null
 track=null
 clock=0.
 swing=0.
