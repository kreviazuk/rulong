shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// UV carries the coast puppets' material IDs and curved eye decals. UV2
// contains bind-pose coordinates, so the lip curves turn with the jaw.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 glance;
uniform float shut;
uniform float smile;
uniform float brow;
uniform float tilt;
uniform vec2 lips; // open, round
uniform vec3 bounce_colour = vec3(1.0, .74, .46);
varying flat int tag;
varying vec3 tint;
varying vec2 mask;
varying vec2 eye;

void vertex(){
	tag = int(floor(UV.x*16.));
	mask = UV2;
	tint = COLOR.rgb;
	eye = vec2((fract(UV.x*16.)-.5)*3.224, (UV.y-.5)*2.7273);
	// Collapse only the original painted smile and eyebrows on this
	// local copy. The freckles and the rest of each skin are unchanged.
	if(tag == 11) VERTEX = vec3(0.);
}

float inside(float edge, float w) {
	return 1.-smoothstep(-w,w,edge);
}

vec3 eyes(vec3 skin, vec2 p, bool amber){
	float aa=clamp(.56*length(fwidth(p)),.013,.19);
	vec2 q=p-glance;
	float dist=length(q*vec2(1.,.94));
	vec3 iris = mix(amber ? vec3(.16,.038,.018) : vec3(.01,.071,.097),
		amber ? vec3(.84,.28,.065) : vec3(.049,.54,.52),smoothstep(.02,.78,-q.y));
	vec3 dark=vec3(.017,.01,.025);
	vec3 paint=mix(iris,dark,smoothstep(.67,.78,dist));
	paint=mix(paint,dark,inside(length((q-vec2(0.,.105))*vec2(1.,.94))-.57,aa));
	paint=mix(vec3(.982,.87,.81),paint,inside(dist-.797,aa));
	float glint=inside(length(q-vec2(-.218,.32))-.217,aa)+inside(length(q-vec2(.226,-.352))-.079,aa);
	paint=mix(paint,vec3(1.,.987,.93),glint);
	float arc=1.-p.x*p.x;
	float seam=(.12+.18*smile)*arc;
	float opening=1.18*(1.-shut);
	float lid=inside(abs(p.y-seam*shut)-opening,aa)*inside(length(p)-1.,aa);
	float line=abs(p.y-mix(.93-.57*p.x*p.x,seam,shut));
	float lash=inside(line-(amber?.083:.064),aa)*inside(abs(p.x)-.89,.17);
	return mix(mix(skin,paint,lid),dark,lash);
}

vec3 expression(vec3 c, vec2 p){
	float aa=clamp(.59*length(fwidth(p)),.0005,.0049);
	float u=(abs(p.x)-.116)/.046;
	float y=p.y-1.376-.016*brow+.013*u*u+u*(.004+tilt*.012);
	float arch=inside(abs(y)-.0082*(1.-.8*u*u),aa)*inside(abs(u)-1.,aa*16.);
	c=mix(c,vec3(.034,.009,.018),arch);
	float x=p.x/mix(.042+.007*smile,.024,lips.y);
	float h=.0047+lips.x*.022;
	float curve=p.y-1.178-.013*smile*x*x;
	float aperture=inside(length(vec2(x,curve/h))-1.,aa/h);
	vec3 lip=vec3(.137,.017,.03);
	lip=mix(lip,vec3(.862,.19,.19),inside(curve+.35*h+x*x*.018,aa)*smoothstep(.12,.7,lips.x));
	lip=mix(lip,vec3(.98,.82,.718),inside(.65*h-curve+.005*x*x,aa)*smoothstep(.43,.74,lips.x)*(1.-lips.y));
	return mix(c,lip,aperture);
}

void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 c=tint;
	float fill=.083;
	float spec=.105;
	float rough=.75;
	float edge=.022;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float silk=0.;
	if(tag==8 || tag==9){
		c=eyes(c*vec3(.92,.72,.75),eye,tag==9);
		fill=.121;
		spec=.063;
	} else if(tag==12){
		c*=vec3(.92,.72,.75);
		if(UV.y>.75)c=expression(c,mask);
		fill=.121;
	} else if(tag==14){
		rough=.56;
		spec=.255;
		silk=.245*pow(max(dot(NORMAL,normalize(VIEW+vec3(-.82,.96,-.21))),0.),12.);
		silk+=.14*rim*smoothstep(-.21,.44,NORMAL.y);
	} else if(tag==13){
		c*=.9+.064*(texture(grain,mask*2.15).r-.53);
		if(c.r>c.g*1.8 && c.g>c.b*6.) c.g*=.78;
	}
	silk+=pow(max(0.,dot(NORMAL,vec3(-.71,.68,.18))),4.)*(tag==14?.41:.14);
	vec3 bounce=c*fill+(rim*edge+silk)*bounce_colour;
	ALBEDO=OUTPUT_IS_SRGB?pow(c,vec3(.45455)):c;
	EMISSION=OUTPUT_IS_SRGB?pow(bounce,vec3(.73))*.70:bounce;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
