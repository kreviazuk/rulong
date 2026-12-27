extends RefCounted

const Mold=preload("mold.gd")
const Cove=preload("cove.gd")
const Gear=preload("equipment.gd")
const Rider=preload("rider.gd")
var viewport:SubViewport
var camera:Camera3D
var root:Node3D
var sea:ShaderMaterial
var sky:Node3D
var rig:Node3D
var court:Node3D
var alex
var finn
var pieces=[]
var marks=[]
var arrow
var gates=[]
var gate_key=Vector3.ZERO
var canopy
var sail
var launch
var line
var landing
var ball
var shade=[]
var spray:MultiMesh
var gulls
var brush
var gear

func mount(g,game):
 release()
 viewport=SubViewport.new()
 viewport.name="Breakwater"
 viewport.own_world_3d=true
 viewport.handle_input_locally=false
 viewport.msaa_3d=Viewport.MSAA_DISABLED if game.quality==0 else Viewport.MSAA_2X
 g.add_child(viewport)
 root=Node3D.new()
 viewport.add_child(root)
 camera=Camera3D.new()
 root.add_child(camera)
 camera.current=true
 camera.near=.079
 camera.far=350.
 _daylight(game.quality)
 brush=Mold.new()
 gear=Gear.new()
 Cove.new().build(root,brush)
 _assemble()
 _sand()
 _spray()
 alex=Rider.new()
 alex.make(rig)
 finn=Rider.new()
 finn.make(court,true)

func _surface(parent,mesh,shader):
 var item=MeshInstance3D.new()
 item.mesh=mesh
 var mat=ShaderMaterial.new()
 mat.shader=shader
 item.material_override=mat
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(item)
 return item

func _daylight(quality):
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff6ef")
 env.ambient_light_energy=.61
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 var sun=DirectionalLight3D.new()
 sun.light_energy=.61
 sun.light_color=Color("fff3de")
 sun.rotation_degrees=Vector3(-51,-34,0)
 sun.shadow_enabled=quality>0
 sun.shadow_opacity=.48
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=28.
 sun.shadow_normal_bias=1.13
 root.add_child(sun)
 var dome=SphereMesh.new()
 dome.radius=285.
 dome.height=570.
 sky=_surface(root,dome,preload("res://assets/coast/bay33/watersports/art/sky.gdshader"))
 var mesh=PlaneMesh.new()
 mesh.size=Vector2(224,182)
 mesh.subdivide_width=[77,120,167][quality]
 mesh.subdivide_depth=[134,210,296][quality]
 var water=_surface(root,mesh,preload("res://assets/coast/bay33/watersports/art/sea.gdshader"))
 water.position.z=11.
 water.extra_cull_margin=2.
 sea=water.material_override
 gulls=preload("res://assets/coast/mesh/gulls.glb").instantiate()
 root.add_child(gulls)

func _assemble():
 rig=Node3D.new()
 root.add_child(rig)
 var b=brush
 for i in 2:
  gear.board(b,[Gear.RED,Gear.REEF][i])
  var board=b.finish(rig,"Board"+str(i))
  pieces.append(board)
  var pair=board.duplicate()
  root.add_child(pair)
  pair.position=Cove.BEACH+Vector3(-2.93-i*.79,1.346,1.64)
  pair.rotation=Vector3(1.39,.18,-.14+i*.21)
 gear.sail(b)
 sail=b.finish(pieces[1],"Mast")
 sail.position=Vector3(.033,.153,-.593)
 gear.jet(b)
 pieces.append(b.finish(rig,"Ski"))
 gear.para(b)
 canopy=b.finish(rig,"Canopy")
 canopy.position=Vector3(0,3.63,0)
 pieces.append(canopy)
 gear.towboat(b)
 launch=b.finish(root,"Towboat")
 b.rod(Vector3.DOWN*.5,Vector3.UP*.5,.027,Gear.RED)
 line=b.finish(root,"Tow",false)
 for i in 2:
  for s in [-1,1]:
   b.rod(Vector3(0,-.21,.0),Vector3(.31*s,.129,.0),.069,Gear.HONEY if i else Gear.LIME)
  var marker=b.finish(root,"Pointer"+str(i),false)
  if i:arrow=marker
  else:marks.append(marker)
 for s in [-1,1]:
  for i in 13:
   var at=Vector3(9.3*s,.13,-i*5.75)
   b.egg(at,Vector3(.159,.177,.159),Gear.RED if i%2 else Gear.CREAM)
 marks.append(b.finish(root,"SwimBoundary",false))

