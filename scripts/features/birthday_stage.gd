extends RefCounted

# A little harbour terrace and a fixed-camera portrait corner. Each group of
# static props shares one vertex-colour mesh, including the whole cake.
const Builder=preload("res://scripts/features/decor_room.gd")
const Actors=preload("res://scripts/features/story_stage.gd")
const Look=preload("res://scripts/features/ruby_look.gd")
const IVORY="fff4d9"
const CREAM="ffdfa1"
const GOLD="ffb024"
const PINK="fe7385"
const RED="e6334c"
const JADE="199b98"
const INK="67304a"
const WOOD="b56546"
const PAPER=[GOLD,"ff4d6b","41d8bf","fff19a","a67eef","6ccaff"]
var viewport:SubViewport
var b
var ruby
var flames=0
# Order is deterministic so a saved step always restores the same flames.
const ORDERS=[[0,1,2],[2,0,1],[1,2,0],[0,2,1],[2,1,0],[1,0,2],[2,0,1],[0,2,1],[1,2,0]]
var order=[0,1,2]
var blown=false
var _portrait=false
var _marine=false
var _actors=[]
var _fire=[]
var _touch=[]
var _lit_at=[]
var _balloons=[]
var _light
var _confetti
var _shader
var _time=0.
var _since=0.
var _delay=0.

func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport=null
 b=null
 ruby=null
 _actors.clear()
 _fire.clear()
 _touch.clear()
 _lit_at.clear()
 _balloons.clear()
 _light=null
 _confetti=null
 _shader=null

func compose(g,age:int,wish:int,candles:int,portrait:bool=false):
 release()
 _time=0.
 _since=0.
 _delay=0.
 _portrait=portrait
 _marine=wish==1
 order=ORDERS[age-4]
 flames=clampi(candles,0,3)
 blown=false
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(498,600) if portrait else Vector2i(1116,540)
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 b=Builder.new()
 viewport.add_child(b)
 b._primitives()
 b.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _lighting()
 _shader=Shader.new()
 _shader.code=Actors.ACTION_SHADER
 if portrait:
  _actor(g,16,age,Vector3(.024,.033,0))
  _corner(age)
 else:
  _terrace()
  _cake()
  _actor(g,0,age,Vector3(-1.225,.014,-.045))
  _actor(g,16,age,Vector3(1.19,.014,0))
 _animate()

func _actor(g,id,age,pos):
 var person=g.person(id,b)
 if id==16:
  ruby=person
  Look.dress(g,person,age)
  if not _portrait:person.node.scale*=Look.in_town(age)
 person.home=pos
 person.node.position=pos
 person.skin=ShaderMaterial.new()
 person.skin.shader=_shader
 for part in person.parts[0].find_children("*","MeshInstance3D",true,false):
  part.material_override=person.skin
 _actors.append(person)

func _lighting():
 var camera=b.camera
 b.add_child(camera)
 var pitch=.072 if _portrait else .18
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.45 if _portrait else 3.45
 camera.near=.05
 camera.far=24.
 camera.position=Vector3(0,.979+11.*sin(pitch),11.*cos(pitch))
 camera.rotation.x=-pitch
 camera.current=true
 var sky=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f7edff")
 env.ambient_light_energy=.518
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("ffe8b4")
 sky.environment=env
 b.add_child(sky)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-44,-29,0)
 key.light_color=Color("ffefdb")
 key.light_energy=.34
 key.shadow_enabled=true
 key.shadow_opacity=.54
 key.shadow_bias=.052
 key.shadow_normal_bias=.94
 key.directional_shadow_max_distance=21.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 b.add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-31,138,0)
 rim.light_color=Color("ffdb87")
 rim.light_energy=.186
 b.add_child(rim)

func _bake(shadow=true,flat=false):
 var obj=MeshInstance3D.new()
 obj.mesh=b._mesh()
 if not shadow:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if flat:
  var mat=b.mat.duplicate()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  obj.material_override=mat
 b.add_child(obj)
 return obj

func _triangle(a,c,d,color):
 var n=b.vertices.size()
 for p in [a,c,d]:
  b.vertices.append(p)
  b.normals.append(Vector3.BACK)
  b.colors.append(Color(color))
 b.indices.append_array(PackedInt32Array([n,n+1,n+2]))

# Paint the sky and the bay in one continuous plane behind the set.
func _band(lo,hi,bottom,top):
 var n=b.vertices.size()
 b.b(0,(lo+hi)*.5,-7.4,9.,hi-lo+.004,.02,bottom)
 for i in range(n,b.vertices.size()):
  b.colors[i]=Color(top if b.vertices[i].y>lo else bottom)

