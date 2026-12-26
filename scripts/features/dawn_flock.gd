extends RefCounted

# Rowan's dawn watch. The whole frame is visible through the field glasses.
# Each site is (x, perch height, depth, yaw). Leave gaps even in groups of five.
const Painter=preload("res://scripts/features/decor_room.gd")
const SIZE=Vector2i(1155,450)
const PITCH=.21
const ROCKS=[
 Vector4(-4.27,.57,1.58,49),Vector4(-2.12,.94,-.33,-31),
 Vector4(-.06,.44,1.76,18),Vector4(2.03,.72,.11,-54),Vector4(4.23,.59,1.68,-25)]
const GROUPS={3:[0,2,3],4:[0,1,3,4],5:[0,1,2,3,4]}
const IVORY="fffdf6"
const INK="22253d"
const FOOT="ed7430"
const SKY="""
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec2 p;
void vertex(){ p=VERTEX.xy; }
void fragment(){
 float t=smoothstep(0.45,2.4,p.y);
 vec3 sky=mix(vec3(1.,.72,.49),vec3(.40,.43,.71),t);
 sky+=vec3(.18,.01,.03)*sin(t*3.14159);
 float d=length(p-vec2(2.7,1.03));
 sky=mix(sky,vec3(1.,.87,.53),.86*exp(-1.38*d));
 ALBEDO=mix(sky,vec3(1.,.98,.78),1.-smoothstep(.441,.456,d));
}
"""
const SEA="""
shader_type spatial;
render_mode unshaded;
uniform float clock;
varying vec2 p;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
void fragment(){
 float depth=smoothstep(-9.3,3.,p.y);
 float row=floor(p.y*6.);
 float wave=sin(7.*p.x+row*41.+clock)+sin(2.1*p.x-row*3.5-clock*.65);
 float line=abs(fract(p.y*6.+wave*.09)-.5);
 vec3 sea=mix(vec3(.68,.57,.67),vec3(.06,.38,.49),depth);
 sea+=vec3(.02,.039,.053)*wave;
 float glint=1.-smoothstep(.20,1.31+depth,abs(p.x-2.7+.28*wave));
 sea=mix(sea,vec3(1.,.64,.34),glint*(.67-depth*.38));
 float crest=(1.-smoothstep(.075,.145,line))*smoothstep(.2,1.3,wave+glint);
 ALBEDO=mix(sea,mix(vec3(.50,.76,.80),vec3(1.,.94,.67),glint),crest*.86);
}
"""
var viewport:SubViewport
var camera:Camera3D
var birds=[]
var sea
var time=0.

func build(g,count:int):
 release()
 if not GROUPS.has(count):return
 var p=Painter.new()
 viewport=p._viewport(g,SIZE)
 viewport.transparent_bg=false
 viewport.add_child(p)
 p._primitives()
 camera=p.camera
 p.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=4.5
 camera.position=Vector3(0,1.28,0)+Vector3(0,sin(PITCH),cos(PITCH))*13.
 camera.rotation.x=-PITCH
 camera.current=true
 _light()
 _coast(p)
 _stones(p,count)
 var body=_body(p)
 var face=_face(p)
 var eyes=_eyes(p)
 for i in GROUPS[count]:
  var site=ROCKS[i]
  var gull=_add(viewport,body,Vector3(site.x,site.y,site.z))
  gull.rotation.y=deg_to_rad(site.w)
  var head=_add(gull,face,Vector3(0,.88,.19))
  _add(head,eyes,Vector3(0,.148,0))
  birds.append(head)
 update(0.)

func centers()->Array:
 var points=[]
 for head in birds:
  points.append(camera.unproject_position(head.global_position)/Vector2(SIZE))
 return points

func update(dt):
 if not is_instance_valid(viewport):return
 time+=dt
 sea.set_shader_parameter("clock",time)
 for i in birds.size():
  var head=birds[i]
  var t=time*(1.+i*.072)+i*2.31
  var peck=pow(maxf(0.,cos(t*1.27)),12.)
  head.rotation=Vector3(.36*peck-.054,.27*sin(t)+.11*sin(1.8*t),.063*cos(1.7*t))
  head.position.y=.88+.012*sin(t*3.)-.052*peck
  var blink=absf(fposmod(t+1.53,4.4)-2.2)
  head.get_child(0).scale.y=.055+.945*smoothstep(.017,.092,blink)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 camera=null
 birds.clear()
 sea=null
 time=0.

func _add(host,mesh,at=Vector3.ZERO):
 var node=MeshInstance3D.new()
 host.add_child(node)
 node.mesh=mesh
 node.position=at
 return node

func _light():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff4ff")
 env.ambient_light_energy=.58
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 world.environment=env
 viewport.add_child(world)
 for angle in [Vector3(-46,31,0),Vector3(-19,145,0)]:
  var key=angle.y<90.
  var lamp=DirectionalLight3D.new()
  lamp.light_color=Color("fff3e9" if key else "ffb963")
  lamp.light_energy=.43 if key else .77
  lamp.rotation_degrees=angle
  viewport.add_child(lamp)

func _surface(mesh,at,code):
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=code
 mesh.material=mat
 var node=_add(viewport,mesh,at)
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return node

