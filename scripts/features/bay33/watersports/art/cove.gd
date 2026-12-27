extends RefCounted

# One spatial frame shared by the sea, the equipment booth and a court along
# the water's edge. Only the court turns: its local +X points out to sea.
const BEACH=Vector3(2,0,-86)
const COURT=Vector3(-18,0,-88)
const CREAM="fff4d7"
const PINE="8d5439"
const INK="204262"
const ORANGE="ff6348"
const SEA="138e9a"
const SUN="ffbe39"
const LEAF="4f9e55"

func _palm(b,at,height,twist):
 for i in 8:
  var u=i*.125
  var z=sin(twist)
  var q=Vector3(.12*height*u*u,u*height,z*.05*u*height)
  var h=Vector3(.12*height*(u+.125)*(u+.125),(u+.125)*height,z*.05*(u+.125)*height)
  b.rod(at+q,at+h,.034*height*(1.15-u*.5),"ba8154" if i%2 else "a36d47")
 var crown=at+Vector3(.12*height,height,sin(twist)*.05*height)
 for i in 10:
  var a=TAU*i/10.+twist
  var d=Vector3(sin(a),0,cos(a))*height
  var side=Vector3(d.z,0,-d.x)
  var droop=.14+.19*(i%2)
  for j in 4:
   var p=[]
   for k in [j,j+1]:
    var u=k*.25
    var center=crown+d*.51*u+Vector3.UP*height*(.16*sin(u*PI)-droop*u*u)
    var edge=side*(.015+.058*sin(PI*u))
    p.append_array([center-edge,center+Vector3.UP*.025*height,center+edge])
   b.panel(p[0],p[1],p[4],p[3],"77b444" if i%2 else LEAF)
   b.panel(p[1],p[2],p[5],p[4],"599e42" if i%2 else "327b4b")
 for i in 3:
  b.egg(crown+Vector3(.19*sin(i*2.),-.19,.19*cos(i*2.)),Vector3.ONE*.174,"844e33")

func _umbrella(b,at,tint):
 b.rod(at,at+Vector3.UP*2.22,.04,PINE)
 for i in 12:
  var p=[]
  for j in [i,i+1]:
   var a=TAU*j/12.
   var d=Vector3(sin(a),0,cos(a))
   p.append_array([at+d*.014+Vector3.UP*2.22,at+d*.68+Vector3.UP*2.08,at+d*1.19+Vector3.UP*1.81,at+d*1.18+Vector3.UP*1.68])
  var col=CREAM if i%2 else tint
  for j in 3:b.panel(p[j],p[j+3],p[j+4],p[j+1],col)
 b.egg(at+Vector3.UP*2.25,Vector3.ONE*.08,tint)
 for i in [-1,1]:
  var shift=at+Vector3(.68*i,0,.65)
  b.box(shift+Vector3.UP*.27,Vector3(.62,.068,1.27),tint)
  b.box(shift+Vector3(0,.52,-.83),Vector3(.62,.064,.74),tint,Vector3(.94,0,0))
  b.box(shift+Vector3(0,.706,-.92),Vector3(.62,.075,.128),CREAM,Vector3(.94,0,0))
  for j in [-1,1]:
   b.box(shift+Vector3(j*.28,.13,0),Vector3(.045,.26,.97),PINE)
   b.box(shift+Vector3(j*.27,.27,0),Vector3(.054,.072,1.27),CREAM)

func _flags(b,a,d):
 b.rod(a,d,.014,PINE)
 for i in 13:
  var x=a.lerp(d,(i+.17)/13.)
  var y=a.lerp(d,(i+.83)/13.)
  b.panel(x,y,y.lerp(x,.485)+Vector3(.0,-.28,.092),y.lerp(x,.515)+Vector3(.0,-.28,.092),[SUN,ORANGE,SEA,CREAM][i%4])

