shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 rim;
uniform float night;
uniform int season;
void vertex() {
 // Imported vertex colours are linear. Tint each distant ridge once per vertex.
 vec3 c = sqrt(COLOR.rgb);
 bool beacon = c.r>.96 && c.g>.77 && c.b<.36;
 bool leaf = c.g>c.r && c.g>c.b;
 if(leaf && season==2) c = mix(c,vec3(.91,.50,.22),.61);
 if(leaf && season==3) c = mix(c,vec3(.92,.96,1.),.32+.58*smoothstep(.1,.67,NORMAL.y));
 c *= .86+.18*dot(NORMAL,vec3(-.56,.73,-.38));
 float haze = smoothstep(49.,127.,length(VERTEX.xz));
 c = mix(c,vec3(.23,.47,.64),.58*haze);
 c = mix(c,c*vec3(.32,.36,.54),night);
 float mist = .11+.55*haze+.12*(1.-smoothstep(-1.2,3.,VERTEX.y));
 COLOR.rgb = beacon ? vec3(1.,.87,.32) : mix(c,rim,mist);
}
void fragment(){ ALBEDO = COLOR.rgb; }
