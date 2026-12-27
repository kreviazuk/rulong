shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float dusk;
uniform float night;
uniform bool garden;
uniform bool pool;

varying vec3 point;
varying vec3 tint;
varying flat int kind;

void vertex() {
 // Instance alpha is a finish, not opacity. Each shape has a single opaque pass.
 kind=int(round(COLOR.a*10.));
 tint=COLOR.rgb;
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if (kind==3) {
  // Stem ends stay attached. The tip bends towards the water.
  float sway=sin(clock*1.54+dot(point.xz,vec2(.63,.74)));
  VERTEX.y+=.085*sway*VERTEX.z;
  tint*=.78+.38*VERTEX.z;
 }
}

void fragment() {
 vec3 c=tint;
 vec3 glow=vec3(0.);
 float shiny=.19;
 float rough=.77;
 float light=dusk*.53+night;
 if (kind==1) {
  // Plaster, limestone and sanded paint.
  c*=.95+.095*texture(grain,point.xy+point.z*.61).r;
 } else if (kind==2) {
  vec2 grain_uv=vec2(point.x+.34*point.z,point.y*2.+point.z);
  c*=.89+.22*texture(grain,grain_uv*vec2(.47,6.)).r;
  rough=.52;
 } else if (kind==3) {
  c*=.78+.27*clamp(NORMAL.y+.48,.0,1.);
  glow+=c*.076;
 } else if (kind==4) {
  glow=vec3(1.,.56,.17)*(.12+2.1*light);
  rough=.22;
 } else if (kind==5) {
  // Interior bounce, even when the sun is behind the villa.
  glow=c*(vec3(.08,.063,.05)+vec3(.65,.26,.066)*light);
 } else if (kind==6) {
  float patches=texture(grain,point.xz*.119).r;
  float blades=texture(grain,point.xz*2.86).r;
  c=mix(vec3(.35,.60,.39),c,smoothstep(.12,.69,patches));
  c*=.83+.31*blades;
 } else if (kind==7) {
  float rim=pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
  glow=vec3(.42,.62,.71)*(.065+rim*.24);
  shiny=.79;
  rough=.25;
 }
 // Subtle ground contact along the walls and balustrades.
 float shade=min(point.z,12.57-abs(point.x));
 c*=.72+.28*smoothstep(.0,.74,shade+point.y*1.44);
 if (point.y<.023 && point.z>.0) {
  // Soft contact shadows remain at low detail, with no shadow map.
  float contact=min(12.06-abs(point.x),13.97-point.z);
  if (garden) contact=min(contact,length(max(vec2(0.),abs(point.xz-vec2(-7.,6.5))-vec2(3.,1.75))));
  if (pool) contact=min(contact,length(max(vec2(0.),abs(point.xz-vec2(6.5,7.25))-vec2(4.,2.5))));
  c*=.66+.34*smoothstep(-.12,.51,contact);
 }
 if (point.y<.92 && (kind==3 || kind==6)) c*=.77+.23*smoothstep(.0,.64,point.y);
 float sun=1.-max(dusk,night);
 c*=1.-sun*(.025+.089*smoothstep(.63,.95,max(c.g,c.r)));
 if (light>.0 && point.y<1.1 && point.z>-.2) {
  vec2 d=vec2(12.36-abs(point.x),mod(point.z+1.75,3.5)-1.75);
  vec2 f=vec2(mod(point.x+1.54,3.08)-1.54,14.31-point.z);
  float halo=min(dot(d,d),dot(f,f));
  glow+=light*c*vec3(.77,.43,.16)/(1.+halo*1.81);
 }
 ALBEDO=OUTPUT_IS_SRGB?c:pow(max(vec3(0.),c),vec3(2.2));
 EMISSION=glow;
 ROUGHNESS=rough;
 SPECULAR=shiny;
}
