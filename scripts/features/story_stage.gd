extends RefCounted
# A small stage shared by all story pages. Only this viewport sees its lights,
# actors and scenery. The town keeps its camera, residents and clock.
const SIGN_Y=[3.467,2.779,3.379,3.515,3.426,3.086,3.254,3.329,3.726,3.972,3.218,3.337,3.376,3.486,3.234]
const GLINT=["ffe787","fff4c0","ffbd42","ff8253","76e4c2"]
const HEIGHT=560
const WIDTH=582
const ACTION_SHADER="""
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 turn=vec3(0.0);
uniform float blink=0.0;
uniform float voice=0.0;
uniform float haze=0.0;
uniform float smile=0.0;
mat2 spin(float a){
 float s=sin(a);
 float c=cos(a);
 return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
 // The face, hair and shirt are one mesh. Blend rotation over the collar,
 // preserving the jaw and hair mass as a rigid head.
 if (VERTEX.y>1.012 && haze==0.0){
  vec3 v=VERTEX;
  vec3 n=NORMAL;
  if(v.z>.202 && abs(abs(v.x)-.116)<.059 && abs(v.y-1.294)<.055){
   v.y=mix(v.y,1.292,blink*.91);
   v.z+=.011*blink;
  }
  if(v.z>.209 && abs(v.x)<.051 && v.y>1.155 && v.y<1.199){
   v.y+=(v.y-1.18)*voice*.36+abs(v.x)*smile*.11;
   v.z+=voice*.009;
  }
  float amount=smoothstep(1.012,1.108,v.y);
  v.y-=1.092;
  mat2 pitch=spin(turn.x*amount);
  mat2 yaw=spin(-turn.y*amount);
  mat2 tilt=spin(turn.z*amount);
  v.yz=pitch*v.yz;
  v.xz=yaw*v.xz;
  v.xy=tilt*v.xy;
  n.yz=pitch*n.yz;
  n.xz=yaw*n.xz;
  n.xy=tilt*n.xy;
  v.y+=1.092;
  VERTEX=v;
  NORMAL=n;
 }
}
void fragment(){
 vec3 c=clamp(COLOR.rgb,vec3(0.0),vec3(1.0));
 vec3 adjusted=mix(c,sqrt(c),.533);
 ALBEDO=mix(adjusted,vec3(.73,.80,.79),haze);
 ROUGHNESS=.93;
}
"""
var viewport
var scene
var camera
var building
var alex
var guest
var gift
var table
var particles=[]
var shade
var fog
var normal
var palette={}
var pieces={}
var moment=0.
var accumulator=0.
var stage_place=""
var voice_turn=""
var resident=0
var item_id=""
var props={}
var happy=false
var glints=[]
var lamp

func release():
 voice_turn=""
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 scene=null
 building=null
 camera=null
 alex=null
 guest=null
 gift=null
 table=null
 lamp=null
 stage_place=""
 item_id=""
 resident=0
 particles.clear()
 glints.clear()
 palette.clear()
 pieces.clear()
 shade=null
 fog=null
 normal=null

func _shader_material(haze=0.):
 var m=ShaderMaterial.new()
 m.shader=shade
 m.set_shader_parameter("haze",haze)
 return m

func _tint(node,m):
 for bit in node.find_children("*","MeshInstance3D",true,false):bit.material_override=m

func _mat(hex,glow=false):
 var key=hex+("+" if glow else "")
 if key not in palette:
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(hex)
  m.roughness=.92
  if glow:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  palette[key]=m
 return palette[key]

func _shape(parent,kind,pos,dims,color,glow=false):
 var n=MeshInstance3D.new()
 if kind not in pieces:
  var mesh
  if kind==0:
   mesh=BoxMesh.new()
   mesh.size=Vector3.ONE
  elif kind==1:
   mesh=CylinderMesh.new()
   mesh.top_radius=1
   mesh.bottom_radius=1
   mesh.height=1
   mesh.radial_segments=16
   mesh.rings=0
  else:
   mesh=SphereMesh.new()
   mesh.radius=1.
   mesh.height=2.
   mesh.radial_segments=8
   mesh.rings=4
  pieces[kind]=mesh
 n.mesh=pieces[kind]
 n.material_override=_mat(color,glow)
 if glow:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(n)
 n.position=pos
 n.scale=dims
 return n

