shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int active_lens = 0;
varying flat int lens;
varying vec2 disc;
void vertex() {
 // Only the actual lens caps in signal.glb have these coordinates. Do not
 // inherit the static green vertex tint or recolour the green street-name sign.
 vec2 q=vec2(VERTEX.x+4.85,VERTEX.y-5.05);
 int i=int(floor(q.y/.41+.5));
 disc=(q-vec2(0.,float(i)*.41))/.149;
 lens=(i>=0 && i<=2 && VERTEX.z>.291 && VERTEX.z<.312 && dot(disc,disc)<1.03)?i:-1;
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec3 c=COLOR.rgb;
 vec3 glow=vec3(.0);
 ROUGHNESS=.48;
 METALLIC=abs(c.r-c.b)<.073?.37:.07;
 if (lens>=0){
  vec3 hue=lens==0?vec3(.001,1.,.065):(lens==1?vec3(1.,.325,.009):vec3(1.,.019,.008));
  float rim=smoothstep(.81,1.,length(disc));
  bool on=lens==active_lens;
  c=vec3(.006,.009,.009)+hue*(on?.46:.042)*(1.-rim*.51);
  glow=on?hue*(2.4-rim*1.3):vec3(.0);
  ROUGHNESS=.247;
  METALLIC=.04;
 }
 ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
 EMISSION=OUTPUT_IS_SRGB?pow(glow,vec3(.49)):glow;
}
