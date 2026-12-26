extends RefCounted

# A miniature of the chosen shore. Moving into this frame never repositions
# the actors in the district, or borrows their world, lights or materials.
const Decor=preload("res://scripts/features/camp_decor.gd")
const Portrait=preload("res://scripts/features/coast_neighbor_portrait.gd")
const PITCH=.36
var viewport:SubViewport
var _shore
var _people=Portrait.new()
var _fire
var light=2
var _step=-1
var _elapsed=0.
var _delay=0.
var family=_people.motion
var mats={}

func mat(_role):
 return _people.alex.node.find_children("*","MeshInstance3D",true,false)[0].material_override

func release():
 _people.release()
 family.family.clear()
 mats.clear()
 viewport=null
 _shore=null
 _fire=null
 _step=-1

func compose(g,who:int,site:int,season:int,step:int,period:int=2):
 release()
 if who<1 or who==16 or who>20 or site not in [17,18] or season<0 or season>3 or step<0 or step>5:return
 _shore=Decor.new()
 viewport=_shore._viewport(g,Vector2i(972,720))
 viewport.transparent_bg=false
 viewport.add_child(_shore)
 _shore._primitives()
 _shore.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 light=period
 _lighting()
 _shore.build_camp(site,season,light)
 _people.viewport=viewport
 _people.scene=_shore
 _people.alex=_people._person(g,0)
 _people.guest=_people._person(g,who)
 family.family.append(_people.alex.actor)
 if g.get("venues") and g.venues.wardrobe:g.venues.wardrobe.apply_coast(g,self)
 _people.moment=0.
 _elapsed=0.
 _delay=0.
 set_step(step)

func _lighting():
 var lens=_shore.camera
 _shore.add_child(lens)
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.size=3.13
 lens.near=.05
 lens.far=22.
 lens.position=Vector3(0,1.03+9.*sin(PITCH),9.*cos(PITCH))
 lens.rotation.x=-PITCH
 lens.current=true
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(["fff8f1","ffdad7","c3c7ff"][light])
 env.ambient_light_energy=[.48,.39,.33][light]
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 world.environment=env
 _shore.add_child(world)
 var moon=DirectionalLight3D.new()
 moon.rotation_degrees=Vector3(-38,137,0)
 moon.light_color=Color(["fff2c6","ffc286","91baff"][light])
 moon.light_energy=.49
 moon.shadow_enabled=true
 moon.shadow_opacity=.6
 moon.shadow_bias=.037
 moon.shadow_normal_bias=1.18
 moon.directional_shadow_max_distance=15
 moon.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 _shore.add_child(moon)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-38,-22,0)
 key.light_color=Color("ffd9ad")
 key.light_energy=[.41,.34,.28][light]
 _shore.add_child(key)
 _fire=_lamp(Vector3(0,.71,1.16),"ff973f",2.4,.1)
 _lamp(Vector3(-1.58,.47,.85),"ffb349",1.28,.72)
 _lamp(Vector3(0,.52,-1.27),"ffb43b",1.38,.97)

func _lamp(at,color,radius,energy):
 var lamp=OmniLight3D.new()
 lamp.light_color=Color(color)
 lamp.omni_range=radius
 lamp.light_energy=energy
 lamp.position=at
 _shore.add_child(lamp)
 return lamp

func set_step(step:int):
 if not is_instance_valid(viewport) or step==_step or step<0 or step>5:return
 _step=step
 _people.happy=step==5
 if _people.happy:_people.moment=0.
 _shore.show_step(step)
 _pose()

# Touch targets use the same coordinates as the physical props, independent
# of the size the UI actually gives the viewport texture.
func target()->Vector2:
 if not is_instance_valid(viewport):return Vector2.ZERO
 return _shore.camera.unproject_position(Vector3(0,.52,Decor.PIT))

func tick(dt):
 if not is_instance_valid(viewport):return
 _delay+=dt
 if _delay<1./30.:return
 _elapsed+=_delay
 _people.moment+=_delay
 _delay=0.
 _pose()

func _pose():
 var t=_elapsed
 _people._actor(_people.alex,-1,.22+.20*sin(2.4*t))
 _people._actor(_people.guest,1,.39-.36*sin(2.4*t))
 for person in [_people.alex,_people.guest]:
  var pose=person.node
  var look=smoothstep(.0,.54,_people.moment) if _people.happy else 0.
  pose.position.x*=1.72-.306*look
  pose.position.z=-.12
  pose.rotation.y=lerp_angle(pose.rotation.y,PI,.92*look)
 _fire.light_energy=[.15,.15,.51,.64,.93,.93][_step]*(1.+.041*cos(13.*t)+.024*sin(21.*t))
 _shore.animate(t,_step)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
