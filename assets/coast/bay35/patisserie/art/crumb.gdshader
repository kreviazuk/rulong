shader_type spatial;
render_mode cull_disabled;

// alpha is the ingredient index. All positions are in the turntable frame.
uniform sampler2D spread : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform int clip = 0;
varying vec3 pos;
uniform float lift = 0.;
uniform float seam = 0.;
void vertex() {
	pos = VERTEX;
	if (VERTEX.y > seam && (COLOR.a < .2 || COLOR.a > .4 && COLOR.a < .6)) {
		VERTEX.y += lift;
	}
}

void fragment() {
	// A split nozzle stroke uses one shared mesh and two complementary clips.
	if (clip != 0) {
		bool wedge = pos.z > .12*pos.x && pos.x > -.27*pos.z;
		if (wedge != (clip > 0)) discard;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 tint = COLOR.rgb;
	float type = COLOR.a;
	float sheen = .18;
	float rough = .66;
	vec2 uv = pos.xz + pos.y * vec2(.67, .93);
	float detail = texture(grain, uv*1.17).r - .5;
	float dust = texture(grain, uv*.212).r - .5;
	if (type < .20) {
		// Toasted crust, moist crumb and tiny pores on the exposed sponge.
		float pore = smoothstep(.115,.32, -detail-.38*dust);
		tint *= 1. + .28*detail + .16*dust - pore*.34;
		tint = mix(tint, vec3(.60,.25,.056), .09*smoothstep(.95,1., length(pos.xz)));
		rough = .88;
		sheen = .09;
	} else if (type < .40) {
		tint *= 1.+.14*dust+.13*detail;
		rough = .36;
		sheen = .30;
	} else if (type < .60) {
		// Sample the rim for the tiny spill over the edge of the sponge.
		float d = length(pos.xz);
		vec2 at = pos.xz / max(1., d*1.016);
		float m = texture(spread, at*.5+.5).r;
		if (m < .48) discard;
		tint *= .86 + .14*smoothstep(.49,1.,m);
		tint *= 1.+.061*detail+.04*dust;
		sheen = .23;
		rough = .48;
	} else {
		tint *= 1.+.04*detail;
		sheen = .25;
		rough = .48;
	}
	float edge = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	EMISSION = ALBEDO*(.027+.056*edge);
	ROUGHNESS = rough;
	SPECULAR = sheen;
}
