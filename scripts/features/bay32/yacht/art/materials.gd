extends RefCounted

# One vertex-colour shader for the model batches. Alpha is baked into the
# mesh as a light mask for cabin windows, gauges and beacon lenses.
const ENAMEL = """
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform bool night;
varying vec3 colour;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 vec3 v=CAMERA_POSITION_WORLD-p;
 float dist=length(v);
 vec3 eye=normalize(v);
 vec3 sun=normalize(vec3(.47,.91,.41));
 float lambert=clamp(.55+.62*dot(n,sun),0.,1.);
 float rim=pow(1.-clamp(abs(dot(eye,n)),0.,1.),3.);
 float gloss=pow(max(0.,dot(n,normalize(eye+sun))),31.);
 vec3 pigment=pow(COLOR.rgb,vec3(.718));
 vec3 shade=mix(vec3(.51,.59,.71),vec3(1.16,1.11,.99),lambert);
 float ambient=smoothstep(-.17,.44,p.y);
 if(night){
  shade=vec3(.28,.375,.59)+vec3(.39,.28,.135)*lambert;
  shade+=vec3(.29,.18,.075)*(1.-smoothstep(3.,22.,dist));
 }
 colour=pigment*shade*(.78+.22*ambient)+vec3(.83,.89,1.)*(.078*rim+.18*gloss);
 colour=mix(pigment*1.19,colour,COLOR.a);
 float mist=smoothstep(22.,182.,dist);
 vec3 air=night?vec3(.175,.246,.423):vec3(.72,.857,.92);
 colour=mix(colour,air,mist*(.35+.547*COLOR.a));
}
void fragment(){ ALBEDO=colour; }
"""

const SKY = """
shader_type spatial;
render_mode cull_front, unshaded, depth_draw_never;
uniform bool night;
varying vec3 direction;
void vertex(){direction=VERTEX;}
void fragment(){
 vec3 dir=normalize(direction);
 vec3 light=normalize(vec3(.443,.381,-1.));
 float sun=distance(dir,light);
 float rise=smoothstep(-.07,.64,dir.y);
 vec3 air=mix(vec3(.95,.932,.803),vec3(.225,.687,.902),rise);
 if(night){
  air=mix(vec3(.44,.351,.54),vec3(.043,.091,.249),rise);
  vec2 sky=dir.xz/(.7+dir.y)*94.;
  float seed=fract(sin(dot(floor(sky),vec2(48.43,91.87)))*5231.);
  air+=smoothstep(.92,1.,seed)*(1.-smoothstep(.018,.118,distance(fract(sky),vec2(seed,.48))));
 }
 air=mix(air,vec3(1.,.925,.718),.48*exp(-7.*sun));
 ALBEDO=mix(air,vec3(1.,.99,.888),1.-smoothstep(.061,.063,sun));
}
"""