func _rental(b):
 b.frame=Transform3D(Basis.IDENTITY,BEACH)
 for i in 17:
  b.box(Vector3(i*.29-2.32,.07,.24),Vector3(.283,.14,3.16),"ce8552" if i%2 else "dc9762")
 for i in 13:
  b.box(Vector3(i*.344-2.064,1.22,-.96),Vector3(.339,2.25,.13),"28a7a7" if i%2 else SEA)
 for s in [-1,1]:
  for t in [-1,1]:
   b.box(Vector3(2.13*s,1.31,t*.94),Vector3(.165,2.6,.165),CREAM)
   b.box(Vector3(2.13*s,.28,t*.94),Vector3(.192,.26,.192),PINE)
  b.box(Vector3(s*2.14,.58,0),Vector3(.14,.93,1.8),SEA)
  b.box(Vector3(s*2.14,1.06,0),Vector3(.23,.09,2.),PINE)
  b.box(Vector3(0,2.85,s*.658),Vector3(4.95,.124,1.61),INK,Vector3(s*.46,0,0))
  b.rod(Vector3(2.4*s,2.54,-.95),Vector3(2.4*s,3.15,0),.083,SUN)
  b.rod(Vector3(2.4*s,2.54,.95),Vector3(2.4*s,3.15,0),.083,SUN)
 b.box(Vector3(0,.59,.92),Vector3(4.15,.92,.21),SEA)
 for i in 21:
  b.box(Vector3((i-10)*.19,.59,1.044),Vector3(.174,.86,.066),"30b2b0")
 b.box(Vector3(0,1.058,.938),Vector3(4.58,.12,.59),"f9b463")
 b.box(Vector3(0,2.41,.92),Vector3(4.74,.44,.18),CREAM)
 for i in 13:
  var col=ORANGE if i%2==0 else CREAM
  var q=Vector3((i-6)*.36,2.38,1.26)
  b.box(q,Vector3(.36,.088,.77),col,Vector3(.34,0,0))
  b.egg(q+Vector3(0,-.144,.34),Vector3(.18,.125,.066),col)
 b.box(Vector3(0,2.88,.848),Vector3(2.57,.633,.17),PINE)
 b.box(Vector3(0,2.88,.943),Vector3(2.45,.545,.03),SEA)
 for s in [-1,1]:
  b.rod(Vector3(.8*s,2.657,1.),Vector3(-.8*s,3.095,1.),.029,CREAM)
  b.egg(Vector3(.799*s,3.095,1.),Vector3(.225,.078,.023),SUN,Vector3(0,0,.24*s))
 b.hoop(Vector3(0,2.876,1.09),.269,.082,ORANGE,CREAM)
 b.hoop(Vector3(-1.248,.61,1.20),.369,.10,ORANGE,CREAM)
 for i in 3:
  var pos=Vector3(-1.45+i*.194,1.25,.926)
  b.rod(pos-Vector3.UP*.13,pos+Vector3.UP*.13,.081,[SUN,SEA,ORANGE][i])
  b.rod(pos+Vector3.UP*.13,pos+Vector3.UP*.169,.041,CREAM)
 for s in [-1,1]:
  var x=5.37*s
  b.rod(Vector3(x,0,1.28),Vector3(x,3.74,1.28),.053,PINE)
  b.egg(Vector3(x,3.74,1.28),Vector3.ONE*.098,SUN)
  _flags(b,Vector3(x,3.67,1.28),Vector3(2.16*s,2.52,1.28))
  b.box(Vector3(s*3.44,.51,1.07),Vector3(1.78,.12,.16),PINE)
  for side in [-1,1]:
   b.box(Vector3(s*3.44+side*.75,.25,.93),Vector3(.10,.55,.39),PINE)
 b.frame=Transform3D.IDENTITY

func _court(b):
 b.frame=Transform3D(Basis(Vector3.UP,-PI*.5),COURT)
 for s in [-1,1]:
  b.box(Vector3(4*s,.019,0),Vector3(.079,.021,16.1),INK)
  b.box(Vector3(0,.019,8*s),Vector3(8.,.021,.08),INK)
  b.rod(Vector3(4.31*s,0,0),Vector3(4.31*s,2.57,0),.075,CREAM)
  b.rod(Vector3(4.31*s,0,0),Vector3(4.31*s,1.4,0),.142,SEA)
  for j in 3:b.rod(Vector3(4.31*s,1.58+j*.34,0),Vector3(4.31*s,1.75+j*.34,0),.08,ORANGE)
  b.rod(Vector3(4.31*s,2.39,0),Vector3(5.66*s,.01,.36),.018,CREAM)
 for i in 43:b.rod(Vector3((i-21)*.2,1.08,0),Vector3((i-21)*.2,2.05,0),.009,INK)
 for i in 5:b.rod(Vector3(-4.31,1.08+.19*i,0),Vector3(4.31,1.08+.19*i,0),.009,INK)
 b.box(Vector3(0,2.043,0),Vector3(8.6,.114,.033),CREAM)
 b.box(Vector3(0,1.08,0),Vector3(8.6,.05,.033),ORANGE)
 b.frame=Transform3D.IDENTITY

func _village(b):
 for i in 19:
  var at=Vector3(i*6.5-56.,0,-102.8+sin(i*3.45)*2.)
  var wall=["de7458","5dbfc4","ffba59","fff0c9"][i%4]
  var roof=["243f5e","c04732","2a7182"][i%3]
  var height=3.47+1.2*(i%3)
  b.box(at+Vector3.UP*height*.5,Vector3(5.4,height,4.55),wall)
  for s in [-1,1]:
   b.box(at+Vector3(0,height+.61,s*1.28),Vector3(5.87,.21,3.),roof,Vector3(.48*s,0,0))
   b.box(at+Vector3(1.62*s,1.68,2.29),Vector3(1.44,1.7,.08),CREAM)
   b.box(at+Vector3(1.62*s,1.68,2.34),Vector3(1.23,1.49,.035),INK)
   b.box(at+Vector3(1.62*s,1.68,2.37),Vector3(.1,1.54,.035),CREAM)
  b.box(at+Vector3(0,1.25,2.34),Vector3(1.03,2.53,.16),PINE)
  b.box(at+Vector3(0,2.92,2.6),Vector3(4.9,.16,1.09),roof,Vector3(.26,0,0))
  if height>4.:b.box(at+Vector3(0,height-.76,2.31),Vector3(3.84,.91,.08),INK)

