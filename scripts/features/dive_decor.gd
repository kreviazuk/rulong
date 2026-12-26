extends "res://scripts/features/decor_room.gd"

# A locked, front-facing view into the bay. Geometry is batched by depth
# and material. Keep the three observation windows clear of foreground props.
const WATER="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock;
uniform vec4 surface_tint : source_color;
uniform vec4 blue : source_color;
uniform vec4 depth_tint : source_color;
uniform float sunshine;
varying vec2 p;
void vertex(){p=VERTEX.xy;}
void fragment(){
 float h=clamp(p.y/6.+.5,0.,1.);
 float t=clock*.38;
 float x=p.x-.45*p.y+.075*sin(p.y*.8+t);
 float beam=sin(x*3.5+t)*.16+sin(7.31*x-t*.8)*.18+sin(x*17.+t)*.09;
 float sun=exp(-.12*(x+1.47)*(x+1.47));
 float falloff=1.-smoothstep(2.2,5.4,length(p*vec2(1.,.82)));
 vec3 water=mix(depth_tint.rgb,blue.rgb,smoothstep(.02,.77,h));
 water=mix(water,surface_tint.rgb,pow(h,5.1));
 water+=sunshine*vec3(.79,.82,.58)*(.08+.41*sun)*(.64+beam)*pow(h,1.68);
 // Seen from below, the wave crests get closer together towards the rim.
 vec2 q=vec2(p.x*2.8,17./max(.37,3.43-p.y));
 float wave=sin(q.x+t+sin(q.y*.51))+sin(q.y-t+sin(q.x-t)*1.9)+.36*cos(q.x*2.+q.y*.48);
 water+=vec3(.63,.94,.86)*smoothstep(1.85,3.,p.y)*(.058*wave+.23*smoothstep(1.35,2.1,wave))*sunshine;
 // Low contrast headlands behind the rock garden.
 float ridge=-1.52+.15*cos(p.x*2.8)+.18*sin(p.x*6.2)+.055*sin(p.x*17.2)+p.x*p.x*.06;
 water=mix(water,depth_tint.rgb,.38*(1.-smoothstep(ridge-.04,ridge+.04,p.y)));
 ALBEDO=water*(.68+.32*falloff);
}
"""
const REEF="""
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float clock;
uniform vec4 haze : source_color;
uniform float sunshine;
varying vec3 at;
void vertex(){
 // Alpha on the kelp measures distance from the moving tip to its root.
 float bend=1.-COLOR.a;
 VERTEX.x+=bend*bend*(.13*sin(1.45*clock+VERTEX.y*2.4+VERTEX.z)+.039*sin(clock*2.+VERTEX.y));
 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 col=OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(.82)) : COLOR.rgb;
 vec2 q=vec2(at.x+.2*at.y,at.z-.79*at.y)*4.35;
 float t=clock*.52;
 q+=vec2(.7*sin(q.y+t),.83*cos(q.x-t));
 float wave=abs(sin(q.x+t)+cos(q.y-t)+.47*cos(q.y*.65+q.x*1.6+t));
 float net=(1.-smoothstep(.022,.26,wave))*.59+(1.-smoothstep(.01,.71,wave))*.41;
 float lit=smoothstep(-.09,.94,NORMAL.y)*sunshine;
 float mist=.51*smoothstep(1.86,5.44,-at.z);
 ALBEDO=col*vec3(.84,.96,1.)*(1.-mist);
 EMISSION=haze.rgb*mist+col*(.09+.27*lit*net)+vec3(.052,.081,.054)*lit*net;
 ROUGHNESS=.85;
}
"""
const BUBBLES="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled;
varying vec2 p;
void vertex(){p=UV*2.-1.;}
void fragment(){
 float d=length(p);
 float rim=smoothstep(.72,.91,d)*(1.-smoothstep(.91,.996,d));
 float glint=1.-smoothstep(.05,.235,length(p+vec2(.46,.47)));
 float arc=1.-smoothstep(.06,.15,abs(d-.69));
 ALBEDO=vec3(.51,.95,1.)*rim+vec3(1.,1.,.92)*(glint+.51*arc*smoothstep(.1,.66,p.y));
 ALPHA=.54;
}
"""
const WATER_COLORS=[
 ["70eade","148caa","143c65",1.],
 ["75dcc3","137679","083e50",.83],
 ["4893b4","1a477c","101c49",.62]]