func _sand():
 court=Node3D.new()
 court.position=Cove.COURT
 court.rotation.y=-PI*.5
 root.add_child(court)
 var sphere=SphereMesh.new()
 sphere.radius=.18
 sphere.height=.36
 sphere.radial_segments=24
 sphere.rings=12
 ball=_surface(court,sphere,preload("res://assets/coast/bay33/watersports/art/ball.gdshader"))
 brush.hoop(Vector3.ZERO,.58,.036,Gear.RED,Gear.CREAM,false)
 brush.hoop(Vector3.ZERO,.26,.028,Gear.INK,"",false)
 landing=brush.finish(court,"Drop",false)
 for i in 3:
  var mesh=PlaneMesh.new()
  mesh.size=Vector2(1.38,1.) if i<2 else Vector2(.74,.62)
  shade.append(_surface(court,mesh,preload("res://assets/coast/bay33/watersports/art/contact.gdshader")))

func _spray():
 var node=MultiMeshInstance3D.new()
 spray=MultiMesh.new()
 spray.transform_format=MultiMesh.TRANSFORM_3D
 var drop=SphereMesh.new()
 drop.radius=1.
 drop.height=2.
 drop.radial_segments=6
 drop.rings=2
 var mist=StandardMaterial3D.new()
 mist.albedo_color=Color("cdfbff")
 mist.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 drop.material=mist
 spray.mesh=drop
 spray.instance_count=60
 spray.visible_instance_count=0
 node.multimesh=spray
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(node)

func _spritz(at,t,power,quality):
 var count=0
 if power>.03:
  for i in [12,38,60][quality]:
   var side=1. if i%2 else -1.
   var age=fposmod(i*.617+t*(1.62+.013*i),1.)
   var pos=at+Vector3(side*(.32+age*(1.+.42*sin(i*7.13))),.16+age*(1.-age)*(1.+sin(i*3.17)*.73)*power*2.,.25+age*(1.92+sin(i*.41)))
   var r=(.012+.062*age)*power
   spray.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(r,r*1.24,r)),pos))
   count+=1
 spray.visible_instance_count=count

func _course(r,t,active):
 var key=Vector3(r.sport,r.radius,r.gates.size())
 if active and key!=gate_key:
  gate_key=key
  for item in gates:item.free()
  gates.clear()
  if r.gates.size()>0:
   for hot in [false,true]:
    gear.gate(brush,r.radius,r.sport==3,hot)
    var mark=brush.finish(root,"Marker"+str(hot),false)
    mark.visible=false
    gates.append(mark)
   for q in r.gates:
    var pair=gates[0].duplicate()
    root.add_child(pair)
    gates.append(pair)
 for i in gates.size():
  var mark=gates[i]
  mark.visible=false
  if i<2 or not active or i-2<r.progress:continue
  mark.visible=true
  mark.mesh=gates[1 if i-2==r.progress else 0].mesh
  mark.position=r.gates[i-2]
  if r.sport!=3:mark.position.y=r.water_height(mark.position.x,mark.position.z)
 marks[1].visible=active and r.sport>0
 marks[0].visible=active and r.progress<r.gates.size()
 if marks[0].visible:
  marks[0].position=r.gates[r.progress]+Vector3.UP*((r.radius+.58 if r.sport==3 else 1.73)+sin(t*6.)*.154)
 arrow.visible=active and r.progress==r.gates.size()
 if arrow.visible:arrow.position=Vector3(0,.83+sin(4.*t)*.116,-76. if r.sport==0 else -70.)

func _volley(r):
 rig.transform=court.transform
 alex.play(r,false)
 finn.play(r,true)
 ball.position=r.ball
 ball.rotation=Vector3(r.time*5.,.83,r.time*2.)
 landing.visible=not r.serving
 landing.position=Vector3(r.landing.x,.068,r.landing.z)
 landing.rotation.y=r.time*1.6
 landing.scale=Vector3.ONE*(1.+.13*sin(r.time*7.))
 for i in 3:
  var p=[r.pos,r.rival,r.ball][i]
  shade[i].position=Vector3(p.x,.029+i*.002,p.z)
  shade[i].scale=Vector3.ONE*(1.+.14*p.y)

