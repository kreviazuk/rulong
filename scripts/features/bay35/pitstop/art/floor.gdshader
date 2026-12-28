shader_type spatial;
render_mode diffuse_burley;
uniform float lift = 0.;
uniform float dark = 0.;
varying vec2 floor_pos;
void vertex() {
 floor_pos = VERTEX.xz;
}

float contact(vec2 pos,vec2 area, float feather) {
 vec2 gap = abs(pos)-area;
 return 1.-smoothstep(0.,feather,length(max(gap,vec2(0.))));
}
void fragment() {
 vec2 p = floor_pos;
 vec2 d = abs(p);
 vec2 cell = abs(fract(p/1.35+.5)-.5);
 float line = smoothstep(.493,.497,max(cell.x,cell.y));
 vec3 base = mix(vec3(.73,.67,.57),vec3(.47,.59,.62),.58);
 base *= (1.-line*.095);
 // Painted inset for the roller track and flanking safety stripes.
 float inner = contact(p,vec2(1.48,2.16),.05);
 base = mix(base, vec3(.31,.44,.49),.86*inner);
 float stripe = contact(p,vec2(1.59,2.29),.01)-contact(p,vec2(1.54,2.24),.01);
 base = mix(base,vec3(.97,.77,.44),stripe);
 float wall = max(d.x,d.y);
 float shade = 1.-.55*smoothstep(4.5,7.85,wall);
 // Soft bounce shadow under the vehicle, adjacent benches and tires.
 shade *= 1.-contact(p,vec2(.84,1.82),.76+lift*.44)*(.57-.28*lift);
 shade *= 1.-contact(abs(p)-vec2(.94,1.34),vec2(.404,.346),.29)*.45;
 shade *= 1.-contact(p,vec2(.56,1.05),.31)*.49;
 shade *= 1.-.42*smoothstep(6.28,6.98,wall);
 shade *= 1.-.31*smoothstep(6.7,7.3,wall);
 float pane = abs(fract((p.x+p.y*.56)/1.29)-.5);
 float ray = smoothstep(.03,.11,pane)*smoothstep(1.42,2.05,p.x-p.y*.29)
             *(1.-smoothstep(4.59,5.62,p.x-p.y*.29));
 ALBEDO = base*shade*(.91-dark*.29);
 ROUGHNESS = .73;
 SPECULAR = .18;
 EMISSION = vec3(.2,.15,.09)*ray*(1.-dark);
}
