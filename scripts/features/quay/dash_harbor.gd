extends "res://scripts/features/lights/live_stage.gd"

# Metres map directly to the race chart. The course runs along -Z. Only
# the sea and its wake need per-pixel animation, driven by the race clock.
const SEA="""
shader_type spatial;
render_mode unshaded;
uniform float clock;
uniform bool night;
uniform vec4 hull; // x, z, height and speed
uniform vec2 trail;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec2 p=pos-hull.xy;
 float range=max(0.,-p.y);
 float t=clock;
 float wave=sin(3.8*pos.y+1.4*sin(1.5*pos.x+t)+t*1.8)+.6*sin(6.9*pos.y-1.8*pos.x-t*2.3)+.23*cos(12.*pos.y+2.1*pos.x+t);
 float ripple=sin(pos.y*.93+pos.x*.65+.58*wave+t);
 float bank=smoothstep(7.,11.4,abs(pos.x)+.53*wave);
 float haze=smoothstep(1.,78.,range);
 float shine=abs(pos.x-CAMERA_POSITION_WORLD.x+.42*(range+8.)+.84*wave+.46*ripple);
 float fleck=(1.-smoothstep(0.,3.+.09*range,shine))*smoothstep(.14,1.61,wave);
 float glint=(1.-smoothstep(0.,.73,abs(mod(pos.y+wave*.39,8.)-4.)))*bank;
 vec3 water=mix(vec3(.048,.68,.73),vec3(.14,.51,.71),smoothstep(1.,20.,range));
 if(night)water=mix(vec3(.046,.34,.46),vec3(.076,.18,.37),smoothstep(1.,14.,range));
 water+=vec3(.047,.065,.063)*(.4*ripple+.45*wave);
 water*=1.-bank*.39;
 water+=vec3(1.,.71,.31)*glint*(night?.86:.23);
 if(night){
  float glow=1.-smoothstep(.0,2.45,abs(mod(pos.y+wave*.23,8.)-4.));
  water+=vec3(.64,.38,.12)*glow*smoothstep(5.,11.,abs(pos.x)+.83*wave);
 }
 water+=vec3(.7,.96,1.)*smoothstep(1.28,1.74,wave)*(night?.16:.46);
 water+=vec3(1.,.79,.52)*fleck*.75;
 water=mix(water,night?vec3(.16,.23,.42):vec3(.62,.84,.91),haze);
 float dx=p.x-trail.x*clamp(p.y/max(.1,trail.y),0.,1.);
 float shadow=length(vec2((dx-hull.z*.18)*.81,p.y*.47));
 water*=1.-.55*(1.-smoothstep(.47,1.17+hull.z*.14,shadow))/(1.+.24*hull.z);
 float back=max(0.,p.y);
 float wake=abs(dx)-.83-.37*back+.09*wave;
 float foam=(1.-smoothstep(.02,.42+.09*back,abs(wake)))+.74*(1.-smoothstep(.15,.73+.18*back,abs(dx)))*smoothstep(1.,2.,p.y);
 float strength=smoothstep(.2,16.,hull.w)*(1.-smoothstep(.02,.47,hull.z));
 float jets=1.-smoothstep(.04,.21+.18*max(0.,p.y-1.8),abs(abs(dx)-.49));
 foam+=jets*smoothstep(1.55,2.1,p.y)*(1.-smoothstep(2.1,4.,p.y));
 foam*=smoothstep(-1.,1.,p.y)*(1.-smoothstep(4.,8.,p.y))*strength;
 water=mix(water,night?vec3(.62,.89,1.):vec3(.94,1.,1.),clamp(foam*(.9+.3*wave),0.,1.));
 ALBEDO=water;
}
"""
const SKY="""
shader_type spatial;
render_mode unshaded;
uniform bool night;
varying vec2 at;
void vertex(){at=VERTEX.xy;}
void fragment(){
 vec2 p=at+vec2(0.,24.);
 float h=smoothstep(-5.,42.,p.y);
 vec3 c=mix(vec3(1.,.92,.75),vec3(.18,.71,.95),h);
 if(night){
  c=mix(vec3(.60,.40,.57),vec3(.055,.10,.29),h);
  vec2 cell=floor(p/3.);
  float seed=fract(sin(dot(cell,vec2(4.74,16.13)))*521.);
  float star=length(fract(p/3.)-vec2(seed,.5));
  c+=smoothstep(.83,1.,seed)*(1.-smoothstep(.014,.089,star));
 }
 float r=distance(p,vec2(-57.,19.));
 c=mix(c,vec3(1.,.91,.69),.42*exp(-.007*r*r));
 c=mix(c,vec3(1.,.99,.83),1.-smoothstep(5.6,5.85,r));
 float ridge=5.+2.8*cos(p.x*.16)+1.7*sin(p.x*.33)+.51*sin(p.x*.73);
 c=mix(c,night?vec3(.18,.23,.41):vec3(.54,.76,.81),1.-smoothstep(ridge,ridge+.32,p.y));
 ALBEDO=c;
}
"""
# One material per harbor. Vertex alpha controls the share of lamp light,
# so hundreds of cabin lights do not require separate lights or draws.
const COAT="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool night;
void vertex(){
 vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
 vec3 sun=normalize(vec3(-.58,.92,.42));
 float diffuse=clamp(dot(n,sun)*.65+.45,0.,1.);
 float rim=pow(1.-clamp(abs(dot(n,eye)),0.,1.),3.);
 float spec=pow(max(0.,dot(n,normalize(sun+eye))),26.);
 float depth=max(0.,CAMERA_POSITION_WORLD.z-world.z);
 vec3 base=pow(COLOR.rgb,vec3(.74));
 vec3 paint=base*(vec3(.59,.66,.75)+vec3(.57,.48,.33)*diffuse);
 if(night)paint=base*(vec3(.26,.36,.55)+vec3(.33,.32,.35)*diffuse+.16*(1.-smoothstep(10.,24.,depth)));
 paint+=vec3(.88,.96,1.)*(.095*rim+.19*spec);
 paint=mix(base*1.18,paint,COLOR.a);
 vec3 mist=night?vec3(.18,.23,.41):vec3(.58,.78,.84);
 COLOR.rgb=mix(paint,mist,smoothstep(23.,118.,depth));
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
const IVORY="fff6da"
const RED="ec493b"
const NAVY="193854"
const TEAL="137282"
const GOLD="ffbd32"
const LAMP="ffdc7800"
const SIDES=[-1,1]

func _ink(code,night):
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=code
 mat.set_shader_parameter("night",night)
 return mat

func _sheet(key,mesh,at,code,night):
 var obj=MeshInstance3D.new()
 obj.mesh=mesh
 obj.material_override=_ink(code,night)
 obj.position=at
 room.add_child(obj)
 nodes[key]=obj

func _build(r,night):
 camera.near=.35
 camera.far=350.
 var sky=QuadMesh.new()
 sky.size=Vector2(620,125)
 _sheet("sky",sky,Vector3(0,24,-136),SKY,night)
 var sea=PlaneMesh.new()
 sea.size=Vector2(280,r.FINISH+160.)
 _sheet("sea",sea,Vector3(0,0,-r.FINISH*.5-60.),SEA,night)
 var p=painter()
 p.mat=_ink(COAT,night)
 _boat(p)
 _marks(p,r)
 _coast(p,r,night)
 _finish_party(p,r)
 finish(p)

# Sew the deck, painted chines and rub rails along the same curved bow.
func _panel(p,a,b,c,d,tone,facing=1.):
 var index=p.vertices.size()
 var normal=(b-a).cross(d-a).normalized()*facing
 var color=Color(tone)
 color=color.lerp(color.srgb_to_linear(),.54).darkened(.055)
 for v in [a,b,c,d]:
  p.vertices.append(v)
  p.normals.append(normal)
  p.colors.append(color)
 for i in [0,1,2,2,3,0]:p.indices.append(index+i)

func _boat(p):
 var ribs=[[1.52,.79],[1.42,.96],[1.11,1.0],[-.38,.98],[-1.04,.82],[-1.69,.46],[-2.06,.06]]
 var coat=[NAVY,RED,IVORY,RED,GOLD,IVORY]
 for side in SIDES:
  var prev=[]
  for section in ribs:
   var z=section[0]
   var x=side*section[1]
   var up=.088*maxf(0.,-z-.55)
   var rib=[Vector3(.61*x,-.19,z),Vector3(.86*x,.12+up,z),Vector3(.94*x,.27+up,z),
    Vector3(.96*x,.35+up,z),Vector3(x,.58+up,z),Vector3(x,.64+up,z),Vector3(.90*x,.7+up,z)]
   if prev:
    for i in coat.size():_panel(p,prev[i],rib[i],rib[i+1],prev[i+1],coat[i],side)
    _panel(p,Vector3(0,prev[-1].y,prev[-1].z),prev[-1],rib[-1],Vector3(0,rib[-1].y,z),RED,side)
    _panel(p,Vector3(0,-.19,prev[0].z),Vector3(0,-.19,z),rib[0],prev[0],NAVY,side)
   if side==1 and (not prev or section==ribs[-1]):
    # Close the transom and stem, including the keel exposed during a jump.
    var reflect=Vector3(-1,1,1)
    for i in coat.size():
     _panel(p,rib[i]*reflect,rib[i],rib[i+1],rib[i+1]*reflect,coat[i],-1. if prev else 1.)
   prev=rib
  p.oval(.79*side,.72,.16,.094,.081,1.13,IVORY)
  p.oval(.76*side,.72,1.16,.11,.095,.17,NAVY)
  p.oval(.66*side,.84,1.28,.089,.083,.088,LAMP)
  p.b(.45*side,.75,-1.27,.097,.098,.93,IVORY,0,-side*17,5)
  p.b(.53*side,.736,1.16,.15,.075,.72,IVORY)
  p.oval(.48*side,.83,-.58,.33,.34,.12,"77c9d0",0,-side*32,24)
  p.tube(.66*side,.87,-.42,.038,.52,NAVY,0,28)
  p.oval(.62*side,1.14,-.24,.17,.082,.064,RED)
  p.oval(.62*side,1.15,-.20,.14,.063,.049,"87ddeb")
  # Twin water jets with brass surrounds.
  p.tube(.49*side,.33,1.59,.206,.24,NAVY,0,90)
  p.tube(.49*side,.33,1.74,.155,.095,GOLD,0,90)
  p.tube(.49*side,.33,1.8,.11,.09,"101f37",0,90)
 p.b(0,.45,1.535,.51,.21,.038,NAVY)
 for i in 3:p.b(0,.389+i*.061,1.56,.39,.024,.027,"b3d6d7")
 p.oval(0,.64,1.503,.825,.065,.079,IVORY)
 p.oval(0,.78,-.72,.67,.49,.135,"52b4c9",0,0,26)
 p.oval(0,.74,.08,.75,.13,.85,NAVY)
 p.oval(0,.88,.43,.59,.29,.34,"984733")
 p.oval(0,.96,.48,.56,.19,.31,"cc7640")
 p.oval(0,.83,1.17,.34,.147,.34,IVORY)
 p.oval(0,.94,1.17,.225,.064,.225,"e05932")
 for d in SIDES:
  p.b(.247*d,.927,1.17,.158,.054,.17,RED)
  p.b(0,.927,1.17+.247*d,.17,.054,.158,RED)
 var boat=put("boat",p)
 # A little pilot wearing a striped helmet and a padded life vest.
 p.oval(0,1.17,.085,.365,.433,.28,"f58b30")
 p.oval(0,1.31,.085,.375,.087,.292,IVORY)
 for s in SIDES:
  p.oval(.342*s,1.15,-.085,.147,.158,.31,TEAL,s*-12,s*12,19)
  p.oval(.29*s,1.25,-.39,.132,.13,.115,"ffa775")
  p.b(.21*s,1.19,.308,.058,.31,.054,NAVY,-s*8)
 p.oval(0,1.67,-.015,.426,.398,.39,"ffa674")
 for i in 7:
  var a=(i-3)*.47
  p.oval(.313*sin(a),1.58,.26*cos(a),.173,.185,.156,"623129" if i%2 else "71372d")
 p.oval(0,1.83,0,.511,.415,.48,GOLD)
 # A painted stripe follows the helmet rather than intersecting two shells.
 for i in 12:
  var a=PI*i/12.
  var b=PI*(i+1)/12.
  var v=Vector3(0,1.83+.428*sin(a),.497*cos(a))
  var w=Vector3(0,1.83+.428*sin(b),.497*cos(b))
  var band=Vector3(.084,0,0)
  _panel(p,v-band,v+band,w+band,w-band,IVORY)
 p.oval(0,1.71,-.06,.533,.085,.53,NAVY)
 p.oval(0,1.735,-.375,.49,.094,.41,RED)
 for s in SIDES:
  p.oval(.475*s,1.62,0,.117,.175,.18,TEAL)
  p.oval(.525*s,1.63,0,.105,.118,.12,IVORY)
 put("pilot",p,Vector3.ZERO,boat)
 for i in 32:
  var u=i*.03125
  var size=.049+.071*absf(sin(i*2.1))
  p.oval(.86+u*1.19+.21*cos(36*u),.09+sin(u*PI)*(.18+.67*absf(sin(i*19.))),u*3.64,size,.85*size,size*2.1,"c2f9ff" if i%3 else "f9ffff",0,23,-18)
 put("spray",p)
 copy("spray_left","spray")

func _marks(p,r):
 # Mirror a single pennant, so a strike tips just the near post.
 p.oval(0,0,0,.64,.53,.64,"07985233")
 p.tube(0,.22,0,.611,.157,IVORY)
 p.tube(0,.63,0,.269,.85,"087247")
 p.tube(0,.72,0,.277,.19,IVORY)
 p.tube(0,1.91,0,.094,2.79,NAVY)
 p.oval(0,3.39,0,.167,.167,.167,LAMP)
 p.b(.78,2.55,0,1.63,1.21,.077,"00b95733")
 p.b(.78,3.125,0,1.66,.101,.09,"fff8cc44")
 for t in SIDES:p.b(.74,2.55+.19*t,.059,.69,.174,.081,"ffffff20",t*36)
 p.oval(0,.018,0,.87,.035,.87,"8ff2d9")
 meshes[r.GATE]=p._mesh()
 var ramp=r.RAMP
 p.b(0,.455,2.5,ramp*2,.15,5.099,"ffc72444",0,0,11.75)
 for s in SIDES:
  p.b(s*(ramp-.117),.522,2.5,.227,.17,5.1,"fff6b322",0,0,11.75)
  p.b(s*(ramp-.42),.32,.53,.46,.92,1.04,NAVY)
  for i in 3:
   var z=.71+i*1.53
   _panel(p,Vector3(0,1.066-z*.208,z),Vector3(1.35*s,.91-z*.208,z+.75),
    Vector3(1.35*s,.818-z*.208,z+1.18),Vector3(0,.974-z*.208,z+.43),"b86712",-s)
 meshes[r.WAVE]=p._mesh()
 p.tube(0,.38,0,.39,3.84,"f3232340",90)
 for s in SIDES:
  p.tube(1.15*s,.38,0,.403,.36,IVORY,90)
  p.oval(1.73*s,.43,0,.412,.633,.47,"e72a2855")
  p.tube(1.73*s,.74,0,.381,.19,IVORY)
  p.oval(1.73*s,1.06,0,.17,.17,.17,"ff592e00")
  p.b(0,1.21,.0,.35,1.47,.27,"ed25223a",s*45)
  p.b(0,1.21,.133,.16,1.23,.064,"fffaf225",s*45)
 p.oval(0,.024,0,2.3,.03,.73,"8ee9dc")
 meshes[r.BOOM]=p._mesh()
 for i in r.COURSE.size():
  var mark=r.COURSE[i]
  var at=Vector3(mark[1],0,-mark[0])
  if mark[2]==r.GATE:
   var gate=Node3D.new()
   room.add_child(gate)
   gate.position=at
   nodes[i]=gate
   for side in SIDES:
    var post=copy(Vector2i(side,-i-1),r.GATE,Vector3(side*r.POST,0,0),gate)
    post.scale.x=side
  else:copy(i,mark[2],at)
 for s in SIDES:
  p.tube(9.57*s,3.8,0,.37,8.3,"ef4e3a")
  for y in 5:p.tube(9.57*s,.8+1.49*y,0,.383,.55,IVORY)
  p.oval(9.57*s,8.,0,.56,.56,.56,LAMP)
  for y in 3:p.b(s*8.38,5.95+.74*y,.025,1.37,.27,.19,GOLD)
 p.b(0,6.42,0,19.2,1.94,.39,NAVY)
 for i in 30:
  for j in 2:
   if (i+j)%2==0:p.b((i-14.5)*.5,6.17+.5*j,.2,.5,.5,.079,"fffdf36a")
  p.oval((i-14.5)*.5,7.17,.23,.102,.102,.102,LAMP)
 put("finish",p,Vector3(0,0,-r.FINISH))

func _finish_party(p,r):
 # Small groups on the boardwalk, between pairs of lamps.
 for i in 3:
  var jersey=[TEAL,"e44f52","7954a4"][i]
  var hat=[GOLD,"4f9eda","f5788a"][i]
  var skin=["ffd2a0","d7956a","ffbd8f"][i]
  for s in SIDES:
   p.oval(.122*s,.29,0,.104,.26,.103,NAVY)
   p.oval(.13*s,.091,.045,.122,.092,.168,IVORY)
   p.oval(.284*s,.781,0,.097,.254,.108,jersey,-s*34)
   p.oval(.427*s,1.018,.016,.099,.11,.103,skin)
  p.oval(0,.62,0,.243,.312,.223,jersey)
  p.oval(0,.691,0,.251,.061,.228,IVORY)
  p.oval(0,1.149,-.065,.358,.365,.33,"543336")
  p.oval(0,1.106,.045,.334,.322,.312,skin)
  for s in SIDES:
   p.oval(.116*s,1.126,.334,.039,.059,.03,NAVY)
   p.oval(.116*s-.009,1.144,.36,.013,.016,.011,IVORY)
   p.oval(.192*s,1.044,.29,.055,.024,.025,"f58a75")
  p.oval(0,1.013,.345,.051,.032,.018,"ad4c3d")
  p.oval(0,1.337,0,.379,.252,.37,hat)
  p.oval(0,1.295,.218,.339,.046,.299,hat)
  p.oval(0,1.593,0,.079,.068,.079,IVORY)
  meshes["fan"+str(i)]=p._mesh()
 for side in SIDES:
  for i in 6:
   for j in 3:
    var at=Vector3(11.71*side,.95,16.-r.FINISH-8.*i+1.35*(j-1))
    var fan=copy(Vector3i(side,i,j),"fan"+str((i+j+side+1)%3),at)
    fan.rotation.y=-side*(1.+.22*sin(i+j))
    fan.rotation.z=.09*cos(i-j)
    fan.scale*=.89+.15*sin(i*2+j*4)
    fan.visibility_range_end=62.
  for i in 56:
   var color=["ffb62533","ff507344","70edff44","fff3ce44"][i%4]
   p.b(3.4*sin(9.6*i),3.28*cos(8.4*i+side),1.87*sin(i*4.9),.095,.214,.022,color,31*i,67*i)
  put("burst"+str(side),p)

func _tree(p,x,z,scale_value):
 p.oval(x,1.024,z,1.42,.015,1.08,"bb995e")
 p.tube(x,1.98,z,.23,2.76,"72412a")
 for i in 3:
  p.oval(x+.64*cos(i*2.),2.62+i*.68,z+.51*sin(i*2.),1.24,1.32*scale_value,1.23,["197363","3b9a59","8cc24f"][i])

func _house(p,x,z,w,color,roof,night):
 p.b(x,3.21,z,w,4.64,5.6,color)
 p.b(x,3.68,z,w+.18,.19,5.88,IVORY)
 # The sunny end walls face the oncoming boats.
 var pane=LAMP if night else "326080"
 p.b(x,2.21,z+2.83,1.47,2.52,.19,IVORY)
 p.b(x,2.12,z+2.94,1.22,2.28,.12,roof)
 p.oval(x,2.7,z+3.01,.33,.33,.044,IVORY)
 p.oval(x,2.7,z+3.04,.24,.24,.036,pane)
 p.b(x,1.12,z+3.03,1.9,.26,.72,"bb8b68")
 p.b(x,4.66,z+2.91,1.5,1.06,.17,IVORY)
 p.b(x,4.66,z+3.02,1.28,.91,.13,pane)
 p.b(x,4.66,z+3.10,.07,.94,.06,IVORY)
 for i in 3:p.b(x,5.83+.57*i,z,w,.67,4.14-i*1.55,color)
 for s in SIDES:
  p.b(x,6.32,z+s*1.45,w+.52,.43,3.65,roof,0,0,s*29)
  var u=x+w*.282*s
  for y in [2.52,4.66]:
   p.b(u,y,z+2.86,1.29,1.23,.19,IVORY)
   p.b(u,y,z+2.98,1.,1.,.095,pane)
   p.b(u,y,z+3.04,.074,1.11,.06,IVORY)
   p.b(u,y-.61,z+3.,1.44,.17,.41,roof)
  p.b(u,1.89,z+3.16,1.3,.24,.36,"af613a")
  for i in 4:
   p.oval(u-.47+.315*i,2.08,z+3.19,.255,.157,.185,"488554")
   p.oval(u-.47+.315*i,2.19,z+3.26,.115,.112,.109,GOLD if i%2 else "ec6459")
  for floor_y in [2.4,4.68]:
   for bay in 3:
    var depth=z+(bay-1)*1.74
    p.b(x+s*(w*.5+.04),floor_y,depth,.129,1.23,1.21,IVORY)
    p.b(x+s*(w*.5+.087),floor_y,depth,.153,1.03,1.,LAMP if night else "416585")
    p.b(x+s*(w*.5+.19),floor_y,depth,.083,1.09,.078,IVORY)
 for i in 11:
  p.b(x-w*.5-.63,3.37,z+(i-5)*.48,1.68,.19,.48,roof if i%2 else IVORY,14)
  p.oval(x-w*.5-1.42,3.125,z+(i-5)*.48,.115,.164,.251,roof if i%2 else IVORY)
 p.tube(x+.78,7.1,z-.92,.42,1.58,roof)

func _sailboat(p,x,z,col):
 p.oval(x,.37,z,3.68,.85,1.42,NAVY)
 p.oval(x,.61,z,3.69,.77,1.43,IVORY)
 p.oval(x,.95,z,3.15,.58,1.35,col)
 p.tube(x,5.1,z,.099,8.73,"815442")
 p.b(x-.78,1.83,z,4.8,.16,.18,"774739")
 for s in SIDES:
  var top=8.7 if s<0 else 6.8
  _panel(p,Vector3(x+.14*s,2,z),Vector3(x+2.95*s,2,z),Vector3(x+.36*s,top,z),Vector3(x+.14*s,top,z),IVORY if s<0 else col)
 p.b(x+.75,9.05,z,1.52,.67,.073,col)
 for i in 5:
  p.tube(x+(i-2)*1.02,.97,z+1.37-.067*(i-2)*(i-2),.157,.075,NAVY,0,90)

func _lighthouse(p,x,z):
 p.oval(x,.13,z,5.67,2.08,6.5,"827361")
 p.oval(x,1.47,z,4.78,.91,5.58,"78b456")
 for i in 5:
  var r=2.23-i*.17
  p.tube(x,3.41+i*2.11,z,r,2.13,IVORY if i%2==0 else RED)
  p.tube(x,3.27+i*2.11,z+r,.27,.16,NAVY,0,90)
 p.tube(x,12.88,z,2.08,.44,NAVY)
 p.tube(x,13.91,z,1.34,1.74,LAMP)
 for i in 8:p.tube(x+1.34*cos(i*PI/4),13.91,z+1.34*sin(i*PI/4),.076,1.81,NAVY)
 p.oval(x,14.7,z,1.94,1.36,1.94,RED)
 p.tube(x,16.2,z,.12,2.11,NAVY)
 p.b(x+.93,16.64,z,1.85,.79,.071,RED)

func _coast(p,r,night):
 # Half a dozen reusable, batched sections alternate on opposite shores.
 for style in 6:
  for i in 4:
   var z=i*8.-12.
   p.tube(9.51,.23,z,.11,8.03,"f4dab0",0,90)
   p.oval(9.51,.26,z,.338,.365,.46,"ed753f")
   p.tube(9.51,.33,z,.339,.13,IVORY)
   p.b(11.06,.33,z,.51,1.57,.53,"5c4139")
   p.b(11.06,.89,z,.54,.12,.57,"ebbc65")
   p.tube(11.32,1.,z,.19,2.7,"654234")
   p.tube(11.32,2.38,z,.249,.21,NAVY)
   p.oval(11.32,2.68,z,.33,.36,.33,LAMP)
   p.tube(11.32,3.01,z,.392,.12,TEAL)
  p.b(11.66,.73,0,1.83,.43,32.,"c78d60")
  p.b(10.85,1.,0,.189,.18,32.,IVORY)
  if style in [0,3,5]:
   p.b(21.94,.22,0,19.31,1.38,32.,"ce9b76")
   p.b(21.94,.89,0,19.31,.25,32.,"e6cd9b")
   var paint=["f8d6a4","eab68a","ace0d2","c2e8df","f9b670","f9d499"]
   var shades=["bd4438","32758c","ed7441","318191","cb583b","477ca4"]
   _house(p,19.,-7.,7.7,paint[style],shades[style],night)
   _house(p,18.,5.,6.,paint[(style+2)%6],shades[(style+2)%6],night)
   for i in 4:_tree(p,13.78,[-13.,-1.,10.,14.][i],1.+.29*(i%2))
  elif style==2:
   _lighthouse(p,19.,-1.)
   for i in 5:p.oval(14.6+i*1.67,.2,6.+sin(i*2.3)*2.,1.92,1.22,1.56,"9c8876")
  else:
   _sailboat(p,16.78,4.,RED if style==1 else "ffbe49")
   _sailboat(p,21.44,-8.,TEAL)
  p.oval(34.,-.36,0,10.35,6.+style*1.86,18.3,"639d84")
  meshes["shore"+str(style)]=p._mesh()
 for i in int(r.FINISH/32)+5:
  for s in SIDES:
   var style=([1,2,0,4,5,3] if s<0 else [0,4,5,1,3,2])[i%6]
   var block=copy(Vector2i(s,i),"shore"+str(style),Vector3(0,0,-i*32.))
   block.scale.x=s
   block.visibility_range_end=144.
 for i in 9:
  for j in 5:
   var n=i*5+j
   p.oval(-117.+28.*i+5.2*j,17.+11.*sin(i*2.)+absf(3.*cos(n)),-3.9*sin(n),7.,3.+2.*cos(2.4*n),5.4,"fffbed")
 put("clouds",p,Vector3(0,0,-96.))

func _drive(r):
 var t=r.elapsed
 var d=r.distance
 var h=r.height()
 var turn=r.vx/10.7
 var speed=clampf(r.speed/20.,0.,1.)
 var flight=(d-r.lift_at)/r.FLIGHT
 var landed=maxf(0.,flight-1.)
 var splash=1.-smoothstep(0.,.38,landed) if flight>=1. else 0.
 var boat=nodes.boat
 boat.position=Vector3(r.x,h+.037*sin(t*8.)-.11*splash*sin(landed*19.),-d)
 boat.rotation.y=-turn*.35
 boat.rotation.z=-turn*.177+.051*r.hit*sin(t*49.)
 boat.rotation.x=.028*speed+.014*sin(t*9.)
 if flight<1.:boat.rotation.x+=.24-.52*flight
 elif h>0.:boat.rotation.x+=.21*smoothstep(0.,.4,h)
 else:boat.rotation.x+=splash*(-.28*cos(landed*17.))
 nodes.pilot.rotation.z=-turn*.081
 nodes.pilot.rotation.x=-speed*.049+.055*r.hit
 var trail=r.trail[-1]
 var line=Vector2(trail.x-r.x,d-trail.y)
 var sea=nodes.sea.material_override
 sea.set_shader_parameter("clock",t)
 sea.set_shader_parameter("hull",Vector4(r.x,-d,h,r.speed))
 sea.set_shader_parameter("trail",line)
 for s in SIDES:
  var spray=nodes.spray if s>0 else nodes.spray_left
  spray.visible=h<.61 and r.speed>1.
  spray.position=Vector3(r.x,0,-d)
  spray.rotation.y=atan2(line.x,maxf(1.,line.y))
  var force=(.78*speed+r.hit+splash*1.45)*(1.-smoothstep(0.,.62,h))
  spray.scale=Vector3(s*(1.+.08*sin(24.*t+s)),maxf(.001,force*(.99+.27*sin(29.*t+s))),1.+.13*cos(21.*t+s))
 # Follow the hull without inheriting roll or landing jolts. Ease from
 # the dock pose to the chase angle over the first seconds of play.
 var dock=1.-smoothstep(0.,1.4,t)
 camera.fov=51.+speed*2.+smoothstep(0.,.63,r.boost)*(1.-smoothstep(1.34,1.7,r.boost))*2.
 camera.position=Vector3(.81*r.x+2.61*dock,4.17+.71*h-.37*dock,7.91-d+.73*dock)
 camera.rotation_degrees=Vector3(-15.5-dock*1.4-.52*h,12.8*dock,0.)
 nodes.sky.position.z=-136.-d
 nodes.clouds.position.z=-96.-d
 # The two paper bursts follow the race clock, including pause and replay.
 var u=clampf(1.-(r.FINISH-d)/10.,0.,1.)
 for side in SIDES:
  var burst=nodes["burst"+str(side)]
  burst.visible=u>0.
  if burst.visible:
   burst.position=Vector3(side*(9.4-4.1*u),.7+u*(6.-2.8*u),-r.FINISH-u)
   burst.scale=Vector3.ONE*(.11+.89*u)
   burst.rotation.z=side*u*.77
 for i in r.COURSE.size():
  var mark=r.COURSE[i]
  var obj=nodes[i]
  obj.visible=mark[0]>=d-11. and mark[0]<=d+106.
  if obj.visible and mark[2]!=r.WAVE:
   obj.position.y=.05*sin(t*3.7+i)
   obj.rotation.z=.019*sin(t*3.+i)
   # The bow pushes flexible posts forward before the cockpit reaches
   # the scoring plane. Passed floats then duck under the chase lens.
   var past=d-mark[0]
   var sink=smoothstep(1.3,4.5,past)
   var bow=smoothstep(-2.2,-.1,past)
   if mark[2]==r.GATE:
    for side in SIDES:
     var post=nodes[Vector2i(side,-i-1)]
     var gap=absf(mark[1]+post.position.x-r.x)
     var flex=bow*(1.-smoothstep(1.12,1.96,gap))
     post.rotation.x=-1.28*maxf(flex,sink)
     post.position.y=-sink*2.-flex*.32
   else:
    var dip=bow*(1.-smoothstep(r.BLOCK,r.BLOCK+.45,absf(mark[1]-r.x)))
    obj.position.y-=maxf(sink,dip)*1.88
    obj.rotation.x=-.41*dip

func render(h,race):
 var state=h.s
 var minute=state.time if state!=null and "time" in state else 720
 var night=minute>=1170 or minute<360
 if begin(night,Rect2(0,0,1000,450)):_build(race,night)
 _drive(race)
 paint(h)
