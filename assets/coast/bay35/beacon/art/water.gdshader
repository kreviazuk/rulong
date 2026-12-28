shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float mist;
uniform float clock;
uniform float intensity;
uniform vec3 aim;
uniform vec2 spread;
uniform vec4 hull_a; // keel x,z, astern x,z
uniform vec4 hull_b;
uniform vec2 speeds;
uniform vec3 color_a;
uniform vec3 color_b;
varying vec3 world;
varying vec2 slope;

void vertex(){
	vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec3 phase = vec3(dot(p,vec2(.49,.66)), dot(p,vec2(-.91,.23)), dot(p,vec2(.41,-1.27)))
		+ vec3(1.23,-1.59,1.97)*clock;
	vec3 amp = vec3(.092,.058,.032);
	vec3 grad = amp*cos(phase);
	slope = vec2(dot(grad,vec3(.49,-.91,.41)),dot(grad,vec3(.66,.23,-1.27)));
	VERTEX.y = dot(amp,sin(phase));
	world = vec3(p.x,VERTEX.y,p.y);
}

// Distorted, broken streak between each light and the viewing eye.
float gloss(vec2 p, vec2 eye, float width, float span, float chop) {
	float x = dot(p, vec2(-eye.y,eye.x));
	float z = dot(p, eye);
	float penumbra = 1.-smoothstep(0.,width+0.054*max(z,0.),abs(x+chop*0.56));
	return penumbra * smoothstep(-1.5,0.1,z) * (1. - smoothstep(0.,span,z));
}
vec2 wake(vec2 p, vec2 aft, float moving, float chop) {
	float x = abs(dot(p,vec2(-aft.y,aft.x)));
	float z = dot(p,aft);
	float edge = abs(x - (1.41+0.29*z+chop*0.42));
	float foam = 1.-smoothstep(0.02,0.74,edge);
	foam += (1.-smoothstep(0.,1.32,x)) * smoothstep(2.,3.,z);
	foam *= smoothstep(-2.,1.,z) * (1.-smoothstep(1.,13.,z));
	float occlusion = 1.-smoothstep(1.,2.4,length(vec2(x,z*.49)));
	return vec2(moving*foam*(.7+.3*chop),occlusion);
}

void fragment(){
	vec2 p = world.xz;
	vec3 delta = CAMERA_POSITION_WORLD-world;
	vec3 v = normalize(delta);
	vec2 eye = normalize(v.xz+vec2(0.0001));
	float d = length(delta);
	float a = sin(dot(p,vec2(.66,.38))+1.38*clock)+sin(dot(p,vec2(-.22,1.64))-.92*clock);
	float b = sin(4.7*p.y-1.8*p.x-1.23*clock + a);
	float c = sin(8.4*p.y+2.1*p.x+2.25*clock + 1.6*b);
	float chop = .49*b+.37*c+.14*a;
	float stripe = .24+.9*smoothstep(-.1,.56,chop);
	vec3 n = normalize(vec3(-slope.x+.132*chop,1.,-slope.y+.115*c));
	vec3 reflected = reflect(-v,n);
	float edge = pow(1.-clamp(dot(n,v),0.,1.),3.);
	float moon = dot(reflected, normalize(vec3(-.365,.077,-1.)));
	vec3 sea = mix(vec3(.018,.078,.182),vec3(.038,.34,.414),.5-.5*smoothstep(4.,58.,length(p)));
	sea += vec3(.037,.092,.15) * (.5*a+.45*chop+2.*world.y);
	sea += vec3(.096,.245,.32)*edge;
	sea += vec3(.53,.84,1.) * (.23*smoothstep(.88,.986,moon)+.97*smoothstep(.991,1.,moon))*(1.-.71*mist);
	// Individual reflections are anchored in world space and extend towards the active camera.
	vec2 one = p-hull_a.xy, two=p-hull_b.xy;
	vec2 trails = wake(one,hull_a.zw,speeds.x,chop)+wake(two,hull_b.zw,speeds.y,chop);
	float rock = length(p-vec2(0.,-32.))+.34*chop;
	float foam = 1.-smoothstep(.07,.54,abs(rock-3.1));
	sea *= 1.-.58*clamp(trails.y + 1.-smoothstep(2.1,4.4,rock),0.,1.);
	sea = mix(sea,vec3(.49,.80,.90),clamp(trails.x + .64*foam,0.,1.));
	vec3 gold = vec3(1.,.58,.20);
	vec3 lights = color_a*gloss(one,eye,1.35,21.,chop)+color_b*gloss(two,eye,1.35,21.,chop);
	lights += gold * (gloss(p,eye,2.6,32.,chop)+gloss(p-vec2(7.,-18.),eye,1.1,15.,chop)
		+ gloss(p-vec2(14.,-18.),eye,1.1,15.,chop)+gloss(p-vec2(21.,-18.),eye,1.1,15.,chop));
	sea += lights * stripe;
	float r = dot(p,aim.xy);
	float side = dot(p,vec2(aim.y,-aim.x));
	vec2 q = vec2(side, r - aim.z)/spread;
	float pool = length(q);
	// Corner ticks at the actual half-width and half-depth of the scoring gate.
	float frame = abs(max(abs(q.x),abs(q.y))-1.);
	float tick = (1.-smoothstep(.018,.079,frame))*smoothstep(.48,.81,min(abs(q.x),abs(q.y)));
	float band = (1.-smoothstep(.14,1.41,pool+.11*chop)) * (.71+.32*stripe);
	sea += vec3(1.,.86,.53) * (band*(.6+.4*intensity) + .65*tick);
	sea += gold*(.1+.18*stripe)*(1.-smoothstep(.1,1.9,abs(side+chop*.65))) * smoothstep(.1,9.,aim.z-r) * smoothstep(0.,7.,r);
	vec3 veil = mix(vec3(.18,.32,.50),vec3(.37,.52,.65),mist);
	float fog = smoothstep(64.,177.,d);
	fog += mist * (1.-fog) * smoothstep(6.,91.,d) * (.73+.05*a);
	ALBEDO = mix(sea,veil,fog);
}
