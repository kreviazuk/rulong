extends "res://scripts/features/decor_room.gd"

const Ink="263b58"
const Cream="ffefd3"
const Stone="e8ab75"
const Shell="fff7e8"
const Tomato="eb4247"
const Ocean="1a8899"
const Mint="8bdea9"
const Pine="24866c"
const Sun="ffae29"
const Peach="ff8474"
const Orange="eb702d"
const Honey="ed9b4e"
const Brass="fadd68"
const Petal="fc5f91"
const Cocoa="8b4a38"
const Teak="b25d39"
const Beach="ffda91"
const Moss="8dc94f"
const Aqua="4bc3b4"
const Orchid="9666c4"
const Berry="b42846"
const SEA="""
shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec2 point;
uniform vec3 near_tint:source_color=vec3(.24,.83,.79);
uniform vec3 far_tint:source_color=vec3(.12,.50,.75);
uniform float perspective=0.;
void vertex(){point=VERTEX.xz;}
void fragment(){
 vec2 uv=point;
 float s=sin(TIME*.82+uv.x*.43);
 float d=smoothstep(-6.,5.,uv.y+s*.47);
 float patch=sin(uv.y*2.7+uv.x*.39+TIME*.48)+sin(uv.x*1.9-TIME*.9);
 vec3 sea=mix(far_tint,near_tint,clamp(d+.068*patch,0.,1.));
 float line=sin(uv.y*16.+uv.x*1.19+sin(uv.x*3.1)*.64+TIME*1.12);
 float wave=sin(uv.y*7.-uv.x*2.37+TIME*.3)+sin(uv.x*4.+TIME*1.3);
 float glint=smoothstep(.925,.985,line)*smoothstep(.49,1.31,wave);
 float chop=step(.91,line)*step(-.21,patch);
 ALBEDO=mix(sea,vec3(1.,.99,.94),glint*.58+chop*.10);
}
"""
func _init():
 _primitives()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 c=PALETTES.ocean
func bake(at=Vector3.ZERO,s=1.,yaw=0.,flat=false,shadow=true):
 var node=MeshInstance3D.new()
 node.mesh=_mesh()
 if flat:
  var surface_mat=mat.duplicate()
  surface_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  node.material_override=surface_mat
 if flat or not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.position=at
 node.scale=Vector3.ONE*s
 node.rotation_degrees.y=yaw
 add_child(node)
 return node
func triangle(a,d,e,color):
 var start=vertices.size()
 var normal=(d-a).cross(e-a).normalized()
 if normal.z<0:normal=-normal
 for p in [a,d,e]:
  vertices.append(p)
  normals.append(normal)
  colors.append(Color(color))
 indices.append_array(PackedInt32Array([start,start+1,start+2]))
func water(sunset=false):
 b(0,-.065,0,36.,.125,36.,Ocean)
 var floor_mesh=bake(Vector3.ZERO,1.,0.,false,false)
 var shader=Shader.new()
 shader.code=SEA
 var sea=ShaderMaterial.new()
 sea.shader=shader
 if sunset:
  sea.set_shader_parameter("near_tint",Color("d77991"))
  sea.set_shader_parameter("far_tint",Color("ffad6d"))
 floor_mesh.material_override=sea

func backdrop(sunset=false):
 var base=vertices.size()
 b(0,0,-5.2,15,10,.08,Ocean)
 for i in range(base,vertices.size()):
  colors[i]=Color("da5560" if sunset else "2f9de7") if vertices[i].y>0 else Color("ffd98b" if sunset else "bdfff3")
 oval(3.25,1.34,-5.,.503,.503,.07,"fffbe0")
 for k in 5:
  var x=(k-2)*2.47
  var y=1.44+.1*(k%3)
  var col="ffe7a9" if sunset else "faffee"
  oval(x,y,-4.7,.68,.088,.046,col)
  oval(x-.167,y+.067,-4.7,.237,.2,.046,col)
  oval(x+.133,y+.047,-4.7,.217,.135,.046,col)
 for i in 7:
  var x=(i-3)*1.96
  var shade="ae6086" if sunset else "69c7bc"
  oval(x,-.29,-4.56,1.49,.81+.29*(i%3),.22,shade)
  oval(x-.41,-.57,-4.35,1.78,.93+.15*(i%3),.19,"8f5378" if sunset else "349e93")
 bake(Vector3.ZERO,1.,0.,true)
 water(sunset)

func spray(x,y,z,s):
 for i in 6:
  var a=TAU*i/6.
  oval(x+.157*s*cos(a),y+.106*s,z+.143*s*sin(a),.093*s,.204*s,.118*s,[Mint,Moss,Pine][i%3],-46*cos(a),0,51*sin(a))
