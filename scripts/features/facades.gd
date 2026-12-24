extends RefCounted

# Roof snow, warm panes and shop lights all reuse the single mesh of each house.
# The material reads the linear 8-bit vertex palette from art/houses.py and bay.py.
const SURFACE="""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float lamps = 0.0;
uniform float frost = 0.0;
varying vec3 emission;
varying vec3 local;
varying float slope;

bool matches(vec3 rgb,vec3 ink) {
 vec3 d=rgb-ink;
 return dot(d,d)<4.1;
}

void vertex(){
 local=VERTEX;
 slope=NORMAL.y;
 emission=vec3(0.);
 vec3 color=COLOR.rgb*255.0;
 vec3 c=pow(max(COLOR.rgb,vec3(.0005)),vec3(.49));
 c=mix(c,vec3(dot(c,vec3(.3,.57,.13))),.245);
 // Dark wood trim and aged pine signs. Preserve the exact glass swatches
 // before converting the linear GLB palette to the display colour space.
 if (matches(color,vec3(5.,20.,38.)) || matches(color,vec3(211.,62.,14.))) {
  emission=vec3(.81,.405,.19);
 }else if (matches(color,vec3(15.,70.,101.)) || matches(color,vec3(255.,157.,38.))) {
  emission=vec3(.98,.645,.332);
 }else if (matches(color,vec3(46.,150.,153.)) || matches(color,vec3(255.,235.,94.))) {
  emission=vec3(1.,.84,.54);
 }else if (matches(color,vec3(92.,190.,180.)) || matches(color,vec3(255.,203.,74.))) {
  emission=vec3(1.,.90,.68);
 }else if (matches(color,vec3(255.,239.,125.)) || matches(color,vec3(255.,199.,48.))) {
  emission=vec3(1.,.91,.61);
 }
 if (emission.r>0.0) {
  float window=.125+.81*lamps;
  if(VERTEX.z>1.87 && abs(VERTEX.x)>.78 && VERTEX.y<2.43 && c.b>c.r) window+=.115*(1.-lamps);
  c*=1.-window;
  emission*=window;
 } else if(VERTEX.z>2.0 && VERTEX.y>2.46 && NORMAL.z>.95 && color.r>250.0 && color.g>202.0) {
  emission=vec3(.70,.56,.39)*(.10+.9*lamps);
 }
 COLOR.rgb=c;
}
void fragment() {
 vec2 q=vec2(local.x+.57*local.z,local.y-.65*local.z);
 float grain_w=texture(grain,q*vec2(.43,4.4)).r-.5;
 float fleck=texture(grain,q*1.7).r-.5;
 float wear=.08*grain_w+.06*fleck;
 vec3 tone=COLOR.rgb;
 float shade=.63+.37*smoothstep(.0,.46,local.y);
 if (local.z>1.78 && local.z<2.13) {
  float awning=1.-smoothstep(.02,.67,abs(local.y-2.65));
  shade*=1.-.26*awning;
 }
 if(slope>.38 && slope<.99 && local.y>3.59) {
  // Narrow curved terracotta courses wrap around both roof pitches.
  vec2 tiles=vec2((local.x+local.z)*3.8,local.y*6.9);
  float bend=.5+.5*cos(tiles.x*6.28318);
  float row=fract(tiles.y+.16*bend);
  float seam=smoothstep(.0,.19,row)*(1.-smoothstep(.84,1.,row));
  float visible=1.-smoothstep(.23,.70,fwidth(tiles.x));
  shade*=1.+visible*(.14*bend+.265*seam-.246);
  wear+=.14*fleck;
 }
 if(frost>0.0 && slope>.36 && local.y>3.55) {
  float bank=smoothstep(.36,.67,slope);
  vec3 snow=mix(vec3(.53,.62,.77),vec3(.74,.82,.91),bank);
  tone=mix(tone,snow,frost*(.55+.45*bank));
 }
 ALBEDO=tone*(shade+wear);
 ROUGHNESS=.81;
 SPECULAR=.18;
 EMISSION=emission;
}
"""

