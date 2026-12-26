extends "res://scripts/features/lights/live_stage.gd"

const Rules=preload("res://scripts/features/quay/glass_rules.gd")
const TINTS=[Color("24bdb4"),Color("ffae38"),Color("f26583"),Color("9981ed")]
const BRASS="e59d42"
const GOLD="ffda82"
const DARK="503637"
const INK="2b434a"
const SIDES=72
const ROWS=40

# Sample each silhouette from the foot to the lip. The initial gather is
# common, so the neck only takes its characteristic shape under the tools.
const GATHER=[.18,.70,.95,1.09,1.18,1.21,1.22,1.22,1.19,1.00,.19]
const PROFILES=[
 [.31,.77,1.01,1.15,1.22,1.24,1.21,1.12,.95,.68,.18],
 [.29,.82,1.03,1.10,1.05,.94,.79,.59,.41,.28,.18],
 [.34,1.01,1.29,1.25,1.03,.87,.77,.71,.64,.52,.18],
]

# Painted studio reflections come from view-space normals. The gold
# inlay stays in local UV space and turns with the actual vessel.
const SHELL="""
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 tint : source_color;
uniform float lit;
uniform float hot;
uniform float etch;

float pane(vec2 p, vec2 half_size, float corner) {
 vec2 q = abs(p)-half_size;
 float d = length(max(q,vec2(0.0))) + min(max(q.x,q.y),0.0);
 return 1.0-smoothstep(corner-0.012,corner+0.012,d);
}

void fragment() {
 vec3 n=normalize(NORMAL);
 float rim=pow(1.0-clamp(n.z,0.0,1.0),1.65);
 float belly=1.0-abs(UV.y-.46);
 float stripe=sin(UV.x*75.398+UV.y*3.8);
 float near_wick=max(0.0,1.0-length(vec2(n.x*.96,(UV.y-.42)*1.8)));
 float fire=near_wick*near_wick*lit;
 vec3 glass=tint*(.46+.47*belly+.12*n.y+.032*stripe);
 glass+=vec3(.94,.48,.10)*fire + vec3(.22,.09,.01)*hot*belly;
 glass=mix(glass,vec3(1.0,.86,.49),hot*near_wick*.8);
 glass=mix(glass,tint*.44,rim*.6);
 glass+=vec3(.50,.76,.78)*smoothstep(.38,.94,rim);
 glass+=vec3(.75,.41,.15)*smoothstep(.34,.94,-n.y)*.62;

 // Fine brass waves and a staggered ring of engraved four-point stars.
 float band=.235+.034*sin(UV.x*37.699);
 float trim=1.0-smoothstep(.003,.007,abs(UV.y-band));
 vec2 star=abs(vec2(fract(UV.x*12.0+.5)-.5, (UV.y-band-.081)*3.9));
 trim=max(trim,1.0-smoothstep(.014,.024,(star.x+.07)*(star.y+.06)));
 trim*=etch;
 glass=mix(glass,vec3(1.0,.82,.40),trim);
 float alpha=.59+.33*rim+.34*hot+.22*trim+.13*abs(n.y);

 // Reflections of a divided skylight on the left and a rim light.
 vec2 p=n.xy-vec2(-.55,.34);
 p.x-=.26*p.y;
 float key=pane(p,vec2(.072,.15),.048)*smoothstep(.008,.020,abs(p.y+.045));
 float glint=pane(p-vec2(-.18,.09),vec2(.0,.081),.031);
 float streak=pane(n.xy-vec2(.836,.07),vec2(.001,.194),.029);
 float spec=.72*key+.88*glint+.50*streak;
 glass+=vec3(.14,.18,.19)*pow(max(0.0,dot(n,normalize(vec3(-.5,.45,.7)))),9.0);
 ALBEDO=mix(glass,vec3(1.0,1.0,.98),spec);
 ALPHA=min(1.0,alpha+spec);
}
"""

