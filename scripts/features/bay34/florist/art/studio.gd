extends RefCounted

const Counter=preload("res://scripts/features/bay34/florist/art/shears.gd")
const Wrapping=preload("res://scripts/features/bay34/florist/art/wrapping.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const HEIGHT=.17
const SIZE=4.48
var viewport:SubViewport
var room
var camera
var stand
var wheel
var vases=[]
var pieces=[]
var stock=[]
var actor
var model=""
var motion=Motion.new()
var quality=1
var phase=""
var clock=0.
var elapsed=0.
var stopped=false
var loose_piece={}
var selected=-1
var time_to_seat=0.
var ratio=2.
var work
var wrapper
var specimen
var trim_key=[]
var shears
var halo
var cutting=0.
var last_cm=0.
var moving=0.

func start(g,level:int):
 clear()
 quality=clampi(level,0,2)
 viewport=SubViewport.new()
 viewport.name="FloristView"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 if quality>=1:viewport.msaa_3d=Viewport.MSAA_2X
 g.add_child(viewport)
 room=Counter.new()
 viewport.add_child(room)
 room.init(quality)
 camera=room.camera
 camera.current=true
 resize(Vector2(1000,500))
 _light()
 room.shop()
 room.counter()
 wheel=room.group(room,"Wheel")
 room.wheel(wheel)
 stand=room.group(wheel,"Arrangement")
 stand.position.y=HEIGHT
 for i in 2:vases.append(room.vessel(stand,i))
 halo=room.halo(room)
 halo.hide()
 work=room.group(room,"CuttingStation")
 room.cutting_mat(work)
 shears=room.cutter(work)
 work.hide()
 wrapper=Wrapping.new()
 wrapper.setup(room,stand)
 _view()

func _light():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("ffefc9")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff4ed")
 env.ambient_light_energy=.49
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-46,-41,0)
 sun.light_color=Color("fff1d8")
 sun.light_energy=.62
 sun.shadow_enabled=quality>0
 sun.shadow_opacity=.54
 sun.shadow_bias=.026
 sun.shadow_normal_bias=1.16
 sun.directional_shadow_max_distance=12.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 room.add_child(sun)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-32,142,0)
 rim.light_color=Color("ffdac1")
 rim.light_energy=.38
 room.add_child(rim)
 if quality==0:return
 var sheet=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(2,2)
 sheet.mesh=quad
 sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sheet.extra_cull_margin=24.
 var lens=ShaderMaterial.new()
 lens.shader=preload("res://assets/coast/terrace_lens.gdshader")
 lens.render_priority=126
 lens.set_shader_parameter("clip_m",Vector2(.1,24.))
 lens.set_shader_parameter("focus_m",8.)
 lens.set_shader_parameter("high",quality==2)
 lens.set_shader_parameter("handheld",OS.has_feature("mobile"))
 lens.set_shader_parameter("portrait",1.)
 sheet.material_override=lens
 camera.add_child(sheet)
 sheet.position.z=-.3

func resize(size:Vector2):
 if not is_instance_valid(viewport) or size.x<=0. or size.y<=0.:return
 ratio=size.x/size.y
 var factor=sqrt([484000.,1100000.,1740000.][quality]/(size.x*size.y))
 viewport.size=Vector2i((size*factor).round())

func _view():
 work.visible=phase=="trim" or cutting>0.
 wheel.visible=not work.visible
 if work.visible:
  camera.position=Vector3(0,8.28,0)
  camera.look_at(Vector3.UP*.28,Vector3.FORWARD)
  return
 var target=Vector3.UP*1.73
 camera.set_perspective(rad_to_deg(2.*atan(SIZE/16.)),.1,24.)
 camera.position=target+Vector3.BACK.rotated(Vector3.LEFT,.291)*8.
 camera.look_at(target)

func _customer(order):
 if order<0 or phase not in ["brief","done"]:
  if actor:actor.body.hide()
  return
 var face=["mia","neighbor_2","neighbor_5","neighbor_7","neighbor_11","neighbor_17"][maxi(0,order)%6]
 if model!=face:
  model=face
  if actor:actor.body.free()
  var skin=ShaderMaterial.new()
  skin.shader=preload("res://assets/coast/actors.gdshader")
  skin.set_shader_parameter("role",7)
  skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
  actor=motion._spawn(room,load(Motion.ACTORS+"mini_"+face+".glb"),face,skin)
 actor.body.visible=true

