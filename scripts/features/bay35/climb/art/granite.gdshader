shader_type spatial;
render_mode specular_disabled;

uniform vec3 pelvis;
uniform float wind;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

float grain(vec2 p) {
	vec3 p3 = fract(p.xyx * .1031);
	p3 += dot(p3,p3.yzx + 33.33);
	return fract((p3.x+p3.y)*p3.z);
}

void fragment() {
	vec2 q = pos.xy;
	float ridge = q.y - .18*q.x + .029*sin(q.x*4.1+q.y);
	float quartz = smoothstep(.89,.96,sin(ridge*27.+.51*sin(q.y*67.+q.x*5.)));
	float salt = grain(floor(q*174.));
	float vein = smoothstep(.977,1.,sin(12.*ridge+sin(2.*q.x)));
	float clouds = smoothstep(1.03,1.85,sin(q.y*1.45+q.x*1.35-wind*.62)+.89*sin(q.x*1.71-q.y*.61-wind));
	vec2 body = (q-pelvis.xy-vec2(.13,.09))*vec2(2.5,1.4);
	float ao = .32*exp(-dot(body,body));
	ALBEDO = COLOR.rgb * (.925 + salt*.115 + quartz*.054 + vein*.077 - clouds*.16 - ao);
	ROUGHNESS = 1.;
}