var _shell:ShaderMaterial
var _rays=PackedVector3Array()
var _faces=PackedInt32Array()
var _uv=PackedVector2Array()
var _last=[]
var _cool_at=-1.
var _spin=0.

func mount(g):
 super.mount(g)
 begin("glass",Rect2(0,0,1000,450))
 ortho(4.80,Vector3(0,3.45,11.5),Vector3(0,1.38,0))
 var p=painter()
 _studio(p)
 _bench(p)
 _tools(p)
 _lamp(p)
 finish(p)
 _topology()
 _shell=ShaderMaterial.new()
 _shell.shader=Shader.new()
 _shell.shader.code=SHELL
 nodes.vessel=MeshInstance3D.new()
 nodes.vessel.material_override=_shell
 nodes.turn.add_child(nodes.vessel)
 var light=OmniLight3D.new()
 light.omni_range=3.7
 light.light_color=Color("ffb24f")
 light.omni_attenuation=.8
 room.add_child(light)
 nodes.glow=light

# Read the host clock once at entry. Neither lighting nor a paused flame
# advances with wall time.
func set_night(night:bool):
 for child in room.get_children():
  if child is WorldEnvironment:
   child.environment.ambient_light_color=Color("a7bff3" if night else "fff7ed")
   child.environment.ambient_light_energy=.42 if night else .78
  if child is DirectionalLight3D:
   child.light_color=Color("ffc487" if night else "fff0d5")
   child.light_energy=.68 if night else .96
 for i in 8:
  nodes["bulb"+str(i)].scale=Vector3.ONE*(1.56 if night else .89)

func release():
 _shell=null
 _last.clear()
 _cool_at=-1.
 _spin=0.
 super.release()

func draw(h):
 paint(h)

func _studio(p):
 # A deep turquoise panel gives pale glass an uncluttered backdrop.
 p.b(0,1.7,-3.56,12,5,.2,"234955")
 for i in range(-12,13):
  p.b(i*.46,1.7,-3.44,.012,5,.018,"173c4c")
 for side in [-1,1]:
  p.b(1.57*side,1.8,-3.4,.105,4,.13,DARK)
  p.b(1.53*side,1.8,-3.3,.022,4,.04,BRASS)
  for y in [.47,1.67]:
   p.b(2.84*side,y,-3.13,2.6,.125,.69,"864333")
   p.b(2.84*side,y+.06,-3.11,2.6,.053,.74,"d88c52")
   p.b(2.84*side,y-.09,-3.21,2.45,.085,.43,DARK)
   p.b(1.92*side,y-.16,-3.23,.069,.46,.087,BRASS,0,0,46)
 for i in 5:
  _vial(p,-1.83-.405*i,.555,-3.05,.72+.19*(i%3),["e88743","366c76","b1404a"][i%3])
  _vial(p,1.84+.425*i,1.755,-3.04,.98-.18*(i%2),["337584","ca543e","836395"][i%3])
 for i in 4:
  p.b(-2.4-i*.15,2.10,-3.12,.13,.61+.10*(i%2),.4,["b94535","317874","c38840","513644"][i])
  p.b(-2.4-i*.15,1.91,-2.915,.13,.03,.01,GOLD)
 _plant(p,-1.94,1.755,-3.01,.75)
 _plant(p,2.20,.555,-3.05,1.08)
 # Leave the central hook clear of the string lights.
 for i in 8:
  var a=(i-3.5)*.75
  var y=2.98+.064*a*a
  var rise=.064*(a+.75)*(a+.75)-.064*a*a
  p.b(a+.375,y+rise*.5,-3.02,.8,.024,.024,DARK,rad_to_deg(atan(rise/.75)))
  p.tube(a,y-.11,-3.02,.045,.17,INK)
  p.oval(a,y-.23,-3.02,.066,.092,.066,"ffdc92")
  p.oval(a-.016,y-.24,-2.973,.04,.053,.038,"ffffdb")
 put("studio",p)
 for i in 8:
  var a=(i-3.5)*.75
  _patch("bulb"+str(i),Vector3(a,2.75+.064*a*a,-2.94),.65,Color("ffbd5166"),true)