func _coast(p):
 var sky=QuadMesh.new()
 sky.size=Vector2(12.,5.)
 _surface(sky,camera.position-camera.basis.z*30.,SKY).rotation.x=-PITCH
 var water=PlaneMesh.new()
 water.size=Vector2(13.,16.)
 sea=_surface(water,Vector3(0,0,-1.3),SEA).mesh.material
 for i in 12:
  var x=-5.84+i*.62
  p.oval(x,-.016,-8.88,.95,.28+.25*sin(1.9*i),.35,"9e7897")
 for i in 5:p.oval(4.81+i*.4,.01,-8.93,.87,.21+.30*i,.35,"926b86")
 for i in 10:
  p.oval(-5.6+.41*i,-.03,-7.54,.73,.31+.11*cos(i),.52,"645875")
 for i in 6:
  var x=-5.5+i*.41
  p.tapered(x,.445,-7.59,.148,.5+.14*sin(34.*i),"485578")
 # The lighthouse on the far side of the inlet matches the found sketch.
 var bx=-2.95
 for i in 4:
  p.tube(bx,.367+i*.202,-7.55,.19-.013*i,.205,"ff6752" if i%2==0 else "ffe8bd")
 p.tube(bx,1.086,-7.55,.229,.075,INK)
 p.tube(bx,1.225,-7.55,.132,.213,"ffe977")
 p.tapered(bx,1.373,-7.55,.176,.126,"cb4343")
 p.tube(bx,1.504,-7.55,.02,.142,INK)
 for s in [-1,1]:p.tube(bx+s*.131,1.224,-7.52,.017,.221,INK)
 for i in 3:
  var x=[-4.98,-1.31,4.67][i]
  var y=[.68,.46,.57][i]
  p.oval(x,y,-10.61,.98,.043,.07,"ffba9d")
  p.oval(x-.18,y+.11,-10.63,.46,.026,.06,"ffc39f")
 _add(viewport,p._mesh())

func _stones(p,count):
 for i in ROCKS.size():
  var site=ROCKS[i]
  var x=site.x
  var h=site.y
  var z=site.z
  p.stamp(3,Vector3(x,h*.45-.07,z),Vector3(1.15,h+.12,1.04),"454e71",Vector3(0,17*i,0))
  p.stamp(1,Vector3(x,h-.105,z),Vector3(.854,.21,.77),"85839b",Vector3(0,17*i,0))
  for j in 6:
   var px=x+sin(j*6.9+i)*.68
   p.oval(px,h-.265-.16*cos(i+j*3.),z+.641+.27*sin(j),.34,.16,.27,["59587c","8d7585","6a7090"][j%3],12.*sin(i+j))
  var side=1 if i%2 else -1
  var plant=x+side*.72
  for j in range(-2,3):
   p.oval(plant+j*.046,h+.042,z+.21,.055,.16+.061*sin(42.*j),.048,["36988f","84b456","48ad97"][posmod(j,3)],-28*j)
  for j in range(-2,3):
   p.oval(x-.52*side+j*.033,h+.059,z+.34,.034,.087,.041,"ffaf78" if j%2 else "ffdec1",-20*j)
  p.oval(x,h-.01,z+.28,.107,.048,.067,"aaa1b2")
  p.oval(x+.24,h-.005,z-.34,.113,.061,.079,"635779")
 for i in GROUPS[count]:
  var site=ROCKS[i]
  p.oval(site.x,site.y+.002,site.z,.43,.009,.34,"535778")
 _add(viewport,p._mesh())

func _body(p):
 # Two toe fans in front of each ankle share a flat orange web.
 for s in [-1,1]:
  var x=s*.136
  p.tube(x,.135,0,.029,.22,FOOT)
  p.oval(x,.035,.054,.099,.038,.165,FOOT)
  for toe in [-1,0,1]:
   p.oval(x+toe*.055,.032,.097,.035,.031,.14,"ffa226",0,24*toe)
 p.oval(0,.56,-.55,.209,.073,.336,IVORY,0,0,15)
 p.oval(0,.47,0,.361,.327,.548,IVORY,0,0,-7)
 p.oval(0,.64,.15,.30,.336,.345,IVORY)
 for s in [-1,1]:
  p.oval(s*.256,.521,-.127,.147,.219,.485,"bac9dc",s*9,s*6,-4)
  for j in 3:
   p.oval(s*(.214+.027*j),.615-.057*j,-.535,.073,.059,.209,"414968",0,s*11,4)
   p.oval(s*(.32+.026*j),.618-.059*j,-.253,.045,.065,.215,"a1b7d2",0,s*6,5)
 return p._mesh()

func _face(p):
 var sphere=SphereMesh.new()
 sphere.radial_segments=20
 sphere.rings=10
 sphere.radius=1.
 sphere.height=2.
 p.shapes[2]=sphere.surface_get_arrays(0)
 p.oval(0,.126,.017,.374,.345,.355,IVORY)
 p.oval(0,.082,.085,.327,.267,.333,IVORY)
 for s in [-1,1]:
  p.oval(s*.239,.066,.283,.066,.029,.039,"ffac9c",0,26*s)
  p.oval(s*.047,.459,-.044,.041,.101,.044,IVORY,-16*s,0,-42)
 p.oval(0,.088,.47,.116,.071,.177,"ffa322")
 p.oval(0,.056,.512,.103,.011,.123,"8b4935")
 p.oval(0,.037,.477,.097,.036,.14,FOOT)
 p.oval(0,.083,.605,.061,.055,.076,"ffc14c")
 return p._mesh()

func _eyes(p):
 for s in [-1,1]:
  p.oval(s*.224,0,.305,.055,.078,.046,INK,0,29*s)
  p.oval(s*.225-.01,.023,.344,.018,.021,.018,"ffffff")
 return p._mesh()