const ROCKS=[
 ["214d6a","266c80","489798","6ab7a2"],
 ["134653","14625e","398670","7ebb5a"],
 ["1c2850","2a3964","435980","577b8b"]]
const GRASS=[
 ["21697e","20c998","9ae762"],
 ["125857","42b96c","d6e773"],
 ["253965","5275bb","a690de"]]
const BRONZE="d98432"
const BRASS="ffcb58"
const ANCHOR="405477"
const SIDES=[-1,1]
var _zone=0
var _sea
var _reef
var _foam:MultiMesh
var _plankton:MultiMesh
var _lid
var _compass
var _rays
var _last_time=0.
var _opened=-1.

func _material(code):
 var paint=ShaderMaterial.new()
 paint.shader=Shader.new()
 paint.shader.code=code
 return paint

func _part(mesh,paint):
 var item=MeshInstance3D.new()
 item.mesh=mesh
 item.material_override=paint
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(item)
 return item

func _swarm(mesh,paint,count):
 var instance=MultiMeshInstance3D.new()
 var group=MultiMesh.new()
 group.transform_format=MultiMesh.TRANSFORM_3D
 group.instance_count=count
 group.mesh=mesh
 instance.multimesh=group
 instance.material_override=paint
 instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(instance)
 return group

func build_zone(zone:int):
 _zone=clampi(zone,0,2)
 var water=WATER_COLORS[_zone]
 _sea=_material(WATER)
 _sea.set_shader_parameter("surface_tint",Color(water[0]))
 _sea.set_shader_parameter("blue",Color(water[1]))
 _sea.set_shader_parameter("depth_tint",Color(water[2]))
 _sea.set_shader_parameter("sunshine",water[3])
 var wall=QuadMesh.new()
 wall.size=Vector2(9.12,6.12)
 _part(wall,_sea).position.z=-5.66
 _reef=_material(REEF)
 _reef.set_shader_parameter("haze",Color(water[1]))
 _reef.set_shader_parameter("sunshine",water[3])
 _bed()
 _banks()
 match _zone:
  0:_garden()
  1:_arch()
  2:_ship()
 if not vertices.is_empty():_part(_mesh(),_reef)
 _foam=_swarm(QuadMesh.new(),_material(BUBBLES),24)
 var light=StandardMaterial3D.new()
 light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 light.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 light.albedo_color=Color("dcffea83")
 var bead=SphereMesh.new()
 bead.radial_segments=5
 bead.rings=1
 _plankton=_swarm(bead,light,86)
 animate(0.)

func animate(t:float):
 _last_time=t
 if _opened>=0.:_reveal(t-_opened)
 _sea.set_shader_parameter("clock",t)
 _reef.set_shader_parameter("clock",t)
 for i in _foam.instance_count:
  var stream=i%4
  var age=fposmod(.106*t+.041*sin(i*3.2)*t+i*.728,1.)
  var x=[-3.48,-.66,.79,3.55][stream]+.091*cos(age*10.+stream)+.108*sin(i*4.+age*23.)
  var y=-2.54+age*5.73
  var r=(.087+.052*cos(i*31.))*(.62+age*.68)*smoothstep(0.,.15,age)
  _foam.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),Vector3(x,y,-1.)))
 for i in _plankton.instance_count:
  var x=4.65*cos(i*31.123)+.15*sin(.75*t+i)
  var y=fposmod(t*.083+i*23.03,6.4)-3.2
  var r=.013+.009*cos(i*3.+t)
  _plankton.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),Vector3(x,y,-1.22)))

func _rod(a,z,r,col):
 stamp(1,(a+z)*.5,Vector3(r,a.distance_to(z),r),col,Quaternion(Vector3.UP,a.direction_to(z)).get_euler()*180./PI)

func _stone(p,r,col):
 oval(p.x,p.y,p.z,r.x,r.y,r.z,col,14*sin(p.x*7.),23*p.y,9.)

func _sand(x,z):
 return -2.86-.224*z+.087*cos(x*2.47+z*.85)+.05*sin(z*3.32+x*.83)+.03*x*x

