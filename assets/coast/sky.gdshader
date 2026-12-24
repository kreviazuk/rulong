shader_type sky;
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform float azimuth;
uniform int hour;
uniform bool compat=false;
void sky(){
 vec3 d=EYEDIR;
 float phi=atan(d.x,-d.z);
 float pitch=asin(d.y);
 float y=0.5-max(pitch,0.015)/PI;
 float glow=dot(d,vec3(sin(azimuth)*.997,.079,-cos(azimuth)*.997));
 vec2 uv=vec2(phi/TAU-azimuth/TAU+(hour==0?.595:(hour==1?.6006:.6084)),y);
 vec3 c=texture(clouds,uv).rgb;
 if(hour==0){
  c=min(c,vec3(11.0))*vec3(1.17,1.83,2.81);
  c=mix(c,vec3(.58,1.23,2.12),.51);
 }else if(hour==1){
  vec3 ice=vec3(.164,.211,.558);
  float t=smoothstep(.01,.336,d.y);
  float w=smoothstep(.43,1.,glow);
  vec3 sh=mix(vec3(1.42,.287,.223),ice,t*.93);
  sh=mix(sh,vec3(1.65,.51,.181),w*(1.-t)*.95);
  c=pow(max(c*.61,vec3(.001)),vec3(1.26))*sh+.055*ice;
  c+=vec3(.72,.29,.065)*pow(max(glow,0.),172.)+vec3(.37,.14,.057)*pow(max(glow,0.),11.);
  c=min(c,vec3(9.,4.87,1.95));
 }else {
  c=pow(max(c*.46,vec3(0.)),vec3(1.7))*mix(vec3(.205,.115,.25),vec3(.034,.092,.243),smoothstep(.0,.19,d.y));
  vec3 lavender=mix(vec3(.255,.085,.236),vec3(.016,.083,.291),smoothstep(.0,.29,d.y));
  c+=lavender;
 }
 c=mix(c*.11,c,smoothstep(-.24,.01,d.y));
 if(AT_CUBEMAP_PASS)c=min(c,vec3(4.5));
 COLOR=compat?pow(max(c,vec3(.0)),vec3(.56)):c;
}