func _terrace():
 var sun=Vector2(1.96,1.35)
 var mid="6dc1ec" if _marine else "f98885"
 _band(-2.,-.34,"27589c" if _marine else "403963","63b8cb" if _marine else "fe9d7b")
 _band(-.34,.31,"ffdb9d",mid)
 _band(.31,1.42,mid,"315eac" if _marine else "804477")
 b.oval(sun.x,sun.y-1.235,-6.8,.28,.28,.05,"ffffd9")
 for i in range(4):
  var x=[-2.08,-.73,.94,2.78][i]
  var y=[1.46,1.72,1.61,1.30][i]-1.145
  b.oval(x,y,-6.3,.47,.04,.04,"fff3cd")
  b.oval(x-.06,y+.033,-6.3,.24,.066,.055,"fff3cd")
  b.oval(x+.025,y+.06,-6.3,.119,.089,.06,"fff3cd")
 for side in [-1,1]:
  for i in range(4):
   b.oval(side*(3.34-.75*i),-.09,-5.80,.89,[.53,.30,.20,.104][i],.097,"a9d0cd" if _marine else "d88492")
  for i in range(3):
   b.oval(side*(3.74-.78*i),.02,-5.02,1.07,[.46,.35,.162][i],.12,"669ca6" if _marine else "a46a89")
 for i in range(15):
  var y=.15-i*.048
  var x=sin(i*7.56)*2.85
  b.oval(x,y,-4.43,.14+.13*cos(i*1.3),.011,.03,"ffe5ce")
  if i%2==1:b.oval(sun.x+.072*cos(i*2.7),y,-4.4,.235-.01*i,.021,.04,"ffec97")
 for boat in [-1.84,1.786]:
  b.tube(boat,.293,-3.92,.009,.36,"824862")
  b.oval(boat,.11,-3.92,.19,.042,.046,"73465a")
  _triangle(Vector3(boat-.16,.17,-3.92),Vector3(boat-.02,.17,-3.92),Vector3(boat-.02,.48,-3.92),IVORY)
  _triangle(Vector3(boat+.02,.38,-3.92),Vector3(boat+.02,.17,-3.92),Vector3(boat+.116,.17,-3.92),GOLD)
 _bake(false,true)
 _glow(b,[Vector3(sun.x,sun.y-1.235,-6.6)],1.58)
 # Floorboards, low railing and canopy posts.
 for i in range(14):b.b(0,-.075,-1.30+i*.35,8,.15,.345,"df9258" if i%2 else "da8654")
 for i in range(-5,6):
  b.b(i*.69,.258,-1.31,.106,.52,.106,"b05a44")
  b.b(i*.69,.485,-1.31,.15,.07,.15,"8e4548")
 b.b(0,.547,-1.31,8,.09,.192,WOOD)
 b.b(0,.608,-1.31,8,.05,.21,"f9b272")
 for side in [-1,1]:
  b.b(side*3.15,1.57,-1.21,.21,3.15,.21,"a7514e")
  for y in [.76,1.98,2.24]:
   b.b(side*3.15,y,-1.21,.25,.087,.25,GOLD)
  _gift(side*2.71,.004,-.18,.59,JADE if side>0 else PINK,IVORY)
  _gift(side*2.16,.004,.05,.41,"f9a530",RED)
  _gift(side*3.24,.004,.34,.49,"854795",GOLD)
 b.tube(0,.008,.875,1.02,.01,"985137")
 _bake()
 _bunting()
 for side in [-1,1]:
  _cluster(side)

func _bunting():
 var colors=["438cd1",JADE,IVORY,GOLD] if _marine else [RED,GOLD,JADE,PINK]
 var lights=[]
 var count=16
 for i in range(count):
  var x=(i-7.5)*.456
  var y=1.977+.059*x*x
  var angle=atan(.118*x)
  var a=Vector3(x-.16,y-.16*tan(angle),-1.18)
  var c=Vector3(x+.16,y+.16*tan(angle),-1.18)
  var tip=Vector3(x+.279*sin(angle),y-.283*cos(angle),-1.18)
  b.b(x,y,-1.18,.46/cos(angle),.021,.022,INK,rad_to_deg(angle))
  _triangle(a,c,tip,colors[i%4])
  b.b(a.x-.068,a.y-.079,-1.18,.012,.14,.012,INK)
  b.oval(a.x-.068,a.y-.146,-1.18,.046,.054,.046,"fff8a4")
  lights.append(Vector3(a.x-.068,a.y-.146,-1.122))
 _bake(false,true)
 _glow(b,lights,.33)