func _boat(r,t):
 var p=r.pos
 launch.position=Vector3(p.x*.52,0,maxf(-77.6,p.z-10.))
 launch.position.y=r.water_height(launch.position.x,launch.position.z)
 launch.rotation=Vector3(.04*sin(t*4.),-.09*r.lean,.04*sin(t*2.))
 var start=launch.transform*Vector3(0,1.16,1.41)
 var end=rig.transform*(canopy.position+Vector3(0,-2.91,-.68))
 var delta=end-start
 line.position=(start+end)*.5
 line.quaternion=Quaternion(Vector3.UP,delta.normalized())
 line.scale=Vector3(1,delta.length(),1)

func update(game,_dt):
 if not is_instance_valid(viewport):return
 var r=game.race
 var rental=game.phase=="rental"
 var water=not rental and r.sport<4
 var para=water and r.sport==3
 var t=game.elapsed if rental else r.time
 court.visible=not rental and r.sport==4
 for i in pieces.size():pieces[i].visible=water and r.sport==i
 line.visible=para
 launch.visible=para
 _course(r,t,water)
 if rental:
  rig.transform=Transform3D(Basis.IDENTITY,Cove.BEACH+Vector3(-.19,0,2.23))
  alex.wave(t)
 elif court.visible:_volley(r)
 else:
  rig.position=r.pos
  var slope=r.water_height(r.pos.x,r.pos.z+.55)-r.water_height(r.pos.x,r.pos.z-.55)
  rig.rotation=Vector3(0 if para else -.47*slope+minf(.088,r.speed*.012),-.31*r.lean,-.23*r.lean)
  alex.water(r)
  if para:_boat(r,t)
  if r.sport==1:sail.rotation=Vector3(.03*sin(t*3.),.74*r.trim+.47,-.13-.124*r.wind)
 var wake=launch.position if para else (r.pos if water else Vector3(0,0,189))
 var power=clampf(r.speed*(.11 if r.sport==2 else .213),0.,1.) if water else 0.
 sea.set_shader_parameter("crest_z",r.crest_z if water and r.sport==0 else 211.)
 sea.set_shader_parameter("seconds",t)
 sea.set_shader_parameter("keel",Vector4(wake.x,wake.z,power,0.))
 sea.set_shader_parameter("heading",Vector2(-r.lean*.43,1.).normalized())
 sea.set_shader_parameter("flyer",Vector3(r.pos.x,r.pos.z,1. if para else 0.))
 _spritz(wake,t,power,game.quality)
 gulls.position=Vector3(-18.+11.*sin(.14*t),10.,-68.+4.*cos(.22*t))
 _frame(game,t,rental)

func _frame(game,t,rental):
 var wide=game.view>0
 var p=rig.position
 var target
 var offset
 camera.fov=50.
 if rental:
  target=Cove.BEACH+Vector3(-1.76,1.36,1.08)
  offset=Vector3(3.2+.54*sin(t*.31),1.38,7.58)
  camera.fov=37.
 elif court.visible:
  target=court.transform*Vector3(game.race.pos.x*.13,1.13,.64)
  offset=court.basis*(Vector3(0,11.45,16.9) if wide else Vector3(.1,9.27,15.))
 elif game.race.sport==3:
  target=p+Vector3(0,1.,-2.)
  offset=Vector3(3.4,4.3,15.3) if wide else Vector3(2.36,2.9,12.72)
 elif game.race.sport==1:
  target=p+Vector3(0,1.29,-1.55)
  offset=Vector3(2.32,3.95,8.31) if wide else Vector3(1.04,2.73,6.68)
 else:
  target=p+Vector3(0,.89,-1.42)
  offset=Vector3(1.65,3.74,7.88) if wide else Vector3(.56,2.16,5.85)
 if not rental:
  var right=Vector3.UP.cross(offset).normalized()
  offset=offset.rotated(right,-game.orbit.y).rotated(Vector3.UP,game.orbit.x)
 camera.position=target+offset
 camera.look_at(target)
 sky.position=camera.position

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 root=null
 camera=null
 brush=null
 gear=null
 sea=null
 spray=null
 alex=null
 finn=null
 marks.clear()
 pieces.clear()
 gates.clear()
 shade.clear()
 gate_key=Vector3.ZERO