func flower(x,y,z,s,col):
 tube(x,y+.114*s,z,.018*s,.29*s,Pine)
 for i in 5:
  var a=TAU*i/5.
  oval(x+.079*s*cos(a),y+.265*s+.079*s*sin(a),z,.063*s,.063*s,.047*s,col)
 oval(x,y+.265*s,z+.042*s,.059*s,.059*s,.046*s,Sun)
func shrub(x,y,z,s):
 oval(x,y+.2*s,z,.442*s,.307*s,.387*s,Pine)
 oval(x-.082*s,y+.312*s,z+.038*s,.358*s,.319*s,.33*s,Moss)
func maple(x,y,z,s,autumn=false):
 tube(x,y+.5*s,z,.09*s,1.05*s,Cocoa)
 for side_ in [-1,1]:
  tube(x+side_*.149*s,y+.73*s,z,.043*s,.536*s,Cocoa,-side_*45)
 oval(x,y+1.18*s,z,.615*s,.596*s,.54*s,Orange if autumn else Pine)
 oval(x-.264*s,y+1.35*s,z+.14*s,.488*s,.432*s,.425*s,Sun if autumn else Moss)
 oval(x+.244*s,y+1.6*s,z,.375*s,.446*s,.387*s,Honey if autumn else Mint)
 for j in range(4):
  var a=j*PI*.5
  oval(x+cos(a)*.284*s,y+(1.36+.242*sin(a))*s,z+.503*s,.052*s,.061*s,.052*s,Tomato if j%2 else Sun)
func palm(x,y,z,s):
 for k in range(6):
  var w=k*.13
  tapered(x+s*w*w*.47,y+s*(.094+k*.174),z,s*(.111-k*.006),.22*s,Honey if k%2 else Teak)
 var p=x+.211*s
 for i in 7:
  var a=i*TAU/7.
  var m=.37*s
  oval(p+cos(a)*m,y+(1.14+(i%2)*.052)*s,z+sin(a)*m,.493*s,.099*s,.211*s,[Pine,Moss,Aqua][i%3],-14 if i%2 else 8,-rad_to_deg(a))
 for offset in [-1,1]:
  oval(p+.084*s*offset,y+s,z+.091*s,.083*s,.098*s,.081*s,Cocoa)
func beach_brella(x,y,z,s):
 tube(x,y+.66*s,z,.04*s,1.36*s,Cocoa)
 for i in 12:
  var a=TAU*i/12.
  var h=a+TAU/12.
  var tint=Tomato if i%2 else Shell
  triangle(Vector3(x,y+1.56*s,z),Vector3(x+.792*s*cos(a),y+1.20*s,z+.792*s*sin(a)),Vector3(x+.792*s*cos(h),y+1.20*s,z+.792*s*sin(h)),tint)
  var t=(h+a)*.5
  oval(x+.763*s*cos(t),y+1.2*s,z+.763*s*sin(t),.21*s,.082*s,.035*s,tint,0,90-rad_to_deg(t))
 oval(x,y+1.559*s,z,.081*s,.081*s,.081*s,Sun)
func boat(col=Tomato):
 b(0,.153,0,1.247,.244,.472,Ink)
 for side_ in [-1,1]:b(.619*side_,.204,0,.226,.203,.461,Ink,38*side_)
 b(0,.294,0,1.533,.088,.506,Shell)
 b(0,.093,.243,1.249,.037,.026,col)
 tube(.08,.987,0,.028,1.451,Cocoa)
 triangle(Vector3(.119,.422,.016),Vector3(.676,.422,.016),Vector3(.119,1.431,.016),col)
 triangle(Vector3(.011,.422,.016),Vector3(-.63,.422,.016),Vector3(.011,1.617,.016),Shell)
 triangle(Vector3(.111,1.717,.016),Vector3(.571,1.645,.016),Vector3(.111,1.512,.016),Sun)
func pane(x,y,z,w,h,lit=false):
 b(x,y,z,w+.087,h+.088,.054,Shell)
 b(x,y,z+.031,w,h,.037,Brass if lit else Ink)
 b(x,y+.074*h,z+.048,w*.942,h*.754,.018,"fff6af" if lit else Ocean)
 b(x,y,z+.059,.034,h,.019,Shell)
 b(x,y-.5*h-.029,z+.059,w+.141,.061,.156,Cocoa)
func roof(x,y,z,w,d,col):
 var half=w*.5
 var h=.466*half
 triangle(Vector3(x-half,y,z+d*.49),Vector3(x+half,y,z+d*.49),Vector3(x,y+h,z+d*.49),Cream)
 for side_ in [-1,1]:
  b(x+side_*half*.5,y+h*.512,z,half*1.204,.112,d+.158,col,-side_*25)
  b(x+side_*half*.5,y+h*.51,z+d*.5+.08,half*1.21,.112,.05,Shell,-side_*25)
 b(x,y+h+.036,z,.138,.11,d+.19,col)