# The mobile compatibility renderer does not need a full-screen glow pass.
func _glow(parent,points,size):
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 var radial=GradientTexture2D.new()
 radial.gradient=Gradient.new()
 radial.gradient.offsets=PackedFloat32Array([0.,.36,1.])
 radial.gradient.colors=PackedColorArray([Color(1.,.84,.42,.55),Color(1.,.48,.19,.27),Color(1.,.36,.08,0)])
 radial.fill=GradientTexture2D.FILL_RADIAL
 radial.fill_from=Vector2(.5,.5)
 radial.fill_to=Vector2(1.,.5)
 mat.albedo_texture=radial
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=QuadMesh.new()
 batch.mesh.size=Vector2(size,size)
 batch.mesh.material=mat
 batch.instance_count=points.size()
 for i in range(points.size()):
  batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
 var obj=MultiMeshInstance3D.new()
 obj.multimesh=batch
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)

func _gift(x,y,z,r,color,ribbon):
 b.b(x,y+.44*r,z,r,.88*r,r,color)
 b.b(x,y+.82*r,z,1.064*r,.196*r,1.064*r,color)
 b.b(x,y+.48*r,z,.15*r,.941*r,1.073*r,ribbon)
 b.b(x,y+.48*r,z,1.073*r,.941*r,.15*r,ribbon)
 for side in [-1,1]:b.oval(x+side*.13*r,y+1.02*r,z,.169*r,.072*r,.091*r,ribbon,side*31)

func _cluster(side):
 var palette=["2b85cc","21c2ac","ffc03b"] if _marine else ["f8455d","f8a121","f9609a"]
 for i in range(3):
  var x=[-.22,.23,.071][i]*side
  var y=[1.267,1.022,.737][i]+(.11 if side==1 else .0)
  var z=i*.105
  b.b(x*.5,y*.5,z,.009,sqrt(x*x+y*y),.009,CREAM,-rad_to_deg(atan2(x,y)))
  b.oval(x,y,z,.236,.283,.21,palette[i],-x*53)
  b.oval(x-.089,y+.138,z+.151,.047,.072,.018,"fff4d4",-28,0,-16)
  b.oval(x,y-.28,z,.032,.033,.027,palette[i])
 var cluster=_bake(false)
 cluster.position=Vector3(2.678*side,.56,-.69)
 _balloons.append(cluster)

func _cake():
 var z=.875
 var glaze="67cbdb" if _marine else "fa8893"
 var cloth="1b868d" if _marine else "bc3d58"
 b.tube(0,.265,z,.873,.53,cloth)
 b.tube(0,.535,z,.892,.067,IVORY)
 for i in range(24):
  var u=i*TAU/24.
  b.oval(.861*sin(u),.499,z+.861*cos(u),.12,.101,.041,IVORY,0,i*15)
 b.tube(0,.592,z,.801,.059,GOLD)
 b.tube(0,.632,z,.773,.035,IVORY)
 b.tube(0,.825,z,.657,.352,"cd693a")
 b.tube(0,.816,z,.664,.085,glaze)
 b.tube(0,.837,z,.666,.026,IVORY)
 b.tube(0,.973,z,.678,.137,IVORY)
 for i in range(24):
  var u=i*TAU/24.
  b.oval(.625*sin(u),.949,z+.625*cos(u),.108,.091+.048*(i%2),.056,IVORY,0,i*15)
  b.oval(.664*sin(u),.682,z+.664*cos(u),.091,.064,.049,glaze,0,i*15)
  b.oval(.901*sin(u),.455,z+.901*cos(u),.024,.024,.021,GOLD)
 for i in range(14):
  var u=(i+.5)*TAU/14.
  var x=.562*sin(u)
  var d=z+.562*cos(u)
  if i in [3,10]:continue
  if i%2:
   b.oval(x,1.092,d,.082,.116,.086,RED,12)
   b.oval(x,1.186,d,.062,.023,.061,"628925",10)
   b.oval(x+.031,1.116,d+.072,.018,.023,.016,"ffac78")
  else:
   b.oval(x,1.073,d,.09,.073,.093,IVORY)
   b.oval(x+.014,1.135,d,.06,.053,.057,IVORY,-12)
   b.oval(x+.032,1.184,d,.038,.041,.038,glaze,-24)
 var wicks=[]
 for i in range(3):
  var x=(i-1)*.482
  var d=z+(.012 if i!=1 else -.237)
  var h=.474 if i==1 else .412
  var y=1.035+h
  var color=[JADE if _marine else RED,GOLD,"4480c8" if _marine else "b654a5"][i]
  b.tube(x,y-h*.5,d,.053,h,color)
  for j in range(4):
   b.tube(x,y-.074-j*.088,d,.055,.032,IVORY,15)
  b.tube(x,y,d,.054,.014,CREAM)
  b.tube(x,y+.038,d,.009,.070,INK,3)
  wicks.append(Vector3(x,y+.064,d))
  _lit_at.append(-1.)
  _touch.append(b.camera.unproject_position(Vector3(x,y+.003,d))/Vector2(viewport.size))
 _bake()
 b.oval(0,.080,0,.066,.111,.061,"ff730d",-8)
 b.oval(.014,.151,0,.036,.081,.039,"ffaf00",-12)
 b.oval(0,.051,.043,.048,.074,.042,"fff48a")
 var fire=_bake(false,true)
 _glow(fire,[Vector3(0,.084,.098)],.59)
 for i in range(3):
  var f=fire if i==0 else fire.duplicate()
  if i>0:b.add_child(f)
  f.position=wicks[i]
  _fire.append(f)
 _light=OmniLight3D.new()
 _light.position=Vector3(0,1.70,1.28)
 _light.light_color=Color("ff9643")
 _light.omni_range=1.91
 _light.omni_attenuation=1.38
 b.add_child(_light)