func _plant(p,x,y,z,s):
 p.tapered(x,y+.17*s,z,.28*s,.34*s,"d68553")
 p.tube(x,y+.32*s,z,.29*s,.065*s,"ffcf88")
 p.tube(x,y+.356*s,z,.25*s,.02*s,DARK)
 for i in 9:
  var a=i*2.4
  var r=.23 if i<6 else .11
  p.oval(x+r*s*cos(a),y+(.57+.09*sin(i*4.9))*s,z+.20*sin(a)*s,.108*s,.30*s,.091*s,["41856e","659750","9aba59"][i%3],-cos(a)*r*235,0,39*sin(a))

func _vial(p,x,y,z,s,c):
 p.tube(x,y+.18*s,z,.166*s,.32*s,c)
 p.oval(x,y+.34*s,z,.166*s,.128*s,.166*s,c)
 p.tube(x,y+.44*s,z,.092*s,.132*s,c)
 p.tube(x,y+.52*s,z,.103*s,.088*s,"cb8d50")
 p.tube(x,y+.207*s,z,.17*s,.11*s,"fbe4b5")
 p.oval(x-.069*s,y+.35*s,z+.13*s,.02*s,.045*s,.02*s,"ffefd0")

func _bench(p):
 for i in range(-5,10):
  p.b(0,-.107,i*.64,12,.21,.635,["c3764a","b96540","b66b42"][posmod(i,3)])
  for j in 3:
   p.oval(3.2*cos(i+j*4.9),-.002,i*.64+.17*(j-1),1.2,.004,.018,"a96140")
 # A raised, gold-edged pad with a leather work surface.
 p.tube(0,.017,0,1.75,.042,DARK)
 p.tube(0,.044,0,1.73,.023,BRASS)
 p.tube(0,.066,0,1.67,.026,"27555a")
 for i in 36:
  p.b(sin(i*TAU/36)*1.55,.081,cos(i*TAU/36)*1.55,.10,.012,.018,"bf975b",0,i*10)
 _vial(p,-2.28,0,-.78,1.40,"2c8790")
 _vial(p,-1.91,0,-.46,1.08,"b74845")
 _vial(p,-2.58,0,-.19,1.20,"ffae47")
 p.tube(2.17,.30,-.67,.30,.60,"376168")
 p.tube(2.17,.59,-.67,.312,.064,BRASS)
 p.tube(2.17,.631,-.67,.271,.019,INK)
 for i in 5:
  var tilt=(i-2)*10
  var x=2.17-(i-2)*.145
  p.tube(x,.91,-.67+.085*(i%2),.039,.81,"d49758",tilt)
  p.tube(x-.38*sin(deg_to_rad(tilt)),1.27,-.67+.085*(i%2),.051,.123,"b6bbb4",tilt)
  p.oval(x-.51*sin(deg_to_rad(tilt)),1.39,-.67+.085*(i%2),.067,.096,.067,DARK,tilt)
 # Brass shears and loose splinters of coloured glass.
 for side in [-1,1]:
  p.b(2.03,.056,.86+.084*side,.90,.041,.085,"b9d0cc",0,-side*18)
  p.oval(2.50,.05,.86+side*.238,.21,.04,.14,BRASS)
  p.oval(2.50,.084,.86+side*.238,.105,.02,.078,DARK)
 p.tube(1.86,.09,.86,.069,.04,GOLD)
 for i in 9:
  p.b(-2.09+.29*cos(i*4.4),.049,.95+.43*sin(i*4.4),.147,.09,.112,TINTS[i%4],6,i*47)
 put("bench",p)
 # Soft grounding under the glass chips, pots, brush jar and shears.
 for i in 4:
  var spot=[Vector3(-2.2,.008,-.5),Vector3(2.2,.008,-.63),Vector3(-2.1,.008,.85),Vector3(2.12,.008,.9)][i]
  var key="shade"+str(i)
  _patch(key,spot,1.6,Color("421f1ba1"))
  nodes[key].scale.z=.42 if i==3 else .74
 _patch("contact",Vector3(0,.09,0),2.42,Color("281528cc"))
 _patch("pool",Vector3(0,.095,0),4.2,Color("ffb12b80"))
 _patch("aura",Vector3(0,1.37,1.6),2.45,Color("ffda78aa"),true)
 nodes.aura.mesh.material.render_priority=3

