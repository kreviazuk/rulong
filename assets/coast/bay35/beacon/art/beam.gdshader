shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
uniform float mist;
uniform float clock;
uniform float intensity;
uniform float blocked;
varying float tube;
varying vec3 axis;
varying vec3 path_normal;
void vertex(){
	// The beam is scaled independently along and across its length.
	path_normal = normalize(transpose(inverse(mat3(MODELVIEW_MATRIX))) * NORMAL);
	axis = normalize(MODELVIEW_MATRIX[1].xyz);
	tube = 0.5 - VERTEX.y;
}
void fragment(){
	// The visible path through a circular section tapers toward its edge.
	float chord = abs(dot(normalize(path_normal),VIEW)) / max(0.075,length(cross(axis,VIEW)));
	float stratum = sin(23.*tube-clock*0.54+sin(40.*tube+clock*0.24));
	float depth = mix(0.33,0.62,mist) * (0.56+0.44*intensity);
	float fall = (1.-smoothstep(0.03,0.58,tube))*0.35 + 0.62;
	float end = mix(1. - smoothstep(0.82, 1., tube),1.,blocked);
	ALBEDO = vec3(1.,.856,.52);
	ALPHA = depth * (0.89+0.11*stratum) * smoothstep(0.08,0.92,chord) * fall * end;
}
