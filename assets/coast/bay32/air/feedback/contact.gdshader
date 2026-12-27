shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float height_m;
uniform float nose_lift;
uniform float beam;
varying vec2 floor_pos;

void vertex(){
 floor_pos=VERTEX.xz;
}

float pool(vec2 p, vec2 size){
 vec2 q=p/size;
 return pow(max(0.,1.-dot(q,q)),2.);
}

void fragment(){
 vec2 p=floor_pos/(1.+.17*height_m);
 float mains=pool(vec2(abs(p.x)-.57,p.y),vec2(.24,.34));
 float nose=pool(p+vec2(0.,1.237),vec2(.18,.25))*(1.-smoothstep(0.,.07,nose_lift));
 float feet=max(mains,nose)*(1.-smoothstep(0.,.25,height_m));
 float body=pool(p,vec2(.98,2.7))*.46;
 float wing=pool(p,vec2(3.48,.93))*.27;
 float shade=max(max(wing,body),.71*feet)*(1.-smoothstep(0.,5.8,height_m));
 float lamp=beam*pool(floor_pos+vec2(0.,4.55),vec2(1.76,4.28));
 ALBEDO=mix(vec3(.06,.053,.08),vec3(1.,.82,.49),smoothstep(.0,.05,lamp));
 ALPHA=max(shade,lamp);
}
