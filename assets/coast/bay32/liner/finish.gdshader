shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float clock;
uniform float phase;
uniform bool coral;
uniform bool detail;
uniform bool ballroom;
uniform bool suite;
uniform sampler2D shadows : repeat_disable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec4 paint;

void vertex() {
	p = VERTEX;
	paint = COLOR;
	if (abs(COLOR.a-.5)<.03) {
		VERTEX.z += .106*sin(clock*2.4+VERTEX.x*2.+VERTEX.z*3.);
	}
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 c = paint.rgb;
	c = mix(c,sqrt(c),.22);
	// Gently roll off pale fabric and white enamel under the afternoon sun.
	c = mix(c,vec3(.77)+(c-.77)*.47,smoothstep(vec3(.70),vec3(.98),c));
	float fx = paint.a;
	float night = max(phase-1.,.0);
	float lamp = smoothstep(.36,1.85,phase);
	vec3 glow = vec3(.0);
	float rough = .76;
	if (abs(fx-.7)<.03) {
		// Staggered teak battens with grained seams.
		vec2 q = p.xz*vec2(3.91,.286);
		q.y += fract(floor(q.x)*.364);
		float board = min(min(fract(q.x),1.-fract(q.x)),min(fract(q.y),1.-fract(q.y))*9.);
		float grain_y = detail ? texture(grain,vec2(p.x*3.8,p.z*.346)).r-.5 : .0;
		c *= vec3(.974,1.036,1.081);
		c *= .95+.07*sin(floor(q.x)*3.482+floor(q.y)*.713)+.18*grain_y;
		c *= .69+.31*smoothstep(.001,.041,board+fwidth(q.x)*.131);
		rough = .56;
	} else if (abs(fx-.4)<.03) {
		vec2 t = floor((p.xz-vec2(.42,-3.15))/.537);
		vec2 q = p.xz-vec2(2.55,-1.);
		float step_light = .5+.5*sin(length(q)*2.75-clock*2.55);
		float sweep = .5+.5*sin(dot(t,vec2(.76,.374))+clock*1.68);
		float tile = mod(t.x+t.y,2.);
		c = mix(vec3(.209,.161,.253),vec3(.369,.236,.27),tile);
		vec3 gleam = mix(vec3(.06,.44,.53),vec3(.922,.29,.329),sweep);
		glow = night*gleam*(.09+.16*tile+.53*step_light);
		rough = .261;
	} else if (abs(fx-.6)<.03) {
		vec2 q = p.xy*22.;
		c = mix(vec3(.919,.54,.233),vec3(.99,.934,.65),.5+.5*sin(floor(q.x)*7.43+floor(q.y)*3.91+clock*1.54));
		glow = c*(.247+.559*night);
		rough = .177;
	} else if (abs(fx-.1)<.03 || abs(fx-.8)<.03) {
		glow = vec3(1.,.602,.207)*(.056+.83*lamp);
		rough = .324;
	} else if (coral) {
		if (abs(fx-.2)<.03) c = vec3(.661,.164,.189);
		if (abs(fx-.3)<.03) c = vec3(.999,.523,.379);
		if (abs(fx-.9)<.03) c = vec3(.829,.254,.192);
	}
	if (detail && fx>.94) {
		vec2 uv = vec2(p.x+p.z*.73,p.y+p.z*.514);
		c *= .958+.079*texture(grain,uv*2.).r;
	}
	if (ballroom && night>.03 && p.y<1.8) {
		float a = sin(8.71*p.x+clock*.83);
		float b = sin(9.131*p.y+7.419*p.z-clock*.66);
		glow += vec3(.74,.48,.31)*night*.32*smoothstep(1.87,2.,a+b);
	}
	if (abs(p.y)<.23 && abs(p.x)<8.0 && abs(p.z)<8.0) {
		vec3 shade = texture(shadows,p.xz*.0625+.5).rgb;
		float occlusion = ballroom ? shade.b : (suite ? shade.g : shade.r);
		c *= 1.-occlusion*(1.-smoothstep(.04,.23,abs(p.y)))*.49;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = .262;
	EMISSION = glow;
}
