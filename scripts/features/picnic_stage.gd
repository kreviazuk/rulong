extends RefCounted

# A separate world for the two guests. The party never moves the street actors.
const Portrait=preload("res://scripts/features/coast_neighbor_portrait.gd")
const Decor=preload("res://scripts/features/picnic_decor.gd")
const PAPER=["ff4768","ffb632","2ed4b6","fff5be","b88cef","60bfff"]
var viewport:SubViewport
var _people=Portrait.new()
var _park
var _flames=[]
var _balloons=[]
var _glow
var _paper
var _elapsed=0.
var _delay=0.
var _remaining=0

# Wardrobe.apply_coast uses the same miniature rig, sockets and material as
# the street. Keep its private copy of Alex's skin here, including grey hair.
var family=_people.motion
var mats={}

func mat(_role):
 return _people.alex.node.find_children("*","MeshInstance3D",true,false)[0].material_override

func release():
 _people.release()
 family.family.clear()
 mats.clear()
 viewport=null
 _park=null
 _flames.clear()
 _balloons.clear()
 _glow=null
 _paper=null
 _remaining=0

func compose(g,who:int,gift:int):
 release()
 if who<1 or who==16 or who>20:return
 _park=Decor.new()
 viewport=_park._viewport(g,Vector2i(972,720))
 viewport.transparent_bg=false
 viewport.add_child(_park)
 _park._primitives()
 _park.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _lighting()
 _park.park(gift)
 for side in [-1,1]:_balloons.append(_park.balloons(side))
 for index in 3:_flames.append(_park.flame(index))
 _people.viewport=viewport
 _people.scene=_park
 _people.alex=_people._person(g,0)
 _people.guest=_people._person(g,who)
 family.family.append(_people.alex.actor)
 if g.get("venues") and g.venues.wardrobe:g.venues.wardrobe.apply_coast(g,self)
 _remaining=3
 _people.happy=false
 _people.moment=0.
 _elapsed=0.
 _delay=0.
 _pose()

func _lighting():
 var camera=_park.camera
 _park.add_child(camera)
 var pitch=.28
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.68
 camera.near=.05
 camera.far=24.
 camera.position=Vector3(0,.84+9.*sin(pitch),9.*cos(pitch))
 camera.rotation.x=-pitch
 camera.current=true
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff5fe")
 env.ambient_light_energy=.51
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("bbebff")
 world.environment=env
 _park.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-46,-32,0)
 sun.light_color=Color("fff0d6")
 sun.light_energy=.42
 sun.shadow_enabled=true
 sun.shadow_opacity=.49
 sun.shadow_bias=.043
 sun.shadow_normal_bias=1.15
 sun.directional_shadow_max_distance=16
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 _park.add_child(sun)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-23,134,0)
 rim.light_color=Color("ffdf9d")
 rim.light_energy=.25
 _park.add_child(rim)
 _glow=OmniLight3D.new()
 _glow.light_color=Color("ffaf45")
 _glow.omni_range=1.12
 _glow.position=Decor.WICKS[1]+Vector3(0,.17,.08)
 _park.add_child(_glow)

# Project the wick, not the swaying tip. All hit positions stay fixed even
# when candles are out and the UI is replaying a saved selection.
func candle(index:int)->Vector2:
 if not is_instance_valid(viewport) or index<0 or index>=3:return Vector2.ZERO
 return _park.camera.unproject_position(Decor.WICKS[index])

func blow(index:int)->bool:
 if index<0 or index>=_flames.size() or not _flames[index].visible:return false
 _flames[index].visible=false
 _remaining-=1
 if _remaining==0:
  _people.happy=true
  _people.moment=0.
  _confetti()
 _pose()
 return true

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
 _people._actor(_people.alex,-1,.22+.21*sin(2.4*t))
 _people._actor(_people.guest,1,.32-.31*sin(2.4*t))
 for guest in [_people.alex,_people.guest]:
  guest.node.position.x*=1.22
  guest.node.position.z=-.195
  if _people.happy:
   var face_camera=smoothstep(.05,.64,_people.moment)
   guest.node.rotation.y=lerp_angle(guest.node.rotation.y,PI,.79*face_camera)
   guest.node.position.x*=1.-.13*face_camera
 for i in _balloons.size():
  _balloons[i].rotation.z=.034*sin(t*1.45+2.*i)
 for i in _flames.size():
  _flames[i].scale.y=.99+.08*sin(11.*t+3.*i)+.044*cos(17.*t+i)
  _flames[i].rotation.z=.12*sin(8.*t+i)
 _glow.light_energy=_remaining*(.042+.006*sin(10.*t))
 if _paper:_flutter(_people.moment)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _confetti():
 _paper=MultiMeshInstance3D.new()
 var bits=MultiMesh.new()
 bits.transform_format=MultiMesh.TRANSFORM_3D
 bits.use_colors=true
 bits.instance_count=84
 var piece=BoxMesh.new()
 piece.size=Vector3(.028,.061,.007)
 bits.mesh=piece
 var finish=StandardMaterial3D.new()
 finish.vertex_color_use_as_albedo=true
 finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _paper.material_override=finish
 _paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in bits.instance_count:bits.set_instance_color(i,Color(PAPER[i%PAPER.size()]))
 _paper.multimesh=bits
 _park.add_child(_paper)

func _flutter(t):
 if t>4.:
  _paper.queue_free()
  _paper=null
  return
 var bits=_paper.multimesh
 for i in bits.instance_count:
  var fall=t*(.76+.27*sin(i*73.))
  var x=1.76*sin(i*47.)+.13*sin(4.*t+i)
  var y=2.32+.88*cos(i*31.)-fall-.17*t*t
  var z=.18+.86*sin(i*12.)
  var spin=Vector3(6.*t+i,3.*t-i,5.*t+i*1.5)
  bits.set_instance_transform(i,Transform3D(Basis.from_euler(spin),Vector3(x,y,z)))
