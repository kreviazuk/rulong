shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 damp;
uniform vec4 brushed;
uniform bool reflection;
varying float water;
varying float gloss;
varying float occlusion;

float area(vec4 values, vec2 region) {
 if(region.x<.5) { return 0.; }
 if(region.x<1.5) { return mix(values.y,values.x,region.y); }
 return region.x<2.5 ? values.z : values.w;
}

void vertex(){
 water=area(damp,UV);
 gloss=area(brushed,UV);
 // Wet fur lies down against the shoulder. The coat lifts progressively
 // from the root again as each region dries and gets brushed out.
 VERTEX+=NORMAL*(gloss*.011-water*.005)*(UV.x>1.5?.56:1.);
 occlusion=mix(.66,1.,smoothstep(0.,.28,VERTEX.y));
}

void fragment(){
 float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),2.);
 vec3 fur=COLOR.rgb*mix(1.,.71,water)*occlusion;
 fur+=vec3(.17,.1,.055)*gloss*edge;
 if(reflection) { fur=mix(fur,vec3(.63,.86,.95),.21); }
 ALBEDO=OUTPUT_IS_SRGB?fur:pow(fur,vec3(2.2));
 ROUGHNESS=mix(.79,.24,water);
 SPECULAR=mix(.23,.61,water);
 RIM=.095+gloss*.09;
 RIM_TINT=.31;
}
