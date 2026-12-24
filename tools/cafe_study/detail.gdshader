shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float pastel=0.;
uniform float person=0.;
varying vec3 p;
varying vec3 norm;
void vertex(){
 p=VERTEX;
 norm=NORMAL;
 vec3 c=pow(max(COLOR.rgb,vec3(.0008)),vec3(.47));
 c=mix(c,vec3(dot(c,vec3(.3,.57,.13))),.055+pastel*.36);
 COLOR.rgb=c;
}
void fragment(){
 vec2 uv=vec2(p.x+.57*p.z,p.y+.34*p.z);
 float age=texture(grain,uv*vec2(.58,.85)).r-.5;
 float dust=texture(grain,uv*3.2).r-.5;
 vec3 c=COLOR.rgb*(1.+age*.28+dust*.16);
 float base=mix(1.,.71+.29*smoothstep(.02,.36,p.y),1.-person);
 vec3 col=c*base;
 col*=mix(1.,.89,person);
 ALBEDO=col;
 SPECULAR=.21;
 ROUGHNESS=.76;
 if(person>.5) {
  float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
  EMISSION=.024*vec3(.82,.68,.52)+.055*vec3(.99,.82,.58)*edge;
 }
}
