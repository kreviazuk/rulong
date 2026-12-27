shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform highp sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus_m = 7.;
uniform int hour;
uniform bool high;
uniform bool handheld;
uniform float portrait=0.;
uniform float bay_view=0.;
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
// Reversed Z. Match the active camera, including the coastal ranges.
uniform vec2 clip_m=vec2(.075,530.);
#define READ_DEPTH(uv) textureLod(depth_map,uv,0.).r
float distance_m(float z){return clip_m.x*clip_m.y/mix(clip_m.x,clip_m.y,z);}
void fragment(){
 vec2 uv=SCREEN_UV;
 // A missing depth buffer can sample as a constant. Never treat that
 // as evidence that the whole scene is many metres out of focus.
 float raw=READ_DEPTH(uv);
 float z=distance_m(raw);
 bool valid=raw>.00001 && raw<.995;
 bool allow_blur=valid && (!handheld || portrait>.5);
 if(allow_blur){
  float centre=distance_m(READ_DEPTH(vec2(.5)));
  // Both close-ups centre the subject. The street may centre the sky.
  if(portrait>.5)allow_blur=abs(centre-focus_m)<.38*focus_m;
  else allow_blur=centre>.30 && centre<120.;
 }
 float delta=1.-focus_m/max(z,.3);
 float radius=(smoothstep(.206,.73,delta)*7.6+smoothstep(.20,1.25,-delta)*9.2)*VIEWPORT_SIZE.y/720.;
 radius*=1.-.79*bay_view;
 radius=mix(radius,(smoothstep(.115,.64,delta)*11.+smoothstep(.15,.68,-delta)*9.)*VIEWPORT_SIZE.y/720.,portrait);
 if(!allow_blur)radius=0.;
 else if(handheld)radius=min(radius,8.);
 // Rotate the disc per pixel. The pattern stays fixed across frames.
 float noise=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
 float angle=noise*TAU;
 vec2 dir=vec2(cos(angle),sin(angle));
 vec3 bleed=vec3(0.);
 float weight=mix(1.,.22,smoothstep(2.,7.,radius));
 vec3 col=textureLod(scene,uv,0.).rgb*weight;
 float shade=0.;
 int count=radius>.38?(portrait>.5?28:(high?14:9)):6;
 for(int i=0;i<count;i++){
  float r=(float(i)+.5)/float(count);
  vec2 off=dir/VIEWPORT_SIZE;
  if(radius>.38){
   vec3 s=textureLod(scene,uv+off*sqrt(r)*radius,0.).rgb;
   float w=(1.-.68*r)*(1.+smoothstep(.75,1.,dot(s,vec3(.26,.62,.12))));
   col+=s*w;
   weight+=w;
  }
  if(i<6){
   vec2 at=uv+off*(2.+float(i)*1.54)*VIEWPORT_SIZE.y/720.;
   if(valid){
    float gap=(z-distance_m(READ_DEPTH(at)))/max(z,.1);
    shade+=smoothstep(.002,.015,gap)*(1.-smoothstep(.018,.075,gap));
   }
   if(hour>0)bleed+=max(textureLod(scene,at,0.).rgb-.69,vec3(0.));
  }
  dir=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*dir;
 }
 col/=weight;
 col*=1.-.047*shade;
 col+=bleed*(hour==2?.124:.051);
 float l=dot(col,vec3(.24,.64,.12));
 col=mix(vec3(l),col,.96);
 col+=mix(vec3(.006,.018,.03),vec3(.041,.019,-.01),smoothstep(.21,.94,l));
 col=mix(col,col*col*(3.-2.*col),.17);
 col=mix(col,col*vec3(.983,.931,.896)+vec3(.037,.024,.018),portrait*.75);
 float edge=dot(uv-.5,uv-.5);
 ALBEDO=col*(1.-.20*edge-.36*edge*edge);
}
