shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool shadow_pass;
varying vec3 tint;
varying vec3 point;
varying flat int finish;

void vertex(){
 finish=int(round(COLOR.a*10.));
 tint=COLOR.rgb;
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec3 paint=tint;
 vec3 glow=vec3(0.);
 float roughness=.69;
 float specular=.24;
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 if(finish==1){
  // Satin steel, with a skylight at the rim.
  glow=(.025+edge*.18)*vec3(.7,.89,1.);
  roughness=.29;
  specular=.66;
 }else if(finish==2){
  vec2 fibre=vec2(point.x+point.z*.3,point.y+point.z*.68);
  paint*=.86+.25*texture(grain,fibre*vec2(.41,7.)).r;
 }else if(finish==3){
  glow=paint*.58;
  specular=.09;
 }else if(finish==4){
  // Warm terrazzo. Filter the grout instead of letting it alias in the distance.
  vec2 p=point.xz*.75;
  vec2 aa=max(fwidth(p),vec2(.001));
  vec2 line=(vec2(.5)-abs(fract(p)-.5))/aa;
  float bevel=(1.-smoothstep(.05,1.2,min(line.x,line.y)))*(1.-smoothstep(.012,.11,max(aa.x,aa.y)));
  vec2 patch=floor(p);
  paint*=.925-.164*bevel+.054*sin(dot(patch,vec2(46.57,29.47)))+.148*texture(grain,p).r;
  vec3 ray=reflect(-VIEW,NORMAL);
  vec3 r=(INV_VIEW_MATRIX*vec4(ray,0.)).xyz;
  vec3 window=point+r*(10.5+point.z)/max(.01,-r.z);
  float streak=1.-smoothstep(.38,.46,abs(fract(window.x*.32)-.5));
  glow+=vec3(.62,.88,1.)*(.041+.13*edge)*streak*(1.-smoothstep(.0,14.,window.y));
  glow+=vec3(.98,.65,.28)*.034*smoothstep(.1,.3,sin(point.x*1.69+point.z*.87));
  roughness=.45;
 }else if(finish==5){
  vec2 warp=vec2(point.x+point.z,point.y+point.z*.48);
  paint*=.88+.2*texture(grain,warp*4.).r;
  glow+=paint*edge*.15;
  specular=.08;
 }else if(finish==6){
  glow=paint*.17;
  paint*=.85+.22*clamp(NORMAL.y+.52,.0,1.);
 }else{
  glow=paint*edge*.049;
 }
 if(finish!=4 && point.y>=.0){
  paint*=.72+.28*smoothstep(-.05,.51,point.y);
 }
 // The Compatibility renderer adds a separate directional shadow pass.
 // Preserve detail in light terrazzo and bright curved cabin panels.
 if(shadow_pass){
  float white=smoothstep(.38,.9,min(min(paint.r,paint.g),paint.b));
  paint*=finish==4?.79:1.-white*.176;
  if(finish==4)glow*=.46;
 }
 ALBEDO=OUTPUT_IS_SRGB?paint:pow(max(vec3(0.),paint),vec3(2.2));
 EMISSION=glow;
 SPECULAR=specular;
 ROUGHNESS=roughness;
}