func _bed():
 var tone=Color(["f7d5a0","b4ca89","96858d"][_zone])
 # Carry the high sides of the sand bank past the bottom of the lens.
 for j in 38:
  var z=-4.71+.262*j
  for i in 57:
   var x=(i-28)*.18
   var n=vertices.size()
   vertices.append(Vector3(x,_sand(x,z),z))
   normals.append(Vector3((_sand(x-.04,z)-_sand(x+.04,z))/.08,1.,(_sand(x,z-.04)-_sand(x,z+.04))/.08).normalized())
   colors.append(tone.darkened(.11+.29*smoothstep(1.1,4.6,-z)))
   if i and j:indices.append_array([n-58,n-57,n,n-58,n,n-1])
 for i in 83:
  var x=3.63*sin(i*2.471)
  var z=-2.63+2.91*cos(i*4.97)
  var r=.023+.012*sin(i*3.91)
  oval(x,_sand(x,z)+.006,z,r*1.8,r,r,["f7cca0","698592","9d918f"][i%3])
 for i in 4:
  if _zone==2 and i==3:continue
  var x=[-2.66,-.39,.85,2.46][i]
  var y=_sand(x,.01)+.058
  for k in range(-3,4):
   var a=-k*.3
   oval(x+.074*sin(a),y+.053*cos(a),.024,.029,.108,.051,["ffe1b8","f99b78"][k%2],-rad_to_deg(a))

func _banks():
 var rock=ROCKS[_zone]
 for s in SIDES:
  for i in 6:
   var p=Vector3(s*(2.3+i*.44),-1.87+i*.14,-4.48+.23*i)
   _stone(p,Vector3(.88,.56+.225*cos(i*3.2),.49),rock[1])
   _kelp(p+Vector3.UP*.22,.77+.38*cos(i*2.),3)
  for i in 8:
   var p=Vector3(s*(4.27-.25*sin(i*4.)),-2.46+.32*i,-1.84+.55*cos(i))
   _stone(p,Vector3(.64,.59,.57),rock[i%3])
   _stone(p+Vector3(-s*.338,.159,.214),Vector3(.19,.157,.23),rock[(i+1)%3])
  _kelp(Vector3(4.18*s,-.19,-2.21),2.07 if _zone!=1 else 3.76,6)
  for i in 7:
   var p=Vector3(s*(4.48-.312*i),-2.81+.273*cos(1.54*i),.23)
   _stone(p,Vector3(.51,.45+.094*cos(7.*i),.43),rock[i%2])
   _kelp(p+Vector3.UP*.125,.46+(7-i)*.16,4)
  _kelp(Vector3(4.32*s,-2.19,.62),2.44,6)
  _kelp(Vector3(3.57*s,-2.65,.56),1.46,4)

# A blade has two strips with a raised, pale central vein. The shader sways
# each tip with the current, retaining the direction it grew out of the rock.
func _kelp(p,h,count):
 var tones=GRASS[_zone]
 for k in count:
  var lean=(k-(count-1)*.5)/count
  var phase=7.6*k+p.x
  var length=h*(.86+.216*sin(phase))
  var width=clampf(h*.087,.063,.16)
  for j in 12:
   var t=j/11.
   var r=width*(.09+.91*pow(maxf(0.,sin(t*PI)),.56))
   var center=p+Vector3(lean*t*minf(length,1.43)+.123*sin(t*5.4+phase)*t,length*t,.08*sin(phase)+.042*cos(t*7.+phase))
   for a in [-1,0,1]:
    var n=vertices.size()
    vertices.append(center+Vector3(r*a,0,.036 if a==0 else -.024))
    normals.append(Vector3(.38*a,.44,1.).normalized())
    var tint=Color(tones[0]).lerp(Color(tones[1]),t).lerp(Color(tones[2]),t*t*.78)
    tint=tint.darkened(.12 if a==0 else (.33 if a==1 else .26))
    tint.a=1.-t
    colors.append(tint)
    if j and a!=-1:indices.append_array([n-4,n-1,n,n-4,n,n-3])

func _fan(p,h,col,tip):
 var stem=p
 for i in 4:
  var sign_x=1. if i%2 else -1.
  var next=stem+Vector3(.049*sign_x,.24,.03)*h
  _rod(stem,next,h*(.084-.009*i),col)
  _stone(next,Vector3.ONE*.075*h,col)
  if i<3:
   for s in SIDES:
    var fork=next+Vector3(s*(.198+.043*sign_x*s),.066,.052)*h
    var end=fork+Vector3(.072*s,.205+.047*sign_x*s,.034)*h
    _rod(next,fork,.057*h,col)
    _rod(fork,end,.051*h,col)
    _stone(fork,Vector3.ONE*.057*h,col)
    _stone(end,Vector3.ONE*.057*h,tip)
    var bud=fork+Vector3(.164*s,.054,.023)*h
    _rod(fork,bud,.041*h,col)
    _stone(bud,Vector3.ONE*.049*h,tip)
  stem=next
 _stone(stem,Vector3.ONE*.076*h,tip)

