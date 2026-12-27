shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float seconds;
uniform float flag_z;
uniform float visibility = 1.0;
uniform bool night;
varying vec3 paint;
varying vec3 glow;
varying float gloss;

void vertex() {
 vec3 c = COLOR.rgb;
 // Reserved linear swatches in fleet.py, so the working lights, the signal
 // pennant and the painted hull stay on one opaque draw surface.
 if (distance(c,vec3(1.,.0168,.0423)) < .01 || distance(c,vec3(1.,.8963,.147)) < .01) {
  float aft = max(0.,VERTEX.z-flag_z);
  VERTEX.x += aft*(.133*sin(aft*6.-seconds*8.)+.168);
  VERTEX.y += aft*.068*sin(5.*seconds-aft*4.);
 }
 glow = vec3(0.);
 gloss = .0;
 if (distance(c,vec3(.0168,.0931,.1559)) < .009 || distance(c,vec3(.0343,.2232,.3278)) < .009) {
  gloss = 1.;
  if (night) glow = mix(vec3(1.48,.627,.128),vec3(1.67,.978,.352),step(.16,c.g));
 } else if (night) {
  if (distance(c,vec3(1.,.0222,.0123)) < .01) glow = vec3(4.,.024,.009);
  if (distance(c,vec3(.0185,.9131,.3185)) < .01) glow = vec3(.03,3.1,.52);
  if (distance(c,vec3(1.,.7011,.15)) < .01) glow = vec3(4.8,3.8,1.52);
 }
 paint = c*(.66+.34*smoothstep(.0,.92,VERTEX.y));
}

void fragment(){
 // Screen-door fade preserves depth writes, including in the bay reflection.
 if (visibility < 1. && fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715)))) >= visibility) discard;
 if (!FRONT_FACING) NORMAL = -NORMAL;
 vec3 c = paint+gloss*vec3(.044,.065,.077)*pow(1.-abs(dot(NORMAL,VIEW)),2.);
 ALBEDO = OUTPUT_IS_SRGB ? pow(c,vec3(.45455)) : c;
 EMISSION = OUTPUT_IS_SRGB ? pow(glow,vec3(.48)) : glow;
 ROUGHNESS = mix(.63,.21,gloss);
 METALLIC = .22*gloss;
}
