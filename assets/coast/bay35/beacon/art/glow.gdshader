shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 tint;
uniform float power = 1.;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),
		vec4(INV_VIEW_MATRIX[1].xyz,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
	vec2 uv = 2.*UV - 1.;
	float r = length(uv);
	ALBEDO = tint;
	ALPHA = power * (0.64*exp(-r*4.6) + 0.11*exp(-r*1.9)) * (1.-smoothstep(.61,1.,r));
}
