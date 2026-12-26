extends RefCounted

# A sealed diorama. The coast keeps its own camera, clock and daylight.
const Art=preload("res://scripts/features/sun_room_art.gd")
const SIZE=Vector2i(1344,700)
const DURATION=1.2
const PITCH=-.135
var viewport:SubViewport
var camera:Camera3D
var doors=[]
var motes=[]
var elapsed=0.

func build(g,opening:bool):
 release()
 var p=Art.new()
 viewport=p._viewport(g,SIZE)
 viewport.transparent_bg=false
 viewport.add_child(p)
 p.paint()
 camera=p.camera
 p.add_child(camera)
 camera.fov=37.8
 camera.rotation.x=PITCH
 camera.current=true
 _lights()
 if opening:
  for s in [-1,1]:
   var leaf=MeshInstance3D.new()
   leaf.mesh=p.door(s)
   leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   leaf.rotation.x=PITCH
   viewport.add_child(leaf)
   doors.append(leaf)
 else:elapsed=DURATION
 var speck=SphereMesh.new()
 speck.radial_segments=5
 speck.rings=2
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("ffeba0")
 speck.material=mat
 for i in 21:
  var mote=MeshInstance3D.new()
  mote.mesh=speck
  mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  viewport.add_child(mote)
  motes.append(mote)
 update(0.)

func _lights():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffe0e9")
 env.ambient_light_energy=.41
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 world.environment=env
 viewport.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.light_color=Color("ffeac0")
 sun.light_energy=.66
 sun.rotation_degrees=Vector3(-53,39,0)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=14.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.shadow_opacity=.65
 sun.shadow_bias=.04
 sun.shadow_normal_bias=1.15
 viewport.add_child(sun)
 for x in [-2.36,0.,2.36]:
  var lamp=OmniLight3D.new()
  lamp.position=Vector3(x,2.49,.18 if x else -1.34)
  lamp.light_color=Color("ffab47" if x else "ffe7ad")
  lamp.light_energy=2. if x else 2.6
  lamp.omni_range=3.8
  lamp.omni_attenuation=1.22
  viewport.add_child(lamp)

func opened()->bool:
 return is_instance_valid(viewport) and elapsed>=DURATION

func update(dt):
 if not is_instance_valid(viewport):return
 elapsed+=dt
 var push=smoothstep(0.,DURATION,elapsed)
 camera.position=Vector3(0,2.53,7.9)+camera.basis.z*(-.89*push)
 if not doors.is_empty():
  var gap=2.58*smoothstep(.08,DURATION,elapsed)
  for i in 2:
   doors[i].position=Vector3((2*i-1)*gap,2.056,4.43)
   doors[i].visible=not opened()
 for i in motes.size():
  var t=elapsed*.48+i*1.653
  var radius=.015*(.54+.46*sin(t*3.2))
  motes[i].scale=Vector3.ONE*radius
  motes[i].position=Vector3(3.26*sin(i*4.77)+.14*sin(t),2.+1.74*sin(i*7.9)+.14*cos(t),.57+1.85*cos(i*2.8))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 camera=null
 doors.clear()
 motes.clear()
 elapsed=0.
