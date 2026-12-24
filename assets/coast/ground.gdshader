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
// Inlay colours multiply the individual stones, retaining their bevels and grain.
vec3 theatre_tiles(vec2 p,float aa){
 vec3 clay=vec3(.88,.38,.32);
 vec3 brass=vec3(1.46,1.05,.48);
 vec3 jade=vec3(.23,.50,.54);
 vec3 cream=vec3(1.23,1.14,1.);
 vec2 edge=vec2(13.,3.5)-abs(p+vec2(0.,.5));
 float rim=min(edge.x,edge.y);
 vec3 tint=mix(clay,cream,smoothstep(.51-aa,.51+aa,rim));
 tint=mix(tint,brass,1.-smoothstep(.052-aa,.052+aa,abs(rim-.24)));
 // Paired rows of lozenges flank the central star.
 vec2 q=abs(p);
 float diamond=abs(mod(q.x+.83,1.66)-.83)+abs(q.y-1.42);
 float row=smoothstep(2.86,3.1,q.x)*(1.-smoothstep(11.96,12.15,q.x));
 tint=mix(tint,clay,row*(1.-smoothstep(.39-aa,.39+aa,diamond)));
 tint=mix(tint,brass,row*(1.-smoothstep(.21-aa,.21+aa,diamond)));
 float r=length(p);
 tint=mix(tint,jade,1.-smoothstep(2.45-aa,2.45+aa,r));
 tint=mix(tint,brass,1.-smoothstep(.072-aa,.072+aa,abs(r-2.22)));
 // Fold into eight sectors. Opposite facets catch different shades of gold.
 vec2 axis=vec2(max(q.x,q.y),min(q.x,q.y));
 vec2 diagonal=vec2(axis.x+axis.y,axis.x-axis.y)*.707107;
 vec2 ray=axis.x>diagonal.x?axis:diagonal;
 float star=ray.x*.37+ray.y;
 vec3 facet=mix(brass,cream,step(0.,p.x*p.y*(axis.x-diagonal.x)*(q.x-q.y)));
 tint=mix(tint,facet,1.-smoothstep(.73-aa,.73+aa,star));
 tint=mix(tint,clay,1.-smoothstep(.41-aa,.41+aa,r));
 return mix(tint,brass,1.-smoothstep(.26-aa,.26+aa,r));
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
  vec2 u=uv*vec2(.08,.4)+TIME*vec2(.012,.057);
  vec2 d=vec2(texture(grain,u).r,texture(grain,u*1.66+1.).r)-.5;
  vec2 d2=texture(grain,u*4.2+5.).rb-.5;
  n=normalize(vec3(d*.82+d2*.118,1.));
  c=vec3(.025,.198,.226)*(.791+.54*macro);
  wet=.982;refl=.32;
 }else if(kind==4){
  // Small warm dunes, wind ripples and a dark band of damp sand by the tide.
  float crest=sin(uv.x*24.+uv.y*5.+2.*macro+1.8*g);
  float tide=smoothstep(0.,4.4,uv.x+44.+macro*2.+.22*sin(uv.y));
  c=mix(vec3(.28,.216,.146),vec3(.765,.573,.324),tide);
  c*=1.+.19*g+.14*f+.24*macro+.038*crest;
  n=normalize(vec3(nor.xy*.12+vec2(crest*.051,.0),1.));
  wet=.12*humidity+.5*(1.-tide);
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
   vec2 road=abs(mod(uv-vec2(32.,12.)+vec2(18.,15.),vec2(36.,30.))-vec2(18.,15.));
   float lane=min(road.x,road.y);
   if(uv.y < -94.){
    // Promenades follow the water, with openings to three footbridges.
    float bridges=min(abs(uv.x-32.),min(abs(uv.x-86.),abs(uv.x-133.)));
    float bank=abs(uv.y+126.);
    float along=min(abs(bank-12.5),min(abs(uv.y+98.5),abs(uv.y+154.5)));
    // The south grid (including x=140) meets the promenade on its centreline.
    float bridge_end=uv.y> -126.?12.5:16.;
    lane=min(along,bank<bridge_end?bridges:road.x);
    if(uv.y>=-113.5&&uv.y<=-98.5)lane=min(lane,abs(uv.x-86.));
   }else{
    // Narrow cuts between buildings. Use the same trim as the main roads,
    // scaled to each passage and joined to the nearest crossing.
    if(uv.y>=-48.&&uv.y<=-18.)lane=min(lane,abs(uv.x-50.)*2.42);
    if(uv.y>=-18.&&uv.y<=12.)lane=min(lane,abs(uv.x-86.)*2.42);
    if(uv.x>=104.&&uv.x<=140.){
     lane=min(lane,abs(uv.y+33.)*1.8);
     if(uv.y>=-48.&&uv.y<=-18.)lane=min(lane,abs(uv.x-(uv.y< -33.?119.:122.))*2.6);
    }
   }
   vec2 park=abs(uv-vec2(86.,-33.));
   float green=smoothstep(.06,.22,min(14.0-park.x,11.0-park.y)-macro*.35)*smoothstep(1.74,1.93,min(park.x,park.y)-macro*.32);
   float inset=smoothstep(1.88,1.93,lane)-smoothstep(2.66,2.71,lane);
   c*=mix(vec3(1.04,.98,.89),vec3(.91,.56,.45),inset);
   c*=1.+.28*rect(lane-2.28,.048);
   c*=1.-.23*smoothstep(3.5,6.2,lane);
   vec2 plaza=uv-vec2(50.,-63.);
   float aa=clamp(max(fwidth(uv.x),fwidth(uv.y))*.55,.004,.29);
   if(abs(plaza.x)<13.&&abs(plaza.y+.5)<3.5)c*=theatre_tiles(plaza,aa);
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
  if(kind==2)contact+=1.-smoothstep(.03,.39,distance(uv,vec2(12.25,-.45)));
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