func _horizon(b):
 for i in 36:
  var d=Vector3(cos(i*TAU/36.),0,sin(i*TAU/36.))
  var at=Vector3(0,0,-40)+d*(121.+11.*sin(i*1.74))
  var height=12.+8.*sin(i*2.7)-9.*d.z
  b.egg(at,Vector3(29,maxf(3.,height),27),"528b85")
  b.egg(at*.88,Vector3(23,maxf(2.,height*.6),23),"68a367")
  if i%2:
   for j in 4:
    b.egg(at+Vector3(7*j,28.+5.*sin(i*2.47)+1.5*sin(j*4.632),0),Vector3(12.,3.+3.*absf(sin(j*2.871)),7.),"fffef4")
 for s in [-1,1]:
  for i in 6:
   var x=(i*6+36.)*s
   var at=Vector3(x,0,-71+5.*sin(i*2.21))
   b.egg(at,Vector3(8.,2.+i*.73,7.2),"917466")
   b.egg(at+Vector3.UP*(1.33+i*.44),Vector3(7.,1.88+i*.43,6.),"72ac59")
 var foot=Vector3(-38,2.,-69.)
 for j in 6:
  b.rod(foot+Vector3.UP*j*1.64,foot+Vector3.UP*(j+1)*1.64,1.83-.102*j,CREAM if j%2 else ORANGE)
 b.rod(foot+Vector3.UP*9.84,foot+Vector3.UP*10.25,2.,INK)
 b.rod(foot+Vector3.UP*10.25,foot+Vector3.UP*11.74,1.14,SUN)
 b.egg(foot+Vector3.UP*11.82,Vector3(1.68,.87,1.68),ORANGE)
 b.rod(foot+Vector3.UP*12.2,foot+Vector3.UP*14.4,.077,INK)
 for i in 7:
  var q=Vector3(23+i*6.,0,-62.+8.6*i)
  b.egg(q,Vector3(1.82,.61,.74),CREAM)
  b.rod(q,q+Vector3.UP*4.26,.045,INK)
  b.panel(q+Vector3.UP*.42,q+Vector3.UP*4.2,q+Vector3(.04,4.17,0),q+Vector3(1.82,.69,0),ORANGE if i%2 else CREAM)

func build(parent,b):
 _horizon(b)
 b.finish(parent,"Headlands",false)
 _village(b)
 _rental(b)
 _court(b)
 for i in 14:
  _palm(b,Vector3(i*7.92-51.,0,-97.+2.1*sin(i*8.32)),6.5+1.5*sin(i*2.14),i*3.93)
 for q in [Vector3(6.6,0,-86),Vector3(-3.35,0,-86.93),Vector3(-25,0,-80.5),Vector3(-9,0,-83)]:
  _palm(b,q,5.52,q.x)
 for i in [-7,-6,-5,-1,2,3,4,5,6,7]:
  _umbrella(b,Vector3(i*5.28,0,-84+sin(i)*1.7),[ORANGE,SEA,SUN][i%3])
 b.finish(parent,"WhiteSand")
 var rng=RandomNumberGenerator.new()
 rng.seed=33717
 for i in 240:
  var at=Vector3(rng.randf_range(-39.,39.),0,rng.randf_range(-98.,-80.))
  if at.x>-27 and at.x<-9 and absf(at.z+88.)<4.4:continue
  var r=rng.randf_range(.02,.09)
  b.egg(at,Vector3(r,r*.46,r*.71),["e3b47e","fff4cc","ebbe8e"][i%3])
 for i in 41:
  var at=Vector3(i*1.47-31.,0,-94.2+sin(i*2.91))
  for j in 4:
   b.egg(at+Vector3(.29*j,.18,0),Vector3(.39,.43,.51),[LEAF,"75bd53"][j%2],Vector3(0,0,sin(j)))
 b.finish(parent,"DuneGrass",false)
 var sand=MeshInstance3D.new()
 sand.mesh=PlaneMesh.new()
 sand.mesh.size=Vector2(190,74.)
 sand.position=Vector3(0,0,-117.)
 var material=ShaderMaterial.new()
 material.shader=preload("res://assets/coast/bay33/watersports/art/sand.gdshader")
 material.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 sand.material_override=material
 sand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(sand)
