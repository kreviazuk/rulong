shader_type spatial;
render_mode diffuse_lambert;

uniform int season;
uniform bool rain;

void vertex() {
 vec3 base = COLOR.rgb;
 if (base.g > max(base.r,base.b)) {
  // Green lawns and flower-bed grass. Preserve the boardwalk, curbs,
  // promenade and crosswalks encoded in the same island mesh.
  if (season == 0) base = mix(base,vec3(.48,.77,.18),.34);
  if (season == 1) base *= vec3(.68,.94,1.18);
  if (season == 2) base = mix(base,vec3(.85,.45,.085),.68);
  if (season == 3) base = mix(base,vec3(.56,.68,.84),.96);
 } else if (season == 3 && VERTEX.y>.01 && VERTEX.y<.066 && base.r>.65 && base.b>.34 && base.b<.52) {
  // A dusting of powder along the tiled pedestrian path.
  float edge = abs(mod(VERTEX.z+4.,16.)-6.);
  base = mix(base,vec3(.5,.61,.74),.62+.25*smoothstep(.65,1.1,edge));
 }
 if (rain && VERTEX.y<.1) {
  base = base * vec3(.69,.77,.86);
 }
 COLOR.rgb = base;
}

void fragment() {
 ALBEDO = COLOR.rgb;
 ROUGHNESS = rain ? .49 : .89;
}
