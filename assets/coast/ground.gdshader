shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D asphalt:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bump:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D planar:source_color,repeat_disable,filter_linear;
uniform int hour;
uniform vec2 footprint=vec2(10000.);
uniform int kind;
uniform float humidity;
uniform bool use_mirror=true;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float rect(float x,float r){float d=max(fwidth(x),.002);return 1.-smoothstep(r-d*.52,r+d*.52,abs(x));}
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
  vec2 u=uv*vec2(.08,.4)+TIME*vec2(.012,.057);
  vec2 d=vec2(texture(grain,u).r,texture(grain,u*1.66+1.).r)-.5;
  vec2 d2=texture(grain,u*4.2+5.).rb-.5;
  n=normalize(vec3(d*.82+d2*.118,1.));
  c=vec3(.025,.198,.226)*(.791+.54*macro);
  wet=.982;refl=.32;
 }else if(kind==4){
  // Small warm dunes, wind ripples and a dark band of damp sand by the tide.
  float crest=sin(uv.x*24.+uv.y*5.+2.*macro+1.8*g);
  float tide=uv.x< -41.?1.-smoothstep(10.8,15.7,length(uv-vec2(-53.,-11.))+macro):smoothstep(0.,4.4,uv.x+41.+macro*2.+.22*sin(uv.y));
  c=mix(vec3(.28,.216,.146),vec3(.765,.573,.324),tide);
  c*=1.+.19*g+.14*f+.24*macro+.038*crest;
  n=normalize(vec3(nor.xy*.12+vec2(crest*.051,.0),1.));
  wet=.12*humidity+.5*(1.-tide);
 }else if(kind==5){
  // Two meadow paths around a planted loop, joining both bridge mouths.
  vec2 local=uv-vec2(-63.,-60.);
  float path=min(abs(local.y),abs(length(local*vec2(.78,1.))-6.7));
  path=min(path,abs(local.x)+max(0.,abs(local.y+3.)-2.9));
  float grass=smoothstep(1.18,1.55,path+macro*.47+g*.2);
  c=mix(vec3(.77,.578,.344),vec3(.205,.382,.071),grass)*(.97+g*.41+macro*.59+f*.31);
  n=normalize(vec3(nor.xy*(.11+grass*.28),1.));
  wet*=.52-grass*.35;
 }else if(kind==6){
  vec2 joint=abs(fract((uv+.04)*.365)-.5);
  float seam=smoothstep(.484,.50,max(joint.x,joint.y));
  float grass=smoothstep(14.,17.,abs(uv.y+34.)+macro*.6)*smoothstep(-115.,-110.,uv.x);
  float path=abs(uv.x+95.6+.91*cos(uv.y*.32));
  float border=smoothstep(2.22,2.29,path)-smoothstep(2.84,2.92,path);
  c=mix(vec3(.33,.37,.365),vec3(.598,.518,.403),smoothstep(-110.,-107.,uv.x));
  c=mix(c*(1.-seam*.24),vec3(.24,.392,.087),grass);
  c*=mix(vec3(1.),vec3(.74,.52,.46),border*smoothstep(-101.,-99.,uv.x)*(1.-grass));
  c*=1.+.29*g+.14*macro+.16*f;
  n=normalize(vec3(nor.xy*.11,1.));
  wet*=.67;
 }else if(kind==2||kind==3){
  // Broken courses of pale, hand-set stone, with worn bevels and damp joints.
  vec2 tile=uv*vec2(1.78,1.14);
  tile.y+=mod(floor(tile.x),2.)*.5;
  vec2 edge=.5-abs(fract(tile)-.5);
  vec2 key=floor(tile);
  float hue=fract(sin(dot(key,vec2(41.3,3.76)))*347.39);
  float lip=min(edge.x,edge.y*1.54);
  float grout=smoothstep(.003,.014+fwidth(lip)*.54,lip);
  float corner=1.-smoothstep(.01,.034,lip);
  c=mix(vec3(.322,.261,.202),vec3(.488,.411,.329),hue);
  c*=(.93+g*.33+f*.149+macro*.29)*mix(.49,1.,grout);
  vec2 bevel=sign(fract(tile)-.5)*step(edge.yx,edge.xy).yx*corner;
  n=normalize(vec3(nor.xy*.089+.20*bevel,1.));
  c*=.73+.27*smoothstep(.03,.75,abs(uv.x-6.59));
  if(kind==2){
   float gate=1.-smoothstep(3.1,4.7,abs(mod(uv.y+33.,30.)-15.));
   c*=.69+.31*max(gate,smoothstep(.14,1.46,12.94-uv.x));
  }else{
   // Cream walking lanes edged with warm clay setts and fine brass inlay.
   float bend=4.2*smoothstep(24.,44.,uv.x)*(1.-smoothstep(44.,68.,uv.x))-8.*smoothstep(102.,142.,uv.x);
   vec2 road=abs(mod(uv-vec2(32.,12.+bend)+vec2(18.,15.),vec2(36.,30.))-vec2(18.,15.));
   float lane=min(road.x,road.y);
   vec2 park=abs(uv-vec2(86.,-33.));
   float green=smoothstep(.06,.22,min(14.0-park.x,11.0-park.y)-macro*.35)*smoothstep(1.74,1.93,min(park.x,park.y)-macro*.32);
   float inset=smoothstep(1.88,1.93,lane)-smoothstep(2.66,2.71,lane);
   c*=mix(vec3(1.04,.98,.89),vec3(.91,.56,.45),inset);
   c*=1.+.28*rect(lane-2.28,.048);
   c*=1.-.23*smoothstep(3.5,6.2,lane);
   c=mix(c,vec3(.195,.305,.069)*(.91+g*.7+f*.42+macro*.65),green);
   n=normalize(vec3(n.xy+green*nor.xy*.33,1.));
   wet*=1.-.77*green;
  }
  wet*=.76+.11*macro;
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
 vec2 warp=kind==1?n.xy*.245:(nor.xy*.012+vec2(g,macro)*.011)*(1.029-wet*.55);
 vec3 reflected=vec3(0.);
 if(use_mirror)reflected=texture(planar,clamp(sc+warp,vec2(.001),vec2(.999))).rgb;
 float factor=use_mirror?wet*(.106+.59*fres+refl):0.;
 if(kind==0){
  c*=.494+.506*smoothstep(.02,.338,6.54-abs(uv.x));
  c*=.865+g*.24+f*.116;
 }
 if(kind!=1){
  vec2 feet=(uv-footprint)*vec2(.82,1.);
  float contact=1.-smoothstep(.03,.47,length(feet));
  if(kind==2)contact+=1.-smoothstep(.03,.39,distance(uv,vec2(12.25,.90)));
  c*=1.-.54*contact;
  factor*=1.-.67*contact;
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
