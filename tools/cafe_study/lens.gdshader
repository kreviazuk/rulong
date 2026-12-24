shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus_m;
uniform float aperture=1.;
uniform float ao=1.;
uniform float strength=1.;
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
// Perspective camera, 0.15 m near, 210 m far. Godot 4.5 reversed depth.
float dist_m(float raw){
 return 31.5/(.15+raw*209.85);
}
float contact(float a, float b, float radius){
 float range=radius*5.;
 float valid=1.-smoothstep(range*.24,range,max(abs(a),abs(b)));
 return valid*smoothstep(.035,.86,(-a-b)/radius);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 delta=1./VIEWPORT_SIZE.xy;
 float z=dist_m(textureLod(depth_map,uv,0.).r);
 float d=(z-focus_m)/max(z,.5);
 float far_disk=smoothstep(.144,.64,d);
 float near_disk=smoothstep(.295,.87,-d);
 float coc=(far_disk*10.+near_disk*8.5)*aperture*VIEWPORT_SIZE.y/870.;
 vec3 sharp=textureLod(scene,uv,0.).rgb;
 vec3 c=sharp;
 // The GL compatibility backbuffer has no portable mip chain. Integrate a
 // golden-angle disk directly, keeping the focal plane at full resolution.
 float seed=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
 vec2 dir=vec2(cos(seed*6.283),sin(seed*6.283));
 float weight=1.;
 if(coc>.28){
  for(int i=0;i<26;i++){
   float scale=sqrt((float(i)+.4)/26.);
   vec2 tap=uv+dir*scale*coc*delta;
   vec3 sample_color=textureLod(scene,tap,0.).rgb;
   float f=1.+1.26*smoothstep(.71,1.,dot(sample_color,vec3(.24,.62,.14)));
   weight+=f;
   c+=sample_color*f;
   dir=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*dir;
  }
  c/=weight;
 }
 vec3 glow=vec3(0.);
 // Paired samples reject planar slopes. Avoid dark silhouettes at depth jumps.
 float ss=0.;
 vec2 rot=vec2(.84,.54);
 for(int k=0;k<8;k++) {
  float r=2.25+float(k)*1.94;
  vec2 offset=rot*r*delta;
  glow+=max(textureLod(scene,uv+offset,0.).rgb-.58,vec3(0.));
  float a=dist_m(textureLod(depth_map,uv+offset,0.).r)-z;
  float b=dist_m(textureLod(depth_map,uv-offset,0.).r)-z;
  ss+=contact(a,b,r*z*delta.y*.77);
  rot=mat2(vec2(.39,.921),vec2(-.921,.39))*rot;
 }
 c*=1.-.097*ss*ao*(1.-smoothstep(1.,4.,coc));
 float sky=smoothstep(23.,100.,z);
 float haze=(1.-exp(-.028*max(0.,z-focus_m+.55)))*(1.-sky);
 c=mix(c,vec3(.86,.906,.95),haze*.76);
 float lum=dot(c,vec3(.23,.69,.08));
 float warm=smoothstep(.15,.95,lum);
 c=mix(vec3(lum),c,.905);
 c+=mix(vec3(.014,.026,.047),vec3(.043,.017,-.018),warm);
 c+=glow*.026;
 c+=c*c*.018;
 c=clamp(c,0.,1.);
 c=mix(c,c*c*(3.-2.*c),.125);
 float lens=dot(uv-.5,uv-.5);
 c*=1.-.15*lens-.24*lens*lens;
 ALBEDO=mix(sharp,c,strength);
}
