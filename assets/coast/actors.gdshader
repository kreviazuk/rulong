shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// One skinned surface per walker. UV.x is a material family, UV.y is the
// signed height above the blink seam or the ponytail weight. See tools/coast_study/faces.py.
uniform int role;
uniform int hour;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float variant=0.0;
varying vec3 tint;
varying vec3 local;
varying flat int kind;
void vertex(){
 kind=int(floor(UV.x*16.0));
 tint=COLOR.rgb;
 local=VERTEX;
 if(kind==2 && UV.y>.501){
  float swing=UV.y-.5;
  VERTEX.x+=swing*.038*sin(TIME*3.8-swing*2.3);
  VERTEX.z+=swing*.010*sin(TIME*7.6-swing*2.3);
 }
 if(kind>=3 && kind<=6){
  float phase=mod(TIME+(VERTEX.y>1.3?.28:1.74)+variant*.73,4.31+variant*.39);
  float blink=1.-smoothstep(.022,.096,abs(phase-2.83));
  VERTEX.y-=(UV.y-.5)*.05*blink;
 }
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 c=tint;
 float rough=.74;
 float spec=.16;
 float fill=hour==0?.052:(hour==1?.091:.136);
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float edge=0.;
 if(kind==1){
  // Warm, broad bounce on the shadow side of faces and fingers.
  c*=vec3(.808,.722,.711);
  rough=.73;
  spec=.11;
  edge=.035;
  fill*=3.1;
 }else if(kind==2){
  rough=.52;
  spec=.27;
  edge=.024;
  fill*=1.35;
 }else if(kind>=3 && kind<=6){
  rough=.4;
  spec=.09;
  if(kind==3)fill*=.93;
  if(kind==6)fill=.83;
 }else if(kind==7){
  rough=.58;
  spec=.13;
  fill*=1.57;
 }else{
  if(role==6 && c.g>c.r*1.45 && c.b>c.r*1.16){
   if(variant>.5)c=c.g*vec3(1.75,.457,.312);
   if(variant>1.5)c=c.r*vec3(.31,.4,1.08);
  }
  vec2 woven=local.xy+local.z*vec2(.45,.64);
  c*=.895+.057*(texture(grain,woven*1.71).r-.5);
  edge=.015;
 }
 vec3 bounce=c*fill+rim*edge*vec3(1.,.83,.64);
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
 EMISSION=OUTPUT_IS_SRGB?pow(bounce,vec3(.73))*.63:bounce;
 ROUGHNESS=rough;
 SPECULAR=spec;
}
