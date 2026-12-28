shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;
uniform float clock;
uniform float mist;
varying vec3 direction;

float hash(vec2 n) {
	vec3 p = fract(n.xyx * 0.1073);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec2 uv) {
	vec2 f=fract(uv);
	vec2 i=floor(uv);
	vec2 k=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),k.x),
		mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),k.x), k.y);
}

void vertex() {
	direction = VERTEX;
}

void fragment() {
	vec3 d = normalize(direction);
	vec3 horizon = mix(vec3(0.22,0.41,0.61), vec3(0.39,0.55,0.69), mist);
	vec3 sky = mix(horizon, vec3(0.030,0.052,0.181), smoothstep(-0.03,0.35,d.y));
	float r = length(d-normalize(vec3(-0.365,0.077,-1.)));
	vec3 pearl = vec3(0.87,0.98,1.);
	sky += pearl*(0.175*exp(-r*5.)+0.47*exp(-r*22.));
	sky = mix(sky, pearl, 1.-smoothstep(.043,.045,r));
	vec2 field = d.xy / (abs(d.z) + 0.4) * 78.;
	float stars = step(0.924,hash(floor(field))) * (1.-smoothstep(0.015,0.13,length(fract(field)-0.5)));
	sky += stars * smoothstep(0.02,0.18,d.y) * 0.86;
	vec2 uv = d.xy * vec2(5.,29.) + d.z * 1.7 + vec2(clock*0.011,0.);
	float layer = 0.61*cloud(uv)+0.28*cloud(uv*2.3)+0.11*cloud(uv*4.8);
	float cloudiness = smoothstep(.44,.82,layer)*smoothstep(.02,.1,d.y)*(1.-smoothstep(.26,.45,d.y));
	sky = mix(sky, vec3(0.38,0.48,0.72), 0.53*cloudiness);
	ALBEDO = mix(sky, horizon, mist*(0.59-0.33*max(0.,d.y)));
}