func house(x,y,z,w,d,col,awning=false):
 b(x,y+.458,z,w,.923,d,Cream)
 b(x,y+.122,z,w+.019,.214,d+.022,Stone)
 var front=z+d*.5
 b(x,y+.334,front,.366,.657,.08,col)
 b(x,y+.435,front+.052,.27,.277,.062,Ink)
 tube(x+.117,y+.247,front+.075,.032,.04,Sun,0,90)
 for side_ in [-1,1]:pane(x+.317*w*side_,y+.472,front,.364,.373)
 if awning:
  for j in 11:
   var p=x+w*(j-5)/11.
   var hue=Shell if j%2 else Tomato
   b(p,y+.812,front+.151,w/11.+.006,.055,.552,hue,0,0,17)
   oval(p,y+.725,front+.389,w*.046,.091,.033,hue)
  b(x,y+.956,z,w+.15,.088,d+.116,Teak)
  b(x,y+1.171,z,.997,.408,.103,Tomato)
  for i in 3:oval(x+.286*(i-1),y+1.167,z+.06,.08,.083,.044,Sun)
 else:roof(x,y+.938,z,w+.13,d+.042,col)
func villa(x,y,z):
 house(x-.374,y,z,1.87,1.20,Ocean)
 b(x+.718,y+.706,z-.056,.964,1.419,1.034,Shell)
 roof(x+.718,y+1.401,z-.062,1.119,1.188,Tomato)
 for j in 2:pane(x+.718,y+.357+j*.716,z+.464,.477,.365,j==1)
 b(x+.718,y+.866,z+.54,.983,.044,.336,Teak)
 for j in range(6):b(x+.318+j*.159,y+.941,z+.712,.034,.211,.04,Ocean)
 b(x+.718,y+1.037,z+.706,.96,.044,.042,Ocean)
 b(x-.726,y+1.244,z-.068,.181,.699,.243,Teak)
 b(x-.726,y+1.586,z-.068,.239,.133,.291,Cocoa)
func plane():
 oval(0,0,0,.321,.329,1.543,Shell)
 oval(0,.063,.92,.311,.27,.432,Ink)
 for side_ in [-1,1]:
  b(side_*.712,-.037,0,1.532,.128,.453,Shell,side_*5,-side_*19)
  b(side_*1.436,.06,-.251,.157,.207,.457,Tomato,side_*27,-side_*17)
  b(side_*.71,-.17,-.005,.275,.289,.646,Tomato)
  tube(side_*.71,-.17,.329,.107,.063,Ink,0,90)
  b(side_*.288,.099,-1.053,.838,.082,.266,Shell,0,-side_*20)
  for i in 6:oval(side_*.287,.082,.555-i*.217,.046,.069,.074,Ocean)
 b(0,.349,-1.047,.104,.787,.382,Tomato,0,0,-24)
 b(0,.488,-1.229,.118,.116,.328,Shell,0,0,-24)
func city():
 var heights=[.984,1.642,2.025,1.407,.963]
 for i in 5:
  var x=(i-2)*.535
  var h=heights[i]
  var z=-.094-absf(x)*.27
  b(x,h*.5,z,.517,h,.633,[Sun,Shell,Ocean,Peach,Cream][i])
  b(x,h,z,.54,.068,.669,Ink)
  for u in int((h-.232)/.221):
   for j in 2:b(x-.114+j*.228,.31+u*.221,z+.319,.164,.138,.02,Brass if (u+j+i)%3==0 else Ink)
  b(x,.133,z+.322,.23,.28,.037,Ink)
 tube(0,2.142,-.091,.025,.35,Tomato)
 oval(0,2.305,-.091,.053,.057,.057,Sun)
 b(0,.085,.613,2.18,.169,.425,Ink)
 for i in range(-2,3):b(i*.408,.178,.614,.196,.015,.038,Shell)
 b(0,.289,.601,.761,.274,.31,Sun)
 b(0,.489,.601,.473,.166,.291,Ink)
 for side_ in [-1,1]:tube(.221*side_,.252,.777,.104,.071,Ink,0,90)
func conch(x,y,z,s,k):
 var shade=[Orange,Aqua,Petal,Orchid,Tomato,Shell][k%6]
 for i in range(-2,3):
  var angle=i*.278
  oval(x+sin(angle)*.12*s,y+.042*s,z-.097*s*cos(angle),.052*s,.082*s,.139*s,shade,0,-rad_to_deg(angle))
 oval(x,y+.122*s,z-.022*s,.064*s,.064*s,.064*s,Shell if k%6!=5 else Brass)
func flag(x,y,z,h,color):
 tube(x,y+h*.5,z,.026,h,Teak)
 oval(x,y+h,z,.055,.057,.056,Sun)
 triangle(Vector3(x,y+h-.024,z),Vector3(x+.417,y+h-.118,z),Vector3(x,y+h-.273,z),color)