func _corner(age):
 # The wall and yardstick stay fixed across every age, just like the camera.
 var accent="337da2" if _marine else "c96652"
 b.b(0,-.065,0,3,.13,4,"d89757")
 for i in range(8):b.b(0,.001,i*.194-1.15,3,.006,.19,"e6a864" if i%2 else "eab271")
 for i in range(11):b.b(-1.+i*.2,1.25,-.68,.198,2.5,.12,"addbc5" if i%2 else "a6d6c3")
 b.b(0,.098,-.56,3,.196,.125,"fff0c5")
 b.tube(0,.014,0,.773,.016,"e78059")
 b.tube(0,.024,0,.706,.008,"ffcd7e")
 b.tube(0,.029,0,.62,.006,IVORY)
 for i in range(24):
  var a=TAU*i/24
  b.oval(.653*cos(a),.029,.653*sin(a),.023,.003,.023,"be554d")
 b.b(-.659,1.093,-.54,.181,2.18,.12,WOOD)
 b.b(-.659,1.093,-.47,.158,2.18,.04,"ffca68")
 # Correct for perspective between Ruby and the ruler along the view axis.
 var cm=Look.local_height(age)*ruby.node.scale.x/Look.height(age)
 var foot=ruby.home.y-.44*tan(-b.camera.rotation.x)
 for i in range(1,33):
  var y=foot+i*5.*cm
  var w=.088 if i%2==0 else .043
  b.b(-.586-w*.5,y,-.444,w,.009,.012,INK)
 for i in range(4,age+1):
  var y=foot+cm*Look.height(i)
  b.oval(-.704,y,-.427,.017,.017,.017,accent)
 var marker=foot+cm*Look.height(age)
 _triangle(Vector3(-.584,marker,-.423),Vector3(-.489,marker+.045,-.423),Vector3(-.489,marker-.045,-.423),accent)
 b.b(.874,1.48,-.567,.858,.926,.14,IVORY)
 b.b(.874,1.48,-.486,.75,.811,.047,"77d5f1")
 b.oval(.77,1.686,-.451,.081,.081,.024,"fff0aa")
 b.oval(.82,1.45,-.448,.24,.047,.026,IVORY)
 b.oval(.761,1.492,-.448,.091,.059,.026,IVORY)
 b.oval(.852,1.14,-.448,.36,.20,.032,"529e84")
 b.b(.846,1.486,-.411,.044,.837,.058,IVORY)
 b.b(.878,1.47,-.409,.788,.04,.058,IVORY)
 b.b(.874,1.017,-.442,.936,.074,.259,"fff3d0")
 b.tapered(.729,.222,-.329,.135,.420,accent)
 b.tube(.729,.076,-.329,.13,.051,CREAM)
 b.tube(.729,.415,-.329,.151,.062,WOOD)
 for i in range(7):
  var tilt=(i-3)*21
  b.oval(.729-.15*sin(deg_to_rad(tilt)),.44+.15*cos(deg_to_rad(tilt)),-.3+.015*i,.068,.211,.049,"279370" if i%2 else "89ab39",tilt)
 _gift(.666,.029,.158,.258,accent,CREAM)
 _bake()

func candle_pos(index:int)->Vector2:
 if index>=0 and index<_touch.size():return _touch[index]
 return Vector2(.5,.45)