# Soft light falloff and contact shadows without screen-space effects.
func _patch(key,at,width,tone,vertical=false):
 var gradient=Gradient.new()
 gradient.offsets=PackedFloat32Array([0.,.23,.47,.73,1.])
 gradient.colors=PackedColorArray([tone,Color(tone,tone.a*.8),Color(tone,tone.a*.44),Color(tone,tone.a*.12),Color(tone,0.)])
 var map=GradientTexture2D.new()
 map.gradient=gradient
 map.width=64
 map.height=64
 map.fill=GradientTexture2D.FILL_RADIAL
 map.fill_from=Vector2(.5,.5)
 map.fill_to=Vector2(1.,.5)
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_texture=map
 mat.render_priority=-2
 var patch=MeshInstance3D.new()
 patch.mesh=QuadMesh.new() if vertical else PlaneMesh.new()
 patch.mesh.size=Vector2.ONE*width
 patch.mesh.material=mat
 patch.position=at
 room.add_child(patch)
 nodes[key]=patch

func _tools(p):
 p.tube(0,1.5,0,.071,3.2,"84959c")
 p.tube(0,.025,0,.19,.16,DARK)
 p.tube(0,.137,0,.144,.085,BRASS)
 p.tube(0,.65,0,.12,.63,"653a32")
 for i in 6:p.tube(0,.39+.109*i,0,.122,.024,"aa6034")
 p.tube(0,1.00,0,.128,.069,BRASS)
 put("pipe",p)
 for side in [-1,1]:
  p.tube(1.67*side,0,0,.063,3.2,"9caeae",90)
  p.tube(1.35*side,0,0,.099,.84,"803c30",90)
  p.tube(.95*side,0,0,.106,.097,BRASS,90)
  p.oval(.091*side,0,0,.092,.20,.205,INK)
  p.tube(.25*side,0,0,.093,.065,BRASS,90)
  put("jaw"+str(side),p)
 p.tube(0,.17,0,.88,.13,INK)
 p.tube(0,.244,0,.81,.044,BRASS)
 p.tube(0,.286,0,.75,.074,DARK)
 p.tube(0,.33,0,.69,.036,"f56d2b")
 for i in 10:
  p.oval(sin(i*TAU/10)*.55,.455,cos(i*TAU/10)*.55,.117,.21,.117,"ff8126")
  p.oval(sin(i*TAU/10)*.61,.42,cos(i*TAU/10)*.61,.092,.118,.092,"ffe166")
 put("kiln",p)