func _sponges(p,factor):
 for i in 6:
  var a=i*2.4
  var start=p+Vector3(.15*cos(a),0,.15*sin(a))*factor
  var r=(.094+.022*sin(3.*i))*factor
  var end=start+Vector3(.177*cos(a),.458+.216*sin(i*6.88),.316+.086*sin(a))*factor
  var axis=start.direction_to(end)
  _rod(start,end,r,"bf4f94")
  _rod(end,end+axis*.051,r*1.18,"ff94a6")
  _rod(end+axis*.047,end+axis*.056,r*.78,"873361")

func _garden():
 for s in SIDES:
  var warm=["fb614c","ffba57"] if s<0 else ["f48d34","ffd668"]
  _fan(Vector3(s*3.92,-.369,-1.12),1.69,warm[0],warm[1])
  _fan(Vector3(s*3.47,-2.42,-1.08),1.28,"ff6878","ffac83")
  _sponges(Vector3(3.79*s,-1.26,-.73),1.35)
  _sponges(Vector3(2.77*s,-2.68,.36),.95)
  for i in 3:
   var p=Vector3(3.79*s,-2.07+.264*i,-.28)
   var w=.616-i*.088
   oval(p.x,p.y,p.z,w,.097,.26,"e5513b",s*12)
   oval(p.x,p.y+.043,p.z,w*.92,.068,.28,"ffbe65",s*12)
 _stone(Vector3(.92,-2.13,-3.17),Vector3(.98,.48,.58),"1c727c")
 _fan(Vector3(.737,-1.91,-3.13),1.018,"ed6749","ffac54")
 _sponges(Vector3(1.32,-2.05,-2.66),.95)
 _kelp(Vector3(1.24,-2.17,-3.71),1.24,4)
 _fan(Vector3(-2.576,-2.39,-.42),.91,"fb7537","ffcc58")

func _arch():
 # Two mossy buttresses support the arch. The arch frames the right fish.
 for i in 15:
  var a=PI*i/14.
  var p=Vector3(1.91+1.89*cos(a),-.006+1.66*sin(a),-3.09-.27*sin(i*2.4))
  var h=.41+.118*cos(i*7.14)
  _stone(p,Vector3(.52,h,.49),"275963")
  _stone(p+Vector3(.03,h*.58,.18),Vector3(.459,.161,.43),"529f54")
  for j in 3:
   var q=p+Vector3((j-1)*.183,h*.63,.42)
   _stone(q,Vector3(.137,.088,.098),"9acc5b")
   for k in 3:
    oval(q.x+(k-1)*.051,q.y+.072,q.z,.022,.086,.02,"c3dc56",25.-25.*k)
  if i%3==0:_kelp(p+Vector3.UP*.19,.72+.047*i,4)
 for i in 9:
  var x=.049+.092*sin(i*3.9)
  _stone(Vector3(x,-.302*i,-3.09),Vector3(.429,.383,.537),"1c5358" if i%3 else "377963")
  if i%3==2:_sponges(Vector3(x+.268,-.302*i,-2.68),.58)
 for s in SIDES:
  _kelp(Vector3(s*3.82,-1.25,-3.61),4.79,7)
  _kelp(Vector3(s*3.708,-2.4,-.47),3.58,7)
  _kelp(Vector3(s*3.066,-2.495,-1.31),1.45,5)
  _fan(Vector3(s*3.858,-1.85,-.17),.881,"e5a732","ffc64e")
  _sponges(Vector3(3.054*s,-2.58,.356),1.04)
 _kelp(Vector3(.77,-2.51,-1.47),1.566,6)
 _kelp(Vector3(-.274,-2.26,-2.21),1.313,4)
 _kelp(Vector3(-3.622,-2.36,-3.57),5.781,4)