func _box(parent,x,y,z,w,h,d,c):
 return _shape(parent,0,Vector3(x,y,z),Vector3(w,h,d),c)

func _build(g):
 viewport=SubViewport.new()
 viewport.size=Vector2i(WIDTH,HEIGHT)
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 shade=Shader.new()
 shade.code=ACTION_SHADER
 fog=_shader_material(.19)
 normal=_shader_material()
 var sky=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("a2e1ee")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff6f3")
 env.ambient_light_energy=.49
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 sky.environment=env
 viewport.add_child(sky)
 lamp=DirectionalLight3D.new()
 lamp.rotation_degrees=Vector3(-43,-36,0)
 lamp.light_color=Color("fff0d5")
 lamp.light_energy=.414
 lamp.shadow_enabled=true
 lamp.shadow_opacity=.46
 lamp.shadow_bias=.042
 lamp.shadow_normal_bias=1.16
 lamp.directional_shadow_max_distance=14
 lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 viewport.add_child(lamp)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-23,144,0)
 rim.light_color=Color("ffda92")
 rim.light_energy=.27
 viewport.add_child(rim)
 camera=Camera3D.new()
 camera.near=.05
 camera.far=28
 camera.fov=31.8
 viewport.add_child(camera)
 camera.current=true
 scene=Node3D.new()
 viewport.add_child(scene)
 _box(scene,0,-.084,-2,16,.162,13,"edbb7c")
 for j in range(8):
  for i in range(5):
   _box(scene,(i-2)*.98+.49*(j%2),-.012,1.25-j*.465,.968,.028,.456,
    ["daa663","d49b54","edbd76","dcab6e","f1c688"][(i+3*j)%5])
 for side in [-1,1]:
  # A low wall and overhanging leaves frame the speaking pair.
  var x=side*1.662
  _box(scene,x,.263,-2.51,1.521,.513,.34,"b3603f")
  _box(scene,x,.548,-2.51,1.621,.084,.438,"f8c277")
  var hedge=g.model("hedge",scene,Vector3(x,.59,-2.51),.65)
  _tint(hedge,fog)
  _garden(side)
 _counter()
 _make_sparks()
 alex=_person(g,0)

func _garden(side):
 var pot=Node3D.new()
 scene.add_child(pot)
 pot.position=Vector3(side*.964,0,.557)
 for row in [[.164,.221,.328,"166960"],[.308,.243,.054,"258574"],[.272,.224,.016,"f4b267"],[.336,.204,.007,"763a26"]]:
  _shape(pot,1,Vector3(0,row[0],0),Vector3(row[1],row[2],row[1]),row[3])
 for i in 6:
  var x=side*(.76+.058*i)
  var z=.74-.09*i
  var y=.472+.08*(i%3)
  _shape(scene,1,Vector3(x,(y+.38)*.5,z),Vector3(.012,y-.28,.012),"457735")
  var leaf=_shape(scene,2,Vector3(x,y,z),Vector3(.055,.17,.046),"65984a" if i%2 else "9fcb53")
  leaf.rotation.z=side*(.29 if i%2 else -.53)
  if i%2==0:
   for k in 5:
    var a=k*TAU/5
    _shape(scene,2,Vector3(x+.042*cos(a),y+.121+.042*sin(a),z+.05),Vector3(.039,.038,.027),"fff3cb" if i%4 else "fa7250")
   _shape(scene,2,Vector3(x,y+.121,z+.08),Vector3(.027,.027,.025),"f3a326")

