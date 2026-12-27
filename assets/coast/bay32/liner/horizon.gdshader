shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float clock = 0.;
uniform float phase = 0.;
uniform bool sea = false;
uniform bool detail = true;
uniform vec2 hull;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float rand2(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1373,.1131,.1067));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float haze(vec2 p) {
	vec2 cell = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rand2(cell),rand2(cell+vec2(1.,0.)),u.x),
	           mix(rand2(cell+vec2(0.,1.)),rand2(cell+vec2(1.,1.)),u.x),u.y);
}

void fragment() {
	vec3 v = normalize(place-CAMERA_POSITION_WORLD);
	float dusk = min(phase,1.);
	float night = max(phase-1.,0.);
	vec3 rim = mix(mix(vec3(.93,.98,1.),vec3(1.,.707,.44),dusk),vec3(.34,.34,.58),night);
	vec3 glow = mix(vec3(1.,.78,.48),vec3(.63,.76,1.),night);
	vec3 blue = mix(mix(vec3(.21,.694,.91),vec3(.49,.354,.596),dusk),vec3(.032,.079,.231),night);
	vec3 sun = normalize(vec3(.175,mix(.263,.058,dusk)-night*.21,-1.));
	vec3 moon = normalize(vec3(-.107,.15,-1.));
	vec3 edge = mix(mix(vec3(.368,.753,.858),vec3(.74,.525,.53),dusk),vec3(.22,.241,.456),night);
	vec3 c;
	if (sea) {
		vec2 p = place.xz;
		float d = length(p-CAMERA_POSITION_WORLD.xz);
		float drift = sin(p.y*1.5+.32*p.x+clock*.91)+.57*sin(.75*p.x-.89*p.y-clock);
		float a = sin(.559*p.x+clock*.73+drift*1.6);
		float b = sin(4.31*p.y+sin(p.x*1.25)+drift+clock*1.20);
		float m = b*.46+drift*.25+a*.29;
		if (detail) {
			m += .147*sin(p.x*1.956+p.y*4.22+a*2.-clock*.773)*sin(7.173*p.y+b*1.8+clock*.94);
		}
		vec3 shore = mix(mix(vec3(.18,.801,.771),vec3(.104,.497,.607),dusk),vec3(.065,.237,.352),night);
		vec3 deep = mix(mix(vec3(.063,.495,.674),vec3(.303,.313,.506),dusk),vec3(.038,.126,.253),night);
		c = mix(shore,deep,smoothstep(3.,38.,d)) + m*.045;
		float x = v.x+(b*.019+drift*.021+.043*m)*min(1.,32./d);
		float trail = max((1.-night)*(1.-smoothstep(0.,.218,abs(x-sun.x))),
		                   night*(1.-smoothstep(0.,.172,abs(x-moon.x))));
		c = mix(c,glow,trail*(.326+.613*smoothstep(.09,.75,m)));
		float gleam = smoothstep(.73,.86,m);
		c += gleam*(.199+.741*trail)*mix(vec3(1.),glow,night);
		float wake = abs(length((p-vec2(0.,-6.))*vec2(.53,1.)) - 3.84 + .206*b);
		c += vec3(.27,.32,.36)*(1.-smoothstep(.08,.45,wake))*.5;
		// Small moving shadow and highlights immediately below the sloop.
		vec2 w = p-hull;
		float bow = length(w*vec2(.35,.86));
		c = mix(c,c*.48,1.-smoothstep(.33,1.5,bow));
		c += (1.-smoothstep(.025,.18,abs(bow-1.16+.073*b)))*.26;
		c = mix(c,edge,smoothstep(44.,135.,d));
	} else {
		float up = max(.0,v.y);
		c = mix(rim,blue,1.-exp(-up*5.7));
		float s = distance(v,sun);
		float l = distance(v,moon);
		if (detail && v.y>.02) {
			vec2 q = v.xy*vec2(6.,18.)+vec2(clock*.023,.02);
			float high = haze(q)+.454*haze(q*2.63);
			c = mix(c,mix(vec3(1.),vec3(1.,.787,.66),dusk),smoothstep(.86,1.25,high)*.79*(1.-night));
		}
		c += (vec3(1.,.45,.154)*exp(-s*8.)*.6+vec3(.74,.52,.25)*exp(-s*19.)*.54)*(1.-night);
		c = mix(c,vec3(1.,1.,.847), (1.-smoothstep(.047,.05,s))*(1.-night));
		if (night>.03 && v.y>.01) {
			vec2 stars = v.xz*46./(1.+up);
			float key = rand2(floor(stars));
			c += night*.91*smoothstep(.666,.94,key)*(1.-smoothstep(.00,.107,length(fract(stars)-.5)))*(.84+.16*sin(clock*2.+key*61.));
			c += night*vec3(.477,.61,1.)*exp(-l*14.);
			c = mix(c,vec3(.98,.99,.932), (1.-smoothstep(.033,.036,l))*night);
		}
		c = mix(edge,c,smoothstep(-.034,.002,v.y));
	}
	ALBEDO = c;
}