func _ship():
 # The stern rests on a projecting ledge. Leave clear water beneath the
 # overhang for the ray, even at the top of its swimming cycle.
 oval(3.66,.297,-3.53,.657,1.108,.76,"273b61",-8)
 oval(3.17,1.103,-3.72,1.16,.304,.612,"203454",7)
 oval(3.46,1.028,-3.079,.706,.468,.45,"283755",13)
 oval(2.986,1.173,-2.968,.671,.183,.38,"3e5174",8)
 _stone(Vector3(3.82,1.16,-2.61),Vector3(.71,.414,.569),"485582")
 for i in 5:
  var x=2.72+.13*i
  oval(x,1.247+.044*i,-2.73,.114,.097+.028*sin(i*4.),.124,"56747e",9)
 _kelp(Vector3(4.02,.896,-2.78),1.46,5)
 _fan(Vector3(3.723,-1.26,-.817),1.426,"af5989","f4a172")
 _fan(Vector3(-3.88,-.574,-1.686),1.43,"ad659e","df89ac")
 _sponges(Vector3(-3.52,-2.39,.37),1.34)
 _part(_mesh(),_reef)
 # Hull planks shorten towards the keel. Leave a gap and broken ribs at aft.
 for i in 6:
  var y=.25-.147*i
  var r=1.927-.0212*i*i
  b(-.182,y,0,2.*r-.454,.139,.709,"864341" if i%2 else "9d5745")
  b(r-.132,y,.072,.38,.14,.68,"93504a",-i*2.66)
  b(-r+.086,y,.164,.26,.126,.459,"aa5d46",i*7.)
 b(-.12,.371,0,4.11,.129,.901,"773e38")
 b(-.12,.419,.438,4.14,.076,.082,BRONZE)
 b(-.116,-.558,0,2.47,.11,.714,"603643")
 for i in 7:
  var x=-1.46+.493*i
  b(x,.032,.397,.084,.684,.081,"6c3544",x*12.)
  oval(x-.049*x,.271,.448,.028,.027,.018,BRONZE)
  if i>4:continue
  tube(x+.248,-.069,.376,.155,.067,BRASS,0,90)
  tube(x+.248,-.069,.408,.115,.036,"122542",0,90)
  tube(x+.248,-.069,.442,.009,.231,BRONZE,90)
  tube(x+.248,-.069,.442,.009,.231,BRONZE)
 for i in 4:
  b(1.324+.202*i,.576,0,.042,.486,.046,"b97951",i*5.)
 b(1.578,.782,0,.832,.046,.052,BRONZE)
 tube(-.986,.912,-.142,.053,1.427,"7e443b",18)
 tube(-1.23,1.126,-.111,.029,1.512,"a66447",96)
 _rod(Vector3(-1.223,1.544,-.158),Vector3(-2.12,.416,0),.017,OAK)
 _rod(Vector3(-1.223,1.544,-.158),Vector3(.751,.416,0),.016,OAK)
 for i in 11:
  var x=-1.794+i*.108
  var h=.438+.146*sin(5.56*i)+.061*cos(1.46*i)
  b(x,1.113-h*.5+(x+1.24)*.098,-.076,.113,h,.022,"e3bd81" if i%2 else "ffdb95",-4.)
 for i in 3:b(.757+.117*i,.663,0,.063,.457-.102*i,.108,"875045",-21.)
 _kelp(Vector3(.364,.427,.421),.332,5)
 _kelp(Vector3(1.679,.402,.423),.218,4)
 for p in [Vector3(-.874,-.301,.428),Vector3(.67,.254,.427),Vector3(1.407,-.153,.418)]:
  for i in 6:
   var x=p.x+.089*sin(i*2.4)
   var y=p.y+.048*cos(i*2.4)
   oval(x,y,p.z,.034,.054,.029,"d6a98e" if i%2 else "949ac4",31*i)
   oval(x,y,p.z+.026,.018,.027,.014,"5e5474",31*i)
 var wreck=_part(_mesh(),_reef)
 wreck.position=Vector3(2.211,1.758,-3.57)
 wreck.rotation.z=.174
 _mooring(wreck.transform*Vector3(-1.46,.271,.482))
 _treasure()