func _counter():
 table=Node3D.new()
 scene.add_child(table)
 table.position=Vector3(0,0,.54)
 for row in [[.302,.068,.534,"9b5434"],[.546,.289,.073,"a75b39"],[.597,.308,.056,"fcc675"],[.633,.243,.017,"197a73"],[.644,.221,.006,"ffefd3"],[.647,.143,.003,"e2b485"]]:
  _shape(table,1,Vector3(0,row[0],0),Vector3(row[1],row[2],row[1]),row[3])

func _person(g,id):
 var actor=g.person(id,scene)
 var side=-1 if id==0 else 1
 actor.base=Vector3(side*.548,.007,.11 if id==16 else 0.)
 actor.node.position=actor.base
 if id==16:g.style_ruby(actor,.87)
 else:actor.node.scale=Vector3.ONE
 actor.skin=_shader_material()
 _tint(actor.parts[0],actor.skin)
 for i in range(1,5):_tint(actor.parts[i],normal)
 return actor

func _place(g,place):
 if is_instance_valid(building):
  building.visible=false
  building.queue_free()
 building=Node3D.new()
 scene.add_child(building)
 var i=g.Life.KEY.find(place)
 var size_factor=clampf(.846*3.41/SIGN_Y[i],.77,.965)
 var facade=g.model(place,building,Vector3(0,0,-8.17),size_factor,-.015)
 _tint(facade,fog)
 for s in [-1,1]:
  var tree=g.model("tree"+str(posmod(i+2*s,5)),building,Vector3(s*2.879,0,-5.16),.91+.056*posmod(i+s,3))
  _tint(tree,fog)
  var shrub=g.model("hedge",building,Vector3(s*2.12,0,-4.1),.74)
  _tint(shrub,fog)
 var lantern=g.model("lamp",building,Vector3(1.955,0,-3.507),.756)
 _tint(lantern,fog)
 var bench=g.model("bench",building,Vector3(-1.03,0,-3.792),.63,PI)
 _tint(bench,fog)
 stage_place=place

func _make_sparks():
 for j in 24:
  var bit=_shape(scene,0,Vector3.ZERO,Vector3(.027,.059,.011),GLINT[j%GLINT.size()],true)
  particles.append(bit)
 for j in 5:
  var star=Node3D.new()
  scene.add_child(star)
  for i in 2:
   var ray=_shape(star,2,Vector3.ZERO,Vector3(.010,.062,.011),"fff4a2",true)
   ray.rotation.z=i*PI*.5
  glints.append(star)

func compose(g,place:String,person_id:int,item:String="",celebrate:bool=false):
 if place not in g.Life.KEY:place="cafe"
 if person_id<1 or person_id>=g.Life.PEOPLE.size():person_id=1
 if not props.has(item):
  if not (item.begins_with("food_") or item.begins_with("prop_")) or not item.is_valid_identifier() or not ResourceLoader.exists("res://assets/models/"+item+".glb"):item=""
 if not is_instance_valid(viewport):_build(g)
 if stage_place!=place:_place(g,place)
 if resident!=person_id:
  if guest!=null:
   guest.node.visible=false
   guest.node.queue_free()
  guest=_person(g,person_id)
  resident=person_id
 if item_id!=item:
  if is_instance_valid(gift):
   gift.visible=false
   gift.queue_free()
  gift=null
  item_id=item
  if props.has(item):
   gift=MeshInstance3D.new()
   gift.mesh=props[item]
   gift.position=Vector3(0,.648,.54)
   scene.add_child(gift)
  elif item!="":
   gift=g.model(item,scene,Vector3(0,.648,.54),.78)
   _tint(gift,normal)
 table.visible=is_instance_valid(gift)
 happy=celebrate
 moment=0.
 accumulator=0.
 _pose()

