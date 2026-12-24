shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform bool hedge;
uniform bool pine;
uniform bool winter;
uniform float wind;
uniform vec3 lower_leaf;
uniform vec3 middle_leaf;
uniform vec3 upper_leaf;
varying float cap;
const vec3 SNOW = vec3(.63,.74,.85);

void vertex() {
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
  float tint = hedge ? .25+.6*h : smoothstep(.18,.54,COLOR.g);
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
  COLOR.rgb = leaf;
 }
}

void fragment() {
 ALBEDO = mix(COLOR.rgb,SNOW,smoothstep(-.018,.018,cap));
 ROUGHNESS = .92;
}
