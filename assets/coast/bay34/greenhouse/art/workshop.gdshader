shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float spacing;
uniform float sun_angle;
uniform float shade;
uniform float night;
uniform float stream_time;
uniform float stream_height;
uniform float tilt;
varying flat int kind;
varying vec3 pos;
varying vec3 tint;

void vertex() {
 kind=int(round(COLOR.a*10.0));
 tint=COLOR.rgb;
 if(kind==8){
  vec2 pivot=round(VERTEX.y/.062)*vec2(.062,.324);
  vec2 offset=VERTEX.yz-pivot;
  VERTEX.yz=pivot+mat2(vec2(cos(tilt),-sin(tilt)),vec2(sin(tilt),cos(tilt)))*offset;
  NORMAL.yz=mat2(vec2(cos(tilt),-sin(tilt)),vec2(sin(tilt),cos(tilt)))*NORMAL.yz;
 }
 if(kind==9){
  float index=round(VERTEX.y*8.);
  VERTEX.y-=index*.125;
  float f=fract(stream_time+index*.618034);
  float t=min(1.,f*1.16);
  VERTEX.y-=stream_height*t*t;
  VERTEX.x-=.213*t;
  float splash=max(0.,(f*1.16-1.)/.16);
  VERTEX.y+=splash*(1.-splash)*.55;
  VERTEX.xz*=1.+splash*.76;
  tint+=vec3(.31,.24,.029)*splash;
 }
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec3 c=tint;
 float rough=.74;
 float spec=.19;
 vec3 glow=vec3(0.);
 float rim=pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
 if(kind==1||kind==6){
  vec2 grain_uv=vec2(.38*pos.x,4.5*pos.z+7.8*pos.y);
  c*=.87+.24*texture(grain,grain_uv).r;
  rough=.58;
  if(kind==6){
   bool top=pos.y>.44;
   float gap=spacing*(top?1.12:.91);
   vec2 d=vec2(pos.x-gap*clamp(round(pos.x/gap),-1.,1.),pos.z-(top?-1.13:1.0));
   float ao=1.-smoothstep(.39,.72,length(d));
   c*=1.-.62*ao;
   float shadow=length((d+vec2(sun_angle*.47,-.26))*vec2(.89,1.));
   c*=.76+.24*smoothstep(.35,.78,shadow);
  }
 }else if(kind==2){
  glow=c*(.088+.15*rim);
  rough=.52;
 }else if(kind==3){
  c*=.948+.095*texture(grain,pos.xy*2.+pos.z*1.5).x;
  glow=vec3(.25,.38,.43)*rim*.37;
  spec=.47;
  rough=.32;
 }else if(kind==4){
  glow=vec3(1.,.55,.17)*(.24+night*1.48);
 }else if(kind==5){
  c*=.61+.76*texture(grain,pos.xz*4.).r;
 }else if(kind==9){
  glow=tint*.64;
 }else if(kind==7){
  glow=c*.21*(1.-.75*night);
  c*=1.-night*.42;
 }
 if(pos.z>-2.3 && pos.y<2.36){
  float slat=smoothstep(.08,.87,sin(9.24*(pos.x+sun_angle*pos.y)-pos.z*1.72));
  c*=1.-shade*(.12+.17*slat);
  float lamp=length(pos-vec3(sign(pos.x)*3.78,2.16,-1.44));
  glow+=c*vec3(.35,.205,.116)*night;
  glow+=vec3(1.,.56,.15)*(.74*night)/(1.+lamp*lamp*2.6);
 }
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
 EMISSION=glow;
 ROUGHNESS=rough;
 SPECULAR=spec;
}
