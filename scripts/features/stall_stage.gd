extends RefCounted
# Two reusable layers: the coast never needs rebuilding as customers change,
# and each piece of static woodwork is stamped into a single colour mesh.
const Modeling=preload("res://scripts/features/decor_room.gd")
const Actors=preload("res://scripts/features/story_stage.gd")
const WIDTH=660
const HEIGHT=500
const WHITE="fff3cd"
const WOOD="a95734"
const OAK="df9350"
const BARK="6d3930"
const GOLD="ffb334"
const SEA="156e79"
const INK="203e50"
const LEAF="3f9c55"
const THEMES={
 "coral":["ee4f42","b93739","142f46","ffc04d"],
 "mint":["23b69c","107471","14424b","ff8458"],
 "lemon":["ffba22","e27120","205269","28bdad"]}
const SKY="""
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
 ALBEDO=mix(vec3(.075,.52,.91),vec3(.83,.98,1.),smoothstep(.18,.85,UV.y));
}
"""
const WATER="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock=0.;
float noise(vec2 p){
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
void fragment(){
 vec2 point=UV*vec2(48.,40.);
 float distance=1.-UV.y;
 vec3 color=mix(vec3(.015,.78,.71),vec3(.014,.29,.64),smoothstep(0.,1.,distance));
 float row=floor(point.y*3.);
 float shift=noise(vec2(23.5,row));
 vec2 p=vec2(point.x+3.*shift+.19*sin(row+clock*.87),point.y*3.);
 float band=noise(floor(p));
 float sparkle=smoothstep(.04,.13,fract(p.x))*(1.-smoothstep(.76,.92,fract(p.x)));
 sparkle*=.5+.5*cos(1.64*clock+row+band*14.);
 color+=vec3(.025,.086,.086)*band;
 float foam=step(.76,band)*step(abs(fract(p.y)-.48),.21)*sparkle*.78;
 ALBEDO=mix(color,vec3(.94,1.,.96),foam);
}
"""
var viewport
var p
var art=Actors.new()
var stall
var frame
var sea
var boats=[]
var birds=[]
var fronds
var alex
var ruby
var customer
var tier=0
var palette=""
var visitor=-1
var cheers=false
var clock=0.
var age=0.
var elapsed=0.
var ribbons=[]
var flags=[]
var glints=[]

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 art.release()
 p=null
 stall=null
 frame=null
 sea=null
 fronds=null
 alex=null
 ruby=null
 customer=null
 boats.clear()
 birds.clear()
 flags.clear()
 glints.clear()
 ribbons.clear()
 tier=0
 palette=""
 visitor=-1
 cheers=false
 clock=0.
 age=0.
 elapsed=0.

func _group(parent,pos=Vector3.ZERO):
 var part=Node3D.new()
 parent.add_child(part)
 part.position=pos
 return part

func _paint(parent,pos=Vector3.ZERO,cast=true):
 var obj=MeshInstance3D.new()
 obj.mesh=p._mesh()
 parent.add_child(obj)
 obj.position=pos
 if not cast:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return obj

func _plane(pos,dims,code,flat):
 var face=MeshInstance3D.new()
 face.mesh=QuadMesh.new()
 face.mesh.size=dims
 if flat:face.rotation.x=-PI*.5
 face.position=pos
 var m=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code=code
 face.material_override=m
 face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 p.add_child(face)
 return m

func _build(g):
 viewport=SubViewport.new()
 viewport.size=Vector2i(WIDTH,HEIGHT)
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 p=Modeling.new()
 viewport.add_child(p)
 p._primitives()
 p.mat.albedo_color=Color(.932,.958,.959)
 p.add_child(p.camera)
 p.camera.current=true
 p.camera.near=.1
 p.camera.far=61
 var sky=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("afedff")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fffbf8")
 env.ambient_light_energy=.54
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 sky.environment=env
 viewport.add_child(sky)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-39,-32,0)
 sun.light_color=Color("fff2d4")
 sun.light_energy=.38
 sun.shadow_enabled=true
 sun.shadow_opacity=.47
 sun.shadow_bias=.045
 sun.shadow_normal_bias=1.28
 sun.directional_shadow_max_distance=13.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 viewport.add_child(sun)
 var back=DirectionalLight3D.new()
 back.rotation_degrees=Vector3(-30,143,0)
 back.light_color=Color("ffe4ba")
 back.light_energy=.24
 viewport.add_child(back)
 art.shade=Shader.new()
 art.shade.code=Actors.ACTION_SHADER
 art.normal=art._shader_material()
 art.fog=art._shader_material(.17)
 _coast(g)
 _boardwalk()
 _palm()
 _border()
 _party()
 stall=_group(p)
 art.scene=stall
 alex=art._person(g,0)
 ruby=art._person(g,16)
 alex.base=Vector3(-.488,.084,.015)
 ruby.base=Vector3(.471,.212,.041)
 alex.node.scale=Vector3.ONE*1.036
 ruby.node.scale=Vector3.ONE*.94

func _coast(g):
 _plane(Vector3(0,4,-41),Vector2(61,15),SKY,false)
 sea=_plane(Vector3(0,-.46,-19.6),Vector2(48,40),WATER,true)
 for cloud in [[-10.65,2.91,1.12],[-4.91,3.62,.73],[1.15,3.06,1.06],[7.15,2.57,1.21],[11.95,4.79,1.08]]:
  var x=cloud[0]
  var y=cloud[1]
  var s=cloud[2]
  for tuft in [[0.,.0,2.82,.42],[-.84,.34,.94,.79],[.19,.56,1.23,1.02],[1.11,.33,.78,.74]]:
   p.oval(x+tuft[0]*s,y+tuft[1]*s,-27,tuft[2]*s,tuft[3]*s,.76,"fafdf7")
 # A row of headlands and a small whitewashed lighthouse offshore.
 for i in 17:
  var x=(i-8)*2.2
  var h=.64+absf(sin(i*.94))*.84
  p.oval(x,-.62,-29,3.,h,2.2,"84c5cd" if i%3==1 else "74b6c2")
 for s in [-1,1]:
  p.oval(s*8.3,-.6,-18,2.81,.862,1.5,"469da4")
  p.oval(s*9.,-.44,-17,1.23,1.302,.93,"50ab97")
  p.oval(s*7.75,-.46,-17.3,1.28,.81,.96,"76bd85")
 var bx=7.27
 p.tapered(bx,1.05,-16.7,.35,1.5,WHITE)
 p.tube(bx,1.23,-16.7,.304,.33,"df5038")
 p.tube(bx,1.84,-16.7,.371,.119,INK)
 p.tube(bx,2.094,-16.7,.234,.403,GOLD)
 p.tapered(bx,2.387,-16.7,.364,.21,"e45440")
 p.tube(bx,2.57,-16.7,.048,.32,INK)
 _paint(p,Vector3.ZERO,false)
 for row in [[3.45,-6.32,.423],[-3.89,-10.37,.361],[6.68,-13.9,.268]]:
  var boat=g.model("sailboat",p,Vector3(row[0],-.41,row[1]),row[2],.22)
  art._tint(boat,art.fog)
  boats.append([boat,row[0],row[2]])
 for i in 4:
  var gull=_group(p)
  p.oval(0,0,0,.102,.068,.267,"fffdf4")
  p.oval(0,.015,.194,.101,.092,.115,"fffdf4")
  p.b(0,.006,.313,.054,.057,.12,"e59324")
  _paint(gull,Vector3.ZERO,false)
  for s in [-1,1]:
   p.oval(.185*s,.068,0,.246,.037,.105,WHITE,s*19)
   p.oval(.53*s,.097,-.026,.182,.027,.072,INK,-s*14)
   p.oval(.398*s,.124,-.033,.145,.029,.083,WHITE,-s*4)
   _paint(gull,Vector3.ZERO,false)
  birds.append(gull)

func _boardwalk():
 p.b(0,-.152,0,8,.174,3.91,"804835")
 for j in 10:
  var z=1.737-j*.387
  var w=3.9+.48*(j%4)
  for s in [-1,1]:
   p.b((w-3.99)*.5+s*2.,-.039,z,3.994,.078,.374,["d48a4d","e6aa66","d59153","e3a667"][(j+int(s))%4])
   p.tube(s*1.87,.002,z+.12,.017,.007,"ab704b")
   p.b(s*1.79,.001,z-.109,.437+.184*(j%3),.004,.014,"cb8855")
 for i in 6:
  var x=(i-2.5)*1.052
  p.tube(x,.036,-1.642,.107,1.31,"975537")
  p.tube(x,.702,-1.642,.112,.024,"ffe0a1")
  for j in 3:p.tube(x,.58-.043*j,-1.642,.119,.037,"f2be78")
  if i==5:continue
  for j in 8:
   var t=(j+.5)/8.
   p.b(x+1.052*t,.553-.174*sin(t*PI),-1.642,.154,.036,.056,WHITE,-26*cos(t*PI))
 _paint(p)

func _palm():
 for k in 10:
  var x=-3.22+.68*k/9.+.23*sin(.21*k)
  var radius=.198-.008*k
  var tilt=-rad_to_deg(atan((.68/9.+.0483*cos(.21*k))/.28))
  p.stamp(3,Vector3(x,.075+k*.28,-2.11),Vector3(radius,.352,radius),"a36a36" if k%2 else "ba8047",Vector3(0,0,tilt))
  p.tube(x-.113*sin(deg_to_rad(tilt)),.18+k*.28,-2.11,radius*.80,.035,"80502c",tilt)
 _paint(p)
 for i in 10:
  var a=TAU*i/10
  var rise=.18+.11*(i%3)
  var color=["178763","59b842","3ca04c","8dca4f"][i%4]
  for j in 4:
   var dist=.142+j*.345
   var y=rise*sin(dist*2.54)-dist*dist*.155
   var pitch=rad_to_deg(atan(.31*dist-rise*2.54*cos(dist*2.54)))
   p.oval(sin(a)*dist,y,cos(a)*dist,[.131,.278,.208,.127][j],.065,.345,color,9,rad_to_deg(a),pitch)
 for j in 3:p.oval((j-1)*.161,-.182+.054*(j%2),.112,.132,.167,.157,"af732d")
 fronds=_paint(p,Vector3(-2.39,2.748,-2.11))

func _border():
 # Sea hibiscus and waxy leaves just inside the lower frame.
 for s in [-1,1]:
  p.b(1.91*s,.036,1.674,.565,.147,.409,"743a2f")
  p.b(1.91*s,.102,1.849,.632,.087,.071,OAK)
  p.b(1.91*s,.064,1.861,.654,.049,.081,WOOD)
  for k in 10:
   var x=(1.67+.047*k)*s
   var y=.18+.077*sin(k*1.55)
   var z=1.7+.107*sin(k*1.15)
   var r=31.*cos(k*1.28)
   p.oval(x,y,z,.083,.284,.068,["177461","459942","86c049"][k%3],r,15,-8)
   if k==2 or k==6:
    var fx=x-.164*sin(deg_to_rad(r))
    for j in 5:
     var a=TAU*j/5.
     p.oval(fx+.066*cos(a),y+.186+.066*sin(a),z+.072,.055,.059,.041,"fb8554" if k==6 else "fff5cf")
    p.oval(fx,y+.186,z+.111,.05,.047,.033,GOLD)
 _paint(p,Vector3.ZERO,false)

func _party():
 for i in 24:
  var bit=art._shape(p,0,Vector3.ZERO,Vector3(.046,.088,.013),Actors.GLINT[i%5],true)
  ribbons.append(bit)
 for i in 7:
  var star=_group(p)
  for j in 2:
   var ray=art._shape(star,2,Vector3.ZERO,Vector3(.015,.089,.014),"fff8a4",true)
   ray.rotation.z=.5*PI*j
  glints.append(star)

func _wheel(x,z):
 for row in [[.262,.117,INK],[.219,.125,"ed933d"],[.19,.132,WHITE],[.161,.136,"8d5436"]]:
  p.tube(x,.266,z,row[0],row[1],row[2],0,90)
 for j in 4:p.b(x,.266,z+.075,.334,.032,.037,"f9c772",45*j)
 p.tube(x,.266,z+.092,.076,.092,INK,0,90)
 p.tube(x,.266,z+.145,.045,.021,GOLD,0,90)

func _panel(g,c,w):
 var y=.51 if tier==1 else .44
 var z=.966
 p.b(0,y,z,.94,.343,.065,BARK)
 p.b(0,y,z+.029,.914,.32,.056,GOLD)
 p.b(0,y,z+.054,.886,.293,.043,c[2])
 for s in [-1,1]:
  for row in [[.166,.043,BARK],[.156,.063,GOLD],[.143,.078,c[2]]]:
   p.tube(.449*s,y,z+row[1]-.037,row[0],.074,row[2],0,90)
  p.tube(.523*s,y,z+.081,.024,.033,GOLD,0,90)
 var nameplate=Label3D.new()
 nameplate.font=g.FONT
 nameplate.font_size=70
 nameplate.text="RUBY'S"
 nameplate.outline_size=3
 nameplate.outline_modulate=Color("fff5d4")
 nameplate.modulate=Color("fff5d4")
 nameplate.pixel_size=.00353
 nameplate.position=Vector3(0,y,z+.089)
 nameplate.shaded=false
 frame.add_child(nameplate)
 if tier==1:return
 # A tiny sun and two leaves carved into the side rails.
 for s in [-1,1]:
  var x=s*(w-.325)
  p.tube(x,.433,.948,.182,.036,BARK,0,90)
  p.tube(x,.433,.975,.165,.043,WHITE,0,90)
  p.tube(x,.433,1.,.111,.026,c[3],0,90)
  p.oval(x+.056,.538,1.021,.073,.031,.016,LEAF,41)
  p.oval(x-.045,.459,1.024,.022,.034,.012,WHITE,-27)

func _awning(c,w):
 var n=9 if tier==1 else 11
 var y=2.381 if tier==1 else 2.417
 var width=w+.18
 var stripe=width*2./n
 for i in n:
  var x=(i-(n-1)*.5)*stripe
  var hue=WHITE if i%2 else c[0]
  # The hem, not just a texture, follows the slope of the cloth.
  p.b(x,y+.116,.461,stripe,.068,.978,hue,0,0,15)
  p.b(x,y+.113,-.432,stripe,.068,.923,hue,0,0,-16)
  p.b(x,y-.033,.932,stripe,.142,.079,hue)
  p.tube(x,y-.094,.932,stripe*.495,.077,hue,0,90)
  if tier>=2:
   p.tube(x,y-.089,.935,stripe*.498,.084,"f9b64d",0,90)
   p.tube(x,y-.077,.951,stripe*.492,.071,hue,0,90)
 p.b(0,y+.24,.007,width*2+.044,.088,.123,c[1])
 for s in [-1,1]:
  var x=s*(w-.104)
  var r=.044 if tier==1 else .063
  p.b(x,1.373,.385,r*2,2.06,r*2,WOOD if tier==1 else c[2])
  p.b(x,.866,.385,r*2.73,.147,r*2.73,GOLD)
  p.b(x,2.073,.385,r*2.72,.079,r*2.72,OAK)
  if tier>=2:
   p.b(x,1.22,-.664,r*2.14,2.42,r*2.14,OAK)
   p.b(x,1.444,-.664,r*2.14,.224,r*2.14,c[0])
   p.b(x-.096*s,2.178,.38,.095,.462,.096,OAK,40*s)
   p.oval(x,2.693,0,.076,.089,.076,GOLD)
   for j in 2:
    var z=.164+.387*j
    p.tube(x,2.061,z,.013,.342,WOOD)
    p.tube(x,1.952,z,.051,.075,c[2])
    p.oval(x,1.876,z,.066,.082,.066,"fff6a1")
 if tier==3:
  # The pavilion has a second tier, brass finials and two fluttering pennants.
  p.b(0,2.637,-.085,1.51,.194,.706,c[2])
  p.b(0,2.718,-.085,1.62,.055,.779,GOLD)
  p.b(0,2.784,-.085,1.71,.09,.88,c[1])
  for j in range(-4,5):
   p.tube(.16*j,2.64,.271,.036,.043,"fff5ac",0,90)
  for row in [[.224,.347,c[2]],[.201,.382,GOLD],[.183,.404,WHITE]]:
   p.tube(0,2.779,row[1],row[0],.049,row[2],0,90)
  for j in 8:p.b(0,2.78,.435,.257,.025,.019,"ff982b",22.5*j)
  p.tube(0,2.78,.455,.094,.041,"ff9c26",0,90)
  p.tube(0,2.78,.478,.079,.024,"ffda29",0,90)
  for s in [-1,1]:
   var x=s*(w-.206)
   p.tube(x,2.683,.019,.021,.435,OAK)
   p.oval(x,2.919,.019,.039,.039,.039,GOLD)

func _woodwork(g,c,w):
 # The cart becomes a freestanding counter, then a nautical shopfront.
 var base=.272 if tier==1 else .039
 p.b(0,(.78+base)/2.,.64,2*w-.147,.78-base,.568,c[1])
 for j in 15:
  p.b((j-7)*(2*w-.158)/15.,(.78+base)*.5,.918,(2*w-.158)/15.-.008,.75-base,.042,c[0] if tier<3 else c[2])
 p.b(0,base+.021,.654,2*w-.032,.082,.641,OAK)
 p.b(0,.697,.659,2*w,.069,.665,WOOD)
 p.b(0,.742,.659,2*w+.06,.04,.701,GOLD)
 p.b(0,.794,.65,2*w+.102,.077,.743,"e4a363")
 p.b(0,.826,.646,2*w+.106,.022,.752,"f9ca87")
 for s in [-1,1]:
  var x=(w-.106)*s
  p.b(x,(.74+base)*.5,.922,.084,.743-base,.091,WHITE)
  if tier==1:_wheel((w-.262)*s,.971)
  else:
   p.b(x,.413,.638,.124,.808,.719,c[2])
   p.b(x,.125,.638,.159,.129,.735,WHITE)
 if tier==1:
  p.b(-w-.152,.612,.661,.433,.061,.057,WOOD,12)
  p.tube(-w-.366,.559,.661,.045,.432,INK,0,90)
 elif tier==2:
  p.b(0,.144,.947,2*w-.13,.052,.072,WHITE)
 else:
  p.b(0,.129,.949,2*w-.13,.057,.093,GOLD)
  for i in 7:
   var x=.196*(i-3)
   p.tube(x,.661,.965,.019,.027,"fff3a9",0,90)
 # Products are always at the front. Rear shelves stay below the faces.
 if tier>1:
  p.b(0,.811,-.699,2*w-.09,.098,.531,WOOD)
  p.b(0,.882,-.45,2*w-.095,.076,.06,OAK)
  for s in [-1,1]:
   var x=s*(w-.228)
   p.b(x,1.257,-.576,.492,.041,.364,WOOD)
   p.b(x,1.277,-.388,.505,.058,.059,GOLD)
   for j in 2:
    _goods(g,"food_juice" if j==0 else "food_milk",x+s*(j-.5)*.187,1.281,-.524,.439)
    p.tube(x+s*(j-.5)*.171,1.028,-.541,.071,.305,c[1] if j else SEA)
    p.tube(x+s*(j-.5)*.171,1.169,-.541,.086,.059,WHITE)
 _panel(g,c,w)
 _awning(c,w)
 _paint(frame)
 if tier==3:
  for s in [-1,1]:
   for j in 5:
    p.b((.037+j*.068)*s,.0,0,.071,.174-.033*j,.029,c[3] if j<2 else c[0])
   flags.append(_paint(frame,Vector3(s*(w-.206),2.801,.018),false))

func _goods(g,key,x,y,z,s,angle=0.):
 var item=g.model(key,frame,Vector3(x,y,z),s,angle)
 art._tint(item,art.normal)

func _stock(g,c,w):
 var z=.766
 var y=.84
 var step=(2*w-.435)/6.
 var keys=["food_juice","food_bread","food_apple","prop_cake","food_banana","food_milk"]
 for j in 6:
  var x=(j-2.5)*step
  var h=.0
  var amount=step*1.42
  if j in [0,5]:
   amount=step*1.59
   x+=(-.04 if j==0 else .04)
   z=.672
  elif j in [2,3]:
   if j==3:
    p.tube(x,.879,z,.048,.077,c[2])
    h=.066
   p.tube(x,.856+h,z,step*.494,.032,"fffcee")
   p.tube(x,.877+h,z,step*.527,.015,c[3])
   h+=.048
  else:
   z=.759
   p.b(x,.854,z,step*.976,.031,.321,WOOD)
   p.b(x,.876,z+.139,step*.965,.073,.037,OAK)
   h=.032
  _goods(g,keys[j],x,y+h,z,amount,.127*sin(j*9.))
 if tier==3:
  for side in [-1,1]:
   var x=side*(w-.087)
   p.tube(x,.99,.863,.094,.31,c[1])
   p.tube(x,1.12,.863,.105,.052,GOLD)
   for i in 5:
    var u=x+(i-2)*.047
    var v=1.137+.077*sin(i*1.8)
    p.oval(u,v,.887,.043,.141,.057,"44ac66" if i%2 else "94c543",27*(2-i))
    if i%2:
     for k in 5:p.oval(u+.037*cos(k*TAU/5.),v+.13+.037*sin(k*TAU/5.),.923,.027,.027,.027,"f87562")
     p.oval(u,v+.13,.938,.026,.026,.03,WHITE)
 _paint(frame)

func _upgrade(g):
 if is_instance_valid(frame):
  frame.visible=false
  frame.queue_free()
 frame=_group(stall)
 flags.clear()
 var c=THEMES[palette]
 var w=[1.09,1.241,1.361][tier-1]
 _woodwork(g,c,w)
 _stock(g,c,w)

func compose(g,level:int,guest:int=-1,happy:bool=false,theme:String="coral"):
 if not is_instance_valid(viewport):_build(g)
 if guest<1 or guest==16 or guest>=g.Life.PEOPLE.size():guest=-1
 if not THEMES.has(theme):theme="coral"
 level=clampi(level,1,3)
 if tier!=level or palette!=theme:
  tier=level
  palette=theme
  _upgrade(g)
 if cheers!=happy or visitor!=guest:age=0.
 cheers=happy
 if visitor!=guest:
  if customer!=null:
   customer.node.visible=false
   customer.node.queue_free()
   customer=null
  visitor=guest
  if guest!=-1:
   customer=art._person(g,guest)
   customer.node.scale=Vector3.ONE*.984
  boats[0][0].scale=Vector3.ONE*(boats[0][2] if guest==-1 else .242)
  boats[2][0].visible=guest==-1
 stall.position.x=-.542 if visitor!=-1 else 0.
 if customer!=null:customer.base=Vector3(1.91+.058*tier,.012,.535)
 _pose()

func _act(actor,i):
 var t=clock
 var phase=t*3.79+.973*i
 var pulse=sin(phase)
 var target=(.31 if i==0 or visitor!=-1 else -.24) if i!=2 else -.73
 var lift=maxf(0.,sin(age*6.37+.61*i))
 var hop=.061*lift*lift*exp(-age*.51) if cheers else 0.
 actor.node.position=actor.base+Vector3(0,hop,0)
 actor.node.rotation.y=target+.064*sin(t*1.38+i)
 actor.rig.rotation.z=.027*pulse
 actor.rig.position.y=.007*pulse
 var look=.106*sin(.993*t+i*1.426)
 var bow=.059*sin(phase*.51)+(.078 if i!=2 and visitor==-1 else -.047)
 actor.skin.set_shader_parameter("turn",Vector3(bow,look,.056*pulse))
 var blink=clampf(1.-abs(fposmod(clock+.707*i,3.58)-2.579)/.106,0.,1.)
 actor.skin.set_shader_parameter("blink",blink if actor.id not in [2,5,6,10,14,17] else 0.)
 actor.skin.set_shader_parameter("voice",.53+.431*sin(t*15+i))
 actor.skin.set_shader_parameter("smile",1. if cheers else .46)
 var wave=1. if cheers else (.81*smoothstep(.43,.97,sin(1.62*t+1.65*i)))
 var outer=actor.parts[1 if i==0 else 2]
 var inner=actor.parts[2 if i==0 else 1]
 outer.rotation.z=(-1 if i==0 else 1)*(.12+wave*(1.95+.345*sin(8.1*t+i)))
 outer.rotation.x=-.31-.36*wave
 inner.rotation.z=(-1 if i!=0 else 1)*(.21+.11*pulse)
 inner.rotation.x=-.29-.31*pulse if i!=2 else -.89-.37*pulse
 if cheers and i==2:inner.rotation.z=-.871-.193*pulse

func _pose():
 var t=clock
 _act(alex,0)
 _act(ruby,1)
 if customer!=null:_act(customer,2)
 for i in boats.size():
  var pair=boats[i]
  var boat=pair[0]
  boat.position.x=pair[1]+.26*sin(.34*t+i)
  if visitor!=-1 and i==0:boat.position.x=4.84+.10*(tier-1)+.081*sin(.47*t)
  boat.position.y=-.41+.034*sin(1.593*t+i*2.1)
  boat.rotation.z=.076*sin(1.73*t+2.181*i)
 for i in birds.size():
  var bird=birds[i]
  bird.position=Vector3(fposmod(4.64+i*9.18+t*.86,16.)-8.,3.311+i*.396+.114*cos(.833*t+i),-13.-1.326*i)
  bird.rotation.z=.105*cos(.916*t+i)
  bird.rotation.y=.395
  var flap=.43*sin(4.83*t+i*1.71)
  bird.get_child(1).rotation.z=-flap
  bird.get_child(2).rotation.z=flap
 for i in flags.size():
  flags[i].rotation.y=.434*sin(3.2*t+i)
  flags[i].rotation.z=.114*cos(3.2*t+i)
 fronds.rotation.z=.054*sin(t*1.47)
 fronds.rotation.y=.075*sin(t*1.023)
 sea.set_shader_parameter("clock",t)
 for i in ribbons.size():
  var f=ribbons[i]
  f.visible=cheers
  if cheers:
   var d=fposmod(age*(.301+.017*(i%4))+.381966*i,1.)
   f.position=Vector3(sin(i*14.523)*2.1+.162*sin(d*9+i),3.64-3.26*d,-.761-.414*(i%3))
   f.rotation=Vector3(d*9+i,d*16+i,d*19+i)
 for i in glints.size():
  var star=glints[i]
  star.visible=cheers
  if cheers:
   var s=.21+.863*pow(.5+.5*sin(age*4.65+i*2.79),2)
   star.scale=Vector3.ONE*s
   star.position=Vector3(-1.71+.551*i,[1.56,1.94,1.468,1.829,1.469,1.854,2.143][i],.947)
   star.rotation.z=.245*sin(t*2.23+i)
 p.camera.fov=[28.7,29.67,31.12][tier-1]+(1.54 if visitor!=-1 else 0.)
 p.camera.position=Vector3(-.481+.085*sin(t*.503),2.477+.016*cos(.8*t),6.946+.034*cos(t*.54))
 p.camera.look_at(Vector3(0,1.37+.021*(tier-1),.44))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(_g,dt):
 if not is_instance_valid(viewport):return
 clock+=dt
 age+=dt
 elapsed+=dt
 if elapsed>=1./30.:
  elapsed=fmod(elapsed,1./30.)
  _pose()

func draw(g,x,y,w,h):
 if is_instance_valid(viewport):g.ui.draw_texture_rect(viewport.get_texture(),g.rect(x,y,w,h),false)
