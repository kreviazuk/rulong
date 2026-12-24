shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D asphalt:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bump:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D planar:source_color,repeat_disable,filter_linear;
uniform int hour;
uniform int kind;
uniform float humidity;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float rect(float x,float r){float d=max(fwidth(x),.002);return 1.-smoothstep(r-d*.52,r+d*.52,abs(x));}
float contact(vec2 dx){
 float d=length(max(abs(dx)-vec2(.629,1.727),.0));
 return .9*(1.-smoothstep(.0,.652,d));
}
void fragment(){
 vec2 uv=world.xz;
 vec2 s=uv*vec2(.205,.174);
 float macro=texture(grain,uv*.059).r-.5;
 float g=texture(grain,uv*.59).r-.5;
 float f=texture(grain,uv*3.05).r-.5;
 vec3 nor=texture(bump,s).rgb*2.-1.;
 vec3 a=texture(asphalt,s).rgb;
 if(OUTPUT_IS_SRGB)a=pow(a,vec3(2.2));
 vec3 n=vec3(0.,0.,1.);
 vec3 c=vec3(0.);
 float wet=humidity;
 float refl=.0;
 if(kind==1){
  // Turquoise bay, capillary waves and long swell.
  vec2 u=uv*vec2(.08,.4);
  vec2 d=vec2(texture(grain,u).r,texture(grain,u*1.66+1.).r)-.5;
  vec2 d2=texture(grain,u*4.2+5.).rb-.5;
  n=normalize(vec3(d*.82+d2*.118,1.));
  c=vec3(.025,.198,.226)*(.791+.54*macro);
  wet=.982;refl=.32;
 }else if(kind==2){
  vec2 q=abs(fract(uv*vec2(.699,.57))-.5);
  float line=rect(min(q.x,q.y),.0036);
  c=vec3(.258,.235,.215)*(.864+g*.849+f*.46+macro*.728)*mix(1.,.27,line);
  n=normalize(vec3(nor.xy*.56,1.));
  c*=.74+.26*smoothstep(.01,.047,min(q.x,q.y));
  c*=.565+clamp(a.g,.0,.3)*1.9+.2*smoothstep(.09,1.,abs(uv.x-6.91));
  wet*=.58;
 }else{
  float x=uv.x, z=uv.y;
  float lane=rect(abs(x)-.111,.043);
  float edge=rect(abs(x)-5.12,.054);
  float dash=rect(abs(x)-3.54,.064)*rect(mod(z+2.,8.)-4.,1.64);
  float zebra=rect(z+29.,1.42)*rect(mod(x+.12,.83)-.415,.23)*rect(x,6.35);
  float stop=rect(z+26.91,.167)*rect(x-2.61,2.39);
  float paint=clamp(max(max(max(edge,dash),zebra),stop),.0,1.);
  float tracks=smoothstep(.23,.56,abs(abs(abs(x)-1.80)-.82));
  c=(a*.55+vec3(.007,.009,.012))*(.77+.23*tracks+g*.31+macro*.54);
  float wear=smoothstep(-.3,.12,f+macro*.65+.21+nor.x*.35);
  c=mix(c,vec3(.81,.465,.047),lane*wear);
  c=mix(c,vec3(.701,.68,.574),paint*wear);
  n=normalize(vec3(nor.xy*(.78-.5*wet),1.));
  wet*=smoothstep(-.21,.107,.089+macro+.21*g+nor.x*.175);
 }
 vec2 sc=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
 float view=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 float fres=pow(view,4.);
 vec2 warp=kind==1?n.xy*.245:(nor.xy*.019+vec2(g,macro)*.013)*(1.029-wet*.55);
 vec3 reflected=texture(planar,sc+warp).rgb;
 float factor=wet*(.106+.59*fres+refl);
 if(kind==0){
  float shade=max(contact(uv-vec2(1.884,-46.)),contact(uv-vec2(4.58,-13.86)));
  shade=max(shade,max(contact(uv-vec2(5.74,-3.46)),contact(uv-vec2(-1.885,-31.5))));
  c*=1.-shade*.77;
  factor*=1.-shade*.43;
  c*=.494+.506*smoothstep(.02,.338,6.54-abs(uv.x));
  c*=.865+g*.24+f*.116;
 }
 ALBEDO=c*mix(1.,.29,wet)*(1.-factor*.72);
 EMISSION=reflected*factor*(hour==2?1.82:1.19);
 if(OUTPUT_IS_SRGB){
   ALBEDO=pow(max(ALBEDO,vec3(.0)),vec3(.455));
   EMISSION=reflected*factor*(hour==2?1.5:.81);
 }
 NORMAL_MAP=n*.5+.5;
 ROUGHNESS=mix(.923,.274,wet);
 SPECULAR=kind==1?.19:.27;
}
