shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 rim;
uniform float dusk;
uniform float cover;
uniform float night;
void vertex() {
 float height = COLOR.r;
 float far_band = 1.-COLOR.g;
 vec3 base = mix(vec3(.76,.89,1.),vec3(.94,.50,.52),dusk);
 vec3 tip = mix(vec3(1.,1.,.99),vec3(1.,.94,.72),dusk);
 base = mix(base,vec3(.39,.51,.63),cover);
 tip = mix(tip,vec3(.85,.91,.95),cover);
 base = mix(base,vec3(.085,.12,.29),night);
 tip = mix(tip,vec3(.35,.46,.70),night);
 float brightness = smoothstep(.0,.73,height*.88+.11+.13*NORMAL.y);
 vec3 cloud = mix(base,tip,brightness);
 COLOR.rgb = mix(cloud,rim,.05+far_band*.17);
}
void fragment() { ALBEDO = COLOR.rgb; }