func _lamp(p):
 nodes.turn=Node3D.new()
 room.add_child(nodes.turn)
 for i in 3:
  var c=[BRASS,"763f2d","818789"][i]
  var edge=[GOLD,"c47743","bdc3bb"][i]
  p.tube(0,.139,0,.785,.09,DARK)
  p.tube(0,.21,0,.802,.068,edge)
  p.tapered(0,.32,0,.777,.18,c)
  p.tube(0,.406,0,.606,.054,edge)
  p.tube(0,.46,0,.482,.076,c)
  p.tube(0,.51,0,.432,.038,edge)
  for j in 16:
   p.oval(.675*sin(j*TAU/16),.312,.675*cos(j*TAU/16),.036,.036,.036,edge)
  p.tube(.842,.273,0,.065,.309,DARK,90)
  p.tube(1.,.273,0,.129,.111,c,90)
  p.tube(1.057,.273,0,.094,.015,edge,90)
  put("base"+str(i),p,Vector3.ZERO,nodes.turn)
 # Crown, hanging loop and a little double leaf finial.
 p.tube(0,0,0,.286,.097,BRASS)
 p.tube(0,.053,0,.23,.035,GOLD)
 p.tube(0,.095,0,.14,.083,DARK)
 p.tube(0,.15,0,.096,.076,BRASS)
 for i in 24:
  var a=TAU*i/24
  p.tube(.215*sin(a),.37+.215*cos(a),0,.028,.068,BRASS,90-rad_to_deg(a))
 p.oval(.186,.127,0,.138,.046,.066,"4a9d74",25)
 p.oval(.115,.165,.056,.092,.034,.05,"99be69",55)
 put("crown",p,Vector3.ZERO,nodes.turn)
 p.tube(0,.61,0,.183,.184,"744131")
 for i in 3:p.tube(0,.551+i*.069,0,.187,.029,GOLD)
 p.tube(0,.747,0,.069,.14,INK)
 put("socket",p,Vector3.ZERO,nodes.turn)
 p.oval(0,0,0,.212,.394,.212,"fff7be")
 p.oval(.037,.314,0,.112,.243,.111,"fff3ad",-16)
 put("wick",p,Vector3.ZERO,nodes.turn)
 p.tube(0,.98,0,.024,.415,"463a34")
 put("cold",p,Vector3.ZERO,nodes.turn)

func _topology():
 _rays.clear()
 _uv.clear()
 _faces.clear()
 for i in SIDES+1:
  var a=i*TAU/SIDES
  _rays.append(Vector3(sin(a),0,cos(a)))
 for row in ROWS+1:
  for i in SIDES+1:
   _uv.append(Vector2(float(i)/SIDES,float(row)/ROWS))
   if row==ROWS or i==SIDES:continue
   var a=row*(SIDES+1)+i
   var b=a+SIDES+1
   _faces.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))

func _radius(row,shape,pinch):
 var u=10.*row/ROWS
 var j=mini(floori(u),9)
 var profile=PROFILES[shape]
 var r=cubic_interpolate(profile[j],profile[j+1],profile[maxi(0,j-1)],profile[mini(10,j+2)],u-j)
 var raw=cubic_interpolate(GATHER[j],GATHER[j+1],GATHER[maxi(0,j-1)],GATHER[mini(10,j+2)],u-j)
 var squeeze=pinch/Rules.PINCH[shape]
 # Extra pressure narrows the shoulder even past the template.
 var excess=maxf(squeeze-1.,0.)*maxf(0.,1.-absf(u-8.)*.39)
 return lerpf(raw,r,minf(1.,squeeze))*(1.-.49*excess)

# Build one indexed, continuous lathe surface. Scale handles expansion;
# only a changing neck or heat-induced asymmetry needs new vertices.
func _form(shape,pinch,heat_error):
 var key=[shape,pinch,heat_error]
 if _last==key:return
 _last=key
 var radii=[]
 for row in ROWS+1:radii.append(_radius(row,shape,pinch))
 var vertices=PackedVector3Array()
 var normals=PackedVector3Array()
 vertices.resize(_uv.size())
 normals.resize(_uv.size())
 for row in ROWS+1:
  var t=float(row)/ROWS
  var slope=(radii[maxi(row-1,0)]-radii[mini(row+1,ROWS)])*ROWS*.5
  var shift=heat_error*.30*sin(t*PI)
  for i in SIDES+1:
   var a=i*TAU/SIDES
   var index=row*(SIDES+1)+i
   var rib=a*12.+t*3.8
   var radius=radii[row]*(1.+.007*sin(rib)+.09*heat_error*sin(a*3.+t*2.))
   vertices[index]=_rays[i]*radius+Vector3(shift,t,0)
   var tangent=Vector3(cos(a),0,-sin(a))
   normals[index]=(_rays[i]+Vector3.UP*slope-tangent*.064*cos(rib)).normalized()
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=_uv
 arrays[Mesh.ARRAY_INDEX]=_faces
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 nodes.vessel.mesh=mesh

