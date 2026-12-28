shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform float clock;
void vertex() {
	float s = VERTEX.x*9. - clock*5.;
	VERTEX.z += VERTEX.x*.157*sin(s+.51*VERTEX.y);
	VERTEX.y += VERTEX.x*(.06*sin(s*.55)-.094);
	NORMAL = normalize(vec3(-VERTEX.x*1.23*cos(s),0.,1.));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.;
	if(!FRONT_FACING){NORMAL = -NORMAL;}
}
