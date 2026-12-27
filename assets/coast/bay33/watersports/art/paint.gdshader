shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying float haze;
varying float occlusion;

void vertex(){
 vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 haze=.79*smoothstep(22.,162.,distance(pos,CAMERA_POSITION_WORLD));
 occlusion=mix(.78,1.,smoothstep(.0,.52,pos.y));
}
void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec3 clay=COLOR.rgb;
 ALBEDO=mix(clay*occlusion,vec3(.73,.86,.92),haze);
 float glint=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
 EMISSION=vec3(.52,.81,1.)*(glint*.072+haze*.26);
 ROUGHNESS=.68;
 SPECULAR=.22;
}