func _actor(a,side,speaking):
 var t=moment
 var child=a.id==16
 var rhythm=t*4.25+side*.84
 var rise=sin(rhythm)
 var talk=speaking*(.56+.44*sin(t*16+side))
 var wave=0.
 if happy:
  wave=.86+.137*sin(t*7+side)
 elif side==1:
  wave=1.-smoothstep(.35,1.18,t)
 else:
  wave=smoothstep(1.96,2.29,t)*(1.-smoothstep(2.8,3.5,t))
 var hop=0.
 if happy:hop=.148*pow(maxf(0.,sin(t*5.52+side*.54)),1.35)*exp(-t*.52)
 a.node.position=a.base+Vector3(0,hop,0)
 a.node.rotation.y=-side*(.364+.047*sin(t*2.13+side))
 a.rig.position.y=.006*rise
 a.rig.rotation.z=.015*sin(rhythm*.68)
 var glance=.107*sin(t*1.37+side)+(.045 if happy else -.138)
 var bow=.044*speaking*sin(t*5.4)+.018*rise+(.076 if table.visible and not child else .0)
 a.skin.set_shader_parameter("turn",Vector3(bow,side*glance,side*(.031+rise*.024)))
 var blink=clampf(1.-abs(fposmod(t+side*.813,3.24)-2.002)/.094,0.,1.)
 a.skin.set_shader_parameter("blink",blink if a.id not in [2,5,6,10,14,17] else 0.)
 a.skin.set_shader_parameter("voice",talk)
 a.skin.set_shader_parameter("smile",.98 if happy else .43*speaking)
 var outside=a.parts[1 if side<0 else 2]
 var inside=a.parts[2 if side<0 else 1]
 outside.rotation.z=side*(.105+wave*(2.1+.247*sin(10.25*t+side)))
 outside.rotation.x=-.086-wave*.25
 inside.rotation.x=-.21-speaking*(.706+.183*rise)
 inside.rotation.z=-side*(.19+.29*speaking)
 if happy and not table.visible:inside.rotation.z=-side*(1.25+.344*rise)

func _pose():
 var a=.5+.5*sin(moment*1.94-1.411)
 if voice_turn=="":
  _actor(alex,-1,a)
  _actor(guest,1,1.-a)
 else:
  _actor(alex,-1,.84 if voice_turn=="alex" else 0.)
  _actor(guest,1,.91 if voice_turn=="mia" else 0.)
 if is_instance_valid(gift):
  gift.rotation.y=.18*sin(1.85*moment)
  gift.scale=Vector3.ONE*.78*(1.+.093*exp(-3*moment)*sin(9*moment))
 for i in particles.size():
  var p=particles[i]
  p.visible=happy
  if happy:
   var phase=fposmod(moment*(.31+.022*(i%5))+.381966*i,1.)
   p.position=Vector3(sin(i*12.451)*1.12+.177*sin(phase*8+i),2.79-2.57*phase,-.406-.439*(i%4))
   p.rotation=Vector3(phase*9+i,phase*13+i,phase*18+i)
 for i in glints.size():
  var star=glints[i]
  star.visible=happy
  if happy:
   var factor=.24+.856*pow(.5+.5*sin(moment*4.65+i*2.79),2)
   star.scale=Vector3.ONE*factor
   star.rotation.z=.24*sin(moment*2.91+i)
   star.position=Vector3([-.836,-.244,.263,.904,.069][i],[1.911,1.758,1.884,1.714,1.372][i],.133)
 var turn=.058*sin(moment*.64)
 camera.position=Vector3(turn,1.537+.019*cos(moment*.82),4.295+.033*cos(moment*.654))
 camera.look_at(Vector3(.008*sin(moment*.64),1.133 if resident!=16 else 1.115,0))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(_g,dt):
 if not is_instance_valid(viewport):return
 # Keep the main touch/UI loop at full speed on phones.
 moment+=dt
 accumulator+=dt
 if accumulator>=1./30.:
  accumulator=fmod(accumulator,1./30.)
  _pose()

func draw(g,x,y,w,h):
 if is_instance_valid(viewport):g.ui.draw_texture_rect(viewport.get_texture(),g.rect(x,y,w,h),false)