func add_flame():
 if blown or _portrait or flames>=3 or not is_instance_valid(viewport):return
 _lit_at[order[flames]]=_time
 flames+=1
 _animate()

func blow():
 if blown or _portrait or flames!=3 or not is_instance_valid(viewport):return
 blown=true
 _since=0.
 _paper()
 _animate()

func _paper():
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 var piece=BoxMesh.new()
 piece.size=Vector3(.069,.042,.009)
 piece.material=b.mat
 batch.mesh=piece
 batch.instance_count=96
 for i in range(batch.instance_count):batch.set_instance_color(i,Color(PAPER[i%PAPER.size()]).srgb_to_linear())
 _confetti=MultiMeshInstance3D.new()
 _confetti.multimesh=batch
 _confetti.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 b.add_child(_confetti)

func _flutter(t):
 _confetti.visible=t>0 and t<2.63
 if not _confetti.visible:return
 var batch=_confetti.multimesh
 for i in range(batch.instance_count):
  var side=1. if i%2 else -1.
  var k=maxf(0,t-.31*fposmod(i*.671,1.))
  var x=side*(2.21-(1.41+1.69*sin(i*7.3))*(1.-exp(-1.96*k)))+.09*sin(4.*k+i)
  var y=.36+(4.12+.69*cos(i*3.47))*(1.-exp(-3.*k))-2.27*k
  var z=.27+1.41*sin(2.6*i)+.21*k
  var spin=Basis.from_euler(Vector3(i+8.*k,i-5.*k,5.*k+sin(i)))
  batch.set_instance_transform(i,Transform3D(spin,Vector3(x,y,z)))

func _pose(person,lean,cheer):
 var side=1 if person.id==16 else -1
 var beat=sin(_time*2.7+side)
 person.node.rotation.y=-side*(.027 if _portrait else .34+.371*lean)
 person.rig.rotation.z=.013*beat+side*.172*lean
 person.rig.position.y=.008*beat+cheer*.087*absf(sin(6.31*_since))
 var blink=clampf(1.-absf(fposmod(_time+side*.461,4.1)-2.38)*14.,0.,1.)
 var turn=Vector3(-.028+.017*beat,-.058*side,.06*side)
 if not _portrait:turn+=Vector3(.066+.158*lean,-side*.141*lean,.061*lean*side)
 person.skin.set_shader_parameter("turn",turn)
 person.skin.set_shader_parameter("blink",maxf(blink,lean))
 person.skin.set_shader_parameter("smile",1.-lean)
 person.skin.set_shader_parameter("voice",.15+lean*.85)
 var outer=person.parts[1 if side<0 else 2]
 var inner=person.parts[2 if side<0 else 1]
 outer.rotation.z=side*(.174+.044*beat+cheer*(2.+.29*sin(9.*_time)))
 outer.rotation.x=-.16
 inner.rotation.z=-side*(.19+.037*beat+cheer*(1.86-.25*sin(9.*_time)))
 inner.rotation.x=-.261 if _portrait else -.76-.054*beat-.314*lean

func _animate():
 var lean=0.
 var cheer=0.
 var ashes=0.
 if blown:
  lean=smoothstep(0.,.32,_since)*(1.-smoothstep(.56,.91,_since))
  cheer=smoothstep(.61,.99,_since)*(1.-.51*smoothstep(2.1,2.6,_since))
  ashes=smoothstep(.27,.53,_since)
  _flutter(_since-.6)
 for person in _actors:_pose(person,lean,cheer)
 for i in range(_balloons.size()):
  _balloons[i].rotation.z=.044*sin(_time*1.91+i*2.2)
 for i in range(_fire.size()):
  var f=_fire[i]
  var extinguished=ashes if i!=1 else smoothstep(.38,.62,_since)
  f.visible=order.find(i)<flames and extinguished<1.
  if not f.visible:continue
  var age=_time-_lit_at[i]
  var ignition=.21+.98*smoothstep(0.,.13,age)-.19*smoothstep(.13,.36,age)
  f.rotation.z=.11*sin(i+_time*9.)+.74*extinguished*(-1. if i==0 else 1.)
  f.scale=Vector3(1.,1.+.103*sin(_time*13.+i*8.),1.)*maxf(.001,ignition*(1.-extinguished))
 if _light!=null:
  _light.light_energy=flames*(.095+.013*sin(_time*12.))*(1.-ashes)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(_g,dt):
 if not is_instance_valid(viewport):return
 _time+=dt
 if blown:_since+=dt
 _delay-=dt
 if _delay>0:return
 _delay=1./30.
 _animate()