func _mooring(point):
 var foot=Vector3(.148,-.741,-2.718)
 for i in 17:
  var t=i/16.
  var q=point.lerp(foot,t)
  q.x-=.147*sin(PI*t)
  var w=.033 if i%2 else .065
  for s in SIDES:
   tube(q.x+w*s,q.y,q.z,.018,.123,ANCHOR,-8)
   oval(q.x,q.y+.071*s,q.z,w+.012,.021,.025,"977251")
 var a=foot+Vector3.DOWN*.304
 tube(a.x,a.y,a.z,.043,.79,ANCHOR)
 tube(a.x,a.y+.222,a.z,.035,.512,BRONZE,90)
 for s in SIDES:
  _rod(a+Vector3.DOWN*.366,a+Vector3(s*.286,-.218,0),.039,ANCHOR)
  _rod(a+Vector3(s*.286,-.218,0),a+Vector3(s*.374,-.067,0),.041,ANCHOR)
  b(a.x+s*.37,a.y-.071,a.z,.141,.141,.071,BRONZE,36*s)
 _part(_mesh(),_reef)

func chest_position()->Vector2:return Vector2(2.05,-1.99)

func open_chest()->void:
 if _zone!=2 or not _lid or _opened>=0.:return
 _opened=_last_time
 _reveal(0.)

func _treasure():
 var pos=chest_position()
 var pivot=Vector3(pos.x,pos.y,-1.64)
 oval(pos.x,-2.493,-1.622,.69,.137,.4,"394579",3)
 for i in 3:
  b(pos.x,pos.y-.074-i*.142,-1.381,1.125,.137,.559,"aa4e32" if i%2 else "be6530")
 for k in SIDES:
  b(pos.x+.391*k,pos.y-.214,-1.381,.092,.44,.582,BRONZE)
  for j in 2:
   oval(pos.x+.391*k,pos.y-.111-j*.214,-1.081,.026,.026,.022,BRASS)
 for j in 2:
  b(pos.x,pos.y-.026-j*.39,-1.377,1.148,.058,.593,BRASS)
 b(pos.x,pos.y-.124,-1.062,.22,.19,.061,BRONZE)
 oval(pos.x,pos.y-.094,-1.021,.051,.051,.025,"412947")
 b(pos.x,pos.y-.148,-1.015,.051,.084,.034,"412947")
 for i in 28:
  var h=.032+.033*sin(i*31.)
  tube(pos.x+.442*sin(i*4.88),pos.y+h,-1.299+.112*cos(i*35.),.098,.047,BRASS,i*12.)
 _part(_mesh(),_reef)
 # The lid is modelled around its rear hinge, never through the front latch.
 tube(0,.01,.26,.274,1.136,"b15b2e",90)
 for k in SIDES:tube(.391*k,.01,.26,.289,.097,BRASS,90)
 b(0,.026,.263,1.178,.078,.608,BRONZE)
 b(0,.098,.541,.21,.163,.052,BRASS)
 _lid=_part(_mesh(),_reef)
 _lid.position=pivot
 tube(0,0,0,.245,.061,BRONZE,0,90)
 tube(0,0,.038,.22,.048,BRASS,0,90)
 tube(0,0,.062,.186,.019,"fff1af",0,90)
 for i in 12:
  var a=i*TAU/12.
  b(.148*sin(a),.148*cos(a),.079,.012,.037,.017,NAVY,-30.*i)
 for k in SIDES:
  oval(k*.032,k*.078,.084,.037,.094,.023,"ef452d" if k>0 else NAVY,-22)
 oval(0,0,.11,.032,.032,.023,BRONZE)
 _compass=_part(_mesh(),_reef)
 _compass.position=Vector3(pos.x,pos.y,-.784)
 _compass.visible=false
 for i in 12:
  var a=i*TAU/12.
  oval(.36*cos(a),.36*sin(a),0,.064+.03*cos(i*9.),.014,.013,"fff99a",rad_to_deg(a))
 var warm=mat.duplicate()
 warm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _rays=_part(_mesh(),warm)
 _rays.position=_compass.position
 _rays.visible=false

func _reveal(elapsed):
 var lift=smoothstep(.337,.95,elapsed)
 _lid.rotation.x=-1.65*smoothstep(.0,.54,elapsed)
 _compass.visible=lift>.004
 _compass.scale=Vector3.ONE*maxf(.001,lift)
 _compass.position.y=chest_position().y+lift*(.674+.036*cos(2.6*elapsed))
 _rays.visible=lift>.79
 _rays.position.y=_compass.position.y
 _rays.rotation.z=elapsed*.46
 _rays.scale=Vector3.ONE*(.963+.072*cos(5.1*elapsed))
