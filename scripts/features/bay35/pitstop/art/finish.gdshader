shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 paint : source_color = vec3(.12,.62,.59);
uniform float warmth = 0.0;

void fragment(){
 float alloy = 1.0 - step(.4,abs(UV.x - 1.));
 float body = 1.0 - step(.4,abs(UV.x - 2.));
 float glass = 1.0 - step(.4,abs(UV.x - 3.));
 float lamp = step(3.5, UV.x);
 vec3 c = mix(COLOR.rgb, COLOR.rgb*paint, body);
 vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL;
 float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float lit = .55*body+.46*alloy+.92*glass;
 vec3 r = reflect(-(mat3(INV_VIEW_MATRIX)*VIEW),n);
 // Broad skylight and two stripes of the workshop's clerestory windows.
 float stripe = smoothstep(.12,.14,r.y)*(1.0-smoothstep(.22,.24,r.y));
 stripe += .78*smoothstep(.26,.28,r.y)*(1.0-smoothstep(.31,.33,r.y));
 float span = smoothstep(.06,.10,abs(fract(2.8*r.x+1.8*r.z)-.5));
 vec3 sky = mix(vec3(.85,.94,1.),vec3(1.,.76,.51),warmth);
 vec3 glint = (stripe*span*(.22+.30*glass)+.24*smoothstep(.53,.92,r.y))*sky;
 float occlusion = UV.y * (.85+.15*n.y);
 ALBEDO = c*occlusion;
 ROUGHNESS = .72-.42*alloy-.47*body-.51*glass;
 METALLIC = .35*alloy+.14*body+.21*glass;
 SPECULAR = .26+.31*lit;
 EMISSION = c*lamp*.96+occlusion*(lit*glint+edge*(.04+.4*lit)*sky);
}