# Displacement is the exact wave function sampled by the hull and markers.
# Wake centres are previous boat positions, not a fixed wedge rotating under
# the transom. No screen copy, depth texture or reflection viewport required.
const WATER = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool night;
uniform float clock;
uniform vec4 keel;
uniform vec2 astern;
uniform vec2 wake_a;
uniform vec2 wake_b;
uniform vec2 wake_c;
uniform vec4 berth;
uniform vec2 wreck;
uniform vec3 reef_a;
uniform vec3 reef_b;
uniform vec3 reef_c;
uniform vec3 reef_d;
varying vec3 point;
varying vec2 slope;
varying float sand;
float depth(vec2 p, vec3 area){
 return length(p-area.xy)-area.z;
}
void vertex(){
 vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 vec3 phase=vec3(.21*p.x+.41*p.y-1.7*clock,.64*p.x-.27*p.y-2.2*clock,
                 .28*p.x+1.07*p.y+3.1*clock);
 vec3 w=vec3(.17,.09,.045);
 vec3 gradient=w*cos(phase);
 slope=vec2(dot(gradient,vec3(.21,.64,.28)),dot(gradient,vec3(.41,-.27,1.07)));
 VERTEX.y=dot(w,sin(phase));
 point=vec3(p.x,VERTEX.y,p.y);
 sand=min(min(depth(p,reef_a),depth(p,reef_b)),min(depth(p,reef_c),depth(p,reef_d)));
 sand=min(sand,distance(p,wreck)-3.5);
}
vec2 near_path(vec2 p,vec2 start,vec2 end,float age){
 vec2 e=end-start;
 float u=clamp(dot(p-start,e)/max(.01,dot(e,e)),0.,1.);
 return vec2(distance(p,start+e*u),age+u);
}
void fragment(){
 vec2 p=point.xz;
 vec3 to_eye=CAMERA_POSITION_WORLD-point;
 float d=length(to_eye);
 vec3 eye=normalize(to_eye);
 float t=clock;
 float swell=sin(.79*p.x+.24*p.y+t*1.263)+.48*sin(1.79*p.y-.68*p.x-t*1.57);
 float a=sin(3.21*p.y+1.28*p.x+1.883*t+1.56*swell);
 float b=sin(5.31*p.x-4.39*p.y+2.01*t+.58*a);
 float c=sin(9.61*p.y+2.37*p.x-2.11*t+swell);
 float ripple=(.58*a+.322*b+.228*c)*(.9-.47*smoothstep(9.,42.,d));
 vec3 layer=normalize(vec3(-slope.x+.087*ripple,1.,-slope.y+.11*ripple));
 float fresnel=pow(1.-max(dot(layer,eye),0.),3.);
 vec3 reflection=reflect(-eye,layer);
 float edge=sand+.283*ripple;
 float shoal=1.-smoothstep(1.,9.,edge);
 vec2 pier=abs(p-berth.xy)-berth.zw;
 float dock=min(47.-p.y,length(max(pier,vec2(0.))));
 float shelter=1.-smoothstep(0.,1.9,dock+.13*ripple);
 vec3 water=mix(vec3(.048,.497,.661),vec3(.211,.804,.722),.34+shoal*.66);
 vec3 sky=vec3(.548,.823,.936);
 if(night){
  water=mix(vec3(.049,.159,.329),vec3(.041,.417,.49),.34+shoal*.66);
  sky=vec3(.279,.388,.597);
 }
 water+=vec3(.102,.126,.134)*(ripple*.59+point.y+.163*swell);
 water=mix(water,sky,fresnel*.75);
 water*=1.-.44*shelter;
 float shine=dot(normalize(vec3(.443,.381,-1.)),reflection);
 water+=vec3(1.,.844,.528)*(.29*smoothstep(.916,1.,shine)+.62*smoothstep(.988,1.,shine));
 float foam=smoothstep(.915,1.211,ripple+point.y*.84)*.9;
 foam+=1.-smoothstep(.0,.52,abs(edge-.414+.27*swell));
 float lamp=abs(mod(p.y+.281*ripple-26.28+2.015,4.03)-2.015);
 if(night){
  water+=vec3(.892,.531,.214)*(1.-smoothstep(.0,.57,lamp))*(1.-smoothstep(.05,6.2,dock))*(.737+.479*ripple);
 }
 vec2 rel=p-keel.xy;
 float side=dot(rel,vec2(astern.y,-astern.x));
 float back=dot(rel,astern);
 float shadow=length(vec2(side*.719,(back-.048)*.316));
 water*=1.-.53*(1.-smoothstep(.67,1.274,shadow));
 if(dot(rel,rel)<1800.){
  vec2 path=near_path(p,keel.xy,wake_a,0.);
  vec2 p2=near_path(p,wake_a,wake_b,1.);
  vec2 p3=near_path(p,wake_b,wake_c,2.);
  if(p2.x<path.x){path=p2;}
  if(p3.x<path.x){path=p3;}
  float u=path.y/3.;
  float wing=abs(path.x-1.12-u*5.41+.216*ripple);
  float chop=(1.-smoothstep(.08,.58+u*.94,wing));
  chop+=.747*(1.-smoothstep(.08,1.18+u*1.43,path.x))*smoothstep(.034,.138,u);
  chop*=smoothstep(.0,.084,u)*(1.-smoothstep(.37,1.,u))*(.842+.496*ripple);
  foam+=chop*keel.w;
  float bow=1.-smoothstep(.047,.47,abs(abs(side)-1.216+.094*ripple));
  foam+=bow*smoothstep(-2.37,-.33,back)*(1.-smoothstep(1.011,3.15,back))*keel.w;
 }
 water=mix(water,night?vec3(.66,.868,.934):vec3(.93,1.,.992),clamp(foam,0.,1.));
 ALBEDO=mix(water,sky,smoothstep(31.,124.,d));
}
"""

static func make(source):
 var mat = ShaderMaterial.new()
 mat.shader = Shader.new()
 mat.shader.code = source
 return mat