func sync(game):
 if not is_instance_valid(view):return
 var sample=game.phase=="intro"
 var ready=game.phase in ["intro","finish","preview","done"]
 var heating=game.phase=="heat"
 var shaping=game.phase=="shape"
 var shape=game.shape_id
 var heat=Rules.HEAT[shape] if sample else game.rules.heat
 var air=Rules.AIR[shape] if sample else game.rules.air
 var pinch=Rules.PINCH[shape] if sample else game.rules.pinch
 var color_id=game.want_color if sample else game.color_id
 var base_id=game.want_base if sample else game.base_id
 var fill=air/Rules.AIR[shape]
 var size=minf(1.14,.36+fill*.64)
 var height=minf(2.53,.97+fill*1.32)
 var bottom=.51 if ready else 1.4-height*.38
 if heating:
  size=.33+.12*heat
  height=.89+.27*heat
  bottom=.62
 var hot=0.
 if heating:hot=heat
 elif not ready:hot=heat*(.44 if shaping else 1.-air*.53)
 if shaping and game.review:
  if _cool_at<0.:_cool_at=game.elapsed
  hot*=1.-smoothstep(0.,.90,game.elapsed-_cool_at)
 else:
  _cool_at=-1.
 var lit=1. if sample or game.done else smoothstep(0.,Rules.LIGHT_TIME,game.lit_time)
 var tint=TINTS[color_id] if color_id>=0 else Color("9adede")
 # Amber flashes at working heat fade into clear, cool glass.
 if hot>0.:
  tint=tint.lerp(Color("ffcb86"),smoothstep(.0,.28,hot))
  tint=tint.lerp(Color("ff591e"),smoothstep(.26,.67,hot))
 _shell.set_shader_parameter("tint",tint)
 _shell.set_shader_parameter("lit",lit)
 _shell.set_shader_parameter("hot",hot)
 _shell.set_shader_parameter("etch",1. if ready else 0.)
 _form(shape,snappedf(pinch,.01),0. if heating else heat-Rules.HEAT[shape])
 if not game.review:_spin=0. if ready else game.elapsed*.63
 nodes.turn.rotation.y=game.angle+_spin
 nodes.vessel.scale=Vector3(size,height,size)
 nodes.vessel.position.y=bottom
 nodes.crown.position.y=bottom+height
 nodes.pipe.position.y=bottom+height
 nodes.pipe.visible=not ready
 nodes.kiln.visible=heating
 for side in [-1,1]:
  var jaw=nodes["jaw"+str(side)]
  jaw.visible=shaping
  if shaping:
   var gap=_radius(32,shape,pinch)*size+.02
   jaw.position=Vector3(gap*side,bottom+height*.8,0)
 for i in 3:nodes["base"+str(i)].visible=ready and i==(base_id if base_id>=0 else 2)
 nodes.crown.visible=ready
 nodes.socket.visible=ready
 nodes.cold.visible=ready and lit==0.
 nodes.wick.visible=lit>0.
 # A barely blown shade still needs to contain its flame.
 var flicker=sin(game.lit_time*7.)*.045+sin(game.lit_time*11.6)*.02
 var flame=minf(1.,(height-.34)/.96)*lit
 nodes.wick.position.y=.77+.4*flame*(1.+flicker)
 nodes.wick.scale=Vector3(1.-flicker,1.+flicker,1.)*maxf(.01,flame)
 nodes.wick.rotation.z=flicker
 var power=lit*(1.+flicker)+hot*.7
 nodes.glow.light_energy=power*1.6
 nodes.glow.position=Vector3(0,1.05 if ready else bottom+.34,0)
 nodes.pool.mesh.material.albedo_color=Color(1,1,1,power)
 nodes.aura.position.y=1.27 if ready else bottom+.42
 nodes.aura.mesh.material.albedo_color=Color(1,1,1,power*.66)
