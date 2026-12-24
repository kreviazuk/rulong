shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform bool hedge;
uniform bool pine;
uniform bool winter;
uniform float wind;
uniform vec3 lower_leaf;
uniform vec3 middle_leaf;
uniform vec3 upper_leaf;
varying float cap;
varying vec2 uv_leaf;
const vec3 SNOW = vec3(.63,.74,.85);

void vertex() {
 uv_leaf=vec2(VERTEX.x+.53*VERTEX.z,VERTEX.y-.61*VERTEX.z);
 // The Y-only bend keeps the hard-edged triangles of each crown joined.
 float h = smoothstep(0.1, hedge ? 1.3 : 4.3, VERTEX.y);
 vec2 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
 float sway = sin(TIME*1.52 + dot(world,vec2(.48,.26)));
 float gust = sin(TIME*2.85 + dot(world,vec2(.87,-.38)));
 vec3 breeze = vec3(sway+.29*gust, -.075*abs(sway), .35*gust);
 VERTEX += (breeze*mat3(MODEL_MATRIX))*h*h*(.028+.125*wind)*(hedge ? .32 : 1.0);

 // art/bay.py bakes linear vertex colors. The trunks and branches all
 // have a lower green channel than the foliage of any of the five trees.
 cap = -1.;
 if (COLOR.g > .15) {
  vec3 radial=normalize(VERTEX-vec3(0.,hedge?.32:2.46,0.));
  if(!pine && COLOR.a>.5) NORMAL=normalize(mix(NORMAL,radial,.53));
  float tint = hedge ? .12+.44*h : smoothstep(.18,.54,COLOR.g);
  if (COLOR.a<.5) {
   tint=clamp(.21*radial.y+smoothstep(.12,.59,COLOR.g)*.73+.12,.07,1.);
  }
  vec3 leaf = mix(lower_leaf,middle_leaf,min(1.,2.*tint));
  leaf = mix(leaf,upper_leaf,max(0.,2.*tint-1.));
  if (hedge && COLOR.r>.8) {
   leaf = COLOR.rgb;
  }
  if (winter && pine) {
   // The three conical tiers have separate baked leaf colors.
   float tier = step(.23,COLOR.g)+step(.42,COLOR.g);
   cap = VERTEX.y-(.525+.78*tier)-.39 + .09*sin(8.*VERTEX.x+6.*VERTEX.z);
   leaf = mix(leaf,vec3(.05,.27,.23),.63);
  } else if (winter) {
   float snow = smoothstep(.18,.62,NORMAL.y+.27*(h-.55));
   leaf = mix(leaf,SNOW,snow);
  }
  if (!pine && COLOR.a>.5) leaf*=.89;
  COLOR.rgb = leaf;
 } else {
  COLOR.rgb=sqrt(COLOR.rgb)*.80;
 }
}

void fragment() {
 float mottling=texture(grain,uv_leaf*.75).r-.5;
 float twigs=texture(grain,uv_leaf*1.87).r-.5;
 ALBEDO = mix(COLOR.rgb,SNOW,smoothstep(-.018,.018,cap))*(1.+mottling*.39+twigs*.23);
 ROUGHNESS = .92;
}
