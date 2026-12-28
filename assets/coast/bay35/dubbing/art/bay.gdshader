shader_type spatial;
render_mode unshaded, cull_disabled;

uniform bool night;
uniform bool sea;
uniform float clock;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float grain(vec2 uv) {
	vec3 a=fract(vec3(uv.xyx)*vec3(.1031,.1099,.0965));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

void fragment() {
	vec3 col;
	if (sea) {
		vec2 uv=pos.xz;
		float wave=sin(uv.x*3.+uv.y*18.+clock*1.91)*.56+sin(uv.x*1.53-uv.y*27.+clock)*.37;
		float glitter=grain(floor(uv*vec2(1.9,19.)+wave*.59));
		float path=exp(-abs(uv.x-.32+wave*.76)*1.97);
		float light=smoothstep(.48,1.,wave+glitter*.49);
		vec3 reflection=night?vec3(.44,.69,.95):vec3(1.,.86,.49);
		col=mix(night?vec3(.05,.14,.23):vec3(.14,.47,.54),night?vec3(.14,.34,.46):vec3(.88,.57,.51),smoothstep(1.5,9.5,-uv.y));
		col+=wave*.039+glitter*.028;
		col=mix(col,reflection,clamp(path*(.45+light)+.24*light,0.,1.));
	} else {
		float t=smoothstep(-.38,6.,pos.y);
		col=mix(night?vec3(.31,.47,.66):vec3(1.,.83,.55),night?vec3(.045,.105,.235):vec3(.33,.47,.71),t);
		col+=vec3(.28,.02,.061)*sin(t*3.14)*(night?.074:1.);
		float d=distance(pos.xy,vec2(.09,1.92));
		vec3 sun=night?vec3(.74,.94,1.):vec3(1.,.99,.8);
		col+=sun*.36*exp(-d*1.13);
		col=mix(col,sun,1.-smoothstep(.69,.74,d));
		float layer=sin(pos.x*.78+pos.y*2.2+clock*.07)+sin(pos.y*9.+sin(pos.x*1.8+clock*.038));
		col+=smoothstep(1.1,1.88,layer)*.088;
	}
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
}