# One soft additive sprite per lamp. Depth testing keeps the halo behind buildings.
const HALO="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float lamps=0.0;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 p=UV*2.-1.;
 float a=max(0.,1.-dot(p,p));
 ALBEDO=vec3(1.,.51,.13);
 ALPHA=(.50*a*a*a+.41*pow(a,14.))*lamps;
}
"""
# Every strand shares one mesh. The cord and bulbs are batched with the pennants.
const FAIR="""
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float lamps=0.0;
void fragment(){
 ALBEDO=COLOR.rgb;
 if (COLOR.a<.5) EMISSION=COLOR.rgb*(.28+.9*lamps);
 else EMISSION=COLOR.rgb*(.25*lamps);
}
"""
# Hanging height and forward offset, just below the sign and outside the awnings.
const EAVES={
 "cafe":Vector2(2.47,2.84),"home":Vector2(2.41,2.83),"market":Vector2(2.50,2.86),
 "inn":Vector2(2.5,2.84),"bakery":Vector2(2.5,2.72),"clinic":Vector2(2.51,2.62),
 "school":Vector2(2.7,2.97),"garage":Vector2(2.51,2.72),"bank":Vector2(2.86,2.87),
 "library":Vector2(3.26,2.49),"florist":Vector2(2.49,2.73),"diner":Vector2(2.56,2.90),
 "post":Vector2(2.67,2.68),"museum":Vector2(2.75,2.83),"station":Vector2(2.56,2.84)
}
var _surface:ShaderMaterial
var _halo:ShaderMaterial
var _fair:ShaderMaterial
var _string:ImmediateMesh
var _glow:QuadMesh
var _garlands=[]
var _halos=[]
var _poles=[]
var _banners={}

func _shader(code):
 var material=ShaderMaterial.new()
 material.shader=Shader.new()
 material.shader.code=code
 return material

func _init(grain=null):
 _surface=_shader(SURFACE)
 _surface.set_shader_parameter("grain",grain)
 _halo=_shader(HALO)
 _fair=_shader(FAIR)
 _glow=QuadMesh.new()
 _glow.size=Vector2(2.1,2.1)
 _glow.material=_halo
 _string=_lights()

func _mesh(parent,mesh,p):
 var part=MeshInstance3D.new()
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.mesh=mesh
 parent.add_child(part)
 part.position=p
 part.visible=false
 return part

func attach(key,obj):
 if key!="lamp" and not EAVES.has(key):return
 var parts=obj.find_children("*","MeshInstance3D",true,false)
 if obj is MeshInstance3D:parts.append(obj)
 for part in parts:part.material_override=_surface
 if key=="lamp":
  _halos.append(_mesh(obj,_glow,Vector3(0,3.13,0)))
  _poles.append(_mesh(obj,null,Vector3(-.49,2.28,.04)))
 else:
  if key=="cafe":
   for side in [-1.,1.]:
    _halos.append(_mesh(obj,_glow,Vector3(side*2.99,1.91,2.41)))
  var offset=EAVES[key]
  _garlands.append(_mesh(obj,_string,Vector3(0,offset.x,offset.y)))

func apply(season:int,_weather:String,night:float,festival:bool):
 var brightness=smoothstep(.012,.68,night)
 for mat in [_surface,_halo,_fair]:mat.set_shader_parameter("lamps",brightness)
 _surface.set_shader_parameter("frost",1. if season==3 else 0.)
 for glow in _halos:glow.visible=brightness>.01
 for strand in _garlands:strand.visible=festival
 if festival and not _banners.has(season):_banners[season]=_banner(season)
 for pole in _poles:
  if festival and pole.mesh!=_banners[season]:pole.mesh=_banners[season]
  pole.visible=festival

func _triangle(m,a,b,c,tint):
 m.surface_set_color(tint)
 m.surface_set_normal((c-a).cross(b-a).normalized())
 m.surface_add_vertex(a)
 m.surface_add_vertex(b)
 m.surface_add_vertex(c)

func _cord(m,p,q):
 var dy=Vector3(0,.027,0)
 _triangle(m,p,p+dy,q,Color("302436"))
 _triangle(m,q,p+dy,q+dy,Color("302436"))

func _lantern(m,p,tint):
 var north=p+Vector3.UP*.132
 var south=p+Vector3.DOWN*.132
 for j in 6:
  var a=TAU*j/6.
  var b=TAU*(j+1)/6.
  var u=p+Vector3(cos(a),0,sin(a))*.092
  var v=p+Vector3(cos(b),0,sin(b))*.092
  _triangle(m,north,u,v,tint)
  _triangle(m,south,v,u,tint.lightened(.26))

func _lights():
 var m=ImmediateMesh.new()
 m.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_fair)
 var colors=[Color("ff683700"),Color("ffcd4800"),Color("27dcbe00"),Color("ff557900")]
 var last=Vector3(-3.23,0,0)
 for i in range(1,25):
  var p=Vector3(-3.23+i*6.46/24.,-.23*absf(sin(i*PI/12.)),0.)
  _cord(m,last,p)
  if i%2==1:
   _lantern(m,p-Vector3.UP*.101,colors[(i/2)%4])
  elif i%12!=0:
   var c=colors[(i/2+2)%4]
   c.a=1.
   _triangle(m,p-Vector3(.129,0.,0.),p-Vector3(0.,.235,.022),p+Vector3(.129,0.,0.),c)
  last=p
 m.surface_end()
 return m

# The street banners hang from the existing lamp posts and never face the camera.
# A separate motif for each local holiday helps players recognise it from afar.
func _panel(m,p,w,h,col):
 var r=Vector3.RIGHT*w*.5
 var t=Vector3.UP*h*.5
 _triangle(m,p-r-t,p-r+t,p+r+t,col)
 _triangle(m,p-r-t,p+r+t,p+r-t,col)

func _badge(m,p,r,sides,waist,col):
 var points=sides*2
 for i in points:
  var a=TAU*i/points
  var b=TAU*(i+1)/points
  var u=Vector3(sin(a)*r.x,cos(a)*r.y,0.)
  var v=Vector3(sin(b)*r.x,cos(b)*r.y,0.)
  if i%2:u*=waist
  else:v*=waist
  _triangle(m,p,p+u,p+v,col)

func _banner(season):
 var m=ImmediateMesh.new()
 m.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_fair)
 var base=Color(["a01749","04506d","8e2515","25377d"][season])
 var gold=Color("ffc64540")
 var gold_edge=Color("f1b33b")
 var fabric=Color("fff2c135")
 # brass rim, crossbar, and a second visible layer for the embroidered design
 _panel(m,Vector3(.025,.43,0.),1.,.06,Color("342233"))
 _badge(m,Vector3(-.483,.43,.005),Vector2(.067,.067),4,1.,gold_edge)
 _panel(m,Vector3(0.,.015,.005),.69,.81,base)
 _triangle(m,Vector3(-.345,-.39,.005),Vector3(.345,-.39,.005),Vector3(0.,-.563,.005),base)
 for y in [.337,-.325]:_panel(m,Vector3(0.,y,.011),.69,.041,gold_edge)
 match season:
  0:
   for j in 5:
    var a=j*TAU/5
    _badge(m,Vector3(.13*sin(a),.13*cos(a),.02),Vector2(.11,.115),4,1.,Color("ffb5c932"))
   _badge(m,Vector3(0.,0.,.031),Vector2(.088,.088),4,1.,gold)
  1:
   _panel(m,Vector3(0.,-.002,.018),.17,.535,gold_edge)
   _badge(m,Vector3(0.,0.,.022),Vector2(.224,.194),5,1.,Color("ff692b37"))
   _badge(m,Vector3(0.,0.,.03),Vector2(.114,.194),5,1.,gold)
   _panel(m,Vector3(0.,-.028,.04),.365,.067,fabric)
  2:
   for sign_ in [-1,1]:
    _triangle(m,Vector3(0.,.296,.019),Vector3(0.,-.15,.019),Vector3(.13*sign_,.072,.019),gold)
    _triangle(m,Vector3(0.,-.15,.019),Vector3(.26*sign_,.122,.019),Vector3(.182*sign_,-.15,.019),gold)
   _panel(m,Vector3(0.,-.14,.025),.047,.26,gold)
  3:
   _badge(m,Vector3(0.,0.,.02),Vector2(.27,.30),5,.47,gold)
   _badge(m,Vector3(0.,0.,.025),Vector2(.13,.145),5,.47,fabric)
   for sign_ in [-1,1]:
    _badge(m,Vector3(.223*sign_,.21,.02),Vector2(.054,.08),4,.33,fabric)
 m.surface_end()
 return m