func _gesture():
 if not actor or not actor.body.visible:return
 var t=clock
 var talk=phase=="brief"
 var thanks=phase=="done"
 var scale_value=clampf(ratio*1.43,1.82,2.78)
 var pulse=sin(t*2.1)
 var nod=.18*sin(elapsed*8.)*(1.-smoothstep(.0,1.,elapsed)) if thanks else 0.
 actor.body.scale=Vector3.ONE*scale_value
 var narrow=1.-smoothstep(1.33,1.96,ratio)
 var offset=clampf(ratio*1.27,1.71,2.38)
 if talk:offset-=.27*narrow
 else:offset+=.29*narrow
 var height=1.35-scale_value*1.24+.018*pulse
 if thanks:height-=.26*narrow
 actor.body.position=Vector3(-offset,height,-3.18)
 actor.body.rotation.y=PI+.56
 var rig=actor.rig
 rig.set_bone_pose_rotation(actor.bone[Motion.HEAD],Quaternion(Vector3.UP,-.2+.04*pulse)*
  Quaternion(Vector3.RIGHT,.066-nod)*Quaternion(Vector3.FORWARD,.046*sin(t*1.75)))
 var greet=(1.-smoothstep(.4,1.6,elapsed)) if talk or thanks else 0.
 var arm=actor.bone[Motion.L_ARM]
 rig.set_bone_pose_rotation(arm,Quaternion(Vector3.FORWARD,.11+.92*greet)*Quaternion(Vector3.RIGHT,.43))
 rig.set_bone_pose_rotation(actor.bone[Motion.L_ARM+1],
  Quaternion(Vector3.FORWARD,(1.49+.33*sin(t*11.))*greet)*Quaternion(Vector3.RIGHT,.66))
 rig.set_bone_pose_rotation(actor.bone[Motion.R_ARM],Quaternion(Vector3.RIGHT,.58+.048*pulse))
 rig.set_bone_pose_rotation(actor.bone[Motion.R_ARM+1],Quaternion(Vector3.RIGHT,1.03))

func sync(w:Dictionary,angle:float,picked:int,loose:Dictionary,next:String):
 if not is_instance_valid(viewport):return
 var previous=phase
 if phase!=next:elapsed=0.
 phase=next
 selected=picked
 wheel.rotation.y=deg_to_rad(angle)
 for i in 2:vases[i].visible=i==int(w.vase)
 _customer(int(w.order))
 if stock!=w.stems:
  # Reuse all unchanged branches, including those before a removed one.
  var old=pieces.duplicate()
  pieces.clear()
  for stem in w.stems:
   var index=stock.find(stem)
   if index>=0 and old[index]:
    pieces.append(old[index])
    old[index]=null
   else:pieces.append(room.branch(stand,stem))
  for piece in old:
   if piece:piece.root.free()
  stock=w.stems.duplicate(true)
  time_to_seat=.24 if previous=="place" and not pieces.is_empty() else 0.
 if phase=="place" and not loose.is_empty():
  if loose_piece.is_empty():loose_piece=room.branch(stand,loose)
  room.position_branch(loose_piece,loose)
  loose_piece.root.position.y=.21
 elif not loose_piece.is_empty():
  loose_piece.root.free()
  loose_piece={}
 wrapper.sync(w,phase)
 if phase=="trim" and not loose.is_empty():
  var key=[int(loose.id),float(loose.get("max_length",100))]
  if trim_key!=key:
   if is_instance_valid(specimen):specimen.free()
   specimen=room.specimen(work,loose)
   trim_key=key
  if last_cm!=loose.length:moving=.17
  last_cm=loose.length
  shears.position=Vector3(.3,room.PIVOT,room.blade_at(last_cm))
 cutting=.17 if previous=="trim" and phase=="place" else 0.
 _view()
 tick(0.)

func tick(dt):
 if stopped or not is_instance_valid(viewport):return
 clock+=dt
 elapsed+=dt
 _gesture()
 if not pieces.is_empty():
  time_to_seat=maxf(0.,time_to_seat-dt)
  pieces.back().root.position.y=.21*pow(time_to_seat/.24,2.)
 if work.visible:
  moving=maxf(0.,moving-dt)
  var opening=.283-.128*smoothstep(0.,.17,moving)
  if cutting>0.:
   cutting=maxf(0.,cutting-dt)
   opening=-.129+.411*smoothstep(.03,.17,cutting)
   if cutting<=0.:_view()
  shears.get_node("TopBlade").rotation.y=-opening
  shears.get_node("BottomBlade").rotation.y=opening
 var focus=loose_piece if phase=="place" else (pieces[selected] if selected>=0 and selected<pieces.size() and phase=="bench" else {})
 halo.visible=not work.visible and not focus.is_empty()
 if halo.visible:
  halo.position=focus.top.global_position+focus.top.global_basis.y*.092
  halo.basis=camera.basis
  halo.scale=Vector3.ONE*(room.SIZES[focus.id]+.077+.018*sin(clock*4.))
  halo.rotate_object_local(Vector3.BACK,clock*.42)
 wrapper.tick(dt)

func _flower(index):
 if index==-1:return loose_piece.get("top")
 if index>=0 and index<pieces.size():return pieces[index].top
 return null

func bloom(index:int)->Vector2:
 var node=_flower(index)
 if not node:return Vector2.INF
 return camera.unproject_position(node.global_position+node.global_basis.y*.09)

func depth(index:int)->float:
 var node=_flower(index)
 if not node:return INF
 return camera.global_position.distance_to(node.global_position)

func mouth()->Vector2:
 if not is_instance_valid(camera):return Vector2.INF
 return camera.unproject_position(Vector3.UP*(HEIGHT+Counter.LIP))

func pause(value:bool):
 stopped=value
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if value else SubViewport.UPDATE_ALWAYS

func clear():
 if is_instance_valid(viewport):
  pause(true)
  viewport.queue_free()
 wrapper=null
 halo=null
 shears=null
 specimen=null
 work=null
 trim_key=[]
 cutting=0.
 moving=0.
 viewport=null
 room=null
 camera=null
 wheel=null
 stand=null
 pieces.clear()
 stock.clear()
 loose_piece={}
 vases.clear()
 actor=null
 model=""
 phase=""
 clock=0.
 elapsed=0.
 time_to_seat=0.
 stopped=false
