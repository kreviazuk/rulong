extends RefCounted

# One miniature, independent of the daylight, camera and walking position in
# the station. Coordinates are metres in the plaza, with +Z towards the rails.
const Town=preload("res://scripts/features/midnight_town.gd")
const Train=preload("res://scripts/features/midnight_train.gd")
const Portrait=preload("res://scripts/features/coast_neighbor_portrait.gd")
var viewport:SubViewport
var camera:Camera3D
var train
var sky
var steam
var people=Portrait.new()
var family=people.motion
var mats={}

func mat(_role):
 return people.alex.node.find_children("*","MeshInstance3D",true,false)[0].material_override

func build(g):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.transparent_bg=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 var town=Town.new()
 viewport.add_child(town)
 town.build()
 train=Train.new()
 viewport.add_child(train)
 train.build()
 _steam()
 camera=Camera3D.new()
 viewport.add_child(camera)
 camera.current=true
 camera.keep_aspect=Camera3D.KEEP_WIDTH
 camera.fov=44.
 _lighting()
 people.viewport=viewport
 people.scene=town
 people.alex=people._person(g,0)
 family.family.append(people.alex.actor)
 g.venues.wardrobe.apply_coast(g,self)

func release():
 people.release()
 family.family.clear()
 mats.clear()
 viewport=null
 train=null
 camera=null
 sky=null
 steam=null

# Animate the rising steam on the same clock as the wheels, including skips.
func _steam():
 var material=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 material.billboard_keep_scale=true
 var puff=GradientTexture2D.new()
 puff.fill=GradientTexture2D.FILL_RADIAL
 puff.fill_from=Vector2(.5,.5)
 puff.fill_to=Vector2(1.,.5)
 puff.gradient=Gradient.new()
 puff.gradient.colors=PackedColorArray([Color.WHITE,Color("ffffff00")])
 material.albedo_texture=puff
 var plane=QuadMesh.new()
 plane.material=material
 steam=MultiMesh.new()
 steam.transform_format=MultiMesh.TRANSFORM_3D
 steam.use_colors=true
 steam.mesh=plane
 steam.instance_count=9
 var item=MultiMeshInstance3D.new()
 item.multimesh=steam
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 train.add_child(item)

func _drift(speed):
 for i in steam.instance_count:
  var t=fposmod(family.clock*.69+float(i)/steam.instance_count,1.)
  var point=Vector3(4.956-(.30+speed*.12)*t*t+.12*t*sin(i*67.),2.46+1.41*t,0)
  steam.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(.23+.61*t)),point))
  steam.set_instance_color(i,Color(.97,.95,1.,.44*(1.-t)))

func _lighting():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c3ceff")
 env.ambient_light_energy=.57
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.background_mode=Environment.BG_COLOR
 world.environment=env
 viewport.add_child(world)
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-46,-31,0)
 light.light_color=Color("ffeaca")
 light.light_energy=.43
 light.shadow_enabled=true
 light.shadow_opacity=.54
 light.shadow_bias=.038
 light.shadow_normal_bias=1.1
 light.directional_shadow_max_distance=34
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 viewport.add_child(light)
 for x in [-2.54,2.54]:
  var lamp=OmniLight3D.new()
  lamp.position=Vector3(x,2.,-.5)
  lamp.light_color=Color("ffae54")
  lamp.light_energy=1.2
  lamp.omni_range=4.
  viewport.add_child(lamp)
 sky=GradientTexture2D.new()
 sky.gradient=Gradient.new()
 sky.gradient.colors=PackedColorArray([Color("101532"),Color("454883"),Color("eb8e78")])
 sky.gradient.offsets=PackedFloat32Array([0.,.27,.56])
 sky.fill_to=Vector2(0,1)

func project(g,p):
 return camera.unproject_position(p)*g.view/Vector2(viewport.size)

func floor_at(g,point):
 var p=point*Vector2(viewport.size)/g.view
 var spot=Plane(Vector3.UP,0.).intersects_ray(camera.project_ray_origin(p),camera.project_ray_normal(p))
 if spot==null:return null
 return Vector2(spot.x,spot.z)

# The two camera positions are a tracking shot of the express and a wide
# view in which all three doors and the whole walkable platform are visible.
func update(g,dt,pos,step,close,x):
 var size=Vector2i((g.view*minf(1.5,1600./g.view.x)).round())
 if viewport.size!=size:viewport.size=size
 var pitch=lerpf(.259,.155,close)
 var span=lerpf(maxf(17.45,9.65*g.view.aspect()),14.,close)
 var aim=Vector3(clampf(x*.24,-1.2,1.2)*close,lerpf(1.87,1.47,close),3.8*close)
 camera.position=aim+Vector3(0,sin(pitch),cos(pitch))*span/(2.*tan(deg_to_rad(camera.fov*.5)))
 camera.rotation.x=-pitch
 train.visible=absf(x)<span*.5+6.
 if train.visible:
  train.roll(x-train.position.x)
  _drift(clampf((x-train.position.x)/maxf(.001,dt),0.,9.) if dt>0. else 0.)
 train.position=Vector3(x,0.,3.8)
 family.clock+=dt
 var a=people.alex.actor
 a.phase=fposmod(a.phase+step.length()/a.stride,1.)
 a.body.position=Vector3(pos.x,.012,pos.y)
 var facing=PI+atan2(step.x,step.y) if step.length_squared()>.000001 else PI
 a.body.rotation.y=lerp_angle(a.body.rotation.y,facing,1.-exp(-13.*dt) if dt>0 else 1.)
 family._pose(a,clampf(step.length()/maxf(.001,dt*2.6),0.,1.),true,true,.03*sin(family.clock))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func draw(g):
 var screen=Rect2(Vector2.ZERO,g.view)
 g.ui.draw_texture_rect(sky,screen,false)
 for i in 82:
  var point=Vector2(fposmod(i*.38197,1.)*g.view.x,fposmod(i*.6311,1.)*g.view.y*.4)
  g.ui.draw_circle(point,.96+.49*sin(i*82.+family.clock*1.3),Color("fff7decc"),true,-1,true)
 var center=Vector2(g.view.x*.736,g.view.y*.085)
 for i in 4:g.ui.draw_circle(center,19.+i*6.,Color("ffe2930e"),true,-1,true)
 g.ui.draw_circle(center,18.,Color("ffedb8"),true,-1,true)
 g.ui.draw_texture_rect(viewport.get_texture(),screen,false)
